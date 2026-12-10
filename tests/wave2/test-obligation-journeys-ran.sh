#!/usr/bin/env bash
# Usage: bash tests/wave2/test-obligation-journeys-ran.sh [path-to-gate-check.sh]
#   (or bin/lib/obligation-check.sh directly; a bin/<x>.sh argument maps to bin/lib/ beside it)
#
# test-obligation-journeys-ran.sh — the journeys obligation is discharged by a journeys RUN, not by
# the summary file existing (#709).
#
# THE BUG: bin/lib/obligations.tsv's `journeys` row is `match=path` on
# .claude/loop/verify/<Module>/summary.tsv, and `_ob_find` only tested `[ -s file ]`.
# project-bin/verify-module.sh writes that file's header on every run, so a module whose runtime
# was down, whose journeys were skipped by flag, or whose runner faulted read as discharged.
#
# Golden input is CAPTURED, never hand-written: every summary.tsv below is a real
# project-bin/verify-module.sh output already committed under tests/wave2/fixtures/
# (verify-446/ and verify-659/, see their CAPTURE notes). Each one is dropped into a scratch
# project as-is and the real obligation-check.sh reads it.
set -uo pipefail

ARG="${1:?usage: test-obligation-journeys-ran.sh /path/to/bin/gate-check.sh (or /path/to/bin/lib/obligation-check.sh)}"
case "$(basename "$ARG")" in
  obligation-check.sh) OBCHECK="$ARG" ;;
  *) OBCHECK="$(cd "$(dirname "$ARG")" && pwd)/lib/obligation-check.sh" ;;
esac
[ -r "$OBCHECK" ] || { echo "test-obligation-journeys-ran: no obligation-check.sh at $OBCHECK"; exit 2; }
HERE="$(cd "$(dirname "$0")" && pwd)"
FX="$HERE/fixtures"

WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }

# project <name> <captured summary.tsv> → a scratch project whose one module has that summary
project() {
  local d="$WORK/$1"
  mkdir -p "$d/architecture/modules/MyFirstModule" "$d/.claude/loop/verify/MyFirstModule"
  cp "$2" "$d/.claude/loop/verify/MyFirstModule/summary.tsv"
  printf '%s' "$d"
}
verdict() { bash "$OBCHECK" "$1" 2>&1 | grep -E '^Obligation journeys'; }

expect() {  # expect <label> <captured tsv> <PASS|PENDING>
  local label="$1" tsv="$2" want="$3" d out
  [ -r "$tsv" ] || { bad "$label: capture missing at $tsv"; return; }
  d="$(project "$label" "$tsv")"
  out="$(verdict "$d")"
  case "$want:$out" in
    PASS:*"journeys"*"PASS"*) ok "$label → PASS" ;;
    PENDING:*"PENDING"*"MyFirstModule"*)
      case "$out" in
        *"NOT RUN:"*MyFirstModule*) ok "$label → PENDING, NOT RUN named" ;;
        *) bad "$label: PENDING but no NOT RUN reason line: $out" ;;
      esac ;;
    *) bad "$label: expected $want, got: ${out:-<no journeys line>}" ;;
  esac
}

echo "journeys obligation: discharged by a run, not by summary.tsv existing (#709)"
expect clean          "$FX/verify-446/clean.summary.tsv"          PASS     # journeys PASS
expect finding        "$FX/verify-446/finding.summary.tsv"        PASS     # journeys ran; findings are the gate's business
expect skip-journeys  "$FX/verify-446/skip-journeys.summary.tsv"  PENDING  # --skip-journeys
expect credentials    "$FX/verify-659/credentials.summary.tsv"    PENDING  # not run: credentials
expect runner-setup   "$FX/verify-659/runner-setup.summary.tsv"   PENDING  # runner FAULT, exit 2

# A summary.tsv with only verify-module.sh's header — what an aborted run leaves — is not a run.
# The header line is lifted from a capture, not typed.
head -1 "$FX/verify-446/clean.summary.tsv" > "$WORK/header-only.tsv"
expect header-only    "$WORK/header-only.tsv"                     PENDING

