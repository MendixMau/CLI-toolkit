#!/usr/bin/env bash
# Fixture for the PLAN BEFORE BUILD guard of project-bin/row.sh (issue #41): `apply` and `body` refuse the first model
# script until `gate-check.sh <p> build-ready` passes or PROJECT.md records why not. No Mendix CLI needed: the guard
# runs before the CLI is looked for, so an allowed `apply` ends in "no mendix at" here.
#
# Usage: bash tests/wave2/test-row-plan-guard.sh project-bin/row.sh
#
#   G1  a real init-project.sh scaffold: body and apply refused (exit 2, empty stdout), the missing items and the
#       build-ready, kickoff and waive commands named; lint and dry are not refused
#   G2  each command the message prints clears it: kickoff --mode poc, --waive 4, and build-ready on hand-written files
#   G3  registers that never owe it: existing-app-change, a-la-carte, Adopted at stage 5; adopted at 3 still owes it
#   G4  applied rows: GATE-LOG ids as three field builds wrote them (test-only lines, a FAIL, or an id with no script do
#       not count); a commit that changed the .mpr with a script (single tree and app/), but not the scaffold commit
#   G5  CRLF in PROJECT.md, CLAUDE.local.md and GATE-LOG.tsv; a project path with a space
#   G6  no toolkit clone, or a gate that gives no verdict: one warning, not refused
set -uo pipefail
SUT="${1:?usage: test-row-plan-guard.sh /path/to/project-bin/row.sh}"
case "$SUT" in /*) ;; *) SUT="$PWD/$SUT" ;; esac
TK="$(cd "$(dirname "$SUT")/.." && pwd)"
WORK="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/row plan.XXXXXX")" && pwd -P)" || exit 2
trap 'rm -rf "$WORK"' EXIT
export MXTK_NO_GUIDE=1 MXTK_NO_REPORT_OPEN=1 MXTK_NO_FETCH=1 MXTK_LEAKGUARD_DENYFILE="$WORK/deny"
unset MXTK_ROOT MXTK_SKIP_GATES CLAUDE_INTERVIEW_MODE GATE_REGISTER
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/       /'; }

bash "$TK/bin/init-project.sh" "$WORK/base" > "$WORK/init.log" 2>&1 || { echo "init-project.sh failed"; tail -5 "$WORK/init.log"; exit 2; }
mkdir -p "$WORK/base/scripts" "$WORK/base/docs/progress"; cp "$SUT" "$WORK/base/bin/row.sh"
printf '(import (scheme base) (mendix))\n(create-module! (quote M))\n' > "$WORK/base/scripts/01-core.scm"
P="$WORK/p"
mk() { rm -rf "$P"; cp -R "$WORK/base" "$P"; }
row() { MENDIX_BIN=/nonexistent sh "$P/bin/row.sh" "$1" "${2:-01-core}" > "$WORK/out" 2> "$WORK/err"; rc=$?; err="$(cat "$WORK/err")"; }
allowed() { row body; [ $rc = 0 ] && grep -q create-module "$WORK/out" && [ -z "$err" ] && ok "$1" || bad "$1 (rc $rc)" "$err"; }
refused() { row body; [ $rc = 2 ] && [ ! -s "$WORK/out" ] && case "$err" in *"row: REFUSED:"*"'01-core'"*) true ;; *) false ;; esac && ok "$1" || bad "$1 (rc $rc)" "$err"; }
glog() { printf 'time\trow\tgate\tresult\tseconds\n2026-12-09 12:00:00\t%s\t%s\t%s\t7\n' "$1" "$2" "$3" > "$P/docs/progress/GATE-LOG.tsv"; }

echo "== G1: a fresh scaffold =="
mk; refused "G1 body refused, exit 2, nothing on stdout"
for want in "✗ no module brief" "✗ no wireframes" "✗ no design system" "\"$TK/bin/gate-check.sh\" \"$P\" build-ready" \
            "\"$TK/bin/kickoff.sh\" \"$P\" --mode" "\"$TK/bin/gate-check.sh\" \"$P\" --waive 4 --reason" \
            "\"$TK/bin/gate-check.sh\" \"$P\" --adopt 5 --reason"; do
  case "$err" in *"$want"*) ok "G1 names: ${want##*/}" ;; *) bad "G1 does not name: $want" "$err" ;; esac
