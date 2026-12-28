#!/usr/bin/env python3
"""mcp-call.py — one scripted call to a running `mendix mcp serve --http` server (run-mcp-server before 0.0.11-beta), then close the session.

WHY. Before 0.9.0-beta the server serves ONE client at a time, and a client that leaves without an HTTP DELETE blocks it:
every later client (Claude Code included) gets 409 "already has an agent connected" until the server is
restarted, which drops unsaved model changes. This script always sends the DELETE, also on an error.

Use it only when no Claude Code session is connected to the server (smoke tests, a shell-only probe).
Inside an agent session use the MCP tools mcp__mendix__read / mcp__mendix__apply instead.

Usage:
  mcp-call.py read  '<scheme forms>'      [--app NAME] [--branch B]
  mcp-call.py apply '<scheme forms>'      [--app NAME] [--branch B]
  mcp-call.py apply --file scripts/12.scm [--app NAME] [--branch B]
  (--app is the tools' "app" argument on 0.0.11-beta and "project" before it; --project is the same flag. The
  name sent is the one the server's tools list, so one command line works on both.)
  mcp-call.py tools                        # list the tools and their input schema
  mcp-call.py stdio                        # the stdio MCP server .mcp.json starts, as `bin/mendix-serve.sh mcp` (#30):
      Claude Code reads .mcp.json once, at start, when no HTTP server is up and no MENDIX_MCP_URL is set (every cloud
      session). This bridge needs neither. It lists the tools from a short app-less `mendix mcp serve`, so opening a
      session takes no .mpr lock; the first tool call starts (or reuses) the project's server through mendix-serve.sh.
      Each call opens and closes its own server session, so a client that dies leaves none open. (0.9.0-beta accepts a
      second client beside an open one, checked 2026-12-23; earlier versions answered it with 409.)
PLAN BEFORE BUILD (#41). `apply`, here and through stdio, asks `bin/row.sh plan` first when the script changes the model,
and refuses the first change of a project that is not build-ready, with the commands that clear it. An apply that only
starts, tests, saves, undoes or merges (NOT_MODEL) always goes. No bin/row.sh, an older one, or no answer: not refused.
THE RIGHT MODEL. Every read and apply, here and through stdio, first asks the server which .mpr files it has open, `(apps)`.
When this project's is not among them the call is refused: a judge in its own copy that inherits MENDIX_MCP_URL (or a copied
.mendix-port) reached the lead's server and read the lead's live model as the release commit. No path in the answer (an older
CLI), or no .mpr here: nothing to compare, the call goes. A path that does not exist on this machine: a warning, it goes.
MENDIX_MCP_ANY_APP=1 goes on purpose: set it for a helper in its own worktree that must work on the lead's live model.
The question goes under its own `agent` name: a call that outlives its time limit goes on in the server, and the same agent's
next call gets its `(job-finished ...)`; asked without a name, this question took that answer and threw it away.
Env: MENDIX_MCP_URL, MENDIX_MCP_TOKEN. Unset, they resolve as bin/mendix-serve.sh does: port from
MENDIX_MCP_PORT, else <project>/.mendix-port; token from ~/.mendix-mcp/<project dir name>.token. <project> is
the folder above this script. No `eval "$(bin/mendix-serve.sh env)"` needed (field round 4, #30).
Exit: 0 call ok (tool result not an error) · 1 tool reported an error · 2 transport/protocol failure, or refused.
"""
import glob, json, os, queue, re, signal, socket, subprocess, sys, threading, time, urllib.request, urllib.error

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def _read(path):
    try:
        with open(path) as f:
            return f.read().strip()
    except OSError:
        return ""


def resolve():
    """Set URL and TOKEN; again after a server start, which can make the token file."""
    global URL, TOKEN
    URL = os.environ.get("MENDIX_MCP_URL", "")
    if not URL:
        port = os.environ.get("MENDIX_MCP_PORT", "") or _read(os.path.join(ROOT, ".mendix-port")) or "7337"
        URL = "http://127.0.0.1:%s/mcp" % port
    TOKEN = os.environ.get("MENDIX_MCP_TOKEN", "") or _read(
        os.path.join(os.path.expanduser("~"), ".mendix-mcp", os.path.basename(ROOT) + ".token"))


