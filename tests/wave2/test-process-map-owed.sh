#!/bin/bash
# test-process-map-owed.sh — the process map is required at Stages 2 and 3 for migration and
# requirements-driven projects: absent is PENDING (exit 3) with the command and the waiver line, a stale
# one still FAILs, and nobody else gets a new red.
#
# WHY (2026-12-23): it was opt-in, and a requirements-driven field build reached Stage 6 without one.
# Golden input: tests/wave2/fixtures/process-map/ (upstream's order approval app: one BRD, four
# wireframes, an 8-step model). The maps are drawn by the real brd-report.sh and process-map.js.
#
# Usage: bash tests/wave2/test-process-map-owed.sh [path-to-gate-check.sh]
set -u
TOOLKIT="$(cd "$(dirname "$0")/../.." && pwd)"
GATE="${1:-$TOOLKIT/bin/gate-check.sh}"
FIX="$TOOLKIT/tests/wave2/fixtures/process-map"
export MXTK_NO_FETCH=1 MXTK_NO_GUIDE=1 MXTK_NO_REPORT_OPEN=1 MXTK_GATE_CACHE_TTL_MIN=0
command -v node >/dev/null 2>&1 || { echo "SKIP: node not on PATH"; exit 0; }
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
ok()    { echo "  ok   $1"; }
bad()   { echo "  FAIL $1 :: ${2:-}"; }
has()   { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1" "missing '$3' in: $(printf '%s' "$2" | head -c 500)" ;; esac; }
hasnt() { case "$2" in *"$3"*) bad "$1" "unexpected '$3'" ;; *) ok "$1" ;; esac; }
is()    { [ "$2" = "$3" ] && ok "$1" || bad "$1" "expected '$3', got '$2'"; }
gate()  { OUT="$(bash "$GATE" --no-html "$P" ${1:-} 2>&1)"; RC=$?; }
line()  { printf '%s\n' "$OUT" | grep -m1 "^Stage $1 (" | sed 's/ · Surface [^—]*—/ —/'; }
arts()  { printf '%s\n' "$OUT" | grep '^Artifact process-map '; }

jedit() { node -e 'const fs=require("fs"),f=process.argv[1],j=JSON.parse(fs.readFileSync(f,"utf8"));'"$2"';fs.writeFileSync(f,JSON.stringify(j,null,2))' "$1"; }

# proj <name> <layout: root|app> <register lines> — everything Stages 2 and 3 ask for, except the map.
proj() {
  P="$TMP/$1"; mkdir -p "$P/analysis/knowledge-base/reports" "$P/architecture" "$P/design" "$P/app"
  cp -R "$FIX/brd" "$P/analysis/knowledge-base/brd"; cp -R "$FIX/design/wireframes" "$FIX/design/ds.css" "$P/design/"
  jedit "$P/analysis/knowledge-base/brd/F001-orders.brd.json" 'j.modules=["Orders"]; j.useCases.forEach(u=>{u.mainFlow=["Do it"]; u.acceptanceCriteria=["It is done"]}); j.openQuestions.forEach(q=>{q.status="ANSWERED"; q.answer="Yes."})'
  if [ "$2" = app ]; then : > "$P/app/App.mpr"; else rmdir "$P/app"; : > "$P/App.mpr"; fi
  printf '# Validation\n\n## Stop condition\n\nClean\n' > "$P/analysis/knowledge-base/reports/validation-report.md"
  printf '# fit-gap\nrow\n' > "$P/architecture/fit-gap.md"; printf '# bp\n' > "$P/architecture/blueprint.md"
  printf '<html><link rel="stylesheet" href="ds.css"></html>\n' > "$P/design/design-system.html"
  printf '<html></html>\n' > "$P/architecture/blueprint.html"
  { printf '# Register\n\n%s\n\n## Current stage\n\n**Stage P — Kickoff**, in progress.\n\n' "$3"
    sed -n '/^## Decisions/,$p' "$FIX/PROJECT.md"; } > "$P/PROJECT.md"
}
model() { cp "$FIX/design/process-model.json" "$FIX/design/question-anchors.json" "$P/design/"; jedit "$P/design/process-model.json" 'delete j.brdDirs'; }
RD="Entry mode: requirements-driven"

