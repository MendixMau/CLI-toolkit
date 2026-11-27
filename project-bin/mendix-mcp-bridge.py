#!/usr/bin/env python3
"""mendix-mcp-bridge.py <project-root> — relay MCP between stdio (Claude Code) and this project's
`mendix run-mcp-server --http` server. Started by bin/mendix-mcp.sh, which `.mcp.json` names (issue #30).

It starts the server through bin/mendix-serve.sh when none answers, takes the URL and the token from the same
places that script uses (MENDIX_MCP_URL / MENDIX_MCP_PORT / .mendix-port; MENDIX_MCP_TOKEN, else the token file
~/.mendix-mcp/<project dir name>.token), and forwards every JSON-RPC line. The token is never written to stdout
or stderr.

This bridge sends an HTTP DELETE (closes its session) when stdin closes and on SIGTERM / SIGINT / SIGHUP. On Mendix
CLI 11.16.0 a client that left without it blocked every later client with HTTP 409; seen on 11.16.0, not reproduced
on 11.16.1, where a second session worked while the first was open (probe 09-concurrency-*.txt, 2026-11-26).
Definitions are kept per client name (the agent's initialize clientInfo, relayed as is) and agent name, across
sessions: what the agent defines through this bridge is not seen by bin/mcp-call.py (client "mcp-call"), and the
other way round (scratch r7a probe-defs3, 11.16.1; skills/mendixcli-lisp-rules.md rule 6).

Wire format: newline-delimited JSON-RPC on stdin and stdout (the MCP stdio transport). The HTTP side is the
same request shape mcp-call.py uses against the real server (POST, Accept JSON and SSE, Mcp-Session-Id).
Not relayed: messages the server starts on its own (no GET stream is opened); read and apply do not need them.

A server restart (or a stop and start) orphans the session id: the first request after it gets HTTP 404/400, or a
connection refused while the server is down. The bridge then drops the id, re-reads the URL and token, replays the
client's initialize + notifications/initialized and retries the request once (tests/wave2/test-serve-bridge.sh,
against a stand-in server shaped like the real one).

Exit: 0 stdin closed · 1 the server could not be started or reached at start-up.
Field run: Mendix CLI 11.16.1, Linux x64, 2026-11-26 (probe 10-stdio-launcher.txt: initialize, tools/list -> read
and apply, one read, through bin/mendix-mcp.sh). Not run on macOS or Windows.
"""
import json, os, re, signal, subprocess, sys, urllib.request, urllib.error

ROOT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), ".."))
NAME = os.path.basename(ROOT)
state = {"sid": None, "url": None, "token": "", "init": None, "inited": None}


def log(msg):
    sys.stderr.write("mendix-mcp: %s\n" % msg)
    sys.stderr.flush()


def port_url():
    url = os.environ.get("MENDIX_MCP_URL", "")
    if url:
        return url
    port = os.environ.get("MENDIX_MCP_PORT", "")
    if not port:
        try:
            port = open(os.path.join(ROOT, ".mendix-port")).read().strip()
        except OSError:
            port = ""
    return "http://127.0.0.1:%s/mcp" % port if port else ""


def read_token():
    t = os.environ.get("MENDIX_MCP_TOKEN", "")
    if t:
        return t
    try:
        return open(os.path.join(os.path.expanduser("~"), ".mendix-mcp", NAME + ".token")).read().strip()
    except OSError:
        return ""


def start_server():
    """Run bin/mendix-serve.sh start. Returns the URL to use, or None when the server is not up."""
    serve = os.path.join(ROOT, "bin", "mendix-serve.sh")
    if not os.path.exists(serve):
        log("no bin/mendix-serve.sh in %s (run the toolkit's bin/init-project.sh)" % ROOT)
        return None
    try:
        p = subprocess.run(["sh", serve, "start"], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, universal_newlines=True, timeout=120)
    except (OSError, subprocess.TimeoutExpired) as e:
        log("bin/mendix-serve.sh start failed: %s" % e)
        return None
    for line in p.stdout.splitlines():
        log(line)
    if p.returncode != 0:
        return None
    # mendix-serve defers to a server that holds this .mpr on another port and names its URL.
    m = re.search(r"MENDIX_MCP_URL=(\S+)", p.stdout)
    return m.group(1) if m else port_url()


def http(payload, method="POST", timeout=3600):
    data = None if payload is None else json.dumps(payload).encode()
    req = urllib.request.Request(state["url"], data=data, method=method)
    req.add_header("Authorization", "Bearer " + state["token"])
    req.add_header("Content-Type", "application/json")
    req.add_header("Accept", "application/json, text/event-stream")
    if state["sid"]:
        req.add_header("Mcp-Session-Id", state["sid"])
    with urllib.request.urlopen(req, timeout=timeout) as r:
        sid = r.headers.get("Mcp-Session-Id")
        if sid:
            state["sid"] = sid
        return r.read().decode("utf-8", "replace")


