#!/usr/bin/env bash
# Usage: bash tests/wave2/test-acceptance-one-by-one.sh [path-to-gate-check.sh]
#
# Acceptance criteria are claimed one by one, each with a named test (bin/lib/acceptance-check.sh, obligation row
# `acceptance`, Stage 5 of gate-check.sh), and an exact claim beside a wildcard is no double claim (bin/coverage-check.sh).
# Golden input is CAPTURED: the plan, ledgers, BRDs and TEST-PLAN of a five-BRD field build whose 25 criteria were claimed
# through wildcards only (fixtures/plan-render/per-brd-dirs, see its CAPTURE.md). Positive control: on the toolkit before
# this rule every A, E, G and S case fails (no acceptance row, DOUBLE-CLAIMED 2, no register line).
set -uo pipefail
TK="$(cd "$(dirname "$0")/../.." && pwd)"
case "${1:-}" in */bin/gate-check.sh|bin/gate-check.sh) TK="$(cd "$(dirname "$1")/.." && pwd)" ;; esac
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/plan-render"
OB="$TK/bin/lib/obligation-check.sh"; GATE="$TK/bin/gate-check.sh"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/ac one.XXXXXX")"; trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT   # a space, as in "My Project"
export HOME="$WORK/home" MXTK_NO_FETCH=1 MXTK_NO_GUIDE=1 MXTK_LEAKGUARD_DENYFILE="$WORK/deny"; mkdir -p "$HOME"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -8 | sed 's/^/         got: /'; return 0; }
has() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1: wanted '$3'" "$2" ;; esac; }
hasnt() { case "$2" in *"$3"*) bad "$1: did not want '$3'" "$2" ;; *) ok "$1" ;; esac; }

# proj <name> [case] → $P, the captured build with MasterData written by a row script and PurchaseRequests not yet
proj() {
  P="$WORK/$1"; mkdir -p "$P/analysis/idea/knowledge-base" "$P/scripts"
  cp -R "$FX/${2:-per-brd-dirs}/architecture" "$FX/${2:-per-brd-dirs}/docs" "$P/"; cp -R "$FX/${2:-per-brd-dirs}/brd" "$P/analysis/idea/knowledge-base/"
  printf 'Entry mode: requirements-driven\nAcceptance claims: bound\n' > "$P/PROJECT.md"
  printf "(create-module! 'MasterData)\n" > "$P/scripts/03-costcenter.scm"
}
row() { bash "$OB" "$P" 2>/dev/null | awk '/^Obligation /{ on = ($2 == "acceptance") } on'; }
AC="acceptanceCriteria"; PC="postconditions"
# claim_exact: the three MasterData criteria as their own claims, beside the wildcards the plan already has
claim_exact() {
  awk -v ac="$AC" '{ print } $1 == "F001/useCases/0/*" { for (i = 0; i < 3; i++) print "  F001/useCases/" (i == 2 ? 1 : 0) "/" ac "/" (i == 2 ? 0 : i) }' \
    "$P/architecture/build-plan.md" > "$WORK/plan" && cp "$WORK/plan" "$P/architecture/build-plan.md"
  [ "$(grep -c "$AC" "$P/architecture/build-plan.md")" = 3 ] || bad "fixture: the claims were not inserted"
}
name_tests() { printf '\n| id | Module | Requirement |\n|---|---|---|\n| T-31 | MasterData | F001/useCases/0/%s/0, F001/useCases/0/%s/1 |\n| T-32 | MasterData | `F001/useCases/1/%s/0` |\n' $AC $AC $AC >> "$P/docs/progress/TEST-PLAN.md"; }

