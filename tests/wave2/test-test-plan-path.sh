#!/usr/bin/env bash
# Usage: bash tests/wave2/test-test-plan-path.sh [path-to-gate-check.sh]
#
# One test plan, one path (bin/lib/test-plan.sh): docs/progress/TEST-PLAN.md. The artifact row, the journeys obligation, the
# Stage 6 proof, plan-render.sh and journeys-run.js each find it there; a plan with test rows at an old path
# (architecture/test-plan.md, docs/test-plan.md) is still read by all five, with a NOTE, so no project turns PENDING after
# a sync. Each case runs on both layouts: App.mpr at the root and under app/.
# Golden input is CAPTURED: fixtures/journeys-module-map, module-close, merged-brief, plan-render (their CAPTURE.md).
set -uo pipefail
TK="$(cd "$(dirname "$0")/../.." && pwd)"
case "${1:-}" in */bin/gate-check.sh|bin/gate-check.sh) TK="$(cd "$(dirname "$1")/.." && pwd)" ;; esac
FX="$(cd "$(dirname "$0")" && pwd)/fixtures"; JM="$FX/journeys-module-map"; MC="$FX/module-close"
export MXTK_LEAKGUARD_DENYFILE=/dev/null
WORK="$(mktemp -d "${TMPDIR:-/tmp}/test-plan-path.XXXXXX")"; trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2" | head -8; }
has() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (wanted: $3)" "$2" ;; esac; }
hasnt() { case "$2" in *"$3"*) bad "$1 (not wanted: $3)" "$2" ;; *) ok "$1" ;; esac; }
NEW=docs/progress/TEST-PLAN.md
mk() {  # mk <name> <dir of the .mpr> <plan path|-> [<plan file>] → a project with the captured module-close run
  local p="$WORK/$1"; mkdir -p "$p/$2" "$p/tests" "$p/docs/progress" "$p/architecture/modules/Desk"; : > "$p/$2/App.mpr"
  printf '# Project\n\nEntry mode: requirements-driven\n' > "$p/PROJECT.md"
  cp "$MC/close-full.results.jsonl" "$p/tests/results.jsonl"
  [ "$3" = - ] || { mkdir -p "$(dirname "$p/$3")"; cp "${4:-$MC/TEST-PLAN.md}" "$p/$3"; }
  printf '%s' "$p"
}
art() { bash "$TK/bin/lib/artifact-check.sh" "$1" 2>/dev/null | grep "^Artifact $2 "; }
ob()  { bash "$TK/bin/lib/obligation-check.sh" "$1" 2>/dev/null | grep '^Obligation journeys'; }
eval "$(sed -n '/^stage6_proof_check() {/,/^}/p' "$TK/bin/gate-check.sh")"   # the gate's own reader, called as the gate calls it
s6()  { TOOLKIT_DIR="$TK" PROJECT_DIR="$1" REGISTER="$1/PROJECT.md"; printf 'pre-judge: works 1 of 1, ui 1 of 1, testing 1 of 1, 0 P1, commit %s\n' "$2" > "$1/docs/progress/STAGE6-CLOSE.md"
        printf 'Rubric vs spec: 6 of 6 aspects compared, 0 conflicts\n' >> "$1/PROJECT.md"; stage6_proof_check "$1/docs/progress/STAGE6-CLOSE.md" prejudge; }
commit() { git -C "$1" init -q; git -C "$1" add -A; git -C "$1" -c user.name=t -c user.email=t@t commit -qm x; git -C "$1" rev-parse HEAD; }

i=0
for app in . app; do for at in "$NEW" architecture/test-plan.md docs/test-plan.md; do
  i=$((i+1)); echo "== plan at $at, .mpr in $app =="; p="$(mk "p $i" "$app" "$at")"
  A="$(art "$p" test-plan-ids)"; has "artifact row: PRESENT there" "$A" "PRESENT — $p/$at"
  if [ "$at" = "$NEW" ]; then hasnt "no NOTE on the right path" "$A" NOTE; else has "NOTE names the path to move it to" "$A" "move it to $NEW"; fi
  has "the Stage 4 opt-in row is the same file" "$(art "$p" test-plan)" "PRESENT — $p/$at"
  has "journeys obligation maps the module through it" "$(ob "$p")" "PASS — 1 of 1"
  S="$(s6 "$p" "$(commit "$p")")"; hasnt "Stage 6 proof counts its suites" "$S" "no test suite to count"; has "by the plan's kinds" "$S" "restart 1/1"
