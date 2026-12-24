# Shared by run/start.sh and run/stop.sh. Everything the scripts write is in .run/ (git-ignored).
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RUN="$ROOT/.run"; PKG="$RUN/package"; DATA="$RUN/data"; LOG="$RUN/app.log"; BUILD_LOG="$RUN/build.log"; PID_FILE="$RUN/app.pid"; PORT=8080
is_ours() { # a live process that is still the app we started, not another program that got its number
  [ -n "${1:-}" ] && kill -0 "$1" 2>/dev/null || return 1
  [ ! -r "/proc/$1/cmdline" ] || tr '\0' ' ' < "/proc/$1/cmdline" | grep -qE 'java|bin/start'
}
stop_app() {
  local pid i; pid="$(cat "$PID_FILE" 2>/dev/null || true)"
  if is_ours "$pid"; then
    kill -TERM "$pid" 2>/dev/null || true
    for i in $(seq 1 60); do kill -0 "$pid" 2>/dev/null || break; sleep 0.5; done
    kill -0 "$pid" 2>/dev/null && { kill -KILL "$pid" 2>/dev/null || true; sleep 1; }
  fi
  rm -f "$PID_FILE"
}
port_open() { (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null; }
page_ok() { # GET without curl
  local line; exec 4<>"/dev/tcp/127.0.0.1/$PORT" 2>/dev/null || return 1
  printf 'GET /login.html HTTP/1.0\r\nHost: localhost\r\n\r\n' >&4; IFS= read -r -t 10 line <&4 || line=; exec 4<&- 4>&-
  case "$line" in *" 200"*) return 0;; *) return 1;; esac
}