echo "== A: the obligation row =="
proj wild; o="$(row)"
has "A1 wildcards only, module built: FAIL with the denominator" "$o" "FAIL — acceptance criteria claimed exactly: 0 of 25; named by a test: 0 of 25"
has "A2 each open pointer is listed with its reason" "$o" "F001/useCases/1/$AC/0 (only through F001/useCases/1/*; no test names it)"
has "A3 a module not built yet is listed apart" "$o" "OPEN, module not built yet in PurchaseRequests, 22:"
rm "$P/scripts/03-costcenter.scm"; o="$(row)"
has "A4 nothing built yet: PENDING, not FAIL" "$o" "PENDING — acceptance criteria claimed exactly: 0 of 25"
proj exact; claim_exact; o="$(row)"
has "A5 claimed exactly, no test names them: still FAIL" "$o" "F001/useCases/0/$AC/0 (no test names it)"
name_tests; o="$(row)"
has "A6 exact claim and named test: MasterData is no longer open" "$o" "PENDING — acceptance criteria claimed exactly: 3 of 25; named by a test: 3 of 25; both: 3"
hasnt "A7 ... and none of its criteria is listed" "$o" "F001/"
printf 'Waived obligation acceptance/PurchaseRequests: phase 2, owner decision\n' >> "$P/PROJECT.md"; o="$(row)"
has "A8 the rest waived by module: PASS, and the waived count is said" "$o" "PASS — acceptance criteria claimed exactly: 3 of 25; named by a test: 3 of 25; both: 3; 22 waived in the register"
proj testonly; name_tests; o="$(row)"
has "A9 a test without an exact claim: still FAIL" "$o" "F001/useCases/0/$AC/0 (only through F001/useCases/0/*)"
proj code; claim_exact; mkdir "$P/tests"
printf "// F001/useCases/0/$AC/0\njourney('T-08', 'F001/useCases/0/$AC/1', run);\n" > "$P/tests/journeys.js"; o="$(row)"
has "A10 a test in tests/ counts, a comment does not" "$o" "MasterData, 2:"
hasnt "A11 ... the criterion the code names is closed" "$o" "F001/useCases/0/$AC/1 ("
proj stub; claim_exact
printf '\n<!-- plan-render:test-stubs BEGIN -->\n| T-X | - | F001/useCases/0/%s/0 |\n<!-- plan-render:test-stubs END -->\n' $AC >> "$P/docs/progress/TEST-PLAN.md"
has "A12 a generated stub is not a test" "$(row)" "F001/useCases/0/$AC/0 (no test names it)"
proj ledger; f="$P/architecture/modules/MasterData/coverage-ledger/F001-master-data.md"
awk -v ac="$AC" '{ print } index($0, "| `/useCases/0/* (12)`") == 1 { print "| `/useCases/0/" ac "/0` | leaf | x | 1 | row 3 | T-08 | built |" }' "$f" > "$WORK/led" && cp "$WORK/led" "$f"
has "A13 an exact ledger row is a claim too (bare pointer, per-BRD file)" "$(row)" "claimed exactly: 1 of 25"
proj table2; printf '\n| pointer | category | reason |\n|---|---|---|\n| /useCases/0/%s/0 | interpretation | said so |\n' $AC >> "$P/architecture/modules/MasterData/coverage-ledger/F001-master-data.md"
has "A14 a NON-BUILDABLE ledger row does not excuse a criterion" "$(row)" "claimed exactly: 0 of 25"

echo "== N: a rule that says never/only/once names its guard (a note, never the verdict) =="
proj guard; f="$P/analysis/idea/knowledge-base/brd/F001-master-data.brd.json"
jq --arg ac "$AC" '.useCases[0][$ac][0] = "Only an administrator changes a cost centre" | .useCases[0][$ac][1] = "The list shows the change at once"' "$f" > "$WORK/brd" && cp "$WORK/brd" "$f"
claim_exact; name_tests; o="$(row)"; v="${o%%$'\n'*}"
has "N1 'only' with no guard on its claim line is named" "$o" "names no guard: F001/useCases/0/$AC/0"
hasnt "N2 ... 'at once' is no such rule" "$o" "names no guard: F001/useCases/0/$AC/0, F001/useCases/0/$AC/1"
sed -i.bak "s#^  F001/useCases/0/$AC/0\$#& (guard: MasterData.ACT_CostCenter_Save, role check; check: T-31)#" "$P/architecture/build-plan.md"; o="$(row)"
hasnt "N3 a guard on the claim line settles it" "$o" "F001/useCases/0/$AC/0"
is_v="$(printf '%s' "${o%%$'\n'*}")"; [ "$is_v" = "$v" ] && ok "N4 the verdict and its counts are the same with and without the guard" || bad "N4 verdict moved" "$v / $is_v"