resolve()


class CallError(Exception):
    """A transport failure; code is the HTTP status, 0 when nothing answered."""

    def __init__(self, code, text):
        Exception.__init__(self, text)
        self.code = code


def post(payload, sid=None, method="POST", on_line=None):
    data = None if payload is None else json.dumps(payload).encode()
    req = urllib.request.Request(URL, data=data, method=method)
    req.add_header("Authorization", "Bearer " + TOKEN)
    req.add_header("Content-Type", "application/json")
    req.add_header("Accept", "application/json, text/event-stream")
    if sid:
        req.add_header("Mcp-Session-Id", sid)
    try:
        with urllib.request.urlopen(req, timeout=600) as r:
            if on_line:  # stream: progress notifications reach the client while the call runs
                for raw in r:
                    on_line(raw.decode("utf-8", "replace"))
                return r.headers.get("Mcp-Session-Id"), ""
            body = r.read().decode("utf-8", "replace")
            return r.headers.get("Mcp-Session-Id"), body
    except urllib.error.HTTPError as e:
        body = e.read().decode("utf-8", "replace")
        text = "mcp-call: HTTP %s %s" % (e.code, body[:300])
        if e.code == 409:
            text += ("\nmcp-call: another client holds the server (a Claude Code session, or one that left "
                     "without closing). Close that client, or restart the server (unsaved changes are lost).")
        raise CallError(e.code, text)
    except urllib.error.URLError as e:
        raise CallError(0, "mcp-call: cannot reach %s: %s" % (URL, e.reason))
    except OSError as e:  # reset or timed out while reading the answer: the call may have run, never send it again
        raise CallError(-1, "mcp-call: the connection to %s broke during the call: %s" % (URL, e))


def parse(body):
    """Return the last JSON-RPC message from a JSON or SSE body."""
    msgs = []
    for line in body.splitlines():
        line = line.strip()
        if line.startswith("data:"):
            line = line[5:].strip()
        if line.startswith("{"):
            try:
                msgs.append(json.loads(line))
            except ValueError:
                pass
    return msgs[-1] if msgs else None


INIT = {"jsonrpc": "2.0", "id": 1, "method": "initialize",
        "params": {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "mcp-call", "version": "1"}}}
READY = {"jsonrpc": "2.0", "method": "notifications/initialized"}


# Forms with a `!` that do not change the app's model. Saving, undoing and merging stay allowed: work that is there must not be lost.
# branch! and merge! are the names before Mendix CLI 0.0.11.
NOT_MODEL = set("""set! save! undo! redo! checkpoint! create-branch! branch! use-branch! merge-branch! merge! delete-branch! open-app! use-app!
close-app! start-app! stop-app! run-tests! run-microflow! check-build! save-app-data! restore-app-data! remove-app-data!
export-package!""".split())
plan_ok = False


def changes_model(script):
    """True when a name ending in ! outside NOT_MODEL (or load, include, eval) is left once strings and comments are gone."""
    code = re.sub(r'"(?:\\.|[^"\\])*"|;[^\n]*|#\|.*?\|#', " ", script, flags=re.S)
    names = re.findall(r"[^\s()'`,\[\]]+", code)
    return any((n.endswith("!") and n not in NOT_MODEL) or n in ("load", "include", "eval") for n in names)


