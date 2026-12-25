#!/usr/bin/env bash
# Stops the app that run/start.sh started. Data stays. Exit code 0 also when nothing runs.
STATE=$(cd "$(dirname "$0")" && pwd)/.state
[ -f "$STATE/app.pid" ] || exit 0
PID=$(cat "$STATE/app.pid")
ours() { # the process still runs, and in our package folder
  kill -0 "$PID" 2>/dev/null || return 1
  case "$(readlink "/proc/$PID/cwd" 2>/dev/null)" in "$(cd "$STATE" && pwd -P)"/*) return 0 ;; esac
  return 1
}
if ours; then
  kill "$PID"
  for _ in $(seq 1 60); do ours || break; sleep 0.5; done
  ours && kill -9 "$PID"
  for _ in $(seq 1 20); do ours || break; sleep 0.5; done
  ours && { echo "stop.sh: process $PID does not stop" >&2; exit 1; }
fi
rm -f "$STATE/app.pid"
exit 0
