#!/usr/bin/env bash
# Usage: bash test-field-build2-gates.sh [path-to-gate-check.sh]
#
# Findings of field run build2 (Mendix CLI 11.16.1, Linux x64, 2026-11-26), replayed on the files that run
# captured (fixtures/field-build2/: GATE-LOG.tsv, LINT-LOG.tsv, results.jsonl, STAGE6-CLOSE.md, build-plan.md
# (final), build-plan-stage4.md (the plan as Stage 4 passed it, from the run's first commit), PROJECT.md (the
# run's register, two local-path lines replaced by <toolkit-path>/<engine-path>), intake-q1.md and
# intake-q1-build1.md (question 1 of both builds' intake.md, verbatim)). bin/status.sh, bin/lib/entry-mode.sh and
# project-bin/progress-report.py are found beside the subject. Cases:
#   F2-3   Stage 4 passed a plan with no State column; Stage 5 then read the Depends-on cell as State
#   F2-15  an un-filed report blocked Stage 5 (exit 1) under a line that said PASS
#   F2-1   the auto-mode Stage 4 row format was only in the code; the FAIL now carries a pasteable row
#   F2-18  the unattended ending: Stage 6 leads with AWAITING CONFIRMATION, underlying check PASS, exit 1;
#          a lint run after the final suite (10:40:07, model last written 10:35:29) no longer makes it stale
#   F2-14  design-reaches-app is N/A with Stage 3 adopted and no design system on disk
#   entry  the entry mode both builds recorded (a Decisions row; build1's "default taken:" intake answer)
#   F2-17  status.sh's context-pack WATCH says a lead building alone needs none
#   section progress-report.py resolves the "<file>#<Heading>" artifact path form
set -uo pipefail
SUT="${1:-}"
[ -z "$SUT" ] && SUT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/gate-check.sh"
[ -f "$SUT" ] || { echo "SKIP: subject not found at $SUT"; echo "SCORE: 0/0 nothing to test"; exit 0; }
TK="$(cd "$(dirname "$SUT")/.." && pwd)"
. "$TK/bin/lib/portable.sh"
PY="$(resolve_py 2>/dev/null)" || { echo "SKIP: no Python 3 (the gate needs it)"; echo "SCORE: 0/0 nothing to test"; exit 0; }
command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not installed (the open-questions collector needs it)"; echo "SCORE: 0/0 nothing to test"; exit 0; }
CAP="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/field-build2"
export TZ=UTC   # mendix-gate.sh wrote local time on a UTC machine
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && echo "         got: $2"; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/field-build2.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

# mk <name>: the build2 project at its final state. The model is dated as in the field: app/Requisitions.mpr and
# its newest unit last written 2026-11-26 10:35:29 (restore after break c). The review page is CLEAN.
mk() {
  local d="$WORK/$1"
  mkdir -p "$d/bin" "$d/docs/progress" "$d/tests" "$d/architecture/modules/Requisitions" "$d/design/ui-reviews" \
           "$d/scripts" "$d/app/mprcontents/84/77"
  : > "$d/bin/mendix-gate.sh"
  cp "$CAP/PROJECT.md" "$d/PROJECT.md"
  printf 'Waived obligation look/Requisitions: fixture, the LOOK proof is not what these cases test\nWaived obligation sweep/Requisitions: fixture\nWaived obligation final-look: fixture\n' >> "$d/PROJECT.md"
  cp "$CAP/GATE-LOG.tsv" "$CAP/LINT-LOG.tsv" "$CAP/STAGE6-CLOSE.md" "$d/docs/progress/"
  cp "$CAP/results.jsonl" "$d/tests/results.jsonl"
  cp "$CAP/build-plan.md" "$d/architecture/build-plan.md"
  printf '# Module brief — Requisitions\n' > "$d/architecture/modules/Requisitions/module-brief.md"
  printf 'Skeleton proof: 2 of 2 steps PASS\n' > "$d/docs/skeleton-proof.md"
  echo '<p>Requisitions review: 4 of 4 pages looked at, 0 open defects</p>' > "$d/design/ui-reviews/ui-review-Requisitions.html"
  touch -t 202611261041 "$d/design/ui-reviews/ui-review-Requisitions.html"
  : > "$d/app/Requisitions.mpr"; : > "$d/app/mprcontents/84/77/unit.mxunit"
  touch -d '2026-11-26 10:35:29' "$d/app/Requisitions.mpr" "$d/app/mprcontents/84/77/unit.mxunit" 2>/dev/null \
    || touch -t 202611261035.29 "$d/app/Requisitions.mpr" "$d/app/mprcontents/84/77/unit.mxunit"
  echo "$d"
}
line() { printf '%s\n' "$1" | grep -m1 "^Stage $2 "; }

