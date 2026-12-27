#!/usr/bin/env bash
# test-stage3-signoff-lines.sh: recording a design choice is not the Stage 3 sign-off. gate-check.sh accepts any
# `| 3 | … | CONFIRMED |` row, so a home-screen or design-direction choice written as such a row passed the ✋ gate.
# The lines are read from skills/design-artifacts.md, so the guide itself is under test.
#
# Usage: bash tests/wave2/test-stage3-signoff-lines.sh [path-to-gate-check.sh]
set -uo pipefail
TK="$(cd "$(dirname "$0")/../.." && pwd)"
GATE="${1:-$TK/bin/gate-check.sh}"; GUIDE="$TK/skills/design-artifacts.md"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
. "$(dirname "$GATE")/lib/decision-register.sh"
eval "$(awk '/^has_confirmed_decision\(\) \{/,/^\}/' "$GATE")"
type has_confirmed_decision >/dev/null 2>&1 || { echo "FAIL: has_confirmed_decision not found in $GATE"; exit 1; }
REGISTER="$T/PROJECT.md"
reg() { printf '# P\n\n## Decisions\n\n| Stage | Decision | Status | Notes |\n|---|---|---|---|\n| 2 | BRDs | CONFIRMED | x |\n%s\n' "$1" > "$REGISTER"; }

n=0
while IFS= read -r l; do
  n=$((n+1)); reg "$l"
  has_confirmed_decision 3 && bad "reads as the Stage 3 sign-off: $l" || ok "not a sign-off: ${l:0:60}"
done < <(grep -oE '`[^`]*(Home layout|Design direction:)[^`]*CONFIRMED[^`]*`' "$GUIDE" | tr -d '`')
[ "$n" -eq 3 ] && ok "3 of 3 record lines found in the guide" || bad "$n record line(s) found in the guide, expected 3"
reg '| 3 | Home layout, Clerk: A — shorter | CONFIRMED | user |'
has_confirmed_decision 3 && ok "control: the same choice as a table row does read as the sign-off" || bad "control: the table row is not read"

printf 'pass=%d fail=%d\n' "$PASS" "$FAIL"; [ "$FAIL" -eq 0 ]
