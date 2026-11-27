#!/usr/bin/env python3
"""Stand-in for `mendix run-mcp-server <mpr> --http --port N` (tests only). Used by test-serve-bridge.sh.

Shape copied from the real 11.16.1 server (probe 09-concurrency-*.txt): POST /mcp with a Bearer token; initialize
answers an SSE body and an Mcp-Session-Id header; notifications/initialized answers 202; any other request needs a
session the server issued, else HTTP 404 (a session id this process never issued: what a client holding an id
from before a server restart sends); DELETE closes. Each process issues fresh ids, so a restart orphans old ones.
Prints "is listening" (the line bin/mendix-serve.sh waits for) once bound.
argv: run-mcp-server <mpr> --http --port <port>   (MENDIX_MCP_TOKEN in the environment)
"""
import json, os, sys, uuid
from http.server import BaseHTTPRequestHandler, HTTPServer

port = int(sys.argv[sys.argv.index("--port") + 1])
token = os.environ.get("MENDIX_MCP_TOKEN", "")
sessions = set()


class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def _send(self, code, body="", sid=None):
        self.send_response(code)
        if sid:
            self.send_header("Mcp-Session-Id", sid)
        self.send_header("Content-Type", "text/event-stream")
        self.send_header("Content-Length", str(len(body.encode())))
        self.end_headers()
        self.wfile.write(body.encode())

    def do_DELETE(self):
        sessions.discard(self.headers.get("Mcp-Session-Id"))
        self._send(200)

    def do_POST(self):
        if self.headers.get("Authorization") != "Bearer " + token:
            return self._send(401, "unauthorized")
        n = int(self.headers.get("Content-Length") or 0)
        try:
            req = json.loads(self.rfile.read(n) or b"{}")
        except ValueError:
            return self._send(400, "bad json")
        sid = self.headers.get("Mcp-Session-Id")
        if req.get("method") == "initialize":
            new = uuid.uuid4().hex
            sessions.add(new)
            res = {"jsonrpc": "2.0", "id": req.get("id"), "result": {"serverInfo": {"name": "standin", "pid": os.getpid()}}}
            return self._send(200, "event: message\ndata: %s\n\n" % json.dumps(res), sid=new)
        if sid not in sessions:
            return self._send(404, json.dumps({"error": {"code": -32001, "message": "Session not found."}, "id": req.get("id"), "jsonrpc": "2.0"}))
        if "id" not in req:
            return self._send(202)
        res = {"jsonrpc": "2.0", "id": req["id"], "result": {"content": [{"type": "text", "text": "pid %d" % os.getpid()}]}}
        self._send(200, "event: message\ndata: %s\n\n" % json.dumps(res))


srv = HTTPServer(("127.0.0.1", port), H)
print("Mendix MCP server is listening on port %d" % port, flush=True)
srv.serve_forever()
