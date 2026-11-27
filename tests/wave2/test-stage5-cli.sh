#!/usr/bin/env bash
# Usage: bash test-stage5-cli.sh [path-to-gate-check.sh]
#
# Fixture for the Stage 5 verdict of a Mendix CLI project (gate-check.sh stage5_cli_check, 2026-11-25).
# Stage 5 was MANUAL for good on that route: its one mechanical piece read .claude/loop/look/owed.tsv, a file
# exec.sh wrote, and exec.sh is cut. The verdict now joins architecture/build-plan.md (BUILD rows, State cell,
# module close rows) with docs/progress/GATE-LOG.tsv (one line per bin/mendix-gate.sh run).
#
# Cases 1-8: GATE-LOG lines hand-written in the shape project-bin/mendix-gate.sh note() appends (time, row, gate,
# result, seconds), for shapes no captured log has (FAIL rows, a plan with no Kind cell). Cases 9-10 run the CAPTURED
# plan and log of field run build1 (fixtures/field-build1/); case 10 is F-3 (no BRD by entry mode, exit 2 for good).
set -uo pipefail
SUT="${1:-}"
[ -z "$SUT" ] && SUT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/gate-check.sh"
[ -f "$SUT" ] || { echo "SKIP: subject not found at $SUT"; echo "SCORE: 0/0 nothing to test"; exit 0; }
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/lib/portable.sh"
resolve_py >/dev/null 2>&1 || { echo "SKIP: Python 3 not installed"; exit 0; }
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && echo "         got: $2"; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/stage5-cli.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

# mk <name>: a Mendix CLI project whose plan has two BUILD rows, both DONE, and one module close row; no gate log.
mk() {
  local d="$WORK/$1"
  mkdir -p "$d/bin" "$d/docs/progress" "$d/architecture" "$d/analysis"
  : > "$d/bin/mendix-gate.sh"
  printf '# Project\n' > "$d/PROJECT.md"
  printf '# SME questions\n\n| ID | Question | Status |\n|---|---|---|\n' > "$d/analysis/sme-questions.md"
  cat > "$d/architecture/build-plan.md" <<'EOF'
# Build plan

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 01 | BRIEF | check the Orders brief | brief | | none | DONE |
| 02 | BUILD | `scripts/02-orders-domain.scm` | Orders.Order | 01 | none | DONE |
| 03 | BUILD | `scripts/03-orders-pages.scm` | Orders.Order_Overview | 02 | none | built |
| 04 | HARNESS | `bin/mendix-gate.sh build Orders`, then LOOK + CONFIRM | module close | 03 | none | not built |
| 05 | RUN | `gate-check.sh . 5` | Stage 5 gate | 04 | none | not built |
EOF
  echo "$d"
}
tsv() { printf '%s\t%s\t%s\t%s\t%s\n' "$@"; }
log() { local g="$1/docs/progress/GATE-LOG.tsv"; [ -s "$g" ] || tsv time row gate result seconds > "$g"; shift; tsv "$@" >> "$g"; }
# verdict <dir>: the "Stage 5 (Build): ..." line in $LINE and the gate's exit code in $RC.
verdict() {
  local out; out="$(bash "$SUT" --no-html "$1" 5 2>&1)"; RC=$?
  LINE="$(printf '%s\n' "$out" | grep -m1 -E '^Stage 5 \(')"
}
expect() {  # expect <label> <rc> <status> <grep pattern in the line>
  if [ "$RC" -eq "$2" ] && printf '%s' "$LINE" | grep -q "^Stage 5 ([^)]*): $3" && printf '%s' "$LINE" | grep -q -- "$4"; then ok "$1"
  else bad "$1" "rc=$RC $LINE"; fi
}

# 1. nothing built: no done BUILD row, no gate run
d="$(mk empty)"; sed -i.bak -E 's/\| (DONE|built) \|$/| not built |/' "$d/architecture/build-plan.md"; rm -f "$d/architecture/build-plan.md.bak"; verdict "$d"
expect "nothing built yet is PENDING (exit 3), not MANUAL" 3 PENDING 'nothing built yet'
d="$(mk noplan)"; rm "$d/architecture/build-plan.md"; verdict "$d"
expect "no plan and no gate log is PENDING" 3 PENDING 'nothing built yet'

