# run/common.sh: shared by run/start.sh and run/stop.sh. Bash and the JDK are enough; no other software is needed.
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
work="$root/run/work"; logs="$root/run/logs"; runtime="$work/runtime"; pidfile="$work/app.pid"
PORT=8080

fail() { echo "SafePlate did not start: $*" >&2; exit 1; }

# the process that this copy started, and only that one: the recorded number must still run from our folder
app_pid() {
  local p; p="$(cat "$pidfile" 2>/dev/null)" || return 1
  case "$p" in ''|*[!0-9]*) return 1 ;; esac
  kill -0 "$p" 2>/dev/null || return 1
  [ ! -e "/proc/$p/cwd" ] || [ "$(readlink "/proc/$p/cwd")" = "$runtime" ] || return 1
  echo "$p"
}

port_open() { (exec 3<>"/dev/tcp/127.0.0.1/$PORT") 2>/dev/null; }

stop_app() {
  local p i
  if p="$(app_pid)"; then
    kill -TERM "$p" 2>/dev/null
    for i in $(seq 1 60); do kill -0 "$p" 2>/dev/null || break; sleep 0.5; done
    kill -0 "$p" 2>/dev/null && kill -KILL "$p" 2>/dev/null
    for i in $(seq 1 20); do port_open || break; sleep 0.5; done
  fi
  rm -f "$pidfile"
}
