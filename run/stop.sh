#!/usr/bin/env bash
# run/stop.sh : stops SafePlate. Exit 0, also when nothing runs. The data stays.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$ROOT/run/.work"

# only a process that runs from this app folder is ours
ours() { kill -0 "$1" 2>/dev/null && [ "$(readlink "/proc/$1/cwd" 2>/dev/null)" = "$WORK/app" ]; }

if [ ! -s "$WORK/pid" ]; then echo "Not running."; exit 0; fi
pid="$(cat "$WORK/pid")"
if ! ours "$pid"; then rm -f "$WORK/pid"; echo "Not running."; exit 0; fi

kill -TERM "$pid"
for _ in $(seq 1 120); do
  kill -0 "$pid" 2>/dev/null || break
  sleep 0.25
done
if kill -0 "$pid" 2>/dev/null; then
  kill -KILL "$pid" 2>/dev/null
  sleep 1
fi
rm -f "$WORK/pid"
echo "Stopped."
exit 0