hasnt "N3b ... and T-31, a plan row, is its test" "$o" "no refusal test"
gline() { sed -i.bak "s#^  F001/useCases/0/$AC/0.*#  F001/useCases/0/$AC/0 $1#" "$P/architecture/build-plan.md"; o="$(row)"; }
gline "(guard: MasterData.ACT_CostCenter_Save, role check; refused by: T-99)"
has "N5 a named guard whose test id no plan row holds is noted" "$o" "1 guard(s) named with no refusal test: F001/useCases/0/$AC/0"
gline "(guard: MasterData.ACT_CostCenter_Save, role check)"
has "N6 a named guard with no test at all is noted" "$o" "1 guard(s) named with no refusal test: F001/useCases/0/$AC/0"
gline "(guard: MasterData.ACT_CostCenter_Save, role check; refused by: T-14)"
hasnt "N7 a planned refusal test settles it" "$o" "no refusal test"
printf '\n| id | Module | What |\n|---|---|---|\n| T-F001.2 | MasterData | a second save is refused |\n' >> "$P/docs/progress/TEST-PLAN.md"
gline "(guard: MasterData.ACT_CostCenter_Save, role check; refused by: T-F001.2)"
hasnt "N7b an id with a dot is one id" "$o" "no refusal test"
gline "(guard: MasterData.ACT_CostCenter_Save, role check; refused by: T-F001.2.)"
hasnt "N7c ... also at the end of a sentence" "$o" "no refusal test"
gline "(guard: MasterData.ACT_CostCenter_Save, role check; refused by: T-F001.9)"
has "N7d ... and an unknown dotted id is still noted" "$o" "1 guard(s) named with no refusal test"
mkdir -p "$P/tests"; printf 'run("T-77.spec.js"); run("T-F001.3");\n' > "$P/tests/more.js"
gline "(guard: MasterData.ACT_CostCenter_Save, role check; refused by: T-77)"
hasnt "N7e a test file named after the id counts" "$o" "no refusal test"
gline "(guard: MasterData.ACT_CostCenter_Save, role check; refused by: T-F001.3)"
hasnt "N7f a dotted id in a test file counts" "$o" "no refusal test"
gline "(guard: MasterData.ACT_CostCenter_Save, role check; refused by: T-14..T-16)"
hasnt "N7g a range is read as its two ids" "$o" "no refusal test"
gline "(guard: MasterData.ACT_CostCenter_Save, role check; refused by: T-98..T-14)"
hasnt "N7h ... the second one too" "$o" "no refusal test"
gline "(guard: MasterData.ACT_CostCenter_Save, role check; refused by: T-14.The list stays)"
hasnt "N7i a new sentence straight after the id is not part of it" "$o" "no refusal test"
gline "(guard: none, wording)"
hasnt "N8 'guard: none, wording' owes no refusal test" "$o" "no refusal test"
[ "${o%%$'\n'*}" = "$v" ] && ok "N9 the verdict and its counts never move" || bad "N9 verdict moved" "$v / ${o%%$'\n'*}"

echo "== W: waivers, adoption, sync's register line =="
proj w1; printf 'Waived obligation acceptance/F001/useCases/0/%s/1: rule dropped by the owner\n' $AC >> "$P/PROJECT.md"; o="$(row)"
has "W1 one pointer waived: counted, the other two still open" "$o" "MasterData, 2:"
has "W2 ... the count is said" "$o" "1 waived in the register"
printf 'Waived obligation acceptance/F001/useCases/1:\n' >> "$P/PROJECT.md"
has "W3 a waiver without a reason is no waiver" "$(row)" "MasterData, 2:"
printf 'Waived obligation acceptance: prototype only\n' >> "$P/PROJECT.md"
has "W4 the whole row waived: WAIVED, never PASS" "$(row)" "WAIVED — acceptance criteria claimed exactly: 0 of 25"
for s in 5 6; do proj "ad$s"; printf 'Adopted at stage: %s — joined late\n' $s >> "$P/PROJECT.md"; has "W5 adopted at $s: ADOPTED" "$(row)" "ADOPTED — project joined at stage $s"; done
proj closed; sed -i.bak 's/^Acceptance claims:.*/Acceptance claims: bound — closed before this rule: MasterData/' "$P/PROJECT.md"; o="$(row)"
has "W6 a module closed before the rule is counted apart, the open one is still owed" "$o" "PENDING — acceptance criteria claimed exactly: 0 of 25; named by a test: 0 of 25; both: 0; 3 in modules closed before this rule"
printf "(create-module! 'PurchaseRequests)\n" > "$P/scripts/07-pr.scm"
has "W7 ... and FAILs once it is built" "$(row)" "OPEN in PurchaseRequests, 22:"
proj adv; sed -i.bak 's/^Acceptance claims:.*/Acceptance claims: advisory — past Stage 5/' "$P/PROJECT.md"
has "W8 advisory: shown, not owed" "$(row)" "ADVISORY — acceptance criteria claimed exactly: 0 of 25"
for s in 5 6 7; do proj "nl$s"; printf 'Entry mode: requirements-driven\n\n## Current stage\n**Stage %s — x** (derived by gate-check, 2026-12-01)\n' $s > "$P/PROJECT.md"
  w="ADVISORY — acceptance criteria claimed exactly: 0 of 25"; [ $s = 5 ] && w="FAIL — acceptance criteria"
  has "W9 no register line at Current stage $s" "$(row)" "$w"; done