layout() { L="$1"
  echo "== .mpr layout: $L =="
  proj "full-$L" "$L" "$RD"
  gate 2; has "no model: Stage 2 PENDING" "$(line 2)" "PENDING"
  is "exit 3, not a failure" "$RC" 3
  has "names the skill step" "$(line 2)" "skills/process-map.md Steps 1-3"
  has "names the waiver line" "$(line 2)" 'Waived artifact process-map: <reason>'
  hasnt "does not advise waiving the whole stage" "$OUT" "--waive 2 "
  gate 3; has "no model: Stage 3 PENDING" "$(line 3)" "PENDING — process map owed: no design/process-model.json"
  is "exit 3" "$RC" 3
  model
  gate 2; has "model, page not re-rendered: still PENDING" "$(line 2)" "run bin/brd-report.sh"
  bash "$TOOLKIT/bin/brd-report.sh" "$P" --quiet >/dev/null 2>&1
  has "brd-report.sh drew the map" "$(grep -o '<iframe id="pm-frame"' "$P/analysis/brd-report.html")" "pm-frame"
  gate 2; has "drawn map: Stage 2 PASS" "$(line 2)" "PASS"
  gate 3; has "model, no full map: Stage 3 PENDING, not FAIL" "$(line 3)" "PENDING — process map owed: design/process-model.json exists"
  B="$(node "$TOOLKIT/project-bin/process-map.js" build --project "$P" 2>&1)"; is "process-map.js build exits 0" "$?" 0
  H="$(cat "$P/design/process-map.html" 2>/dev/null)"
  has "html holds the process" "$H" "Order approval: submit, approve or reject, notify"
  has "html holds the wireframe" "$H" "Approve order"
  is "html holds all 8 steps" "$(printf '%s' "$H" | node -e 'const m=require("fs").readFileSync(0,"utf8").match(/\nvar D = (.*);\n/);console.log(JSON.parse(m[1]).processes[0].steps.length)')" 8
  gate 3; has "full map: Stage 3 PASS" "$(line 3)" "PASS"
  is "both rows PRESENT" "$(arts | grep -c PRESENT)" 2
  touch -t 203001010000 "$P/design/process-model.json"
  gate 3; has "stale map still FAILs" "$(line 3)" "FAIL — design/process-map.html is older than process-model.json"
}

broken() {
echo "== a model that does not build is not a drawn map =="
proj broken root "$RD"; echo '{"schema":"process-model/1"}' > "$P/design/process-model.json"
bash "$TOOLKIT/bin/brd-report.sh" "$P" --quiet >/dev/null 2>&1
gate 2; has "Stage 2 PENDING" "$(line 2)" "does not show its map"
jedit "$P/analysis/knowledge-base/brd/F001-orders.brd.json" 'j.openQuestions[0].status="UNRAISED"'
gate 2; is "an unraised question still blocks (exit 1)" "$RC" 1; has "and is not hidden by the map" "$OUT" "Gate BLOCKED: 1 question"
}

unsigned() {
echo "== an unsigned Stage 3 stays a FAIL, and says the map is owed too =="
proj unsigned root "$RD"; sed -i.bak 's/CONFIRMED/RAISED/' "$P/PROJECT.md"
gate 3; has "still FAIL" "$(line 3)" "FAIL"; has "names the map" "$(line 3)" "also process map owed"
rm "$P/architecture/fit-gap.md"
gate 3; has "other files missing too: the PENDING line names the map as well" "$(line 3)" "missing: architecture/fit-gap.md"; has "with the map" "$(line 3)" "also process map owed"
}

waived() {
echo "== waived once, both stages =="
proj waived root "$RD"
bash "$GATE" --waive artifact/process-map --reason "one-screen app" "$P" >/dev/null 2>&1
has "register line written" "$(cat "$P/PROJECT.md")" "Waived artifact process-map: one-screen app"
gate; has "Stage 2 PASS" "$(line 2)" "PASS"; has "Stage 3 PASS" "$(line 3)" "PASS"
is "both artifact rows WAIVED" "$(arts | grep -c 'WAIVED — one-screen app')" 2
}

adopted() {
echo "== adopted above the stages: ADOPTED rows, no new verdict =="
proj adopted root "$RD
Adopted at stage: 5 — build underway"
gate; is "both rows ADOPTED" "$(arts | grep -c ADOPTED)" 2
hasnt "no stage says the map is owed" "$(line 2)$(line 3)" "process map owed"
}

modes() {
echo "== who else is exempt, and who is not =="
proj exist root "Entry mode: existing-app-change"
gate; hasnt "existing-app-change: not owed" "$(line 2)$(line 3)" "process map owed"
has "row says N/A" "$(arts)" "N/A"
proj poc root "$RD
Build type: poc"
gate; hasnt "poc: not owed" "$(line 2)$(line 3)" "process map owed"
proj noreason root "$RD
Waived stage 2:"
gate; hasnt "a reasonless stage waiver does not become a new FAIL" "$(line 2)" "FAIL"
proj mig root "Entry mode: migration"
gate; has "migration: owed" "$(line 2)" "process map owed"
proj gf root "Entry mode: greenfield"
gate; has "unsynced greenfield: owed, as every other row" "$(line 2)" "process map owed"
}