echo "== F2-3: the State column Stage 5 reads is the one Stage 4 requires =="
d="$(mk f23)"; cp "$CAP/build-plan-stage4.md" "$d/architecture/build-plan.md"
out="$(bash "$SUT" --no-html "$d" 4 2>&1)"; RC=$?
case "$RC:$(line "$out" 4)" in
  1:*FAIL*"build-plan.md has no State column"*'| # | Kind | Script / command | What | Depends on |'*'append " State |"'*) ok "Stage 4 FAILs the captured plan with no State column and says what to add (was PASS)" ;;
  *) bad "Stage 4 should refuse a plan with no State column" "rc=$RC $(line "$out" 4)" ;;
esac
out="$(bash "$SUT" --no-html "$d" 5 2>&1)"; RC=$?
l="$(line "$out" 5)"
if [ "$RC" -eq 3 ] && printf '%s' "$l" | grep -q 'has no State column, so no BUILD row can be read as done (9 of 9' \
   && ! printf '%s' "$l" | grep -q "not done in the plan's State cell"; then
  ok "Stage 5 says the plan has no State column, not '9 of 9 not done in the State cell'"
else bad "Stage 5 on the plan with no State column" "rc=$RC $l"; fi
d="$(mk f23b)"
out="$(bash "$SUT" --no-html "$d" 4 2>&1)"; RC=$?
case "$RC:$(line "$out" 4)" in 0:*PASS*"ASSUMED by auto-mode"*) ok "the final plan (State column added by the run) passes Stage 4" ;; *) bad "final plan Stage 4" "rc=$RC $(line "$out" 4)" ;; esac
out="$(bash "$SUT" --no-html "$d" 5 2>&1)"; RC=$?
case "$RC:$(line "$out" 5)" in 0:*"PASS"*"11 of 11 BUILD row(s) done"*"1 of 1 module close build(s) PASS"*) ok "Stage 5 PASS as the run printed: 11 of 11 BUILD rows, 1 of 1 module close" ;; *) bad "final Stage 5" "rc=$RC $(line "$out" 5)" ;; esac
# State is found by its header, not by position: a Notes column after State changes nothing.
d="$(mk f23c)"; "$PY" -I - "$d/architecture/build-plan.md" <<'EOF'
import sys
p = sys.argv[1]; out = []
for ln in open(p, encoding="utf-8").read().splitlines():
    if ln.startswith("| #"): ln += " Notes |"
    elif ln.startswith("|---"): ln += "---|"
    elif ln.startswith("| ") and ln.count("|") == 7: ln += " n |"
    out.append(ln)
open(p, "w", encoding="utf-8").write("\n".join(out) + "\n")
EOF
out="$(bash "$SUT" --no-html "$d" 5 2>&1)"; RC=$?
case "$RC:$(line "$out" 5)" in 0:*"11 of 11 BUILD row(s) done"*) ok "a column after State: Stage 5 still reads State by its header" ;; *) bad "State by header" "rc=$RC $(line "$out" 5)" ;; esac
if [ -f "$TK/bin/status.sh" ]; then
  l="$(bash "$TK/bin/status.sh" "$d" 2>&1 | grep -m1 'scripts:')"
  case "$l" in *"11 done-"*) ok "status.sh reads State by its header too (11 done-)" ;; *) bad "status done count by header" "$l" ;; esac
  d="$(mk f23d)"; cp "$CAP/build-plan-stage4.md" "$d/architecture/build-plan.md"
  l="$(bash "$TK/bin/status.sh" "$d" 2>&1 | grep -m1 'scripts:')"
  case "$l" in *" 0 done-"*) ok "status.sh: a plan with no State column has 0 done- (its Depends-on cell is not a State)" ;; *) bad "status no-State count" "$l" ;; esac
fi

echo "== F2-15: an un-filed report blocks under a FAIL line, not a PASS line =="
d="$(mk f215)"
echo '<p>Requisitions review: 4 of 4 pages looked at. FINDING D8: first click after a refused Save is lost</p>' > "$d/design/ui-reviews/ui-review-Requisitions.html"
out="$(bash "$SUT" --no-html "$d" 5 2>&1)"; RC=$?
l="$(line "$out" 5)"
if [ "$RC" -eq 1 ] && printf '%s' "$l" | grep -q 'FAIL .*— BLOCKED by report-disposition-check: a report shows findings/gaps' \
   && printf '%s' "$l" | grep -q 'gaps: 0) dated' && printf '%s' "$l" | grep -q 'underlying check: PASS'; then
  ok "exit 1 and the Stage 5 line is FAIL, leading with the block and its whole reason (was 'Stage 5 (Build): PASS', exit 1)"
