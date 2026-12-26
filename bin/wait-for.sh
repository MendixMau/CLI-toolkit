#!/usr/bin/env bash
# wait-for.sh — wait on a run you started, and come back the moment it ends, dies or goes quiet.
#
#   ./bin/wait-for.sh <log> [--pid <pid>] [--done-text <text> | --done <regex>] [--stall <s>] [--limit <s>]
#
#   nohup tests/all.sh > run/all.log 2>&1 &            # both lines in one tool call: $! is lost after it
#   ./bin/wait-for.sh run/all.log --pid $! --done-text 'ALL DONE' --stall 300      # tool call timeout: 600000
#
# WHY (2026-12-23). In one four-app build some fixed sleeps ran on after their run had ended. And a loop that only
# greps for an end marker cannot tell a slow run from a dead one: it sits out its whole limit.
#
# EXIT 0 MEANS THE RUN ENDED, NOT THAT IT PASSED. Read the verdict in the log; never chain with `&&`.
#
# It looks every 2 seconds and stops at the first of these. The last line says which, after the log's last 5 lines:
#   DONE     exit 0   the end line is in the log: --done-text is plain text, so `OK (1 passed)` works as it is;
#                     --done is an extended regex, where ( ) + ? | . mean something else
#   ENDED    exit 0   the pid is gone, and no end line was asked for: read the log for the verdict
#   ENDED    exit 3   the pid is gone and the end line never came: the run died
#   STALLED  exit 4   the log did not change for --stall seconds (or never appeared): look before you wait again
#   RUNNING  exit 5   --limit reached, the run goes on: call again, or do other work
# --stall   default 300 without --pid. With --pid it is off unless you give it: a live run piped through `tail`
#           writes nothing until its end.
# --limit   default 570, at most 590: a foreground tool call may take 10 minutes, and only when its own timeout is
#           set to 600000 (the default, 2 minutes, moves this wait to the background).
# Needs --pid or an end line. Use a new log for each run: the end line of an older run counts too.
# It never stops or starts anything. Exit 2: usage.
set -uo pipefail

usage() { echo "wait-for: $1" >&2; echo "usage: wait-for.sh <log> [--pid <pid>] [--done-text <text> | --done <regex>] [--stall <s>] [--limit <s>]" >&2; exit 2; }
LOG=""; PID=""; MARK=""; HOW=""; STALL=""; LIMIT=570
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) awk 'NR > 1 { if (!/^#/) exit; print }' "$0"; exit 0 ;;
    --pid|--done|--done-text|--stall|--limit)
      [ -n "${2:-}" ] || usage "$1 needs a value"
      case "$1" in --done*) [ -z "$HOW" ] || usage "give one end line" ;;
        *) case "$2" in *[!0-9]*|0*) usage "$1 needs a whole number above 0, got '$2'" ;; esac ;; esac
      case "$1" in --pid) PID="$2" ;; --done) MARK="$2"; HOW=-E ;; --done-text) MARK="$2"; HOW=-F ;; --stall) STALL="$2" ;; --limit) LIMIT="$2" ;; esac
      shift ;;
    -*) usage "unknown option '$1'" ;;
    *) [ -z "$LOG" ] || usage "one log, got '$LOG' and '$1'"; LOG="$1" ;;
  esac
  shift
done
[ -n "$LOG" ] || usage "no log given"
[ "${#LIMIT}" -le 3 ] && [ "$LIMIT" -le 590 ] || usage "--limit is at most 590, got '$LIMIT': a tool call ends at 600"
[ -n "$PID$MARK" ] || usage "give --pid, --done-text or both, else nothing can end the wait early"
if [ "$HOW" = -E ]; then grep -qE -e "$MARK" /dev/null 2>/dev/null; [ $? -le 1 ] || usage "--done is not a valid regex: $MARK"; fi
[ -n "$STALL" ] || { [ -n "$PID" ] && STALL=0 || STALL=300; }

# A run that ended but was not reaped (state Z) still answers kill -0, so ask ps first. Git Bash's ps has no -o.
alive() {
  local s
  if s="$(ps -o stat= -p "$PID" 2>/dev/null)" && [ -n "$s" ]; then case "$s" in *Z*) return 1 ;; esac; return 0; fi
  kill -0 "$PID" 2>/dev/null
}
size() { if [ -f "$LOG" ]; then wc -c < "$LOG" | tr -d ' '; else echo none; fi; }
end() { [ -f "$LOG" ] && tail -n 5 "$LOG" | cut -c1-300; echo "$2 after ${SECONDS}s: $3"; exit "$1"; }

SECONDS=0; last="$(size)"; changed=0
while :; do
  up=1; [ -z "$PID" ] || alive || up=0      # before the marker: a run may write it and end between two looks
  if [ -n "$MARK" ] && grep -q "$HOW" -e "$MARK" "$LOG" 2>/dev/null; then end 0 DONE "'$MARK' is in $LOG"; fi
  if [ "$up" = 0 ]; then
    [ -z "$MARK" ] && end 0 ENDED "pid $PID is gone; read $LOG for the verdict"
    end 3 ENDED "pid $PID is gone and '$MARK' never came: the run died"
  fi
  now="$(size)"; [ "$now" = "$last" ] || { last="$now"; changed=$SECONDS; }
  if [ "$STALL" -gt 0 ] && [ $((SECONDS - changed)) -ge "$STALL" ]; then
    [ "$last" = none ] && end 4 STALLED "$LOG never appeared"
    end 4 STALLED "$LOG did not change for $((SECONDS - changed))s"
  fi
  [ "$SECONDS" -lt "$LIMIT" ] || end 5 RUNNING "limit of ${LIMIT}s reached, the run goes on${PID:+ (pid $PID)}"
  sleep 2
done
