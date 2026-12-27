#!/usr/bin/env python3
"""LabLink mock: a stand-in for a food laboratory. Python 3 standard library only. See README.md."""
import argparse
import json
import re
import threading
import time
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

MODES = ("normal", "slow", "failing", "duplicate", "reject")
TESTS = {  # test type: (limit, unit, value for PASS, value for FAIL)
    "SALMONELLA": (0.0, "cfu/25g", 0.0, 1.0),
    "LISTERIA": (100.0, "cfu/g", 10.0, 250.0),
    "HISTAMINE": (200.0, "mg/kg", 20.0, 410.0),
}
FIELDS = {"requestId": 64, "sampleNumber": 20, "establishmentCode": 20,
          "productName": 100, "testType": 20, "takenAt": 20}
SEED = {"requestId": "demo-request-S-0002", "sampleNumber": "S-0002", "establishmentCode": "E-006",
        "productName": "Smoked salmon", "testType": "LISTERIA", "takenAt": None}

lock = threading.RLock()
state = {}


def now():
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def reset():
    with lock:
        seq = state.get("seq", 0)
        state.clear()
        state.update(mode="normal", slow=8.0, auto="NONE", auto_delay=5.0,
                     samples={}, events=[], requests=[], seq=seq, refs=0, generation=object())
        accept(dict(SEED, takenAt=now()))


def accept(body):
    """Store a sample request and return its laboratory reference. The caller holds the lock."""
    state["refs"] += 1
    ref = "LAB-%05d" % state["refs"]
    state["samples"][body["requestId"]] = {"labReference": ref, "body": body}
    return ref


def complete(request_id, result):
    """Add a result event. A second call for the same sample adds a second event with a new eventId."""
    with lock:
        sample = state["samples"][request_id]
        limit, unit, ok, bad = TESTS[sample["body"]["testType"]]
        # The sequence follows the clock, so that it keeps rising when the mock is reset or restarted.
        state["seq"] = max(state["seq"] + 1, int(time.time() * 1000))
        event = {"eventId": "EV-%d" % state["seq"], "sequence": state["seq"], "requestId": request_id,
                 "labReference": sample["labReference"], "sampleNumber": sample["body"]["sampleNumber"],
                 "result": result, "measuredValue": ok if result == "PASS" else bad,
                 "limit": limit, "unit": unit, "completedAt": now()}
        state["events"].append(event)
        return event


def auto_complete(request_id, result, generation):
    with lock:
        if state["generation"] is generation:
            complete(request_id, result)


def problem(code, message):
    return {"error": {"code": code, "message": message}}


def check(body):
    if not isinstance(body, dict):
        return "the body must be a JSON object"
    for name, size in FIELDS.items():
        value = body.get(name)
        if not isinstance(value, str) or not value.strip():
            return name + " is missing or is not a text"
        if len(value) > size:
            return "%s is longer than %d characters" % (name, size)
    if body["testType"] not in TESTS:
        return "testType must be one of " + ", ".join(TESTS)
    if not re.fullmatch(r"\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ", body["takenAt"]):
        return "takenAt must look like 2026-03-01T09:30:00Z"
    return None


def post_sample(body):
    wrong = check(body)
    if wrong:
        return 422, problem("INVALID_SAMPLE", wrong)
    body = {name: body[name] for name in FIELDS}
    with lock:
        if state["mode"] == "reject":
            return 422, problem("NOT_ACCEPTED", "The laboratory does not accept this sample.")
        known = state["samples"].get(body["requestId"])
        if known:
            if known["body"] != body:
                return 409, problem("REQUEST_ID_REUSED", "This requestId was used for another sample.")
            return 200, {"requestId": body["requestId"], "labReference": known["labReference"], "status": "RECEIVED"}
        ref = accept(body)
        if state["auto"] != "NONE":
            timer = threading.Timer(state["auto_delay"], auto_complete,
                                    (body["requestId"], state["auto"], state["generation"]))
            timer.daemon = True
            timer.start()
        return 202, {"requestId": body["requestId"], "labReference": ref, "status": "RECEIVED"}


def get_results(query):
    since = parse_qs(query).get("since", ["0"])[0]
    if not re.fullmatch(r"\d+", since):
        return 400, problem("INVALID_SINCE", "since must be a whole number, 0 or higher")
    with lock:
        if state["mode"] == "duplicate":  # everything again, and each event twice
            results = [event for event in state["events"] for _ in (1, 2)]
        else:
            results = [event for event in state["events"] if event["sequence"] > int(since)]
        last = max([int(since)] + [event["sequence"] for event in results])
        return 200, {"results": results, "lastSequence": last}