else bad "verdict line and exit code disagree" "rc=$RC $l"; fi
printf '%s\n' '| Date | Module/Cluster | Source pass | Defect class | Severity | Finding | Disposition |' '|---|---|---|---|---|---|---|' \
  "| $(date +%Y-%m-%d) | Requisitions | module-review LOOK | interaction | P2 | D8 | deferred |" > "$d/docs/improvement-register.md"
out="$(bash "$SUT" --no-html "$d" 5 2>&1)"; RC=$?
case "$RC:$(line "$out" 5)" in 0:*PASS*) ok "with the register row filed: exit 0 and PASS, as the run found" ;; *) bad "filed register" "rc=$RC $(line "$out" 5)" ;; esac

echo "== F2-1: the auto-mode Stage 4 row, from the failure message alone =="
d="$(mk f21)"; sed -i.bak 's/; consentBy: auto-mode; consentAt: 2026-11-26//' "$d/PROJECT.md"; rm -f "$d/PROJECT.md.bak"
out="$(bash "$SUT" --no-html "$d" 4 2>&1)"; RC=$?
l="$(line "$out" 4)"
ex="$(printf '%s' "$l" | sed -n 's/.*e\.g\. `\(| 4 |[^`]*|\)`.*/\1/p')"
if [ "$RC" -eq 1 ] && [ -n "$ex" ] && printf '%s' "$l" | grep -q '✋ gate'; then
  ok "Stage 4 FAIL keeps the ✋ and carries an example row: $ex"
else bad "no example row in the Stage 4 FAIL" "rc=$RC $l"; fi
"$PY" -I - "$d/PROJECT.md" "$ex" <<'EOF'
import sys
p, row = sys.argv[1], sys.argv[2]
t = open(p, encoding="utf-8").read().replace("| 0-3 | Stages 0-3 adopted", row + "\n| 0-3 | Stages 0-3 adopted", 1)
open(p, "w", encoding="utf-8").write(t)
EOF
out="$(bash "$SUT" --no-html "$d" 4 2>&1)"; RC=$?
case "$RC:$(line "$out" 4)" in 0:*PASS*"ASSUMED by auto-mode"*) ok "the example row, pasted as given, passes Stage 4" ;; *) bad "pasted example row" "rc=$RC $(line "$out" 4)" ;; esac
d="$(mk f21b)"; sed -i.bak 's/^Interview mode: auto/Interview mode: steering/; s/; consentBy: auto-mode; consentAt: 2026-11-26//' "$d/PROJECT.md"; rm -f "$d/PROJECT.md.bak"
l="$(line "$(bash "$SUT" --no-html "$d" 4 2>&1)" 4)"
case "$l" in *"consentBy: auto-mode; consentAt"*) bad "the auto-mode example is shown outside auto mode" "$l" ;; *FAIL*) ok "outside auto mode the example is not offered" ;; *) bad "steering Stage 4" "$l" ;; esac

echo "== F2-18: the unattended ending =="
d="$(mk f218)"
out="$(bash "$SUT" --no-html "$d" 6 2>&1)"; RC=$?
l="$(line "$out" 6)"
case "$RC:$l" in
  "1:Stage 6 (Test): FAIL · Surface present — AWAITING CONFIRMATION — all checks pass; 1 hand-gate decision(s) assumed by auto-mode need a person: PROJECT.md:36 (Stage 4)."*"underlying check: PASS — "*)
    ok "Stage 6 leads with AWAITING CONFIRMATION and the id, ends 'underlying check: PASS', exit 1 (FAIL kept)" ;;
  *) bad "Stage 6 ending" "rc=$RC $l" ;;
esac
printf '%s' "$l" | grep -q 'older than the last model change' && bad "the 10:40:07 lint after the suite still makes tests stale" "$l" \
  || ok "the post-suite lint (model last written 10:35:29) does not make the final suite stale"
d="$(mk f218b)"; rm -rf "$d/app"
l="$(line "$(bash "$SUT" --no-html "$d" 6 2>&1)" 6)"
case "$l" in *"T-01: last PASS is older than the last model change or gate run in GATE-LOG.tsv (2026-11-26 10:40:07)"*) ok "no model files to date: every gate row counts at its own time, as before" ;; *) bad "fallback without model files" "$l" ;; esac
d="$(mk f218c)"; touch -d '2026-11-26 10:40:00' "$d/app/mprcontents/84/77/unit.mxunit" 2>/dev/null || touch -t 202611261040.00 "$d/app/mprcontents/84/77/unit.mxunit"
l="$(line "$(bash "$SUT" --no-html "$d" 6 2>&1)" 6)"
case "$l" in *"older than the last model change or gate run in GATE-LOG.tsv (2026-11-26 10:40:00)"*) ok "a model write after the suite, then a lint: stale at the model's write (break c still caught)" ;; *) bad "lint-only model change" "$l" ;; esac