position() {
echo "== position: a project whose plan exists is not sent back to Stage 2 =="
proj built root "$RD
Waived stage P: x
Waived stage 0: x
Waived stage 1: x
Waived stage 4: plan kept elsewhere"
OUT="$(bash "$GATE" --html "$P" 2>&1)"; CUR="$(grep '^\*\*' "$P/PROJECT.md" | head -1)"
hasnt "Current stage is not 2" "$CUR" "**Stage 2"
has "and the line names the debt" "$CUR" "process map owed: 2, 3"
hasnt "2 is not listed as passed" "${CUR%% · *}" "1, 2"
proj early root "$RD
Waived stage P: x
Waived stage 0: x
Waived stage 1: x"
OUT="$(bash "$GATE" --html "$P" 2>&1)"
has "before the plan, Stage 2 is the position" "$(grep '^\*\*' "$P/PROJECT.md" | head -1)" "**Stage 2"
has "Next up names the map" "$OUT" "Next up: Stage 2 (Requirements"
}

manual() {
echo "== Stage 3 MANUAL (an approval to confirm): the debt is still named, and holds a release candidate =="
local r="" s D="$TOOLKIT/tests/wave2/fixtures/ds-floor/purchase-requests.ds.css"
for s in P 0 1 2 4 5; do r="$r
Waived stage $s: x"; done
for s in $(awk -F'\t' '!/^#/ && NF>=9 && $1!="obligation" {print $1}' "$TOOLKIT/bin/lib/obligations.tsv"); do r="$r
Waived obligation $s: x"; done
proj manual root "$RD
Interview mode: auto$r"
sed -i.bak 's/^| 3 | Module structure.*/| 3 | One module, Orders | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-23T10:00Z |/' "$P/PROJECT.md"
jedit "$P/analysis/knowledge-base/brd/F001-orders.brd.json" 'j.useCases=[{id:"UC16",title:"Manager approves a leave request",actors:["Manager"],mainFlow:["Do it"],acceptanceCriteria:["It is done"]}]'
cp "$D" "$P/design/ds.css"; rm "$P/design/wireframes/"*
printf '<html><div class="wf-contract">\n  <p>Page parameter: none — list page</p>\n  <p>Reached from: menu</p>\n</div></html>\n' > "$P/design/wireframes/Leave_Overview.html"
printf '# Interaction model\n\n## Role homes\n\n| Role | Home page |\n|---|---|\n| Manager | `Leave_Overview` |\n\n## Inboxes\n\n| Task | Role |\n|---|---|\n' > "$P/design/interaction-model.md"
mkdir -p "$P/ui-reviews"; echo x > "$P/test-report.html"; echo x > "$P/ui-reviews/ui-review-2026-12-23.html"
OUT="$(bash "$GATE" --html "$P" 2>&1)"; CUR="$(grep '^\*\*' "$P/PROJECT.md" | head -1)"
has "Stage 3 is MANUAL" "$(line 3)" "MANUAL — interaction model"; has "its line names the map" "$(line 3)" "process map owed"
has "Current stage: manual and owed" "$CUR" "manual: 3, 5"; has "the debt" "$CUR" "process map owed: 3"
has "auto mode: not a candidate" "$OUT" "NOT A RELEASE CANDIDATE — the process map is still owed (Stage 3 "
hasnt "no candidate line" "$OUT" "Stage 6: RELEASE CANDIDATE"
echo "Waived artifact process-map: x" >> "$P/PROJECT.md"; gate
has "control: map excused, the same project is a candidate" "$OUT" "Stage 6: RELEASE CANDIDATE"
}

# Each section has its own projects, so they run side by side (at most five at a time); the output keeps their order.
run() { "$@" > "$TMP/out.$1.${2:-}" 2>&1 & }
run layout root; run layout app; run broken; run unsigned; wait
run waived; run adopted; run modes; run position; run manual; wait
cat "$TMP"/out.*; PASS="$(cat "$TMP"/out.* | grep -c '^  ok ')"; FAIL="$(cat "$TMP"/out.* | grep -c '^  FAIL ')"
# A section that died early prints fewer lines, never a FAIL: the count is part of the check.
[ $((PASS+FAIL)) -eq 67 ] || { FAIL=$((FAIL+1)); echo "  FAIL ran $((PASS+FAIL-1)) checks, expected 67"; }
printf '\n%s: %d ok, %d FAIL\n' "$(basename "$0")" "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
