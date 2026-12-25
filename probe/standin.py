"""Stand-in laboratory on 127.0.0.1:9292. GET answers the file named in argv[1]; every POST answers RECEIVED."""
from http.server import *
import sys
class H(BaseHTTPRequestHandler):
    def go(s):
        n = int(s.headers.get('Content-Length') or 0); s.rfile.read(n)
        body = open(sys.argv[1], 'rb').read() if s.command == 'GET' else b'{"requestId":"x","labReference":"L-1","status":"RECEIVED"}'
        s.send_response(200); s.send_header('Content-Type', 'application/json'); s.send_header('Content-Length', str(len(body))); s.end_headers(); s.wfile.write(body)
    do_GET = do_POST = go
HTTPServer(('127.0.0.1', 9292), H).serve_forever()
