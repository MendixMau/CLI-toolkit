#!/usr/bin/env bash
# run/stop.sh : stop the app that run/start.sh started. Data stays. Always exits 0.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; PIDFILE="$ROOT/run/app.pid"
[ -f "$PIDFILE" ] || { echo "SafePlate is not running."; exit 0; }
PID="$(cat "$PIDFILE" 2>/dev/null)"
# Only a process group whose leader is still this app: a recycled number is never touched.
if [ -n "$PID" ] && [ -r "/proc/$PID/cmdline" ] && tr '\0' ' ' <"/proc/$PID/cmdline" | grep -q "$ROOT/app/SafePlate.mpr"; then
  kill -TERM -- "-$PID" 2>/dev/null
  for _ in $(seq 1 40); do kill -0 -- "-$PID" 2>/dev/null || break; sleep 0.5; done
  kill -0 -- "-$PID" 2>/dev/null && kill -KILL -- "-$PID" 2>/dev/null
  echo "SafePlate stopped."
else
  echo "SafePlate is not running."
fi
rm -f "$PIDFILE"
exit 0
