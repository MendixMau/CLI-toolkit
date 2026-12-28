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

# The other half: a choice auto-mode assumed stays visible to a person. As a plain line (#206) it was in neither the
# "confirm before release" list nor the process map.
eval "$(awk '/^auto_hand_pending\(\) \{/,/^\}/' "$GATE"; awk '/^has_auto_assumed_decision\(\) \{/,/^\}/' "$GATE")"
resolve_stage_file() { :; }
FIX="$TK/tests/wave2/fixtures/process-map"
P="$T/p"; mkdir -p "$P"; cp "$FIX/PROJECT.md" "$P/PROJECT.md"
REGISTER="$P/PROJECT.md"; before="$(auto_hand_pending | wc -l | tr -d ' ')"
for s in 3-home 3-direction; do
  "$TK/bin/register.sh" add "$P" --stage $s --decision "Fixture $s: choice A" --assumed --rejected "choice B" >/dev/null || bad "register.sh add --stage $s"
done
[ "$(auto_hand_pending | wc -l | tr -d ' ')" -eq $((before+2)) ] && auto_hand_pending | grep -q '(Stage 3-home)' \
  && ok "auto_hand_pending lists the assumed home layout and direction" || bad "auto_hand_pending: $(auto_hand_pending | tr '\n' ' ')"
n="$("$TK/bin/register.sh" list "$P" --hand | grep -c 'Fixture 3-')"; [ "$n" -eq 2 ] && ok "register.sh list --hand agrees" || bad "register.sh list --hand: $n of 2"
reg '| 3-home | Home layout Clerk: A | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-28T08:00:00Z |'
has_auto_assumed_decision 3 && bad "an assumed home layout signs Stage 3 off in auto mode" || ok "assumed: not a Stage 3 sign-off in auto mode either"
for c in '**3-home**' '`3-direction`' '3-Home' '**Stage 3-Direction**'; do
  for st in ASSUMED CONFIRMED; do
    reg "| $c | Home layout Clerk: A | $st | consentBy: auto-mode, consentAt: 2026-12-28T08:00:00Z |"
    if auto_hand_pending | grep -qE '\(Stage 3-(home|direction)\)' && ! has_confirmed_decision 3 && ! has_auto_assumed_decision 3; then ok "$c $st: listed, not a sign-off"; else bad "$c $st: $(auto_hand_pending)"; fi
  done
  mkdir -p "$T/l"; cp "$REGISTER" "$T/l/PROJECT.md"; "$TK/bin/register.sh" list "$T/l" --hand | grep -q 'Home layout Clerk' && ok "$c: register.sh list --hand agrees" || bad "$c: register.sh list --hand"
done
if command -v node >/dev/null 2>&1; then
  cp -R "$FIX" "$T/map"
  for s in 3-home 3-direction; do
    "$TK/bin/register.sh" add "$T/map" --stage $s --decision "Fixture $s: choice A" --assumed --rejected "choice B" >/dev/null
    node "$TK/project-bin/process-map.js" anchor --project "$T/map" >"$T/pm.log" 2>&1
    node "$TK/project-bin/process-map.js" build --project "$T/map" >>"$T/pm.log" 2>&1
    grep -q "Fixture $s: choice A" "$T/map/design/process-map.html" 2>/dev/null && ok "the process map shows the assumed $s row" || bad "process map lacks $s: $(tail -n 2 "$T/pm.log")"
  done
fi

printf 'pass=%d fail=%d\n' "$PASS" "$FAIL"; [ "$FAIL" -eq 0 ]
