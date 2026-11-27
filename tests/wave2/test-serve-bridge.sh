#!/usr/bin/env bash
# Usage: bash test-serve-bridge.sh [path-to-project-bin]
#
# Fixture for project-bin/mendix-serve.sh start (C8) and project-bin/mendix-mcp-bridge.py (C7), independent review
# of 2026-11-27. No Mendix CLI: MENDIX_BIN points at a stub named mendix-linux (so no JDK is resolved) that runs
# fixtures/mcp-standin.py, a stand-in HTTP MCP server shaped like the real 11.16.1 one (Bearer token, initialize
# -> Mcp-Session-Id, notifications -> 202, an id it never issued -> 404). The stale-id answer is the real one,
# captured 2026-11-27 from a scratch 11.16.1 server (copy of field run build1, port 47311): initialize, stop, start,
# then tools/list with the old id -> HTTP 404 {"error":{"code":-32001,"message":"Session not found."}}. That run also
# showed `stop` returning while the JVM still held the .mpr (the next start: "already open in another process");
# stop now waits for the process itself.
#   C8  two `start`s at once: one server, one pid file, the log not truncated by the second.
#   C7  a bridge session survives a server restart: the call after it re-initializes and succeeds, without
#       restarting the bridge; and a call while the server is down errors, the one after it is back succeeds.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PB="${1:-$HERE/../../project-bin}"
[ -f "$PB/mendix-serve.sh" ] || { echo "SKIP: no mendix-serve.sh in $PB"; echo "SCORE: 0/0 nothing to test"; exit 0; }
. "$HERE/../../bin/lib/portable.sh"
PY="$(resolve_py)" || { echo "SKIP: no Python 3"; echo "SCORE: 0/0 nothing to test"; exit 0; }
P=0; F=0
ok()  { P=$((P+1)); echo "  ok   - $1"; }
bad() { F=$((F+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2" | head -8; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/serve-bridge.XXXXXX")"
d="$WORK/proj"; mkdir -p "$d/bin" "$d/app"
cp "$PB/mendix-serve.sh" "$PB/mendix-bin.sh" "$PB/mendix-mcp-bridge.py" "$d/bin/"; : > "$d/app/App.mpr"
PORT=$("$PY" -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
[ "$PORT" != 8080 ] || PORT=$((PORT + 1))
echo "$PORT" > "$d/.mendix-port"
printf '#!/bin/sh\nexec "%s" "%s" "$@"\n' "$PY" "$HERE/fixtures/mcp-standin.py" > "$WORK/mendix-linux"; chmod +x "$WORK/mendix-linux"
export MENDIX_BIN="$WORK/mendix-linux" MENDIX_MCP_TOKEN=standin-token-0001
S() { sh "$d/bin/mendix-serve.sh" "$@" 7>&-; }  # the server must not inherit the FIFO writer (fd 7)
cleanup() { S stop >/dev/null 2>&1; rm -rf "$WORK"; }
trap cleanup EXIT

# C8: two starters at once
( S start > "$WORK/s1.out" 2>&1 ) & a=$!
( S start > "$WORK/s2.out" 2>&1 ) & b=$!
wait $a; ra=$?; wait $b; rb=$?
n=$(grep -c "is listening" "$d/.mendix-serve/server.log")
[ $ra = 0 ] && [ $rb = 0 ] && ok "two starts at once: both exit 0" || bad "two starts exit $ra/$rb" "$(cat "$WORK/s1.out" "$WORK/s2.out")"
grep -q "already running" "$WORK/s1.out" "$WORK/s2.out" && ok "the second start found the first one's server (already running)" || bad "no 'already running'" "$(cat "$WORK/s1.out" "$WORK/s2.out")"
[ "$n" = 1 ] && ok "one server line in the log (the second start did not truncate it)" || bad "server.log has $n listening lines" "$(cat "$d/.mendix-serve/server.log")"
[ ! -e "$d/.mendix-serve/start.lock" ] && ok "the start lock is released" || bad "start.lock left behind"
S status >/dev/null; [ $? = 0 ] && ok "status: running (pid file matches the one server)" || bad "status after two starts"
mkdir "$d/.mendix-serve/start.lock"; echo 999999 > "$d/.mendix-serve/start.lock/pid"
out=$(S start 2>&1); [ $? = 0 ] && has=1 || has=0
[ $has = 1 ] && [ ! -e "$d/.mendix-serve/start.lock" ] && ok "a lock left by a dead starter is taken over" || bad "stale lock" "$out"

# C7: bridge across a restart. The bridge reads stdin line by line; a FIFO keeps it open between writes.
mkfifo "$WORK/in"
"$PY" "$d/bin/mendix-mcp-bridge.py" "$d" < "$WORK/in" > "$WORK/bridge.out" 2> "$WORK/bridge.err" & br=$!
exec 7> "$WORK/in"
w() { printf '%s\n' "$1" >&7; sleep "${2:-1}"; }
w '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}'
w '{"jsonrpc":"2.0","method":"notifications/initialized"}'
w '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{}}'
pid1=$(sed -n 's/.*"id":2.*pid \([0-9]*\).*/\1/p' "$WORK/bridge.out")
[ -n "$pid1" ] && ok "bridge: a call through the first server answers (pid $pid1)" || bad "first call" "$(cat "$WORK/bridge.out" "$WORK/bridge.err")"
S stop >/dev/null; S start >/dev/null
w '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{}}' 2
pid2=$(sed -n 's/.*"id":3.*pid \([0-9]*\).*/\1/p' "$WORK/bridge.out")
[ -n "$pid2" ] && [ "$pid2" != "$pid1" ] && ok "after a server restart the next call re-initializes and succeeds (pid $pid2)" || bad "call after restart" "$(cat "$WORK/bridge.out" "$WORK/bridge.err")"
grep -q "rejected (HTTP 404)" "$WORK/bridge.err" && ok "the bridge says why it re-initialized (HTTP 404)" || bad "no reconnect line" "$(cat "$WORK/bridge.err")"
S stop >/dev/null
w '{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{}}' 2
grep -q '"id":4.*cannot reach' "$WORK/bridge.out" && ok "a call while the server is down errors by name" || bad "call while down" "$(cat "$WORK/bridge.out")"
S start >/dev/null
w '{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{}}' 2
pid3=$(sed -n 's/.*"id":5.*pid \([0-9]*\).*/\1/p' "$WORK/bridge.out")
[ -n "$pid3" ] && [ "$pid3" != "$pid2" ] && ok "once the server is back the next call succeeds (pid $pid3)" || bad "call after down/up" "$(cat "$WORK/bridge.out" "$WORK/bridge.err")"
grep -q 'standin-token' "$WORK/bridge.out" "$WORK/bridge.err" && bad "the token reached stdout/stderr" || ok "the token is never printed"
exec 7>&-; wait $br 2>/dev/null

echo ""
echo "SCORE: $P/$((P+F))"
[ "$F" -eq 0 ]