done
case "$err" in *"init-project.sh"*) bad "G1 names init although PROJECT.md exists" ;; *) ok "G1 no init line when PROJECT.md exists" ;; esac
row apply; [ $rc = 2 ] && case "$err" in *"row: REFUSED"*) true ;; *) false ;; esac && ok "G1 apply refused" || bad "G1 apply (rc $rc)" "$err"
for v in lint dry; do row $v; case "$err" in *REFUSED*) bad "G1 $v refused" "$err" ;; *"no mendix at"*) ok "G1 $v is not refused" ;; *) bad "G1 $v" "$err" ;; esac; done

row plan ""; [ $rc = 2 ] && [ ! -s "$WORK/out" ] && case "$err" in "row: REFUSED:"*) true ;; *) false ;; esac && ok "G1 plan, the check bin/mcp-call.py asks: refused, exit 2" || bad "G1 plan (rc $rc)" "$err"

echo "== G2: each printed command clears it =="
mk; bash "$TK/bin/kickoff.sh" "$P" --mode poc --by tester > /dev/null 2>&1; allowed "G2 kickoff --mode poc"
row plan ""; [ $rc = 0 ] && [ -z "$err" ] && [ ! -s "$WORK/out" ] && ok "G2 plan: exit 0, silent" || bad "G2 plan (rc $rc)" "$err"
mk; bash "$TK/bin/gate-check.sh" "$P" --waive 4 --reason "trial" > /dev/null 2>&1; allowed "G2 --waive 4 --reason"
row apply; case "$err" in *"no mendix at"*) ok "G2 apply passes the guard too" ;; *) bad "G2 apply" "$err" ;; esac
mk; bash "$TK/bin/gate-check.sh" "$P" --adopt 5 --reason "build under way" > /dev/null 2>&1; allowed "G2 --adopt 5 --reason"
mk; rm "$P/PROJECT.md"; refused "G2 no PROJECT.md: refused"
i="${err%%--waive 4*}"; case "$i" in *"\"$TK/bin/init-project.sh\" \"$P\""*) ok "G2 names init-project.sh, before the waiver" ;; *) bad "G2 init not named first" "$err" ;; esac
bash "$TK/bin/init-project.sh" "$P" > /dev/null 2>&1; bash "$TK/bin/gate-check.sh" "$P" --waive 4 --reason "trial" > /dev/null 2>&1; allowed "G2 init, then the waiver, clears it"
mk; mkdir -p "$P/analysis/App"; mv "$P/PROJECT.md" "$P/analysis/App/"; bash "$TK/bin/gate-check.sh" "$P" --waive 4 --reason "trial" > /dev/null 2>&1; allowed "G2 a waiver in analysis/<name>/PROJECT.md is read"
mk; bash "$TK/bin/kickoff.sh" "$P" --mode requirements-driven --by tester > /dev/null 2>&1; refused "G2 requirements-driven without a plan still refused"
case "$err" in *"No entry mode"*) bad "G2 kickoff named although a mode is declared" "$err" ;; *) ok "G2 no kickoff line once a mode is declared" ;; esac
if command -v jq >/dev/null 2>&1; then
  mkdir -p "$P/architecture/modules/M" "$P/design/wireframes" "$P/analysis"
  echo '# Module brief' > "$P/architecture/modules/M/module-brief.md"; echo '<html></html>' > "$P/design/wireframes/M.html"; echo ':root{--c:#123}' > "$P/design/ds.css"
  refused "G2 files there, open questions never examined: refused"
  case "$err" in *"Gate NOT EVALUATED for open questions"*) ok "G2 names that reason" ;; *) bad "G2 reason" "$err" ;; esac
  printf '# SME questions\n\n| ID | Question | Status |\n|---|---|---|\n' > "$P/analysis/sme-questions.md"
  allowed "G2 build-ready passes on hand-written files, no stamp needed"
  # MXTK_SKIP_GATES=1 makes a gate run visible: it gives no verdict, so row.sh warns. No warning = the stamp was used.
  gate_ran() { MXTK_SKIP_GATES=1 row body; case "$err" in *"gave no build-ready verdict"*) return 0 ;; esac; return 1; }
  sleep 1; echo ';' >> "$P/scripts/01-core.scm"; echo x > "$P/App.mpr.lock"; rm "$P/App.mpr.lock"; allowed "G2 (one run after a root change)"
  echo ';' >> "$P/scripts/01-core.scm"; gate_ran && bad "G2 the gate runs again on an unchanged plan" || ok "G2 unchanged plan: the last PASS is reused, no second gate run"
  sleep 1; echo more >> "$P/architecture/modules/M/module-brief.md"; gate_ran && ok "G2 an edited brief: the gate runs again" || bad "G2 an edited brief kept the old PASS"
  allowed "G2 passes again on the edited brief"
  sleep 1; rm "$P/design/wireframes/M.html"; refused "G2 a deleted wireframe: refused although a PASS is on record"