# 2. rows marked done with no gate line are owed, by number
d="$(mk nogates)"; verdict "$d"
expect "done BUILD rows with no check line are PENDING and named" 3 PENDING 'no passing .bin/mendix-gate.sh check <row>. line in GATE-LOG.tsv: 02, 03'

# 3. the newest check of a done row is FAIL (matched by row number and by script name)
d="$(mk rowfail)"; log "$d" '2026-11-25 09:00:00' 02-orders-domain check PASS 2; log "$d" '2026-11-25 09:10:00' 03 check FAIL 2; verdict "$d"
expect "newest check FAIL for a done row is FAIL (exit 1)" 1 FAIL 'done BUILD row(s) 03 (FAIL)'
log "$d" '2026-11-25 09:12:00' 03 check PASS 2; verdict "$d"
expect "re-run PASS under the same label clears it; the close build is still owed" 3 PENDING 'module close row(s) with no passing .bin/mendix-gate.sh build <Module>. line: Orders'

# 4. the module close build
log "$d" '2026-11-25 09:20:00' Orders build FAIL 91; verdict "$d"
expect "module close build FAIL is FAIL" 1 FAIL 'module close row(s) Orders (FAIL)'
log "$d" '2026-11-25 09:40:00' Orders build PASS 88; verdict "$d"
expect "every done row check PASS and the close build PASS is PASS (exit 0)" 0 PASS '2 of 2 BUILD row(s) done'

# 5. a BUILD row that is not done holds the stage, whatever the log says
sed -i.bak 's/^| 03 | BUILD \(.*\)| built |$/| 03 | BUILD \1| partial |/' "$d/architecture/build-plan.md"; rm -f "$d/architecture/build-plan.md.bak"; verdict "$d"
expect "a BUILD row not done is PENDING" 3 PENDING '1 of 2 BUILD row(s) not done'

# 6. a red newest check under a label the plan does not know still fails: `mendix check` reads the whole model
d="$(mk strayfail)"
log "$d" '2026-11-25 09:00:00' 02 check PASS 2; log "$d" '2026-11-25 09:05:00' 03 check PASS 2
log "$d" '2026-11-25 09:30:00' Orders build PASS 88; log "$d" '2026-11-25 09:50:00' hotfix check FAIL 2; verdict "$d"
expect "newest check run FAIL under an unknown label is FAIL" 1 FAIL 'newest check run (hotfix) is FAIL'

# 7. a plan with no Kind cells cannot be joined: MANUAL, as before
d="$(mk nokind)"; printf '# Plan\n\n| # | Step | State |\n|---|---|---|\n| 1 | scripts/01-a.scm | DONE |\n' > "$d/architecture/build-plan.md"
log "$d" '2026-11-25 09:00:00' 01-a check PASS 2; verdict "$d"
expect "a plan with no Kind column stays MANUAL (exit 2)" 2 MANUAL 'no numbered rows with a Kind cell'

# 8. not on the Mendix CLI route (no bin/mendix-gate.sh): unchanged, MANUAL
d="$(mk offroute)"; rm "$d/bin/mendix-gate.sh"; log "$d" '2026-11-25 09:00:00' 02 check FAIL 2; verdict "$d"
expect "a project not on the Mendix CLI route keeps Stage 5 MANUAL" 2 MANUAL 'not file-existence-checkable'

# 9. CAPTURED input (field run build1, Mendix CLI 11.16.1, Linux x64, 2026-11-26): the real build-plan.md and the
#    GATE-LOG.tsv the real project-bin/mendix-gate.sh wrote (fixtures/field-build1/). 16 BUILD rows, labels by
#    script name, rows 10a/10b/10c, one module close build run four times, one break label no script has.
CAP="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/field-build1"
mkcap() {
  local d="$WORK/$1"
  mkdir -p "$d/bin" "$d/docs/progress" "$d/architecture"
  : > "$d/bin/mendix-gate.sh"
  cp "$CAP/build-plan.md" "$d/architecture/build-plan.md"
  cp "$CAP/GATE-LOG.tsv" "$d/docs/progress/GATE-LOG.tsv"
  printf '# Project\n\n## Toolkit position\n\nAdopted at stage: 4 — written brief, no source\n' > "$d/PROJECT.md"
  echo "$d"
}
d="$(mkcap captured)"; verdict "$d"
expect "captured plan + gate log: 16 of 16 BUILD rows, 1 of 1 close build, PASS (exit 0)" 0 PASS '16 of 16 BUILD row(s) done.*1 of 1 module close build(s) PASS'
log "$d" '2026-11-26 09:20:00' 12b-security check FAIL 2; verdict "$d"
expect "a red check appended after the capture is FAIL" 1 FAIL '12b-security'

