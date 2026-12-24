# Shared by run/start.sh and run/stop.sh. Needs bash and the usual Linux file tools only.
RUN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$RUN_DIR")"
WORK="$RUN_DIR/.work"          # the built package, the database, the process id
LOGS="$RUN_DIR/logs"
PID_FILE="$WORK/app.pid"
PORT=8080

fail() { echo "start.sh: $*" >&2; exit 1; }

app_pid() {  # prints the process id of the app this copy started, or nothing
  local pid
  [ -s "$PID_FILE" ] || return 1
  pid="$(cat "$PID_FILE")"
  [ -n "$pid" ] && [ -d "/proc/$pid" ] || return 1
  # the number may have been given to another program since: only a process working in this copy is ours
  [ "$(readlink "/proc/$pid/cwd" 2>/dev/null)" = "$WORK/package" ] || return 1
  echo "$pid"
}

stop_app() {
  local pid i
  pid="$(app_pid)" || { rm -f "$PID_FILE"; return 0; }
  kill "$pid" 2>/dev/null
  for i in $(seq 1 120); do [ -d "/proc/$pid" ] || break; sleep 0.25; done
  if [ -d "/proc/$pid" ]; then kill -9 "$pid" 2>/dev/null; sleep 1; fi
  rm -f "$PID_FILE"
}