else echo "  NOT RUN: G2 build-ready cases (no jq)"; fi

echo "== G3: registers that never owe it =="
for l in "Entry mode: Requirements-driven — we do not change an existing app" "Entry mode: Migration or change an existing app"; do mk; printf '%s\n' "$l" >> "$P/PROJECT.md"; refused "G3 $l"; done
for l in "Entry mode: Change an existing app" "Entry mode: existing-app-change" "Entry mode: a-la-carte" "Adopted at stage: 5 — build was underway"; do mk; printf '%s\n' "$l" >> "$P/PROJECT.md"; allowed "G3 $l"; done
mk; echo "Adopted at stage: 3 — specs came from elsewhere" >> "$P/PROJECT.md"; refused "G3 adopted at 3 still owes Stage 4"

echo "== G4: applied rows =="
mk; mv "$P/scripts/01-core.scm" "$P/scripts/hub-domain.scm"; glog hub-domain check PASS; row body hub-domain; [ $rc = 0 ] && ok "G4 row hub-domain, no digit, hub-domain.scm" || bad "G4 hub-domain (rc $rc)" "$err"
for id in 01 01-core Hub:01-core; do mk; cp "$P/scripts/01-core.scm" "$P/scripts/done-01-core.scm"; mv "$P/scripts/01-core.scm" "$P/scripts/02-next.scm"; glog "$id" check PASS
  row body 02-next; [ $rc = 0 ] && ok "G4 GATE-LOG row $id, script renamed done-01-core.scm" || bad "G4 done- $id (rc $rc)" "$err"; done
for id in 01 01-core Hub:01-core core-01; do mk; glog "$id" check PASS; allowed "G4 GATE-LOG row $id"; done
mk; glog 01 check FAIL; refused "G4 a FAIL is no applied row"
mk; glog 01 test PASS; refused "G4 a test line is no applied row"
mk; glog core check PASS; refused "G4 a word that is only part of a script name is no applied row"
mk; glog baseline check PASS; refused "G4 a check of the blank app is no applied row"
for d in . app; do
  mk; mkdir -p "$P/$d"; echo one > "$P/$d/App.mpr"
  g() { git -C "$P" -c user.name=t -c user.email=t@t -c commit.gpgsign=false -c core.hooksPath=/dev/null "$@" > /dev/null 2>&1; }
  g init; g add -A; g commit -m scaffold; refused "G4 [$d] the scaffold commit (model added with a script) is no applied row"
  echo two > "$P/$d/App.mpr"; g commit -am "theme"; refused "G4 [$d] a model change without a script is no applied row"
  echo three > "$P/$d/App.mpr"; echo '; done' >> "$P/scripts/01-core.scm"; g commit -am "Row 01"; allowed "G4 [$d] a commit of script and model is"
done

echo "== G5: CRLF =="
crlf() { awk '{ sub(/\r$/, ""); printf "%s\r\n", $0 }' "$1" > "$1.x" && mv "$1.x" "$1"; }
mk; crlf "$P/CLAUDE.local.md"; crlf "$P/PROJECT.md"; refused "G5 CRLF scaffold: refused, the toolkit row is read"
mk; echo "Waived stage 4: trial" >> "$P/PROJECT.md"; crlf "$P/PROJECT.md"; crlf "$P/CLAUDE.local.md"; allowed "G5 CRLF waiver"
mk; glog 01 check PASS; crlf "$P/docs/progress/GATE-LOG.tsv"; allowed "G5 CRLF GATE-LOG"

echo "== G6: cannot check =="
mk; rm "$P/CLAUDE.local.md"; row body
[ $rc = 0 ] && case "$err" in *"warning: plan not checked, no toolkit clone"*) true ;; *) false ;; esac && ok "G6 no toolkit clone: warning, goes on" || bad "G6 (rc $rc)" "$err"
mk; export MXTK_SKIP_GATES=1; row body; unset MXTK_SKIP_GATES
[ $rc = 0 ] && case "$err" in *"warning: plan not checked, gate-check.sh gave no build-ready verdict"*) true ;; *) false ;; esac && ok "G6 no verdict: warning, goes on" || bad "G6 no verdict (rc $rc)" "$err"

echo "test-row-plan-guard: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