# 10. F-3: the same project has no *.brd.json and no analysis/sme-questions.md (a written brief, Stages P-3
#     adopted). The field gate printed PASS and "0 need attention" and exited 2 (open questions NOT EVALUATED).
d="$(mkcap nobrd)"; out="$(bash "$SUT" --no-html "$d" 5 2>&1)"; RC=$?
if [ "$RC" -eq 0 ] && printf '%s' "$out" | grep -q '^Open questions (raised?): N/A' && ! printf '%s' "$out" | grep -q 'NOT EVALUATED'; then
  ok "no BRD with Stage 2 adopted past: open questions N/A, exit 0 (was 2)"
else bad "adopted project with no BRD should exit 0" "rc=$RC $(printf '%s' "$out" | grep -E '^Open questions|NOT EVALUATED' | tr '\n' ' ')"; fi
for m in migration requirements-driven; do
  d="$(mkcap "nobrd-$m")"; printf 'Entry mode: %s\n' "$m" >> "$d/PROJECT.md"; out="$(bash "$SUT" --no-html "$d" 5 2>&1)"; RC=$?
  if [ "$RC" -eq 2 ] && printf '%s' "$out" | grep -q 'Gate NOT EVALUATED for open questions'; then
    ok "entry mode $m with no BRD stays NOT EVALUATED (exit 2)"
  else bad "entry mode $m must not be relaxed" "rc=$RC"; fi
done
d="$(mkcap greenfield)"; printf '# Project\n\nEntry mode: greenfield\n' > "$d/PROJECT.md"; out="$(bash "$SUT" --no-html "$d" 5 2>&1)"; RC=$?
if printf '%s' "$out" | grep -q '^Open questions (raised?): N/A' && ! printf '%s' "$out" | grep -q 'NOT EVALUATED'; then
  ok "greenfield entry mode with no BRD: open questions N/A"
else bad "greenfield with no BRD should be N/A" "rc=$RC"; fi

# 11. C3 (independent review 2026-11-27): the row-to-log join is exact. Hand-written GATE-LOG lines (shapes no
#     captured log has: a 1.5 row, a control FAIL, a prefix label), in the note() shape; case 12 is the captured
#     build2 plan + log. mk2: rows 1 and 1.5 (both BUILD, DONE), and 07, plus the module close.
mk2() {
  local d; d="$(mk "$1")"
  cat > "$d/architecture/build-plan.md" <<'EOF'
# Build plan

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 1 | BUILD | `scripts/01-orders-domain.scm` | Orders.Order | | none | DONE |
| 1.5 | BUILD | `scripts/01b-orders-enum.scm` | Orders.Status | 1 | none | DONE |
| 07 | BUILD | `scripts/07-orders-pages.scm` | pages | 1.5 | none | DONE |
| 08 | HARNESS | `bin/mendix-gate.sh build Orders` | module close | 07 | none | not built |
EOF
  log "$d" '2026-11-25 08:00:00' Orders build PASS 88
  echo "$d"
}
d="$(mk2 dotrow)"; log "$d" '2026-11-25 09:00:00' 1.5 check PASS 2; log "$d" '2026-11-25 09:01:00' 07 check PASS 2; verdict "$d"
expect "row 1.5 is a BUILD row and label 1.5 does not pass row 1" 3 PENDING 'line in GATE-LOG.tsv: 1 '
printf '%s' "$LINE" | grep -q '3 BUILD row\|of 3' || printf '%s' "$LINE" | grep -q 'GATE-LOG.tsv: 1 (the label' && ok "row 1 is owed by name, row 1.5 counted" || bad "row 1.5 counting" "$LINE"
log "$d" '2026-11-25 09:02:00' row-1 check PASS 2; log "$d" '2026-11-25 09:10:00' Orders build PASS 80; verdict "$d"
expect "row-1 joins row 1: 3 of 3 BUILD rows PASS" 0 PASS '3 of 3 BUILD row(s) done'
d="$(mk2 control)"; log "$d" '2026-11-25 09:00:00' 01-orders-domain check PASS 2; log "$d" '2026-11-25 09:01:00' 01b-orders-enum check PASS 2
log "$d" '2026-11-25 09:02:00' 07 check PASS 2; log "$d" '2026-11-25 09:05:00' control-07-break check FAIL 2; verdict "$d"
expect "a control-<what> FAIL that is the newest check counts: FAIL (re-review 2026-11-27, one rule with Stage 6)" 1 FAIL 'newest check run (control-07-break) is FAIL'
log "$d" '2026-11-25 09:06:00' 07 check PASS 2; verdict "$d"
expect "a control FAIL followed by a newer real check PASS (restored, re-checked) is ignored: PASS" 0 PASS '3 of 3 BUILD row(s) done'
log "$d" '2026-11-25 09:07:00' control-07-ok check PASS 2; log "$d" '2026-11-25 09:08:00' 07 check FAIL 2; verdict "$d"
expect "a control-labelled PASS never counts as a PASS: the real FAIL before it stays newest" 1 FAIL '07 (FAIL)'
d="$(mk2 prefix)"; log "$d" '2026-11-25 09:00:00' 01-orders-domain check PASS 2; log "$d" '2026-11-25 09:01:00' 01b-orders-enum check PASS 2
log "$d" '2026-11-25 09:02:00' 07-break check FAIL 2; log "$d" '2026-11-25 09:03:00' 07 check PASS 2; verdict "$d"
expect "07-break is not row 07's label: a later 07 PASS is not held red by it" 0 PASS '3 of 3 BUILD row(s) done'
d="$(mk2 newest)"; log "$d" '2026-11-25 09:00:00' 01-orders-domain check PASS 2; log "$d" '2026-11-25 09:01:00' 01b-orders-enum check PASS 2
log "$d" '2026-11-25 09:02:00' 07 check FAIL 2; log "$d" '2026-11-25 09:03:00' 07-orders-pages check PASS 2; verdict "$d"
expect "the newest joined run decides (07 FAIL, then its script name PASS): PASS, not worst-of" 0 PASS '3 of 3 BUILD row(s) done'
log "$d" '2026-11-25 09:04:00' R7 check FAIL 2; verdict "$d"
expect "a newer FAIL under R7 joins row 07: FAIL" 1 FAIL 'done BUILD row(s) 07 (FAIL)'