printf 'Acceptance claims: bound\n' >> "$P/PROJECT.md"
has "W10 an explicit bound still owes at stage 7" "$(row)" "FAIL — acceptance criteria"
proj abs; for s in "$TK/bin/lib/acceptance-check.sh" bin/lib/acceptance-check.sh; do
  o="$(cd "$TK" && bash "$s" "$P" 2>&1)"; rc=$?
  [ "$rc" = 0 ] && ok "R1 run directly (${s%%bin/*}bin/...): exit 0" || bad "R1 rc $rc" "$o"
  has "R2 ... lists the criteria" "$o" "acceptance criteria claimed exactly: 0 of 25; open: 25"; done

echo "== L: the two-tree layout, a one-BRD project, broken input =="
proj two; mkdir "$P/app"; mv "$P/scripts" "$P/app/"; : > "$P/app/App.mpr"
has "L1 the model under app/: FAIL" "$(row)" "OPEN in MasterData, 3:"
mv "$P/architecture" "$P/docs" "$P/app/"; P0="$P"; P="$P/app"; claim_exact; name_tests; P="$P0"
has "L2 plan and tests under app/ too: read there" "$(row)" "PENDING — acceptance criteria claimed exactly: 3 of 25"
proj one single-brd
has "L3 a one-BRD project whose use cases have postconditions only: each is owed" "$(row)" "PENDING — acceptance criteria claimed exactly: 0 of 20 (20 of them postconditions)"
jq 'del(.useCases[].postconditions)' "$P/analysis/idea/knowledge-base/brd/"*.brd.json > "$WORK/b" && cp "$WORK/b" "$(ls "$P/analysis/idea/knowledge-base/brd/"*.brd.json)"
has "L3b BRDs with neither key: N/A, with a zero" "$(row)" "N/A — 0 acceptance criteria"
proj oldpath; claim_exact; name_tests; mv "$P/docs/progress/TEST-PLAN.md" "$P/architecture/test-plan.md"
has "L6 a test plan at an old path is read" "$(row)" "claimed exactly: 3 of 25; named by a test: 3 of 25"
proj broken; echo '{"useCases":[{"acceptanceCriteria":["x"' > "$P/analysis/idea/knowledge-base/brd/F009-x.brd.json"
has "L4 an unreadable BRD: FAULT, never a pass" "$(row)" "FAULT — cannot evaluate"
proj crlf; claim_exact; name_tests; for f in "$P/architecture/build-plan.md" "$P/docs/progress/TEST-PLAN.md" "$P/PROJECT.md"; do awk '{ printf "%s\r\n", $0 }' "$f" > "$WORK/cr" && cp "$WORK/cr" "$f"; done
has "L5 CR LF files read the same" "$(row)" "claimed exactly: 3 of 25; named by a test: 3 of 25"

echo "== P: postconditions are owed like acceptanceCriteria (captured: 20 use cases, 1 postcondition each) =="
# pproj <name> [register line...] → the one-BRD capture with its module built and these lines in the register
pproj() { proj "$1" single-brd; printf "(create-module! 'PurchaseRequests)\n" > "$P/scripts/03-costcenter.scm"; shift
  printf 'Entry mode: requirements-driven\n' > "$P/PROJECT.md"; for l in "$@"; do printf '%s\n' "$l" >> "$P/PROJECT.md"; done; }