done; done

echo "== both files: the new path wins, no NOTE =="
p="$(mk both . "$NEW")"; mkdir -p "$p/architecture"; sed 's/| Desk/| Elsewhere/' "$MC/TEST-PLAN.md" > "$p/architecture/test-plan.md"
A="$(art "$p" test-plan-ids)"; has "artifact row" "$A" "$p/$NEW"; hasnt "quiet" "$A" NOTE; has "obligation" "$(ob "$p")" "PASS — 1 of 1"

echo "== an empty file at the new path is a FAULT, not a plan =="
for old in - architecture/test-plan.md; do
  p="$(mk "empty $(basename "$old")" . "$old")"; : > "$p/$NEW"; printf 'Adopted at stage: 5\n' >> "$p/PROJECT.md"
  has "empty TEST-PLAN.md, plan at old path: $old" "$(art "$p" test-plan-ids)" "FAULT — $p/$NEW exists but is EMPTY"
done

echo "== prose at an old path is not the plan Stage 5 owes =="
printf '# Test plan\n\nWe will test the approval journey.\n\n| Risk | Answer |\n|---|---|\n| Id mix-up | review |\n' > "$WORK/prose.md"
p="$(mk prose . architecture/test-plan.md "$WORK/prose.md")"; mkdir -p "$p/design/ui-reviews"; echo x > "$p/design/ui-reviews/ui-review-2026-12-23.html"
has "test-plan-ids stays owed" "$(art "$p" test-plan-ids)" "PENDING — owed at stage 5"
has "the opt-in row still counts the prose" "$(art "$p" test-plan)" "PRESENT"
has "journeys: no plan" "$(ob "$p")" "no docs/progress/TEST-PLAN.md to map tests"

echo "== no plan, and a Stage 4 plan =="
p="$(mk none . -)"; has "no plan: the obligation says so" "$(ob "$p")" "no docs/progress/TEST-PLAN.md"
p="$(mk s4 . "$NEW")"; rm "$p/tests/results.jsonl"; cp "$FX/merged-brief/build-plan.md" "$p/architecture/build-plan.md"
has "a plan written at Stage 4 does not make Stage 5 owed" "$(art "$p" ui-reviews)" "stage 5 not begun"

echo "== the trace table (docs/trace.md): asked for at Stage 6, and no position evidence =="
p="$(mk trace . "$NEW")"; rm "$p/tests/results.jsonl"; has "Stage 6 not begun: quiet" "$(art "$p" trace)" "PENDING — stage 6 not begun"
echo '| UC-01 | - | T-01 | - | done |' > "$p/docs/trace.md"; has "there: PRESENT" "$(art "$p" trace)" "PRESENT — $p/docs/trace.md"
has "it does not make the other Stage 6 rows owed" "$(art "$p" stage6-close)" "stage 6 not begun"
has "the integrity plan is on demand: not owed" "$(art "$p" integrity-plan | grep -c "PENDING")" "0"
rm "$p/docs/trace.md"; echo 'final-unhappy: x' > "$p/docs/progress/STAGE6-CLOSE.md"; has "Stage 6 begun, no table: owed, report-only" "$(art "$p" trace)" "PENDING — owed at stage 6"