echo "== F2-14: design-reaches-app with Stage 3 adopted and no design system =="
d="$(mk f214)"
l="$(bash "$SUT" --no-html "$d" 5 2>&1 | grep -m1 '^Obligation design-reaches-app')"
case "$l" in *"N/A — Stage 3 adopted (project joined at stage 4) and no design system on disk"*) ok "N/A, not owed (the run had to waive it)" ;; *) bad "design-reaches-app adopted" "$l" ;; esac
mkdir -p "$d/design"; printf ':root{--brand:#123456}\n' > "$d/design/ds.css"
l="$(bash "$SUT" --no-html "$d" 5 2>&1 | grep -m1 '^Obligation design-reaches-app')"
case "$l" in *"N/A"*) bad "a ported design system must still be owed" "$l" ;; *) ok "with design/ds.css on disk it is owed again: ${l:0:70}" ;; esac

echo "== entry mode: what both builds recorded =="
. "$TK/bin/lib/entry-mode.sh"
a2="$(grep -m1 -iE '^(answered|assumed)' "$CAP/intake-q1.md")"; a1="$(grep -m1 -iE '^(answered|assumed)' "$CAP/intake-q1-build1.md")"
[ "$(entry_mode_token "$a2" 2>/dev/null)" = greenfield ] && ok "build2 intake 'Answered (ASSUMED): greenfield — ...' reads greenfield" || bad "build2 intake" "$a2"
[ "$(entry_mode_token "$a1" 2>/dev/null)" = greenfield ] && ok "build1 intake '... — default taken: greenfield (...)' reads greenfield (was unrecognised)" || bad "build1 intake" "$a1"
[ "$(entry_mode_token 'migration (default taken: greenfield rejected)' 2>/dev/null)" = migration ] && ok "the leading declaration still wins over a 'default taken:' later in the line" || bad "default-taken precedence"
[ "$(entry_mode_token "$(entry_mode_decision_row "$CAP/PROJECT.md")" 2>/dev/null)" = greenfield ] && ok "build2 register row '| P | Entry mode greenfield; ... |' reads greenfield" || bad "build2 decision row" "$(entry_mode_decision_row "$CAP/PROJECT.md")"
printf '%s\n' '| Stage | Decision | Status | Notes |' '|---|---|---|---|' '| P | Entry mode: greenfield, single module Requisitions, from the field-run brief | ASSUMED | unattended field run; nobody to ask (ConsentBy: auto-mode, ConsentAt: 2026-11-26T08:35Z) |' > "$WORK/reg1.md"
[ "$(entry_mode_token "$(entry_mode_decision_row "$WORK/reg1.md")" 2>/dev/null)" = greenfield ] && ok "build1 register row '| P | Entry mode: greenfield, ... |' reads greenfield" || bad "build1 decision row"
printf '%s\n' '<!--' '| P | Entry mode: migration | example |' '-->' > "$WORK/reg2.md"
[ -z "$(entry_mode_decision_row "$WORK/reg2.md")" ] && ok "a row inside an HTML comment is not read" || bad "comment row read"
if [ -f "$TK/bin/status.sh" ]; then
  d="$(mk fem)"; l="$(bash "$TK/bin/status.sh" "$d" 2>&1 | grep -m1 'joined at')"
  case "$l" in *" · greenfield · joined at stage 4"*) ok "status.sh shows greenfield from the Decisions row (was blank)" ;; *) bad "status entry mode" "$l" ;; esac
fi

echo "== F2-17: the context-pack WATCH =="
if [ -f "$TK/bin/status.sh" ]; then
  l="$(bash "$TK/bin/status.sh" "$(mk f217)" 2>&1 | grep -m1 'context packs unused')"
  case "$l" in *"a lead building every row itself needs none: 'Context packs: off' in PROJECT.md"*) ok "WATCH says packs are for helpers and how to switch it off" ;; *) bad "pack WATCH" "$l" ;; esac
fi

echo "== progress-report.py: the <file>#<Heading> artifact path =="
d="$(mk fpr)"; printf '\n## Module brief — Requisitions\n\nmerged here\n' >> "$d/architecture/build-plan.md"
cat > "$WORK/pr-resolve.py" <<'EOF'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("pr", sys.argv[1]); m = importlib.util.module_from_spec(spec)
proj = sys.argv[2]; sys.argv = ["progress-report.py"]; spec.loader.exec_module(m)
hit = m.resolve(proj, "architecture/build-plan.md#Module brief")
miss = m.resolve(proj, "architecture/build-plan.md#Coverage ledger")
print("%d %d" % (len(hit), len(miss)))
EOF
r="$("$PY" -I "$WORK/pr-resolve.py" "$TK/project-bin/progress-report.py" "$d")"
[ "$r" = "1 0" ] && ok "the section form resolves to the plan when it has '## Module brief — <Name>', and not otherwise" || bad "section path" "$r"

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" -eq 0 ]
