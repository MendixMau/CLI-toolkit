# Shared by start.sh and stop.sh. Everything written while running goes to run/work/ (in .gitignore).
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORK="$ROOT/run/work"; PKG="$WORK/package"; LOG="$WORK/app.log"; PIDS="$WORK/pids"; URL=http://localhost:8080
fail() { echo "start.sh: $*" >&2; exit 1; }
answers() {  # the app answers on port 8080 (no curl needed)
  local line
  exec 3<>/dev/tcp/127.0.0.1/8080 || return 1
  printf 'GET / HTTP/1.0\r\nHost: localhost\r\n\r\n' >&3; IFS= read -r -t 10 line <&3; exec 3>&- 3<&-
  case $line in *" 200"*) return 0 ;; esac; return 1
} 2>/dev/null
in_use() { (exec 3<>/dev/tcp/127.0.0.1/"$1") 2>/dev/null; }
# a process this project started: its command line names our folder, or it runs in it
ours() { [ -n "${1:-}" ] && [ -r "/proc/$1/cmdline" ] || return 1; tr '\0' ' ' < "/proc/$1/cmdline" | grep -qF -- "$WORK" && return 0; case "$(readlink "/proc/$1/cwd" 2>/dev/null)" in "$WORK"/*) return 0 ;; esac; return 1; }
stop_app() {  # ends the supervisor first, then the runtime; waits so that the database is written
  local p kind i
  [ -f "$PIDS" ] || return 0
  touch "$WORK/stop-requested"
  for kind in supervisor runtime; do
    while read -r k p; do
      [ "$k" = "$kind" ] && ours "$p" || continue
      kill -TERM "$p" 2>/dev/null
      for i in $(seq 1 60); do ours "$p" || break; sleep 0.5; done
      ours "$p" && kill -KILL "$p" 2>/dev/null
    done < "$PIDS"
  done
  rm -f "$PIDS" "$WORK/stop-requested"
}