# HAM KIT (Mendix CLI route): the evidence is tests/results.jsonl, one line per step written by
# journeys-lib.js record() as {t, run, id, status, scenario, step}, and it counts PER MODULE: a module is
# discharged only by a run of a test that docs/progress/TEST-PLAN.md's Module column gives it (field
# round 2: one step line used to discharge every module). Plans and results are CAPTURED from two field
# builds (fixtures/journeys-module-map/CAPTURE.md); only the no-run edge cases below are typed.
JM="$FX/journeys-module-map"
mproject() {  # mproject <name> <plan|-> <results|-> <modules...> → scratch project
  local d="$WORK/$1" plan="$2" res="$3"; shift 3
  mkdir -p "$d/tests" "$d/docs/progress"
  local m; for m in "$@"; do mkdir -p "$d/architecture/modules/$m"; done
  [ "$plan" = - ] || cp "$plan" "$d/docs/progress/TEST-PLAN.md"
  [ "$res" = - ] || cp "$res" "$d/tests/results.jsonl"
  printf '%s' "$d"
}
mexpect() {   # mexpect <label> <dir> <ERE the journeys lines must match>
  local out; out="$(verdict "$2")"
  if printf '%s\n' "$out" | grep -qE -- "$3"; then ok "$1"; else bad "$1: wanted /$3/, got: ${out:-<no journeys line>}"; fi
}
PT="Approval Core Dashboard Maintenance OperatorCheck Packing"
echo "journeys obligation (Mendix CLI): per module, through the TEST-PLAN.md Module column"
# shellcheck disable=SC2086
d="$(mproject full "$JM/plan-with-module-column.TEST-PLAN.md" "$JM/with-module-column.results.jsonl" $PT)"
mexpect "captured plan + full run → all 6 modules discharged" "$d" 'journeys +PASS — 6 of 6 discharged'
# The first 15 captured lines: the build before its Dashboard journey (T-16) had run. Old reading: 6 of 6.
head -15 "$JM/with-module-column.results.jsonl" > "$WORK/prefix15.jsonl"
# shellcheck disable=SC2086
d="$(mproject prefix "$JM/plan-with-module-column.TEST-PLAN.md" "$WORK/prefix15.jsonl" $PT)"
mexpect "run before T-16 → PENDING 5 of 6" "$d" 'PENDING — 5 of 6 discharged; NOT DONE: Dashboard '
mexpect "run before T-16 → reason names the planned id" "$d" 'NO RUN OF THIS MODULE: Dashboard\(planned T-16, none in tests/results.jsonl\)'
# Line 1 is T-00 (Core) with status FAIL: a FAIL is a run; green is Stage 6's question.
head -1 "$JM/with-module-column.results.jsonl" > "$WORK/first.jsonl"
d="$(mproject failonly "$JM/plan-with-module-column.TEST-PLAN.md" "$WORK/first.jsonl" Core Packing)"
mexpect "a FAIL step discharges its own module" "$d" 'PENDING — 1 of 2 discharged; NOT DONE: Packing '
# The same captured plan with its Module cells written as code / bold / lower case (`Packing`, **Dashboard**,
# core): markdown and case are not part of the name. Review of round 2: `Packing` read "no TEST-PLAN row names it".
awk -F'|' 'BEGIN{OFS="|"} $2 ~ /T-/ { gsub(/^ +| +$/, "", $3); n = split($3, a, /, */); $3 = "";
  for (i = 1; i <= n; i++) { v = a[i]; if (v == "Dashboard") v = "**" v "**"; else if (v == "Core") v = "core"; else v = "`" v "`";
    $3 = $3 (i > 1 ? ", " : " ") v } $3 = $3 " " } { print }' "$JM/plan-with-module-column.TEST-PLAN.md" > "$WORK/marked.md"
grep -q '`Packing`' "$WORK/marked.md" && grep -q '\*\*Dashboard\*\*' "$WORK/marked.md" && grep -q '| core |' "$WORK/marked.md" \
  && ok "marked-up plan derived (backticks, bold, lower case)" || bad "could not derive the marked-up plan"
# shellcheck disable=SC2086
d="$(mproject marked "$WORK/marked.md" "$JM/with-module-column.results.jsonl" $PT)"
mexpect "Module cells in backticks/bold/lower case still map → 6 of 6" "$d" 'journeys +PASS — 6 of 6 discharged'
# A module the plan never names.
d="$(mproject unplanned "$JM/plan-with-module-column.TEST-PLAN.md" "$JM/with-module-column.results.jsonl" Core Reporting)"
mexpect "a module no row names → PENDING with that reason" "$d" 'Reporting\(no TEST-PLAN row names this module\)'
# Captured plan with no Module column: nothing can be mapped, said once.
d="$(mproject nocol "$JM/plan-no-module-column.TEST-PLAN.md" "$JM/no-module-column.results.jsonl" MasterData PurchaseRequests)"
mexpect "plan without a Module column → PENDING 0 of 2" "$d" 'PENDING — 0 of 2 discharged'
mexpect "plan without a Module column → reason stated once" "$d" 'NO RUN OF THIS MODULE: MasterData PurchaseRequests — TEST-PLAN.md has no table with a Module column: add a `Module` column'
d="$(mproject noplan - "$JM/with-module-column.results.jsonl" Core)"
mexpect "no TEST-PLAN.md → PENDING with reason" "$d" 'Core — no docs/progress/TEST-PLAN.md'
# Runs that prove only that the runner started: still no run, whatever the plan says.
for c in empty note-only no-status not-a-verdict; do
  case "$c" in
    empty) : > "$WORK/$c.jsonl" ;;
    note-only) printf '%s\n' '{"t":"2026-11-13T10:00:00.000Z","run":"r1","note":"Login refused; waited 60 s, retry once","user":"employee"}' > "$WORK/$c.jsonl" ;;
    no-status) printf '%s\n' '{"t":"2026-11-13T10:00:00.000Z","run":"r1","id":"T-00","scenario":"J1","step":"open card"}' > "$WORK/$c.jsonl" ;;
    not-a-verdict) printf '%s\n' '{"t":"2026-11-13T10:00:00.000Z","run":"r1","id":"T-00","status":"STARTED"}' > "$WORK/$c.jsonl" ;;
  esac
  d="$(mproject "jsonl-$c" "$JM/plan-with-module-column.TEST-PLAN.md" "$WORK/$c.jsonl" Core)"
  mexpect "results.jsonl $c → PENDING" "$d" 'PENDING — 0 of 1 discharged; NOT DONE: Core '
done
d="$(mproject jsonl-no-file "$JM/plan-with-module-column.TEST-PLAN.md" - Core)"
mexpect "no results.jsonl → PENDING" "$d" 'PENDING — 0 of 1 discharged; NOT DONE: Core '

echo "passed $PASS, failed $FAIL"
[ "$FAIL" -eq 0 ]