def control(method, path, body):
    body = body if isinstance(body, dict) else {}
    with lock:
        if path == "/control/state" and method == "GET":
            return 200, {"mode": state["mode"], "slowSeconds": state["slow"], "autoResult": state["auto"],
                         "autoDelaySeconds": state["auto_delay"], "requestCount": len(state["requests"]),
                         "samples": [dict(sample["body"], labReference=sample["labReference"])
                                     for sample in state["samples"].values()],
                         "events": state["events"]}
        if path == "/control/requests" and method == "GET":
            return 200, {"requests": state["requests"]}
        if path == "/control/requests" and method == "DELETE":
            state["requests"].clear()
            return 200, {"requests": []}
        if path == "/control/reset" and method == "POST":
            reset()
            return 200, {"mode": "normal"}
        if path == "/control/mode" and method == "POST":
            slow = body.get("slowSeconds", state["slow"])
            if body.get("mode") not in MODES or not isinstance(slow, (int, float)) or not 0 <= slow <= 120:
                return 400, problem("INVALID_MODE", "mode must be one of %s; slowSeconds 0 to 120" % ", ".join(MODES))
            state["mode"], state["slow"] = body["mode"], float(slow)
            return 200, {"mode": state["mode"], "slowSeconds": state["slow"]}
        if path == "/control/auto" and method == "POST":
            delay = body.get("delaySeconds", state["auto_delay"])
            if body.get("result") not in ("PASS", "FAIL", "NONE") or not isinstance(delay, (int, float)) or not 0 <= delay <= 3600:
                return 400, problem("INVALID_AUTO", "result must be PASS, FAIL or NONE; delaySeconds 0 to 3600")
            state["auto"], state["auto_delay"] = body["result"], float(delay)
            return 200, {"autoResult": state["auto"], "autoDelaySeconds": state["auto_delay"]}
        if path == "/control/complete" and method == "POST":
            if body.get("result") not in ("PASS", "FAIL"):
                return 400, problem("INVALID_RESULT", "result must be PASS or FAIL")
            found = [rid for rid, sample in state["samples"].items()
                     if body.get("sampleNumber") == sample["body"]["sampleNumber"] or body.get("requestId") == rid]
            if not found:
                return 404, problem("UNKNOWN_SAMPLE", "the laboratory has not received this sample")
            return 200, complete(found[-1], body["result"])  # the latest request for that sample number
    return 404, problem("NOT_FOUND", "no such control endpoint")


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    server_version = "LabLinkMock/1.0"

    def log_message(self, form, *args):
        print("%s %s" % (now(), form % args), flush=True)

    def handle_request(self):
        method, url = self.command, urlsplit(self.path)
        raw, body, broken = b"", None, False
        try:
            raw = self.rfile.read(max(0, int(self.headers.get("Content-Length") or 0)))
            body = json.loads(raw) if raw else None
        except ValueError:
            broken = True
        if url.path.startswith("/control/"):
            status, answer = (400, problem("INVALID_JSON", "the body is not JSON")) if broken else control(method, url.path, body)
            return self.reply(status, answer)
        if url.path == "/health" and method == "GET":
            return self.reply(200, {"status": "UP"})
        with lock:
            mode, slow = state["mode"], state["slow"]
            entry = {"number": len(state["requests"]) + 1, "receivedAt": now(), "method": method, "path": self.path,
                     "body": raw.decode("utf-8", "replace") if broken else body, "mode": mode, "answeredStatus": None}
            state["requests"].append(entry)
        if mode == "failing":
            status, answer = 503, problem("UNAVAILABLE", "The laboratory service is temporarily unavailable.")
        elif broken:
            status, answer = 400, problem("INVALID_JSON", "the body is not JSON")
        elif url.path == "/samples" and method == "POST":
            status, answer = post_sample(body)
        elif url.path == "/results" and method == "GET":
            status, answer = get_results(url.query)
        else:
            status, answer = 404, problem("NOT_FOUND", "no such endpoint")
        entry["answeredStatus"] = status
        if mode == "slow":  # the request has been processed already; only the answer is late
            time.sleep(slow)
        self.reply(status, answer)

    do_GET = do_POST = do_DELETE = do_PUT = do_PATCH = handle_request

    def reply(self, status, answer):
        data = json.dumps(answer, indent=2).encode()
        try:
            self.send_response(status)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
        except OSError:  # the caller stopped waiting
            self.close_connection = True


def main():
    parser = argparse.ArgumentParser(description="LabLink mock laboratory")
    parser.add_argument("--port", type=int, default=9090)
    parser.add_argument("--host", default="127.0.0.1")
    args = parser.parse_args()
    reset()
    server = ThreadingHTTPServer((args.host, args.port), Handler)
    server.daemon_threads = True
    print("LabLink mock listens on http://%s:%d" % (args.host, args.port), flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
