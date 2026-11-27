#!/usr/bin/env python3
"""mcp-call.py — one scripted call to a running `mendix run-mcp-server --http` server, then close the session.

WHY it always closes its session (an HTTP DELETE, also on an error). On Mendix CLI 11.16.0 the server served one
client at a time and a client that left without the DELETE blocked every later one with 409 "already has an agent
connected" until a restart (which drops unsaved model changes). Seen on 11.16.0; not reproduced on 11.16.1: there
a second session opened and worked while the first was still open, and 150 calls in a row left the reader slots
flat (1024 slots; probe 09-concurrency-*.txt, 09-reader-slots.txt, 2026-11-26). The DELETE and the 409 hint stay
for 11.16.0 servers.

On 11.16.1 it is safe beside a connected Claude Code session (smoke tests, a shell-only probe). Definitions
(`define`) are kept per CLIENT NAME (the initialize clientInfo, "mcp-call" here) and AGENT NAME, across sessions: a
call with `--agent helper-a` sees what an earlier `--agent helper-a` call of this script defined, from another HTTP
session too, and never what another agent name or another client defined; a call without `--agent` uses this
client's one unnamed scope (measured on 11.16.1, scratch r7a probe-defs1-3, 2026-11-27; skills/mendixcli-lisp-rules.md
rule 6). Both sessions write one model: an apply here is merged into the same revision line the agent sees.

Several agents on one project (skills/dispatching.md "Several agents"): every call passes `--agent` and `--branch`.
When docs/progress/OWNERSHIP.md exists (the lead writes it before the first branch), a read or apply without both is
refused here, exit 2: a call without a branch writes on whatever branch the server has current for that agent.

Usage:
  mcp-call.py read  '<scheme forms>'      [--agent NAME] [--branch B] [--project NAME] [--time S] [--fuel N] [--output N]
  mcp-call.py apply '<scheme forms>'      [same options]
  mcp-call.py apply --file scripts/12.scm [same options]
  mcp-call.py tools                        # list the tools and their input schema
--time/--fuel/--output are the tool's `limits` (seconds, steps, characters; the server's schema names them).
Env: MENDIX_MCP_URL (default http://127.0.0.1:7337/mcp), MENDIX_MCP_TOKEN (required).
Exit: 0 call ok (tool result not an error) · 1 tool reported an error · 2 transport/protocol failure.
"""
import json, os, sys, urllib.request, urllib.error

URL = os.environ.get("MENDIX_MCP_URL", "http://127.0.0.1:7337/mcp")
TOKEN = os.environ.get("MENDIX_MCP_TOKEN", "")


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
            sys.stderr.write("mcp-call: the server refused a second client (seen on Mendix CLI 11.16.0, not "
                             "reproduced on 11.16.1): a client holds it, or one left without closing. Close that "
                             "client, or restart the server (unsaved changes are lost).\n")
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
        sys.stderr.write("mcp-call: MENDIX_MCP_TOKEN is not set\n")
        return 2
    tool = a.pop(0)
    script, extra = None, {}
    while a:
        x = a.pop(0)
        if x == "--file":
            script = open(a.pop(0)).read()
        elif x in ("--project", "--branch", "--agent"):
            if not a:
                sys.stderr.write("mcp-call: %s needs a value\n" % x)
                return 2
            extra[x[2:]] = a.pop(0)
        elif x in ("--time", "--fuel", "--output"):
            v = a.pop(0) if a else ""
            if not v.isdigit():
                sys.stderr.write("mcp-call: %s needs a whole number, got '%s'\n" % (x, v))
                return 2
            extra.setdefault("limits", {})[x[2:]] = int(v)
        elif script is None:
            script = x
        else:
            sys.stderr.write("mcp-call: extra argument %s\n" % x)
            return 2
    own = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs", "progress", "OWNERSHIP.md")
    if tool in ("read", "apply") and os.path.isfile(own) and not ("agent" in extra and "branch" in extra):
        sys.stderr.write("mcp-call: this project has docs/progress/OWNERSHIP.md (several agents), so every read and "
                         "apply names --agent and --branch (missing: %s)\n"
                         % ", ".join(k for k in ("--agent", "--branch") if k[2:] not in extra))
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