pc_claim() { awk -v pc="$PC" '{ print } !d && /\/useCases\/0\/\*/ { print "  /useCases/0/" pc "/0"; d = 1 }' "$P/architecture/build-plan.md" > "$WORK/plan" && cp "$WORK/plan" "$P/architecture/build-plan.md"
  [ "$(grep -c "$PC" "$P/architecture/build-plan.md")" = 1 ] || bad "fixture: the postcondition claim was not inserted"; }
pc_test() { printf '\n| id | Module | Requirement |\n|---|---|---|\n| T-41 | PurchaseRequests | F001/useCases/0/%s/0 |\n' $PC >> "$P/docs/progress/TEST-PLAN.md"; }
POWED="claimed exactly: 0 of 20 (20 of them postconditions)"
pproj p1 "Acceptance claims: bound" "Postcondition claims: bound"; o="$(row)"
has "P1 claimed through wildcards only, module built: FAIL" "$o" "FAIL — acceptance criteria $POWED"
has "P2 ... the pointer is listed with its reason" "$o" "F001/useCases/0/$PC/0 (only through F001/useCases/0/*; no test names it)"
pc_claim; has "P3 claimed exactly, no test: still open" "$(row)" "F001/useCases/0/$PC/0 (no test names it)"
pc_test; o="$(row)"; has "P4 claim and test close it" "$o" "in PurchaseRequests, 19:"; hasnt "P5 ... it is no longer listed" "$o" "F001/useCases/0/"
printf 'Waived obligation acceptance/F001/useCases/1/%s/0: owner decision\n' $PC >> "$P/PROJECT.md"
has "P6 a waiver takes the pointer" "$(row)" "1 waived in the register"
pproj p7 "Acceptance claims: bound" "Postcondition claims: advisory — before the rule"
has "P7 advisory for postconditions only: shown, not owed" "$(row)" "ADVISORY — acceptance criteria $POWED"
pproj p8 "Acceptance claims: advisory — live since May"
has "P8 no line of its own: an advisory Acceptance claims: line holds" "$(row)" "ADVISORY — acceptance criteria"
pproj p9 "Acceptance claims: bound — closed before this rule: PurchaseRequests"
has "P9 ... and so do its closed modules" "$(row)" "ADOPTED — "
pproj p10 "Acceptance claims: advisory — live since May" "Postcondition claims: bound"
has "P10 its own line wins" "$(row)" "FAIL — acceptance criteria $POWED"
pproj p11 "Acceptance claims: bound" "" "## Current stage" "**Stage 6 — x** (derived by gate-check, 2026-12-01)"
has "P11 no line of its own at Current stage 6: advisory" "$(row)" "ADVISORY — acceptance criteria"
proj both; jq '.useCases[0].postconditions = ["The cost center is stored"]' "$P/analysis/idea/knowledge-base/brd/F001-master-data.brd.json" > "$WORK/b" && cp "$WORK/b" "$P/analysis/idea/knowledge-base/brd/F001-master-data.brd.json"
printf 'Postcondition claims: advisory — before the rule\n' >> "$P/PROJECT.md"; o="$(row)"
has "P12 a use case with both keys: the acceptanceCriteria stay owed" "$o" "OPEN in MasterData, 3:"
has "P13 ... and the advisory postcondition is counted apart" "$o" "1 advisory, not owed (register: Postcondition claims: advisory"

echo "== V: advisory needs a reason =="
for x in "advisory" "advisory —" "Advisory - "; do proj v; sed -i.bak "s/^Acceptance claims:.*/Acceptance claims: $x/" "$P/PROJECT.md"; o="$(row)"
  has "V1 '$x' without a reason: still owed" "$o" "FAIL — acceptance criteria claimed exactly: 0 of 25"
  has "V2 ... and the row says how to fix it" "$o" 'write `Acceptance claims: advisory — <reason>`'; done
pproj v3 "Acceptance claims: bound" "Postcondition claims: advisory"; o="$(row)"
has "V3 the same for Postcondition claims:" "$o" "FAIL — "; has "V4 ... named" "$o" '`Postcondition claims: advisory` has no reason'
proj v5; sed -i.bak 's/^Acceptance claims:.*/Acceptance claims: advisory: demo only/' "$P/PROJECT.md"
has "V5 a reason after a colon is a reason" "$(row)" "ADVISORY — "
pproj v6 "Acceptance claims: advisory" "Postcondition claims: bound"
has "V6 a reasonless line is named also when no BRD has its key" "$(row)" '`Acceptance claims: advisory` has no reason'