# 12. CAPTURED: field run build2's real plan + GATE-LOG (fixtures/field-build2/): rows 10a/10b whose scripts are
#     11-polish / 12-submit-dept, a 12b-submit-dept label no row lists, break-c/restore-c lint controls.
d="$WORK/cap2"; mkdir -p "$d/bin" "$d/docs/progress" "$d/architecture"; : > "$d/bin/mendix-gate.sh"
CAP2="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/field-build2"
cp "$CAP2/build-plan.md" "$d/architecture/build-plan.md"; cp "$CAP2/GATE-LOG.tsv" "$d/docs/progress/GATE-LOG.tsv"
printf '# Project\n\n## Toolkit position\n\nAdopted at stage: 4 — written brief, no source\n' > "$d/PROJECT.md"; verdict "$d"
expect "captured build2: 11 of 11 BUILD rows, 1 of 1 close build, PASS" 0 PASS '11 of 11 BUILD row(s) done'

# 13. Merged-branch rows (third field build F3-8/F3-14/F3c-2, multi-agent, Mendix CLI 11.16.1, Linux x64): the CAPTURED
#     plan and GATE-LOG of that build (fixtures/field-build3/). Rows 2, 4-7 were built by two helpers on branches,
#     which cannot run the check gate; 12 and 13 are lead rows superseded later. The BRANCH-DONE hand-back lines are
#     written here in the shape skills/dispatching.md defines (the build predates it); the merge check line is the
#     shape of scratch r7a's real `check merge-h-a` line (fixtures/field-build3/GATE-LOG-r7a-merge.tsv, row 2).
CAP3="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/field-build3"
mk3() {
  local d="$WORK/$1"; mkdir -p "$d/bin" "$d/docs/progress" "$d/architecture"; : > "$d/bin/mendix-gate.sh"
  cp "$CAP3/build-plan.md" "$d/architecture/build-plan.md"; cp "$CAP3/GATE-LOG.tsv" "$d/docs/progress/GATE-LOG.tsv"
  cp "$CAP3/OWNERSHIP.md" "$d/docs/progress/OWNERSHIP.md"   # captured: that build's real ownership table
  printf '# Project\n\n## Toolkit position\n\nAdopted at stage: 4 — written brief, no source\n' > "$d/PROJECT.md"
  echo "$d"
}
hbtime() { touch -t 202611271900 "$1"/docs/progress/handback-*.md; }   # written before the 19:34 merge check
hb() {  # hb <dir> <diagnostics text of the first line>: the two helpers' done lines
  printf '# Hand-back catalog\n\nBRANCH-DONE Catalog-01-domain | branch h-catalog | diagnostics-of Catalog (error warning): %s | scripts/Catalog-01-domain.scm\nBRANCH-DONE Catalog-03-pages | branch h-catalog | diagnostics-of Catalog (error warning): () | scripts/Catalog-03-pages.scm\n' "$2" > "$1/docs/progress/handback-catalog.md"
  printf '# Hand-back customers\n\n- BRANCH-DONE Customers-01-domain | branch h-customers | diagnostics-of Customers (error warning): () | scripts/Customers-01-domain.scm\n- BRANCH-DONE Customers-02-raise-limit | branch h-customers | diagnostics-of Customers (error warning): () | scripts/Customers-02-raise-limit.scm\n- BRANCH-DONE Customers-03-pages | branch h-customers | diagnostics-of Customers (error warning): () | scripts/Customers-03-pages.scm\n' > "$1/docs/progress/handback-customers.md"
  hbtime "$1"
}
d="$(mk3 b3-none)"; verdict "$d"
expect "captured build3, no hand-back lines: helper rows 2, 4-7 stay owed (no evidence, no pass)" 3 PENDING 'GATE-LOG.tsv: 2, 4, 5, 6, 7, 12, 13'
d="$(mk3 b3-nomerge)"; hb "$d" "()"; verdict "$d"
expect "BRANCH-DONE lines but no lead check merge-<branch>: PENDING, names the missing merge check" 3 PENDING 'no `check merge-h-catalog` run'
d="$(mk3 b3-merged)"; hb "$d" "()"; log "$d" "2026-11-27 19:34:14" merge-h-catalog+h-customers check PASS 1; verdict "$d"
if [ "$RC" -eq 3 ] && printf '%s' "$LINE" | grep -q 'GATE-LOG.tsv: 12, 13 (' && ! printf '%s' "$LINE" | grep -q 'merged-branch row(s) whose'; then
  ok "hand-back lines + a passing check merge-h-catalog+h-customers: rows 2, 4-7 done, only lead rows 12, 13 owed"
