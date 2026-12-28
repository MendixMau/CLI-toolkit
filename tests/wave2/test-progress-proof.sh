#!/usr/bin/env bash
# test-progress-proof.sh: the "row scripts and module proof" section of project-bin/progress-report.py, read from what a
# Mendix CLI build writes (GATE-LOG.tsv, tests/results.jsonl, scripts/*.scm). Input: fixtures/test-report (CAPTURE.md).
#
# Usage: bash tests/wave2/test-progress-proof.sh
set -uo pipefail; export TZ=UTC   # GATE-LOG.tsv is in local time, the results in UTC
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FX="$ROOT/tests/wave2/fixtures/test-report"; . "$ROOT/bin/lib/portable.sh"
PY="$(resolve_py 2>/dev/null || true)"; [ -n "$PY" ] || { echo "SKIP: no Python 3 found"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/progress-proof.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok() { PASS=$((PASS+1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1"; }
has() { case "$H" in *"$2"*) ok "$1" ;; *) bad "$1 (no '$2')" ;; esac; }
hasnt() { case "$H" in *"$2"*) bad "$1 (found '$2')" ;; *) ok "$1" ;; esac; }
P="$WORK/p"; mkdir -p "$P/architecture" "$P/docs/progress" "$P/tests" "$P/scripts" "$WORK/none"
printf '# PROJECT.md\n\n## Current stage\n\n**Stage 5 - Build**, in progress - gates passed: P, 0, 1, 2, 3, 4\n\nEntry mode: requirements-driven\n' > "$P/PROJECT.md"
cp "$FX/build-plan.md" "$P/architecture/"
page() { "$PY" -I "$ROOT/project-bin/progress-report.py" "$P" --logs-dir "$WORK/none" --out "$WORK/o.html" >/dev/null 2>&1 || bad "the page is written"; H="$(cat "$WORK/o.html")"; }

echo "== nothing to show yet: no link into nothing =="
sed -i.bak '/HARNESS/d' "$P/architecture/build-plan.md"; page; cp "$FX/build-plan.md" "$P/architecture/"; hasnt "no jump link" "href='#plan-tables'"; hasnt "no section" "id=plan-tables"
page; has "the close row says it was not backed" "built? no module build recorded"

echo "== the build's own files =="
cp "$FX/GATE-LOG.tsv" "$FX/TEST-PLAN.md" "$P/docs/progress/"; cp "$FX/results.jsonl" "$P/tests/"
: > "$P/scripts/01-domain.scm"; : > "$P/scripts/17-start-run.scm"; : > "$P/scripts/99-extra.scm"
page; has "the jump link" "href='#plan-tables'"; has "and its target" "id=plan-tables"
has "module line: 35 of 39 passed, 3 failed, 1 did not run" "<td>2026-12-27 00:50, PASS</td><td>35 of 39</td><td>3</td><td>1</td>"
has "a red test keeps the module open" "proof still owed"
has "a script with its plan row and last check" "<code>scripts/01-domain.scm</code></td><td>row 2: built</td><td>2026-12-26 21:24, PASS</td>"
has "a script no row names" "<code>scripts/99-extra.scm</code></td><td>named by no plan row</td>"
has "last build step comes from the gate log" "Last build step: <code>fix-batch3</code>"
if command -v node >/dev/null 2>&1; then
  mkdir -p "$P/bin"; cp "$ROOT"/project-bin/test-report.js "$ROOT"/project-bin/journeys-run.js "$P/bin/"
  case "$(node "$P/bin/test-report.js" 2>&1)" in *"39 planned: 1 did not run, 3 failed, 35 passed"*) ok "bin/test-report.js counts the same" ;; *) bad "bin/test-report.js counts the same" ;; esac
else echo "  SKIP: no node, the two counts are not compared"; fi

echo "== a row check after the module build =="
printf '2026-12-27 02:00:00\t09-inspection\tcheck\tPASS\t9\n' >> "$P/docs/progress/GATE-LOG.tsv"; page
has "the close no longer stands" "Changed after its module build (1 row check since)"
printf '2026-12-27 02:10:00\tFoodSafety\tbuild\tFAIL\t9\n' >> "$P/docs/progress/GATE-LOG.tsv"; page
has "a failed module build is said" "Module build failed 2026-12-27"

echo "== two modules: only its own changes reopen a closed one =="
Q="$WORK/q"; P="$Q"; mkdir -p "$Q/architecture" "$Q/docs/progress" "$Q/tests" "$Q/scripts" "$Q/design/ui-reviews"; cp "$WORK/p/PROJECT.md" "$Q/"
cat > "$Q/architecture/build-plan.md" <<'EOF'
# Build plan

## Phase 1 - Order

| # | Kind | Step | Produces / Proves | Depends on | State |
|---|---|---|---|---|---|
| 1 | BUILD | `scripts/01-order.scm` | Order | - | built |
| 2 | HARNESS | `bin/mendix-gate.sh build Order` | module close | 1 | built |

## Phase 2 - OrderMgmt