echo "== N: a project that has not synced since the postconditions rule =="
NEW="postconditions are owed since 2026-12-24 (#179)"
pproj n1 "Acceptance claims: bound"; o="$(row)"
has "N1 no line yet: still FAIL" "$o" "FAIL — "; has "N2 ... it says the rule is new" "$o" "$NEW"; has "N3 ... and what to run" "$o" "run bin/sync-project.sh"
bash "$TK/bin/sync-project.sh" "$P" </dev/null > /dev/null 2>&1; hasnt "N4 after the sync it is not said" "$(row)" "$NEW"
pproj n5 "Acceptance claims: bound"; rm "$P/scripts/03-costcenter.scm"; hasnt "N5 nor before anything is owed" "$(row)" "$NEW"
proj n6; hasnt "N6 nor when no BRD has postconditions" "$(row)" "$NEW"

echo "== E: the engine takes the exact claim beside the wildcard =="
proj eng; claim_exact; bash "$TK/bin/plan-render.sh" "$P" --adopt --no-briefs > /dev/null 2>&1
B="$P/analysis/idea/knowledge-base/brd/F001-master-data.brd.json"; L="$P/architecture/modules/MasterData/coverage-ledger/F001-master-data.md"
o="$(bash "$TK/bin/coverage-check.sh" "$B" "$L")"; rc=$?
[ "$rc" = 0 ] && [ "$(grep -c "$AC" "$L")" = 3 ] && ok "E1 wildcard plus exact: clean, exit 0" || bad "E1 rc $rc" "$o"
printf '\n| pointer | category | reason |\n|---|---|---|\n| /useCases/0/%s/0 | deferred(slice-2) | later |\n' $AC >> "$L"
o="$(bash "$TK/bin/coverage-check.sh" "$B" "$L")"; has "E2 two exact claims of one criterion: DOUBLE-CLAIMED 1" "$o" "DOUBLE-CLAIMED:1"
proj eng2; claim_exact; bash "$TK/bin/plan-render.sh" "$P" --adopt --no-briefs > /dev/null 2>&1
L="$P/architecture/modules/MasterData/coverage-ledger/F001-master-data.md"
printf '\n| pointer | category | reason |\n|---|---|---|\n| /useCases/0/%s/* (2) | deferred(slice-2) | later |\n' $AC >> "$L"
o="$(bash "$TK/bin/coverage-check.sh" "$B" "$L")"; has "E3 one exact claim and two wildcards: both criteria DOUBLE-CLAIMED" "$o" "DOUBLE-CLAIMED:2"

proj eng3; B="$P/analysis/idea/knowledge-base/brd/F001-master-data.brd.json"; jq '.useCases[0].postconditions = ["Stored"]' "$B" > "$WORK/b" && cp "$WORK/b" "$B"
L="$WORK/pc-ledger.md"
printf '| pointer | kind | a | n | b | t | status |\n|---|---|---|---|---|---|---|\n| `/useCases/0/*` | x | x | 1 | r | T | built |\n| `/useCases/0/%s/0` | leaf | x | 1 | r | T | built |\n' $PC > "$L"
o="$(bash "$TK/bin/coverage-check.sh" "$B" "$L")"; has "E4 a postcondition claimed exactly beside its wildcard: no double claim" "$o" "DOUBLE-CLAIMED:0"

echo "== G, S: gate-check.sh Stage 5, --waive and sync-project.sh =="
proj gate; cp -R "$P" "$WORK/gate2"
( bash "$GATE" "$P" 5 > "$WORK/g1" 2>&1; echo "rc=$?" >> "$WORK/g1" ) &
( P="$WORK/gate2"; for x in useCases/0/$AC/0 useCases/0/$AC/1 useCases/1; do bash "$GATE" "$P" --waive "acceptance/F001/$x" --reason "owner: phase 2" >> "$WORK/g2" 2>&1; done
  bash "$GATE" "$P" 5 > "$WORK/g3" 2>&1; echo "rc=$?" >> "$WORK/g3" ) &
