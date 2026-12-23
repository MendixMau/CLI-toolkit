#!/usr/bin/env bash
# Fixture for project-bin/wait-for.sh: a wait ends when the run ends, dies or goes quiet, never at a fixed time.
#
# Usage: bash tests/wave2/test-wait-for.sh project-bin/wait-for.sh
#
#   W1  the end line comes after 3 s: DONE, exit 0, well before the limit
#   W2  the run dies without its end line: ENDED, exit 3, well before the limit (a grep loop sits out its limit here)
#   W3  the run writes its end line and is gone at once: DONE, not ENDED
#   W4  --pid alone: ENDED, exit 0
#   W5  a log that stops growing: STALLED, exit 4; a log that never appears: STALLED, exit 4
#       and the same with a live pid when --stall is given (a run that hangs)
#   W6  a log that keeps growing is not a stall; a quiet log with a live pid is not one either: RUNNING, exit 5 at the limit
#   W7  a run that ended but was not reaped counts as ended
#   W8  usage errors exit 2 at once: no log, neither --pid nor --done, a bad number, a bad regex, a limit above 590
#   W9  --help prints the header comment and no code
set -uo pipefail
SUT="${1:?usage: test-wait-for.sh /path/to/project-bin/wait-for.sh}"
case "$SUT" in /*) ;; *) SUT="$PWD/$SUT" ;; esac
PASS=0; FAIL=0
TMP="$(mktemp -d)"; PIDS=()
trap 'for p in ${PIDS[@]+"${PIDS[@]}"}; do kill "$p" 2>/dev/null; done; rm -rf "$TMP"' EXIT
# t <name> <want exit> <want word> <max seconds> <args...>
t() {
  local name="$1" rc=$2 word="$3" max=$4 out got s0=$SECONDS; shift 4
  out="$(bash "$SUT" "$@" 2>&1)"; got=$?; s0=$((SECONDS - s0))
  if [ "$got" = "$rc" ] && [ "$s0" -le "$max" ] && printf '%s\n' "$out" | tail -n 2 | grep -q "$word"; then PASS=$((PASS+1)); printf '  ok   %s (%ss)\n' "$name" "$s0"
  else FAIL=$((FAIL+1)); printf '  FAIL %s: exit %s want %s, %ss want <= %s\n' "$name" "$got" "$rc" "$s0" "$max"; printf '%s\n' "$out" | sed 's/^/       /'; fi
}
cd "$TMP" || exit 2

( sleep 3; echo "ALL DONE" ) > w1.log & p=$!; PIDS+=("$p")
t "W1 end line" 0 "^DONE" 12 w1.log --pid "$p" --done '^ALL DONE' --limit 40
( echo start; sleep 2; exit 1 ) > w2.log & p=$!; PIDS+=("$p")
t "W2 dies without its end line" 3 "^ENDED" 12 w2.log --pid "$p" --done '^ALL DONE' --limit 40
( echo "ALL DONE" ) > w3.log & p=$!; wait "$p"
t "W3 end line, already gone" 0 "^DONE" 5 w3.log --pid "$p" --done '^ALL DONE' --limit 40
( sleep 2 ) > w4.log & p=$!; PIDS+=("$p")
t "W4 pid alone" 0 "^ENDED" 12 w4.log --pid "$p" --limit 40
echo start > w5.log
t "W5 log goes quiet" 4 "^STALLED" 14 w5.log --done '^ALL DONE' --stall 4 --limit 40
t "W5 log never appears" 4 "never appeared" 14 w5-none.log --done '^ALL DONE' --stall 4 --limit 40
sleep 30 & p=$!; PIDS+=("$p"); echo start > w5b.log
t "W5 live pid hangs" 4 "^STALLED" 14 w5b.log --pid "$p" --done '^ALL DONE' --stall 4 --limit 40
( for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do echo "line $i"; sleep 1; done ) > w6.log & p=$!; PIDS+=("$p")
t "W6 a growing log is no stall" 5 "^RUNNING" 18 w6.log --done '^ALL DONE' --stall 5 --limit 9
sleep 30 & p=$!; PIDS+=("$p"); : > w6b.log
t "W6 quiet log, live pid" 5 "^RUNNING" 14 w6b.log --pid "$p" --done '^ALL DONE' --limit 6
if [ -d /proc/self ]; then
  bash -c 'sleep 0 & echo $! > w7.pid; exec sleep 30' & PIDS+=("$!"); sleep 1; p="$(cat w7.pid)"
  if ps -o stat= -p "$p" 2>/dev/null | grep -q Z; then t "W7 ended, not reaped" 3 "^ENDED" 6 w5.log --pid "$p" --done '^ALL DONE' --limit 20
  else echo "  skip W7: this machine reaped the process"; fi
else echo "  skip W7: no /proc here"; fi
t "W8 no log" 2 "usage" 2 --done x
t "W8 nothing that can end it" 2 "usage" 2 w5.log
t "W8 bad number" 2 "usage" 2 w5.log --done x --limit 10m
t "W8 bad regex" 2 "usage" 2 w5.log --done '(' --limit 5
t "W8 limit above 590" 2 "usage" 2 w5.log --done x --limit 3600
h="$(bash "$SUT" --help)"
if printf '%s\n' "$h" | grep -q 'Exit 2: usage' && ! printf '%s\n' "$h" | grep -qv '^#'; then PASS=$((PASS+1)); echo "  ok   W9 --help"
else FAIL=$((FAIL+1)); echo "  FAIL W9 --help prints code, or not the whole header"; fi

echo; echo "test-wait-for.sh: $PASS ok, $FAIL FAIL"
[ "$FAIL" -eq 0 ]