def plan_refusal(tool, script):
    """The refusal text of `bin/row.sh plan`, or "" to go on. A yes holds for the life of this process."""
    global plan_ok
    if tool != "apply" or plan_ok or not changes_model(script):
        return ""
    try:
        r = subprocess.run(["sh", os.path.join(ROOT, "bin", "row.sh"), "plan"], stdin=subprocess.DEVNULL, timeout=300,
                           stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
        said = r.stderr.decode("utf-8", "replace").strip()
    except (OSError, subprocess.SubprocessError) as e:
        r, said = None, str(e)
    if r and r.returncode == 2 and said.startswith("row: REFUSED"):
        return said + "\nNothing was applied."
    plan_ok = bool(r) and r.returncode == 0
    if not plan_ok:
        sys.stderr.write("mcp-call: warning: plan not checked, no answer from bin/row.sh plan (an older copy? run the toolkit's bin/sync-project.sh)\n")
    return ""


def same_file(a, b):
    try:
        return os.path.samefile(a, b)
    except OSError:
        return os.path.normcase(os.path.realpath(a)) == os.path.normcase(os.path.realpath(b))


def other_project(sid):
    """The refusal text when the server of this session has other projects' models open and not this one's, else ""."""
    if os.environ.get("MENDIX_MCP_ANY_APP", "") not in ("", "0"):
        return ""
    own = os.environ.get("MENDIX_PROJECT", "")  # the same places as find_project_mpr in bin/mendix-bin.sh
    own = [own, os.path.join(ROOT, own)] if own else [f for d in ("", "app", os.path.join("apps", "*"))
                                                     for f in glob.glob(os.path.join(glob.escape(ROOT), d, "*.mpr"))]
    own = [f for f in own if os.path.isfile(f)]
    if not own:
        return ""
    try:
        msg = parse(post({"jsonrpc": "2.0", "id": "which-app", "method": "tools/call",
                          "params": {"name": "read", "arguments": {"script": "(apps)", "agent": "which-app"}}}, sid)[1]) or {}
    except CallError as e:
        if e.code > 0:  # it answered, but not this question
            return ""
        raise
    said = " ".join(str(c.get("text", "")) for c in (msg.get("result") or {}).get("content", []))
    served = [re.sub(r"\\(.)", r"\1", p) for p in re.findall(r'\(path "((?:[^"\\]|\\.)*\.mpr)"\)', said)]
    if not served or any(same_file(s, o) for s in served for o in own):
        return ""
    if not any(os.path.exists(s) for s in served):
        sys.stderr.write("mcp-call: warning: %s has %s open, a path this machine does not have: check that it is this project\n" % (URL, ", ".join(served)))
        return ""
    return ("mcp-call: REFUSED: the server on %s has another model open, not this project's.\n  it serves:    %s\n  this project: %s\n"
            "An inherited MENDIX_MCP_URL or a copied .mendix-port does this. Start this project's own server:\n"
            "  unset MENDIX_MCP_URL MENDIX_MCP_TOKEN; export MENDIX_MCP_PORT=<free port>; bin/mendix-serve.sh start   (it must say `listening`)\n"
            "Meant to use the other one? MENDIX_MCP_ANY_APP=1. Nothing was read or applied." % (URL, ", ".join(served), own[0]))


class Bridge:
    """stdio MCP server for Claude Code; the header's `stdio` entry says why."""

    def __init__(self):
        self.lock, self.sid, self.todo = threading.Lock(), None, queue.Queue()

    def send(self, msg):
        with self.lock:
            sys.stdout.buffer.write(json.dumps(msg).encode() + b"\n")
            sys.stdout.buffer.flush()

    def http(self, msg):
        """One server session for one message: open, send, close."""
        end = time.time() + 20
        while True:
            try:
                self.sid, body = post(INIT)
                break
            except CallError as e:  # a script holds the one client seat for a moment: wait for it
                if e.code != 409 or time.time() > end:
                    raise
                time.sleep(0.5)
        if not self.sid:
            raise CallError(-1, "mcp-call: no session id in the initialize answer")
        try:
            if msg["method"] == "initialize":
                return self.send(dict(parse(body) or {}, id=msg["id"]))
            post(READY, self.sid)
            no = other_project(self.sid) if msg["method"] == "tools/call" else ""
            if no:
                return self.send({"jsonrpc": "2.0", "id": msg["id"], "result": {"isError": True, "content": [{"type": "text", "text": no}]}})
            seen = []

            def line(text):
                m = parse(text)
                if m is not None:
                    if m.get("id") == msg["id"] and "method" not in m:
                        seen.append(1)
                    self.send(m)
            post(msg, self.sid, on_line=line)
            if not seen:
                raise CallError(-1, "mcp-call: the server closed the call without an answer")
        finally:
            self.close()

    def close(self):
        sid, self.sid = self.sid, None
        if sid:
            try:
                post(None, sid, method="DELETE")
            except CallError as e:
                sys.stderr.write("%s\n" % e)

    def appless(self, msg):
        """Answer from a one-shot `mendix mcp serve` with no app: no port, no .mpr lock. False when it cannot."""
        lines = [msg] if msg["method"] == "initialize" else [dict(INIT, id="bridge-init"), READY, msg]
        cmd = '. "$1/bin/mendix-bin.sh"; resolve_mendix_bin; mendix_cmds; exec "$MENDIX" ${MX_MCP:-run-mcp-server}'
        try:
            out = subprocess.run(["sh", "-c", cmd, "sh", ROOT], timeout=25, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                                 input="".join(json.dumps(m) + "\n" for m in lines).encode()).stdout
        except (OSError, subprocess.SubprocessError):
            return False
        for text in out.decode("utf-8", "replace").splitlines():
            m = parse(text)
            if m and m.get("id") == msg["id"] and "method" not in m:
                self.send(m)
                return True
        return False

    def start(self):
        """Start (or find) the project's server with mendix-serve.sh; raises with its own words when it did not."""
        global URL
        if not URL.startswith(("http://127.0.0.1:", "http://localhost:")):
            raise CallError(0, "mcp-call: MENDIX_MCP_URL=%s does not answer" % URL)
        r = subprocess.run(["sh", os.path.join(ROOT, "bin", "mendix-serve.sh"), "start"], stdin=subprocess.DEVNULL,
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        text = r.stdout.decode("utf-8", "replace").strip()
        sys.stderr.write(text + "\n")
        resolve()
        held = re.search(r"MENDIX_MCP_URL=(\S+)", text)
        if held:  # a server on another port has this .mpr (.mendix-port changed): mendix-serve.sh defers to it and names it
            URL = held.group(1)
        return text

    def answer(self, msg):
        call, said = msg["method"] == "tools/call", ""
        if call:
            p = msg.get("params") or {}
            no = plan_refusal(p.get("name"), str((p.get("arguments") or {}).get("script", "")))
            if no:
                return self.send({"jsonrpc": "2.0", "id": msg["id"], "result": {"isError": True, "content": [{"type": "text", "text": no}]}})
        try:
            try:
                return self.http(msg)
            except CallError as e:
                if not call and self.appless(msg):
                    return None
                if e.code != 0:  # something answered: starting another server cannot help
                    raise
            said = self.start()
            self.http(msg)
        except CallError as e:
            text = "\n".join(t for t in (said, str(e)) if t)
            if call:  # a tool error, so the agent reads the reason
                self.send({"jsonrpc": "2.0", "id": msg["id"],
                           "result": {"isError": True, "content": [{"type": "text", "text": text}]}})
            else:
                self.send({"jsonrpc": "2.0", "id": msg["id"], "error": {"code": -32603, "message": text}})

    def work(self):
        while True:
            msg = self.todo.get()
            if msg is None:
                return
            try:
                self.answer(msg)
            except Exception as e:  # one bad message never ends the session's tools
                self.send({"jsonrpc": "2.0", "id": msg["id"], "error": {"code": -32603, "message": "mcp-call: %r" % e}})

    def stop(self, *_):
        self.close()  # before 0.9.0 an open session answered every later client with 409
        os._exit(0)

    def run(self):
        portf = os.path.join(ROOT, ".mendix-port")
        if not (os.environ.get("MENDIX_MCP_URL") or os.environ.get("MENDIX_MCP_PORT") or _read(portf)):
            with socket.socket() as s:  # a fresh clone: .mendix-port is git-ignored, each checkout picks its own
                s.bind(("127.0.0.1", 0))
                with open(portf, "w") as f:
                    f.write("%d\n" % s.getsockname()[1])
            resolve()
        signal.signal(signal.SIGTERM, self.stop)
        signal.signal(signal.SIGINT, self.stop)
        worker = threading.Thread(target=self.work, daemon=True)
        worker.start()
        for raw in sys.stdin.buffer:
            try:
                msg = json.loads(raw.decode("utf-8", "replace"))
            except ValueError:
                continue
            if not isinstance(msg, dict) or "method" not in msg or "id" not in msg:
                continue  # notifications and answers need nothing from the server: each call has its own session
            if msg["method"] == "ping":
                self.send({"jsonrpc": "2.0", "id": msg["id"], "result": {}})
            elif msg["method"] == "server/discover":  # Claude Code 2.1.357 asks for the session-less protocol 2026-07-28 first.
                # The CLI would accept, and then refuse every call inside this bridge's sessions ("negotiated protocol
                # version cannot change"). Refused here, the client falls back to initialize.
                self.send({"jsonrpc": "2.0", "id": msg["id"], "error": {"code": -32601, "message": "Method not found"}})
            else:
                self.todo.put(msg)
        self.todo.put(None)
        worker.join()
        return 0


def main():
    a = sys.argv[1:]
    if not a or a[0] in ("-h", "--help"):
        print(__doc__)
        return 0
    if a[0] == "stdio":
        return Bridge().run()
    if not TOKEN:
        sys.stderr.write("mcp-call: no token: MENDIX_MCP_TOKEN is unset and %s has none (bin/mendix-serve.sh start makes it)\n" % os.path.join("~", ".mendix-mcp", os.path.basename(ROOT) + ".token"))
        return 2
    tool = a.pop(0)
    script, extra = None, {}
    while a:
        x = a.pop(0)
        if x == "--file":
            script = open(a.pop(0)).read()
        elif x in ("--app", "--project"):
            extra["app"] = a.pop(0)
        elif x == "--branch":
            extra["branch"] = a.pop(0)
        elif script is None:
            script = x
        else:
            sys.stderr.write("mcp-call: extra argument %s\n" % x)
            return 2
    no = plan_refusal(tool, script or "")
    if no:
        sys.stderr.write(no + "\n")
        return 2
    sid, body = post(INIT)
    if not sid:
        sys.stderr.write("mcp-call: no session id in the initialize answer\n")
        return 2
    rc = 2
    try:
        post(READY, sid)
        if tool == "tools":
            msg = parse(post({"jsonrpc": "2.0", "id": 2, "method": "tools/list"}, sid)[1])
            for t in (msg or {}).get("result", {}).get("tools", []):
                print(t["name"] + ": " + json.dumps(t.get("inputSchema", {})))
            return 0
        if tool not in ("read", "apply") or script is None:
            sys.stderr.write("mcp-call: usage: mcp-call.py read|apply '<forms>' | --file F\n")
            return 2
        no = other_project(sid)
        if no:
            sys.stderr.write(no + "\n")
            return 2
        args = {"script": script}
        if "app" in extra:  # 0.0.11-beta calls the tools' app argument "app", 0.0.7 "project": send what it lists
            tl = parse(post({"jsonrpc": "2.0", "id": 3, "method": "tools/list"}, sid)[1]) or {}
            props = [t.get("inputSchema", {}).get("properties", {}) for t in tl.get("result", {}).get("tools", [])
                     if t.get("name") == tool]
            if props and "app" not in props[0] and "project" in props[0]:
                extra["project"] = extra.pop("app")
        args.update(extra)
        msg = parse(post({"jsonrpc": "2.0", "id": 2, "method": "tools/call",
                          "params": {"name": tool, "arguments": args}}, sid)[1])
        if msg is None or "result" not in msg:
            sys.stderr.write("mcp-call: protocol error: %s\n" % json.dumps(msg)[:500])
            return 2
        res = msg["result"]
        for c in res.get("content", []):
            if c.get("type") == "text":
                print(c["text"])
        rc = 1 if res.get("isError") else 0
        return rc
    finally:
        post(None, sid, method="DELETE")


if __name__ == "__main__":
    try:
        sys.exit(main())
    except CallError as err:
        sys.stderr.write("%s\n" % err)
        sys.exit(2)
