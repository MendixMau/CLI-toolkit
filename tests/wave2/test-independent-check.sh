#!/usr/bin/env bash
# Usage: bash tests/wave2/test-independent-check.sh /path/to/bin/lib/obligation-check.sh   (gate-check.sh also accepted)
#
# The independent-check row (skills/independent-check.md): a project whose register says `Independent check: bound` owes the
# mark; one without the line (from before the rule) is told, never counted. A mark that counts moments still to come is
# PENDING, not FAULT; a moment that will never run is a NOT DONE line.
set -uo pipefail
OB="${1:?usage: test-independent-check.sh /path/to/bin/lib/obligation-check.sh}"
OB="$(cd "$(dirname "$OB")" && pwd)/$(basename "$OB")"
case "$OB" in */gate-check.sh) OB="$(dirname "$OB")/lib/obligation-check.sh" ;; esac
INIT="$(dirname "$OB")/../init-project.sh"
[ -r "$OB" ] || { echo "missing $OB"; exit 2; }
W="$(mktemp -d "${TMPDIR:-/tmp}/indep.XXXXXX")"; trap 'rm -rf "$W"' EXIT
export MXTK_LEAKGUARD_DENYFILE="$W/leakguard-deny" MXTK_NO_GUIDE=1
P=0; F=0
is() { case "$2" in *$3*) P=$((P+1)); echo "  ok   $1" ;; *) F=$((F+1)); echo "  FAIL $1: $2" ;; esac; }
rep() { MXTK_ROWS_UPTO="${1:-5}" bash "$OB" "$W/p" 2>/dev/null | grep '^Obligation independent-check '; }
open() { ( . "$OB"; mxtk_obligations_report "$W/p" >/dev/null 2>&1; echo "[$MXTK_OB_OPEN]" ); }
mkdir -p "$W/p/docs/progress"; M="$W/p/docs/progress/independent-check.md"; R="$W/p/PROJECT.md"

printf 'Must-haves: bound\n' > "$R"
is "no register line: advisory" "$(rep)" ADVISORY
case "$(open)" in *independent-check*) is "advisory is not counted" "$(open)" NEVER ;; *) is "advisory is not counted" ok ok ;; esac
printf 'independent-check: 1 of 3 moments\n' > "$M"
is "no register line, partial mark: still advisory" "$(rep)" ADVISORY
rm "$M"

printf 'Independent check: bound\n' > "$R"
is "bound, no mark: PENDING" "$(rep)" PENDING
is "bound, no mark: counted" "$(open)" "independent-check PENDING"
printf 'independent-check: 1 of 3 moments\nmoment 1 first screens: controls 46 of 46, commit 1a2b3c4\n' > "$M"
is "one moment done: PENDING, not FAULT" "$(rep)" PENDING
is "and it says how many" "$(rep)" "MOMENTS DONE: 1 of 3"
printf 'independent-check: 2 of 3 moments\nNOT DONE: moment 3, one app and no integrations\n' > "$M"
is "a moment that never runs, with its reason: PASS" "$(rep)" "PASS"
printf 'independent-check: 3 of 3 moments\n' > "$M"
is "all moments: PASS" "$(rep)" "PASS"
printf 'independent check done\n' > "$M"
is "no count: FAULT" "$(rep)" "NO DENOMINATOR"
C='moment 1 first screens: controls 46 of 46, commit 1a2b3c4'
printf '%s\n' "$C" > "$M"
is "a moment line without the count line: not a pass" "$(rep)" "NO DENOMINATOR"
printf '%s\nindependent-check: 1 of 3 moments\n' "$C" > "$M"
is "a moment line above the count line: PENDING" "$(rep)" PENDING
printf 'independent-check: 1/3 moments\n' > "$M"
is "1/3: PENDING" "$(rep)" PENDING
printf 'independent-check: 1/3 moments\n%s\n' "$C" > "$M"
is "1/3 with a 46 of 46 line: PENDING" "$(rep)" PENDING
printf 'independent-check: 0 of 0 moments\n' > "$M"
is "0 of 0: FAULT" "$(rep)" FAULT
printf '# independent-check: 3 of 3 moments\n' > "$M"
is "the count line as a heading: PASS" "$(rep)" PASS
printf '## Independent-check: 1 of 3 moments\n%s\n' "$C" > "$M"
is "a level 2 heading, one moment: PENDING" "$(rep)" "MOMENTS DONE: 1 of 3"
printf 'independent-check: 4 of 3 moments\n' > "$M"
is "more moments than there are: FAULT" "$(rep)" FAULT
rm "$M"
for v in boundless bound-ish unbound; do
  printf 'Independent check: %s\n' "$v" > "$R"
  is "'$v' is not bound" "$(rep)" ADVISORY
done
for v in bound Bound '**bound**' 'bound (2026-12-30)' 'bound, from the start'; do
  printf 'Independent check: %s\nMust-haves: bound\n' "$v" > "$R"
  is "'$v' is bound" "$(rep)" PENDING
done
printf 'Independent check: bound\nEntry mode: existing-app-change\n' > "$R"
is "a change to an existing app does not owe it" "$(rep)" "N/A"
printf 'Independent check: bound\nWaived obligation independent-check: throwaway demo\n' > "$R"
is "waived" "$(rep)" "waived"

bash "$INIT" "$W/new" </dev/null >/dev/null 2>&1
is "a new project is bound from birth" "$(grep '^Independent check:' "$W/new/PROJECT.md")" "Independent check: bound"
echo "pass=$P fail=$F"; [ "$F" -eq 0 ]
