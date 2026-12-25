#!/usr/bin/env bash
# supervise.sh <folder run/work>: keeps the runtime up. A runtime without licence ends itself after a few hours; it is
# then started again on the same data. Ends when stop.sh or start.sh asks for it, or when the runtime fails at once.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
child=; trap '[ -n "$child" ] && kill -TERM "$child" 2>/dev/null; wait "$child" 2>/dev/null; exit 0' TERM INT
while :; do
  began=$SECONDS
  "$PKG/bin/start" "$WORK/fernwater.conf" >> "$LOG" 2>&1 &
  child=$!; { echo "supervisor $$"; echo "runtime $child"; } > "$PIDS"
  wait "$child"; code=$?
  [ -e "$WORK/stop-requested" ] && exit 0
  echo "$(date -u +%FT%TZ) supervisor: the runtime ended with code $code" >> "$LOG"
  [ $((SECONDS - began)) -lt 60 ] && exit 1
done