def messages(body):
    """Every JSON-RPC message in a JSON or SSE body, in order."""
    out = []
    for line in body.splitlines():
        line = line.strip()
        if line.startswith("data:"):
            line = line[5:].strip()
        if line.startswith("{") or line.startswith("["):
            try:
                v = json.loads(line)
            except ValueError:
                continue
            out.extend(v if isinstance(v, list) else [v])
    return out


def reconnect():
    """The server restarted (its session ids are gone) or was down: drop the id, re-read the URL and the token
    (a restart may write a new token file), and replay this client's initialize and notifications/initialized.
    The replayed answers are not relayed: Claude Code already has them. Returns True when a new session is open."""
    state["sid"] = None
    if not os.environ.get("MENDIX_MCP_URL"):
        state["url"] = port_url() or state["url"]
    state["token"] = read_token() or state["token"]
    if state["init"] is None:
        return False
    http(state["init"])
    if state["inited"] is not None:
        http(state["inited"])
    return state["sid"] is not None


def send(req):
    """POST one message. A stale session (HTTP 404 or 400 while this bridge holds an id), or a connection refused
    while it holds one, re-initializes and retries ONCE (review 2026-11-27: after a server restart every call
    failed until Claude Code was restarted). Any other failure, or a second failure, is raised to the caller."""
    if isinstance(req, dict) and req.get("method") == "initialize":
        state["init"], state["sid"] = req, None
    elif isinstance(req, dict) and req.get("method") == "notifications/initialized":
        state["inited"] = req
    try:
        return http(req)
    except urllib.error.HTTPError as e:
        if e.code not in (400, 404) or not state["sid"] or state["init"] is None or req is state["init"]:
            raise
        log("session %s... rejected (HTTP %s): the server restarted; opening a new session and retrying once"
            % (state["sid"][:6], e.code))
    except (urllib.error.URLError, OSError):
        if not state["sid"] or state["init"] is None:
            raise
        state["sid"] = None   # the server is gone; the next request opens a new session
        raise
    if not reconnect():
        raise urllib.error.URLError("re-initialize after a server restart did not open a session")
    return http(req)


def emit(msg):
    sys.stdout.write(json.dumps(msg, separators=(",", ":")) + "\n")
    sys.stdout.flush()


def close_session():
    if state["sid"]:
        try:
            http(None, method="DELETE", timeout=10)
        except Exception:
            pass
        state["sid"] = None


def on_signal(signum, frame):
    close_session()
    sys.exit(0)


def error_for(req, text):
    if isinstance(req, dict) and "id" in req:
        emit({"jsonrpc": "2.0", "id": req["id"], "error": {"code": -32000, "message": text}})
    else:
        log(text)


def main():
    for s in ("SIGTERM", "SIGINT", "SIGHUP"):
        if hasattr(signal, s):
            signal.signal(getattr(signal, s), on_signal)
    url = start_server()
    if not url:
        log("the Mendix MCP server is not running; see the lines above (bin/mendix-serve.sh status)")
        return 1
    state["url"], state["token"] = url, read_token()
    if not state["token"]:
        log("no token: MENDIX_MCP_TOKEN is unset and ~/.mendix-mcp/%s.token is missing" % NAME)
        return 1
    try:
        for raw in sys.stdin:
            raw = raw.strip()
            if not raw:
                continue
            try:
                req = json.loads(raw)
            except ValueError:
                log("dropped a line that is not JSON")
                continue
            try:
                if state["sid"] is None and state["init"] is not None and req is not state["init"] \
                        and not (isinstance(req, dict) and req.get("method") == "initialize"):
                    reconnect()   # the server was down at the last request; open a session before this one
                for m in messages(send(req)):
                    emit(m)
            except urllib.error.HTTPError as e:
                detail = e.read().decode("utf-8", "replace")[:300]
                hint = ""
                if e.code == 409:
                    hint = (" The server refused another client (seen on Mendix CLI 11.16.0, not reproduced on 11.16.1:"
                            " a session that left without closing). Restart it: "
                            "bin/mendix-serve.sh stop && bin/mendix-serve.sh start (unsaved model changes are lost).")
                elif e.code == 401:
                    hint = " The token does not match the one the server was started with."
                error_for(req, "Mendix MCP server answered HTTP %s: %s%s" % (e.code, detail, hint))
            except (urllib.error.URLError, OSError) as e:
                error_for(req, "cannot reach the Mendix MCP server at %s: %s (bin/mendix-serve.sh status)"
                          % (state["url"], getattr(e, "reason", e)))
    finally:
        close_session()
    return 0


if __name__ == "__main__":
    sys.exit(main())