else bad "merged-branch rows accepted" "rc=$RC $LINE"; fi
d="$(mk3 b3-merged-pass)"; hb "$d" "()"; log "$d" "2026-11-27 19:34:14" merge-h-catalog+h-customers check PASS 1
log "$d" "2026-11-27 19:35:00" Orders-02-submit check PASS 1; log "$d" "2026-11-27 19:35:02" Orders-03-pages check PASS 1; verdict "$d"
expect "and with rows 12, 13 re-checked: PASS, counting 5 merged-branch rows" 0 PASS '5 of them merged-branch rows'
d="$(mk3 b3-diag)"; hb "$d" "((diagnostic error CE0001))"; log "$d" "2026-11-27 19:34:14" merge-h-catalog+h-customers check PASS 1; verdict "$d"
expect "a BRANCH-DONE line whose diagnostics are not () is not evidence: row 2 stays owed" 3 PENDING 'GATE-LOG.tsv: 2, 12, 13 ('
d="$(mk3 b3-mergefail)"; hb "$d" "()"; log "$d" "2026-11-27 19:34:14" merge-h-catalog check FAIL 1; log "$d" "2026-11-27 19:34:20" final check PASS 1; verdict "$d"
expect "newest check merge-h-catalog FAIL: the catalog rows wait, named with that verdict" 3 PENDING 'newest `check merge-h-catalog` is FAIL'