| # | Kind | Step | Produces / Proves | Depends on | State |
|---|---|---|---|---|---|
| 3 | BUILD | `scripts/03-mgmt.scm` | OrderMgmt | 2 | built |
| 4 | HARNESS | `bin/mendix-gate.sh build OrderMgmt` | module close | 3 | built |
EOF
log() { printf 'time\trow\tgate\tresult\tseconds\n' > "$Q/docs/progress/GATE-LOG.tsv"; while read -r t r g; do printf '2026-12-27 %s:00\t%s\t%s\tPASS\t9\n' "$t" "$r" "$g" >> "$Q/docs/progress/GATE-LOG.tsv"; done; }
printf '| Id | Module | Kind |\n|---|---|---|\n| T-01 | Order | journey |\n| T-02 | OrderMgmt | journey |\n\n| Id | Test |\n|---|---|\n| T-03 | backup |\n\n| Id | Module | Kind |\n|---|---|---|\n| T-04 | Order | N/A no second user |\n' > "$Q/docs/progress/TEST-PLAN.md"
res() { printf '{"t":"2026-12-27T%s:00.000Z","run":"r%s","id":"%s","status":"PASS","scenario":"s","step":"x"}\n' "$2" "$2" "$1"; }
{ res T-01 08:30; res T-02 09:30; } > "$Q/tests/results.jsonl"
head -c 12000 /dev/zero > "$Q/design/ui-reviews/a.png"
for m in Order OrderMgmt; do printf '<p>%s: 1 of 1 pages reviewed. PROOF-OF-LOOK: H=a.png</p>\n' "$m" > "$Q/design/ui-reviews/ui-review-$m-2026-12-27.html"; done
both() { printf '%s\n' '08:00 01-order check' '08:10 Order build' '09:00 03-mgmt check' '09:05 commit check' '09:10 OrderMgmt build'; }
n() { printf '%s' "$H" | grep -oE "$1" | wc -l | tr -d ' '; }
is() { [ "$2" = "$3" ] && ok "$1" || bad "$1 (wanted $3, got $2)"; }
both | log; page
is "the first module stays closed while the second is built" "$(n 'Closed [^ ]+ 2026-12-27 \(1 of 1 tests passed, LOOK 1/1\)')" 2
has "a test of no module has a line" "1 planned test names no module, so in no line above: 0 passed, 0 failed, 1 did not run."
has "and one marked N/A" "1 planned test marked N/A in the test plan"
{ both; echo '10:00 01-order check'; } | log; page
is "a later change of the first module: it and what is built on it" "$(n 'Changed after its module build \(1 row check since\)')" 2
{ both; echo '10:00 03-mgmt check'; } | log; page
is "a later change of the second: only the second" "$(n 'Changed after its module build')/$(n 'Closed [^ ]+ 2026')" "1/1"
{ both; echo '10:00 hotfix check'; } | log; page; is "a change nobody can place counts for both" "$(n 'Changed after its module build')" 2
# "commit" rows: commit-guard.sh writes one only for a model change without a check of its own (an edit in Studio Pro)
{ both; echo '10:00 commit check'; } | log; page; hasnt "a commit nobody can place is no guess" "may belong to a closed module"
is "a commit row after the last module build counts for both" "$(n 'Changed after its module build \(1 row check since\)')/$(n 'Closed [^ ]+ 2026')" "2/0"
hasnt "and the page does not call both signed off" "2 of 2 modules signed off"
{ both; echo '10:00 commit check'; echo '10:05 commit check'; } | log; page
is "a second one after it counts for both as well" "$(n 'Changed after its module build \(2 row checks since\)')" 2
both | log; page
has "a commit while the second is built is named for the first" "may belong to a closed module: Order (1)."
is "a commit row while the second is built does not reopen the first" "$(n 'Closed [^ ]+ 2026')" 2; has "both signed off" "2 of 2 modules signed off"
{ both; echo '10:00 03-mgmt check'; echo '10:05 commit check'; } | log; page
is "a commit row after a later check of the second: only the second" "$(n 'Changed after its module build \(2 row checks since\)')/$(n 'Closed [^ ]+ 2026')" "1/1"
has "and the page says that this is a guess" "may belong to a closed module: Order (2)."
{ echo '08:00 01-order check'; echo '08:10 Order build'; echo '08:20 commit check'; echo '09:00 03-mgmt check'; echo '09:10 OrderMgmt build'; } | log; page
is "a commit row right after the first module build reopens the first" "$(n 'Changed after its module build \(1 row check since\)')/$(n 'Closed [^ ]+ 2026')" "1/1"
{ both; echo '10:00 01-order check'; echo '10:10 Order build'; echo '10:20 OrderMgmt build'; } | log; page
is "tests older than the module build do not close it" "$(n '1 passed before this module build: run it again')" 2
printf '| Date | Module/Cluster | Source pass | Defect class | Severity | Finding | Disposition |\n|---|---|---|---|---|---|---|\n| 2026-12-27 | OrderMgmt | x | y | P2 | z | open |\n' > "$Q/docs/improvement-register.md"; page
is "a finding of OrderMgmt is not one of Order" "$(n '<td>1 of 1</td><td>0</td><td>0</td><td>[^<]*</td><td>[0-9]+</td>' )/$(printf '%s' "$H" | grep -oE '<tr><td>Order(Mgmt)?</td>.{0,220}</tr>' | grep -oE '<td>[0-9]+</td></tr>' | tr -d '\n')" "2/<td>0</td></tr><td>1</td></tr>"
mv "$Q/docs/progress/TEST-PLAN.md" "$Q/docs/test-plan.md"; page; has "a plan at an older path is read" "1 planned test names no module"

echo "progress-proof: $PASS passed, $FAIL failed"; [ "$FAIL" -eq 0 ]
