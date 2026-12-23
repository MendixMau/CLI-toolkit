#!/usr/bin/env python3
"""mcp-call.py — one scripted call to a running `mendix mcp serve --http` server (run-mcp-server before 0.0.11-beta), then close the session.

WHY. CLI 11.16.x served ONE client at a time, and a client that left without an HTTP DELETE blocked it:
every later client (Claude Code included) got 409 "already has an agent connected" until the server was
restarted, which drops unsaved model changes. This script always sends the DELETE, also on an error.
CLI 0.0.7-beta and later serve several clients at once (measured to 0.9.0-beta), a Claude Code session included.

Inside an agent session use the MCP tools mcp__mendix__read / mcp__mendix__apply instead.

Usage:
  mcp-call.py read  '<scheme forms>'      [--app NAME] [--branch B]
  mcp-call.py apply '<scheme forms>'      [--app NAME] [--branch B]
  mcp-call.py apply --file scripts/12.scm [--app NAME] [--branch B]
  (--app is the tools' "app" argument on 0.0.11-beta and "project" before it; --project is the same flag. The
  name sent is the one the server's tools list, so one command line works on both.)
  mcp-call.py tools                        # list the tools and their input schema
Env: MENDIX_MCP_URL, MENDIX_MCP_TOKEN. Unset (a cloud session: .mcp.json's ${MENDIX_MCP_URL} was empty when the
session started, so the mcp__mendix__* tools never loaded), they resolve as bin/mendix-serve.sh does: port from
MENDIX_MCP_PORT, else <project>/.mendix-port; token from ~/.mendix-mcp/<project dir name>.token. <project> is
the folder above this script. No `eval "$(bin/mendix-serve.sh env)"` needed (field round 4, #30).
Exit: 0 call ok (tool result not an error) · 1 tool reported an error · 2 transport/protocol failure.
"""
import json, os, sys, urllib.request, urllib.error

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def _read(path):
    try:
        with open(path) as f:
            return f.read().strip()
    except OSError:
        return ""


URL = os.environ.get("MENDIX_MCP_URL", "")
if not URL:
    _port = os.environ.get("MENDIX_MCP_PORT", "") or _read(os.path.join(ROOT, ".mendix-port")) or "7337"
    URL = "http://127.0.0.1:%s/mcp" % _port
TOKEN = os.environ.get("MENDIX_MCP_TOKEN", "") or _read(
    os.path.join(os.path.expanduser("~"), ".mendix-mcp", os.path.basename(ROOT) + ".token"))


def post(payload, sid=None, method="POST"):
    data = None if payload is None else json.dumps(payload).encode()
    req = urllib.request.Request(URL, data=data, method=method)
    req.add_header("Authorization", "Bearer " + TOKEN)
    req.add_header("Content-Type", "application/json")
    req.add_header("Accept", "application/json, text/event-stream")
    if sid:
        req.add_header("Mcp-Session-Id", sid)
    try:
        with urllib.request.urlopen(req, timeout=600) as r:
            body = r.read().decode("utf-8", "replace")
            return r.headers.get("Mcp-Session-Id"), body
    except urllib.error.HTTPError as e:
        body = e.read().decode("utf-8", "replace")
        sys.stderr.write("mcp-call: HTTP %s %s\n" % (e.code, body[:300]))
        if e.code == 409:
            sys.stderr.write("mcp-call: another client holds the server (a Claude Code session, or one that left "
                             "without closing). Close that client, or restart the server (unsaved changes are lost).\n")
        sys.exit(2)
    except urllib.error.URLError as e:
        sys.stderr.write("mcp-call: cannot reach %s: %s\n" % (URL, e.reason))
        sys.exit(2)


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


def main():
    a = sys.argv[1:]
    if not a or a[0] in ("-h", "--help"):
        print(__doc__)
        return 0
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
    sid, body = post({"jsonrpc": "2.0", "id": 1, "method": "initialize",
                      "params": {"protocolVersion": "2025-06-18", "capabilities": {},
                                 "clientInfo": {"name": "mcp-call", "version": "1"}}})
    if not sid:
        sys.stderr.write("mcp-call: no session id in the initialize answer\n")
        return 2
    rc = 2
    try:
        post({"jsonrpc": "2.0", "method": "notifications/initialized"}, sid)
        if tool == "tools":
            msg = parse(post({"jsonrpc": "2.0", "id": 2, "method": "tools/list"}, sid)[1])
            for t in (msg or {}).get("result", {}).get("tools", []):
                print(t["name"] + ": " + json.dumps(t.get("inputSchema", {})))
            return 0
        if tool not in ("read", "apply") or script is None:
            sys.stderr.write("mcp-call: usage: mcp-call.py read|apply '<forms>' | --file F\n")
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
    sys.exit(main())