echo "== the light plan (docs/light-plan.md): small-app mode only, report-only, no position evidence =="
lp() { local p="$WORK/lp-$1"; mkdir -p "$p/docs" "$p/design/wireframes"; printf '# Project\n\n%b' "$2" > "$p/PROJECT.md"; printf '%s' "$p"; }
p="$(lp poc 'Build type: poc\nEntry mode: poc\n')"; has "small-app mode, design not begun: quiet" "$(art "$p" light-plan)" "PENDING — stage 3 not begun"
echo '<html>' > "$p/design/wireframes/Home.html"; has "wireframes there, no plan: owed, report-only" "$(art "$p" light-plan)" "[report-only]"
echo '| 1 | Home | UC-01 |' > "$p/docs/light-plan.md"; has "there: PRESENT" "$(art "$p" light-plan)" "PRESENT — $p/docs/light-plan.md"
rm "$p/design/wireframes/Home.html"; has "it does not make the other Stage 3 rows owed" "$(art "$p" blueprint-md)" "stage 3 not begun"
for reg in 'Build type: poc (small app)\n' 'Entry mode: poc\n' 'Entry mode: requirements-driven\nBuild type: poc\n'; do has "small-app mode: $reg" "$(art "$(lp "y$((i=i+1))" "$reg")" light-plan)" "PENDING"; done
for reg in 'Entry mode: requirements-driven\n' 'Build type: full\n' '' 'Entry mode: poc\nBuild type: full\n' 'Build type: poc -> full (CR-01)\n' 'Build type: small-app\n'; do
  has "not small-app mode: ${reg:-no lines}" "$(art "$(lp "n$((i=i+1))" "$reg")" light-plan)" "N/A — not owed (small-app mode only)"; done
CO() { bash -c '. "$1/bin/lib/artifact-check.sh"; . "$1/bin/lib/closeout.sh"; mxtk_closeout_report "$2" 3' _ "$TK" "$1" 2>&1; }
hasnt "a full build's Stage 3 close-out does not list it" "$(CO "$(lp co 'Entry mode: requirements-driven\n')")" "light-plan"
hasnt "nor with no Entry mode line" "$(CO "$(lp co2 '')")" "light-plan"

echo "== CRLF =="
p="$(mk crlf . -)"; awk '{printf "%s\r\n", $0}' "$MC/TEST-PLAN.md" > "$p/architecture/test-plan.md"
has "a plan saved on Windows is found at the old path" "$(art "$p" test-plan-ids)" "PRESENT — $p/architecture/test-plan.md"

echo "== plan-render.sh writes its stubs into the plan that is there =="
p="$WORK/render"; mkdir -p "$p/docs" "$p/analysis/idea/knowledge-base/brd"; cp -R "$FX/plan-render/single-brd/architecture" "$p/"
cp "$FX"/plan-render/single-brd/brd/*.brd.json "$p/analysis/idea/knowledge-base/brd/"; cp "$FX/plan-render/single-brd/$NEW" "$p/docs/test-plan.md"
out="$(bash "$TK/bin/plan-render.sh" "$p" 2>&1)"
[ ! -e "$p/$NEW" ] && grep -q 'plan-render:test-stubs BEGIN' "$p/docs/test-plan.md" && ok "no second plan beside it" || bad "second plan, or no stubs" "$out"
has "with a NOTE" "$out" "old path docs/test-plan.md"

if command -v node >/dev/null 2>&1; then
  echo "== journeys-run.js --module =="
  export PLAYWRIGHT_PATH="$FX/parallel-journeys/playwright-stub.js" MENDIX_MCP_URL="http://127.0.0.1:9/mcp" DEMO_PW=fixture-only LOGIN_RETRY_MS=1 SEAT_WAIT_MS=300 STUB_LOG="$WORK/stub.log"
  for at in "$NEW" architecture/test-plan.md; do
    p="$(mk "run $(basename "$at")" app -)"; mkdir -p "$(dirname "$p/$at")"; rm "$p/tests/results.jsonl"
    cp "$TK/project-bin/journeys-lib.js" "$p/tests/lib.js"; cp "$FX/parallel-journeys/journeys.js" "$p/tests/journeys.js"
    printf '{ "admin": "demo_admin", "staff": "demo_staff", "partner": "demo_partner" }\n' > "$p/tests/users.json"
    printf '| Id | Module | Kind | Run |\n|---|---|---|---|\n| T-01 | Desk | journey | |\n| P-01 | Desk | restart | `true` |\n' > "$p/$at"
    out="$(cd "$p" && JOURNEYS_ROOT="$p" node "$TK/project-bin/journeys-run.js" --no-restore --lanes 1 --module Desk 2>&1)"
    has "$at: 2 of 2 planned proofs" "$out" "module-close Desk: 2 of 2 planned proofs ran"
    if [ "$at" = "$NEW" ]; then hasnt "no NOTE" "$out" "old path"; else has "NOTE" "$out" "old path architecture/test-plan.md"; fi
  done
else echo "SKIP journeys-run: no node"; fi

echo "passed $PASS, failed $FAIL"; [ "$FAIL" -eq 0 ]
