#!/usr/bin/env bash
# run/start.sh [--keep-data] : build and start SafePlate on http://localhost:8080, print READY when it answers.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LOG="$ROOT/run/app.log"; PIDFILE="$ROOT/run/app.pid"; MARK="$ROOT/run/.data-ready"
URL="${SAFEPLATE_URL:-http://localhost:8080}"          # another port only for test copies, whose model has that port
fail() { echo "start.sh: $1" >&2; exit 1; }

KEEP=0
case "${1:-}" in "") ;; --keep-data) KEEP=1 ;; *) fail "unknown option '$1' (only --keep-data)" ;; esac
[ -n "${DEMO_PW:-}" ] || fail "DEMO_PW is not set. Set it to the password for the demo users and start again."
export PATH="$HOME/.local/bin:$PATH"
command -v mendix >/dev/null 2>&1 || fail "the Mendix CLI ('mendix') is not on the PATH."
command -v curl >/dev/null 2>&1 || fail "curl is not installed."

# The CLI takes a JDK 25 from JAVA_HOME_25_X64, JAVA_HOME or the PATH; when none of these has one, look where installers put it.
is25() { [ -x "$1/bin/java" ] && "$1/bin/java" -version 2>&1 | grep -q 'version "25'; }
if ! is25 "${JAVA_HOME_25_X64:-/none}" && ! is25 "${JAVA_HOME:-/none}" && ! { command -v java >/dev/null 2>&1 && java -version 2>&1 | grep -q 'version "25'; }; then
  for j in /usr/lib/jvm/* /opt/*jdk* /opt/java/* /usr/local/*jdk* "$HOME"/.jdks/* "$HOME"/.sdkman/candidates/java/* "$HOME"/.local/share/*jdk* "$HOME"/.local/*jdk* "$HOME"/.mendix/*jdk*; do
    if is25 "$j"; then export JAVA_HOME_25_X64="$j" JAVA_HOME="$j"; break; fi
  done
fi

"$ROOT/run/stop.sh" >/dev/null 2>&1
if curl -s -o /dev/null --noproxy '*' --max-time 3 "$URL/"; then
  fail "$URL is in use by another program. Stop it first."
fi

# The constants of the app come from the environment, so no password is ever written to a file.
export MX_Oversight_DemoMode=true MX_Oversight_DemoPassword="$DEMO_PW" TZ=UTC
FRESH=--fresh-data
if [ "$KEEP" = 1 ] && [ -f "$MARK" ]; then FRESH=""; else rm -f "$MARK"; fi

# setsid: the app gets its own process group, so stop.sh stops exactly this app and it outlives this script.
setsid nohup mendix app run "$ROOT/app/SafePlate.mpr" $FRESH ${SAFEPLATE_CONFIGURATION:+--configuration "$SAFEPLATE_CONFIGURATION"} >"$LOG" 2>&1 </dev/null &
PID=$!
echo "$PID" >"$PIDFILE"

for _ in $(seq 1 300); do
  if ! kill -0 "$PID" 2>/dev/null; then
    tail -n 15 "$LOG" >&2; rm -f "$PIDFILE"; fail "the app stopped while starting (log: run/app.log)."
  fi
  if [ "$(curl -s -o /dev/null --noproxy '*' --max-time 5 -w '%{http_code}' "$URL/login.html")" = 200 ] &&
     [ "$(curl -s -o /dev/null --noproxy '*' --max-time 5 -w '%{http_code}' -X POST -H 'Content-Type: application/json' \
          -d '{"action":"get_session_data","params":{}}' "$URL/xas/")" != 503 ]; then
    touch "$MARK"; echo "READY"; exit 0
  fi
  sleep 1
done
"$ROOT/run/stop.sh" >/dev/null 2>&1
fail "the app did not answer on $URL within 5 minutes (log: run/app.log)."
