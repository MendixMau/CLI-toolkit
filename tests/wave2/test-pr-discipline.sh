#!/usr/bin/env bash
# test-pr-discipline.sh — bin/check-pr-discipline.sh fails on a change without its changelog line, only warns on a line's
# place or missing reason, and never reads "nothing compared" as fine.
# Input: this repository's own CHANGELOG-HAM.md as the base, so the lines and their length are real.
# Usage: bash tests/wave2/test-pr-discipline.sh [path-to-check-pr-discipline.sh]
set -u
TOOLKIT="$(cd "$(dirname "$0")/../.." && pwd)"
SUT="${1:-$TOOLKIT/bin/check-pr-discipline.sh}"; SUT="$(cd "$(dirname "$SUT")" && pwd)/$(basename "$SUT")"
unset GITHUB_ACTIONS
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n     %s\n' "$1" "$(printf '%s' "${2:-}" | tail -5)"; }
W="$(mktemp -d "${TMPDIR:-/tmp}/pr-disc.XXXXXX")"; trap 'rm -rf "$W"' EXIT
R="$W/r"; mkdir -p "$R/bin/lib" "$R/skills" "$R/docs" "$R/tests"; cd "$R" || exit 2
g() { git -c user.email=t@t -c user.name=t -c core.autocrlf=false -c commit.gpgsign=false "$@"; }
LOG=CHANGELOG-HAM.md; LINE='2026-12-28 | `bin/tool.sh` | It does more | A field build, one of three rows failed'
cp "$TOOLKIT/$LOG" $LOG; for f in bin/tool.sh bin/old.sh bin/lib/parity.tsv skills/a.md docs/x.md; do echo one > "$f"; done
g init -q . && g checkout -q -b main && g add -A && g commit -qm base
# pr <case name> : a fresh branch. go <want exit> <text or -> <case>: commit, run, compare.
pr() { g checkout -q -f main && g checkout -q -B pr; }
go() {
  g add -A; g commit -q --allow-empty -m "${MSG:-pr}"; OUT="$(bash "$SUT" main 2>&1)"; RC=$?; MSG=""
  if [ "$RC" = "$1" ] && { [ "$2" = - ] || case "$OUT" in *"$2"*) true ;; *) false ;; esac; }; then ok "$3"; else bad "$3 (exit $RC, want $1)" "$OUT"; fi
}
clean() { case "$OUT" in *WARN*) bad "$1" "$OUT" ;; *) ok "$1" ;; esac; }
MSG=""

pr; echo two >> bin/tool.sh; echo "$LINE" >> $LOG; go 0 "0 warning(s)" "a change with its line at the bottom"
pr; echo two >> bin/tool.sh; go 1 "bin/tool.sh" "a changed script without a line fails and is named"
pr; echo new > skills/b.md; go 1 "skills/b.md" "so does a new guide"
pr; g mv skills/a.md skills/c.md; go 1 "skills/c.md" "and a renamed guide"
pr; echo two >> bin/tool.sh; MSG=$'typo\n\nNo-changelog: a comment only'; go 0 "a comment only" "No-changelog with a reason passes, and the reason is shown"
pr; echo two >> bin/tool.sh; MSG=$'typo\n\nNo-changelog:'; go 1 FAIL "No-changelog without a reason does not"
pr; echo two >> bin/tool.sh; echo 'a loose sentence' >> $LOG; go 1 FAIL "a loose sentence in the changelog is no entry"
pr; g rm -q bin/old.sh; go 0 - "deleting a file owes nothing"
pr; echo two >> docs/x.md; echo t > tests/t.sh; echo row >> bin/lib/parity.tsv; go 0 - "nor do docs, tests and the maintainers' own lists"
pr; echo two >> bin/tool.sh; awk -v l="$LINE" '{ print } NR == 40 { print l }' $LOG > "$W/l" && cp "$W/l" $LOG
go 0 "not at the bottom" "a line in the middle only warns"
pr; echo two >> bin/tool.sh; echo '2026-12-28 | `bin/tool.sh` | It does more' >> $LOG; go 0 "no fourth part" "a line without its reason only warns"
pr; echo two >> bin/tool.sh; awk '/^20/ && !d { $0 = $0 " (corrected)"; d = 1 } { print }' $LOG > "$W/l" && cp "$W/l" $LOG; echo "$LINE" >> $LOG
go 0 - "an edit of an old line beside a new one"; clean "the edit is not called a line in the wrong place"
pr; echo two >> bin/tool.sh; awk '/^20/ && !d { $0 = $0 " (corrected)"; d = 1 } { print }' $LOG > "$W/l" && cp "$W/l" $LOG
go 1 "no new line" "an edited old line alone is no new line"
pr; echo two >> bin/tool.sh; awk '/^20/ && !d { h = $0; d = 1; next } { print } END { print h }' $LOG > "$W/l" && cp "$W/l" $LOG
go 1 "no new line" "nor is an old line moved to the bottom"
echo "$LINE" >> $LOG; go 0 "1 new line(s)" "with a new line beside it, one is counted"
# main moves on while the branch is open: only the branch's own change counts.
pr; echo two >> bin/tool.sh; echo "$LINE" >> $LOG; g commit -qam pr; g checkout -q main; echo x >> skills/a.md; g commit -qam other; g checkout -q pr
go 0 "1 changed file(s)" "a change that main got meanwhile is not held against the branch"

# Nothing compared is not a pass.
OUT="$(bash "$SUT" no-such-ref 2>&1)"; RC=$?; [ "$RC" = 2 ] && ok "an unknown base: exit 2" || bad "an unknown base: exit $RC" "$OUT"
g checkout -q main; echo dirty >> bin/tool.sh; OUT="$(bash "$SUT" main 2>&1)"; RC=$?
[ "$RC" = 2 ] && ok "only uncommitted work: exit 2" || bad "only uncommitted work: exit $RC" "$OUT"

printf '\ntest-pr-discipline.sh: %d ok, %d FAIL\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