sync_case() { bash "$TK/bin/sync-project.sh" "$WORK/$1" </dev/null > "$WORK/$1.out" 2>&1; }
for c in s-open s-past s-closed s-noclaims s-crlf s-synced s-syncadv s-synccl; do proj $c; sed -i.bak '/^Acceptance claims/d' "$P/PROJECT.md"; done
printf 'Adopted at stage: 6 — live\n' >> "$WORK/s-past/PROJECT.md"
mkdir "$WORK/s-closed/tests"; printf '{"t":"x","module_run":"MasterData","not_run":[]}\n' > "$WORK/s-closed/tests/results.jsonl"
sed -i.bak '/claims:/d; /^  F00/d' "$WORK/s-noclaims/architecture/build-plan.md"
awk '{ printf "%s\r\n", $0 }' "$WORK/s-open/architecture/build-plan.md" > "$WORK/s-crlf/architecture/build-plan.md"
printf 'Acceptance claims: bound\n' >> "$WORK/s-synced/PROJECT.md"; printf 'Acceptance claims: advisory — live\n' >> "$WORK/s-syncadv/PROJECT.md"
printf 'Acceptance claims: bound — closed before this rule: Old\n' >> "$WORK/s-synccl/PROJECT.md"
mkdir "$WORK/s-synccl/tests"; cp "$WORK/s-closed/tests/results.jsonl" "$WORK/s-synccl/tests/"
for c in s-open s-past s-closed s-noclaims s-crlf s-synced s-syncadv s-synccl; do sync_case $c & done
wait
o="$(grep '^Stage 5' "$WORK/g1")"; has "G1 Stage 5 FAILs on a built module" "$o" "FAIL"; has "G2 ... and names the criteria" "$o" "3 of 25 acceptance criteria not claimed one by one"
has "G3 ... exit 1" "$(tail -1 "$WORK/g1")" "rc=1"
has "G4 --waive takes a pointer" "$(cat "$WORK/g2")" "Waived obligation acceptance/F001/useCases/0/$AC/0: owner: phase 2"
hasnt "G5 waived: the acceptance finding is gone from Stage 5" "$(grep '^Stage 5' "$WORK/g3")" "acceptance criteria"
line() { grep '^Acceptance claims:' "$WORK/$1/PROJECT.md"; }
[ "$(line s-open)" = "Acceptance claims: bound" ] && ok "S1 an open project: bound" || bad "S1" "$(line s-open)"
has "S2 past Stage 5: advisory" "$(line s-past)" "advisory — at stage 6"
[ "$(line s-closed)" = "Acceptance claims: bound — closed before this rule: MasterData" ] && ok "S3 a module with a close run is named" || bad "S3" "$(line s-closed)"
has "S4 a plan with no claims: at all: advisory" "$(line s-noclaims)" "advisory — the build plan has no"
[ "$(line s-crlf)" = "Acceptance claims: bound" ] && ok "S6 a CR LF plan with claims: bound" || bad "S6" "$(line s-crlf)"
sync_case s-closed; [ "$(line s-closed | wc -l | tr -d ' ')" = 1 ] && ok "S5 a second sync adds nothing" || bad "S5" "$(line s-closed)"

pline() { grep '^Postcondition claims:' "$WORK/$1/PROJECT.md"; }
is() { [ "$2" = "$3" ] && ok "$1" || bad "$1: wanted '$3'" "$2"; }
is "S7 the postcondition line, open project: bound" "$(pline s-open)" "Postcondition claims: bound"
is "S8 synced for acceptance before: it gets its own line" "$(pline s-synced)" "Postcondition claims: bound"
is "S9 ... with the closed modules of both the first line and the runs" "$(pline s-synccl)" "Postcondition claims: bound — closed before this rule: MasterData, Old"
is "S10 ... and the first line is left alone" "$(line s-synccl)" "Acceptance claims: bound — closed before this rule: Old"
has "S11 an advisory acceptance line carries over" "$(pline s-syncadv)" "advisory — as the Acceptance claims: line"
has "S12 past Stage 5: advisory" "$(pline s-past)" "advisory — at stage 6"
is "S13 a second sync adds nothing" "$(pline s-closed | wc -l | tr -d ' ')" 1

echo "passed $PASS, failed $FAIL"
[ "$FAIL" -eq 0 ]