# 15. Forged done lines (independent review of r7): each is ignored and named, and the row stays owed.
d="$(mk3 b3-leadrow)"; hb "$d" "()"; log "$d" "2026-11-27 19:34:14" merge-h-catalog+h-customers check PASS 1
printf -- '- BRANCH-DONE Orders-02-submit | branch h-customers | diagnostics-of Customers (error warning): () | scripts/Orders-02-submit.scm\n' >> "$d/docs/progress/handback-customers.md"; hbtime "$d"; verdict "$d"
expect "a lead row (Orders-02-submit) with a BRANCH-DONE line under Customers: still owed, the line named" 3 PENDING 'GATE-LOG.tsv: 12, 13 (.*ignored: handback-customers.md Orders-02-submit: a script outside Customers-\*.scm'
d="$(mk3 b3-leadmod)"; hb "$d" "()"; log "$d" "2026-11-27 19:34:14" merge-h-catalog+h-customers check PASS 1
printf -- '- BRANCH-DONE Orders-02-submit | branch h-customers | diagnostics-of Orders (error warning): () | scripts/Orders-02-submit.scm\n' >> "$d/docs/progress/handback-customers.md"; hbtime "$d"; verdict "$d"
expect "the same row claiming module Orders on h-customers: OWNERSHIP.md has no such row, still owed" 3 PENDING 'OWNERSHIP.md has no row for branch h-customers naming Orders'
d="$(mk3 b3-diagafter)"; hb "$d" "()"; log "$d" "2026-11-27 19:34:14" merge-h-catalog+h-customers check PASS 1
sed -i.bak 's#() | scripts/Catalog-01-domain.scm#() | scripts/Catalog-01-domain.scm ((diagnostic error CE0001))#' "$d/docs/progress/handback-catalog.md"; rm -f "$d/docs/progress/handback-catalog.md.bak"; hbtime "$d"; verdict "$d"
expect "real diagnostics after the () field: not the done-line shape, row 2 owed" 3 PENDING 'GATE-LOG.tsv: 2, 12, 13 (.*not in the done-line shape'
d="$(mk3 b3-noown)"; hb "$d" "()"; log "$d" "2026-11-27 19:34:14" merge-h-catalog+h-customers check PASS 1; rm "$d/docs/progress/OWNERSHIP.md"; verdict "$d"
expect "no OWNERSHIP.md: no helper owns a branch, rows 2, 4-7 owed" 3 PENDING 'GATE-LOG.tsv: 2, 4, 5, 6, 7, 12, 13 ('
d="$(mk3 b3-late)"; hb "$d" "()"; log "$d" "2026-11-27 19:34:14" merge-h-catalog+h-customers check PASS 1
touch -t 202611272000 "$d/docs/progress/handback-catalog.md"; verdict "$d"
expect "a hand-back changed after the merge check: the catalog rows wait for a re-check" 3 PENDING 'handback-catalog.md changed after `check merge-h-catalog+h-customers`'
if command -v git >/dev/null 2>&1; then
  d="$(mk3 b3-git)"; hb "$d" "()"; log "$d" "2026-11-27 19:34:14" merge-h-catalog+h-customers check PASS 1
  git -C "$d" init -q && git -C "$d" add -A && git -C "$d" -c user.name=t -c user.email=t@t commit -qm "merge + check + hand-backs" && verdict "$d"
  if [ "$RC" -eq 3 ] && printf '%s' "$LINE" | grep -q 'GATE-LOG.tsv: 12, 13 (' && ! printf '%s' "$LINE" | grep -q 'merged-branch row(s) whose'; then
    ok "committed with the merge-check line (a fresh clone's mtimes are new): rows 2, 4-7 done"
  else bad "committed hand-backs" "rc=$RC $LINE"; fi
  printf -- '- BRANCH-DONE Customers-04-look-fixes | branch h-customers | diagnostics-of Customers (error warning): () | scripts/Customers-04-look-fixes.scm\n' >> "$d/docs/progress/handback-customers.md"
  git -C "$d" -c user.name=t -c user.email=t@t commit -qam "a done line added after the check" && verdict "$d"
  expect "a hand-back committed after the commit that added the merge-check line: the customers rows wait" 3 PENDING 'handback-customers.md changed after'
else echo "  skip - 15 git cases: no git"; fi

# 14. A control-labelled PASS never restores a gate (review 2026-11-27): the captured build3 log + a break and a
#     "restore" both labelled control-*: still FAIL, and the message says how to restore.
d="$(mk3 b3-ctlpass)"; hb "$d" "()"; log "$d" "2026-11-27 19:34:14" merge-h-catalog+h-customers check PASS 1
log "$d" "2026-11-27 19:40:00" control-break check FAIL 1; log "$d" "2026-11-27 19:41:00" control-restore check PASS 1; verdict "$d"
expect "a control-<what> PASS after a control break: FAIL, naming the non-control re-check" 1 FAIL 'a control-<what> PASS never restores a gate: re-check under a non-control label after restoring'

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" -eq 0 ]
