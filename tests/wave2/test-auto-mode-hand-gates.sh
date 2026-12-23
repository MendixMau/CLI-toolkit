#!/usr/bin/env bash
# Fixture for #624: under `Interview mode: auto` a ✋ Stage 3/4 decision recorded ASSUMED with
# consentBy: auto-mode passes its gate; in every other mode it does not; every run lists the
# auto-mode ✋ decisions still unconfirmed; Stage 6 (release readiness) FAILs until a person
# confirms each one (Status CONFIRMED, consentBy a person).
#
#   tests/wave2/test-auto-mode-hand-gates.sh bin/gate-check.sh
#
# Positive control: on the pre-#624 script (origin/master 5160151) 17 of 28 checks fail — T1/T2
# (Stage 3/4 FAIL under auto), the FAIL-hint and pending-line checks of T3, all of T4/T5 (no
# release check). Keep the script under the toolkit's bin/ — TOOLKIT_DIR comes from it.
# The row and sign-off shapes are the ones a real unattended project wrote (#624 field run).
set -uo pipefail
GATE="${1:?usage: test-auto-mode-hand-gates.sh /path/to/gate-check.sh}"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/auto624.XXXXXX")"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
export MXTK_NO_FETCH=1
unset CLAUDE_INTERVIEW_MODE

AUTO3='| 3 | Module boundaries: Orders, Approval | ASSUMED | consentBy: auto-mode, consentAt: 2026-11-05T10:00Z; rejected: one module |'
AUTO4='| 4 | Build plan approved | ASSUMED | consentBy: auto-mode, consentAt: 2026-11-05T10:05Z |'

# $1 name, $2 the Interview mode line ("" = none), $3/$4 the Stage 3/4 decision rows.
mkproj() {
  d="$WORK/$1"; mkdir -p "$d/architecture/modules/Orders" "$d/design/wireframes" "$d/knowledge-base/brd" "$d/ui-reviews"
  printf '{"id":"F001","modules":["Orders"],"useCases":[]}\n' > "$d/knowledge-base/brd/F001.brd.json"
  { echo "# PROJECT.md — fixture"; echo "Toolkit commit: none"; echo "Entry mode: requirements-driven"
    echo "Waived artifact process-map: this fixture is not about the map (test-process-map-owed.sh is)"
    [ -n "$2" ] && echo "Interview mode: $2"
    printf '\n## Decisions\n\n| Stage | Decision | Status | Notes |\n|---|---|---|---|\n'
    echo "$3"; echo "$4"; } > "$d/PROJECT.md"
  printf '# fit-gap\nrow\n' > "$d/architecture/fit-gap.md"
  printf '# bp\nx\n' > "$d/architecture/blueprint.md"
  sleep 1
  printf '<html>\n' > "$d/architecture/blueprint.html"
  printf '<html>\n' > "$d/design/design-system.html"
  # a design system that meets the Stage 3 floor (bin/lib/ds-floor.sh; captured, fixtures/ds-floor/CAPTURE.md)
  cp "$(dirname "${BASH_SOURCE[0]}")/fixtures/ds-floor/purchase-requests.ds.css" "$d/design/ds.css"
  printf '<html>\n' > "$d/design/wireframes/orders.html"
  printf '# brief\n' > "$d/architecture/modules/Orders/module-brief.md"
  printf '%s\n' '# Plan' '' \
    '| # | Kind | Step | Produces / Proves | Depends on | Skills | State |' '|---|---|---|---|---|---|---|' \
    '| 1 | `BRIEF` | Check `architecture/modules/Orders/module-brief.md` exists | Brief | — | none | not built |' \
    '| 2 | `BUILD` | 010-domain.mdl | domain | 1 | none | not built |' \
    '| 3 | `PROVE` | mxcli check | 0 errors | 2 | none | not built |' \
    '| 4 | `HARNESS` | `bin/verify-module.sh Orders` | close | 3 | none | not built |' \
    '| 5 | `HARNESS` | process-coherence-pass.md on Orders | coherence | 4 | none | not built |' \
    '| 6 | `RUN` | `gate-check.sh <project> 5` | gate | 5 | none | not built |' > "$d/architecture/build-plan.md"
  printf '<html>report</html>\n' > "$d/test-report.html"
  printf '<html>review</html>\n' > "$d/ui-reviews/ui-review-2026-11-05.html"
  echo "$d"
}
run()  { "$GATE" --no-html "$1" 2>&1; }
line() { printf '%s\n' "$1" | grep "^Stage $2 " | head -1; }
NOTE='✋ decision(s) assumed by auto-mode — confirm before release'

echo "== T1: Interview mode: auto — auto-mode ASSUMED rows pass Stages 3 and 4 =="
P="$(mkproj t1 auto "$AUTO3" "$AUTO4")"; O="$(run "$P")"
case "$(line "$O" 3)" in *PASS*auto-mode*) ok "Stage 3 PASS, and the line says auto-mode" ;; *) bad "Stage 3 under auto: $(line "$O" 3)" ;; esac
case "$(line "$O" 4)" in *PASS*auto-mode*) ok "Stage 4 PASS, and the line says auto-mode" ;; *) bad "Stage 4 under auto: $(line "$O" 4)" ;; esac
case "$O" in *"2 $NOTE: PROJECT.md:"*"(Stage 3), PROJECT.md:"*"(Stage 4)"*) ok "the run lists both as unconfirmed, by id" ;; *) bad "no/incorrect pending line: $(printf '%s\n' "$O" | grep -i 'auto-mode —')" ;; esac

echo "== T2: the alias 'unattended' resolves to auto =="
P="$(mkproj t2 unattended "$AUTO3" "$AUTO4")"; O="$(run "$P")"
case "$(line "$O" 3)$(line "$O" 4)" in *PASS*PASS*) ok "Stages 3 and 4 PASS under 'unattended'" ;; *) bad "alias: $(line "$O" 3) / $(line "$O" 4)" ;; esac

echo "== T3: every other mode — the same rows still FAIL Stages 3 and 4 =="
for m in "" steering assist; do
  P="$(mkproj "t3${m:-none}" "$m" "$AUTO3" "$AUTO4")"; O="$(run "$P")"
  case "$(line "$O" 3)" in *FAIL*"no Stage-3 CONFIRMED"*"passes only under Interview mode: auto"*) ok "Stage 3 FAIL under '${m:-<unset>}', saying why" ;; *) bad "Stage 3 under '${m:-<unset>}': $(line "$O" 3)" ;; esac
  case "$(line "$O" 4)" in *FAIL*"no Stage-4 CONFIRMED"*) ok "Stage 4 FAIL under '${m:-<unset>}'" ;; *) bad "Stage 4 under '${m:-<unset>}': $(line "$O" 4)" ;; esac
  case "$O" in *"2 $NOTE"*) ok "the pending line still prints under '${m:-<unset>}'" ;; *) bad "pending line hidden under '${m:-<unset>}'" ;; esac
done
P="$(mkproj t3c auto "| 3 | Module boundaries | ASSUMED | consentBy: auto-mode |" "| 4 | Plan | ASSUMED | consentBy: Product owner, consentAt: 2026-11-05 |")"; O="$(run "$P")"
case "$(line "$O" 3)" in *FAIL*) ok "auto mode: an auto-mode ASSUMED with no consentAt does not pass" ;; *) bad "no-consentAt row passed: $(line "$O" 3)" ;; esac
case "$(line "$O" 4)" in *FAIL*) ok "auto mode: ASSUMED with a person's consent is still not CONFIRMED at a ✋ gate" ;; *) bad "human ASSUMED passed Stage 4: $(line "$O" 4)" ;; esac

echo "== T4: release readiness — Stage 6 FAILs while an auto-mode ✋ decision is unconfirmed =="
P="$(mkproj t4 auto "$AUTO3" "$AUTO4")"; O="$(run "$P")"
case "$(line "$O" 6)" in *FAIL*"2 hand-gate decision(s) assumed by auto-mode"*"(Stage 3)"*"underlying check: PASS"*) ok "Stage 6 FAIL names the ids and keeps the underlying verdict" ;; *) bad "Stage 6: $(line "$O" 6)" ;; esac
"$GATE" --no-html "$P" 6 >/dev/null 2>&1; rc=$?; [ "$rc" = 1 ] && ok "gate-check <project> 6 exits 1" || bad "Stage 6 query exit $rc with an unconfirmed release"
"$GATE" --no-html "$P" 4 >/dev/null 2>&1; rc=$?; [ "$rc" = 0 ] && ok "gate-check <project> 4 exits 0 under auto (the unattended run proceeds)" || bad "Stage 4 query exit $rc under auto"
printf '\nWaived stage 6: no test pass in this slice\n' >> "$P/PROJECT.md"; O="$(run "$P")"
case "$(line "$O" 6)" in *FAIL*"assumed by auto-mode"*) ok "a stage-6 waiver does not excuse an unconfirmed decision" ;; *) bad "waiver hid it: $(line "$O" 6)" ;; esac

echo "== T5: a row marked CONFIRMED but still stamped auto-mode is not a confirmation =="
P="$(mkproj t5 auto "| 3 | Module boundaries | CONFIRMED | consentBy: auto-mode, consentAt: 2026-11-05 |" "$AUTO4")"; O="$(run "$P")"
case "$(line "$O" 6)" in *FAIL*"2 hand-gate"*) ok "still counted until consentBy names a person" ;; *) bad "auto-mode CONFIRMED cleared it: $(line "$O" 6)" ;; esac
printf '%s\n' '' '## Sign-off' '' 'Confirmed by: auto-mode 2026-11-05' > "$P/triage.md"; O="$(run "$P")"
case "$O" in *"3 $NOTE"*"triage.md (Stage 0 sign-off)"*) ok "a triage.md signed by auto-mode is listed too" ;; *) bad "triage auto sign-off missed: $(printf '%s\n' "$O" | grep 'auto-mode —')" ;; esac
printf '%s\n' '' '## Sign-off' '' 'Confirmed by: ASSUMED under Interview mode: auto on 2026-10-27 (user asked for an unattended run).' > "$P/triage.md"; O="$(run "$P")"
case "$O" in *"3 $NOTE"*"triage.md (Stage 0 sign-off)"*) ok "the field shape 'ASSUMED under Interview mode: auto' is listed too" ;; *) bad "field-shape triage sign-off missed" ;; esac

echo "== T6: confirm or overturn clears it — consentBy a person =="
P="$(mkproj t6 auto "| 3 | Module boundaries: Orders, Approval | CONFIRMED | consentBy: Product owner, consentAt: 2026-11-06 |" "| 4 | Build plan approved | CONFIRMED | consentBy: Product owner, consentAt: 2026-11-06 |")"; O="$(run "$P")"
case "$(line "$O" 3)$(line "$O" 4)" in *PASS*PASS*) ok "Stages 3 and 4 PASS on the human confirmation" ;; *) bad "$(line "$O" 3) / $(line "$O" 4)" ;; esac
case "$(line "$O" 6)" in *PASS*) ok "Stage 6 PASS once confirmed" ;; *) bad "Stage 6 after confirm: $(line "$O" 6)" ;; esac
case "$O" in *"$NOTE"*) bad "pending line still printed after confirm" ;; *) ok "no pending line once confirmed" ;; esac
# Overturned instead of confirmed: any status, consentBy a person — the release check clears too.
P="$(mkproj t6o auto "| 3 | Module boundaries: one module instead | CONFIRMED | consentBy: Product owner, consentAt: 2026-11-06 |" "| 4 | Build plan approved | MOOT | overturned, consentBy: Product owner, consentAt: 2026-11-06 |")"; O="$(run "$P")"
case "$O" in *"$NOTE"*) bad "overturned row still listed" ;; *) ok "an overturned row (consentBy a person, any status) leaves the list" ;; esac
case "$(line "$O" 6)" in *"assumed by auto-mode"*) bad "Stage 6 still blocked after overturn: $(line "$O" 6)" ;; *) ok "Stage 6 no longer blocked by it" ;; esac
P="$(mkproj t6 auto "| 3 | Module boundaries: Orders, Approval | CONFIRMED | consentBy: Product owner, consentAt: 2026-11-06 |" "| 4 | Build plan approved | CONFIRMED | consentBy: Product owner, consentAt: 2026-11-06 |")"
# Same after the mode is switched back: the confirmation, not the mode, is what clears it.
sed -i.bak 's/^Interview mode: auto$/Interview mode: steering/' "$P/PROJECT.md"; rm -f "$P/PROJECT.md.bak"; O="$(run "$P")"
case "$(line "$O" 3)$(line "$O" 4)$(line "$O" 6)" in *PASS*PASS*PASS*) ok "steering: confirmed rows pass 3, 4 and 6" ;; *) bad "steering after confirm: $(line "$O" 6)" ;; esac

echo "== T7: RELEASE CANDIDATE (auto-mode) — named line when the ✋ confirmations are all that fails Stage 6 =="
# The register is CAPTURED from an unattended field build (fixtures/auto-mode-register/CAPTURE.md).
CAP="$(cd "$(dirname "$0")" && pwd)/fixtures/auto-mode-register/decisions-table.md"
RCL='Stage 6: RELEASE CANDIDATE (auto-mode) — all Stage 6 checks PASS;'
want=$(grep -cE '^\| *[0347] \|.*consentBy: auto-mode' "$CAP")
P="$(mkproj t7 auto "" "")"
# The scratch project has no intake, triage, KB or BRDs: stages P-2 are waived with a reason, so every stage
# before 6 reads PASS, WAIVED or MANUAL, as on a finished field build.
{ sed -n '1,/^## Decisions/p' "$P/PROJECT.md"; echo; cat "$CAP"; echo
  for st in P 0 1 2; do echo "Waived stage $st: fixture scaffold, not under test here"; done
  # Round 4: RC also needs every obligation discharged; the scaffold performs no pass, so each is waived.
  for ob in $(awk -F'\t' '!/^#/ && NF>=9 && $1!="obligation" {print $1}' "$(dirname "$GATE")/lib/obligations.tsv"); do
    echo "Waived obligation $ob: fixture scaffold, not under test here"; done
} > "$P/PROJECT.md.new" && mv "$P/PROJECT.md.new" "$P/PROJECT.md"
O="$(run "$P")"
case "$(line "$O" 6)" in *FAIL*"underlying check: PASS"*) ok "captured register: Stage 6 verdict stays FAIL" ;; *) bad "captured register Stage 6: $(line "$O" 6)" ;; esac
case "$O" in *"$RCL $want ✋ decision(s) await a person: PROJECT.md:"*) ok "the RELEASE CANDIDATE line names all $want ids" ;; *) bad "no/incorrect RC line: $(printf '%s\n' "$O" | grep 'RELEASE CANDIDATE')" ;; esac
"$GATE" --no-html "$P" 6 >/dev/null 2>&1; rc=$?; [ "$rc" = 1 ] && ok "exit code unchanged (1)" || bad "exit $rc with a release candidate"
# Round 4: the same register with the look obligation no longer waived: an owed pass holds the line back
# (field: SampleAppA printed RELEASE CANDIDATE while its look read STALE).
sed -i.bak '/^Waived obligation look:/d' "$P/PROJECT.md"; rm -f "$P/PROJECT.md.bak"; O="$(run "$P")"
case "$O" in *"$RCL"*) bad "RC printed while the look obligation is owed" ;; *) ok "no RC line while an obligation is owed" ;; esac
case "$O" in *"Stage 6: NOT A RELEASE CANDIDATE"*"look PENDING"*) ok "says which obligation holds it (look PENDING)" ;; *) bad "no NOT-A-RC line naming look: $(printf '%s\n' "$O" | grep 'RELEASE CANDIDATE')" ;; esac
echo "Waived obligation look: fixture scaffold, not under test here" >> "$P/PROJECT.md"
# Round 4 (composition review): the register's Current stage line is an EARLIER run's readout. This is
# the line ham-build-sampleappa @ f17e8a6 carried (verbatim) while the same gate-check printed Stage 6;
# final-look must be judged at this run's derived stage, not at the line's "Stage 5".
cp "$P/PROJECT.md" "$P/PROJECT.md.keep"
sed -i.bak '/^Waived obligation final-look:/d' "$P/PROJECT.md"; rm -f "$P/PROJECT.md.bak"
printf '\n## Current stage\n\n%s\n' '**Stage 5 — Build**, in progress (manual gate: its verdict is a Decisions row, not a file) — gates passed: P, 0, 1, 2, 3, 4 · manual: 5 (derived by gate-check on 2026-12-09; re-run it rather than editing this line).' >> "$P/PROJECT.md"
O="$(run "$P")"
case "$O" in *"NOT YET DUE — owed from stage 6; the register's Current stage is 5"*) bad "final-look still judged at the register's stale Stage 5" ;; *) ok "final-look not judged at the register's stale 'Stage 5' line (SampleAppA's real line)" ;; esac
case "$O" in *"Obligation final-look (re-read at this run's Stage 6) PENDING"*) ok "final-look re-read at this run's Stage 6: PENDING" ;; *) bad "no final-look re-read" "$(printf '%s\n' "$O" | grep final-look)" ;; esac
case "$O" in *"NOT A RELEASE CANDIDATE"*"final-look PENDING"*) ok "the RC line names final-look PENDING, not NOT-YET-DUE" ;; *) bad "RC line" "$(printf '%s\n' "$O" | grep 'RELEASE CANDIDATE')" ;; esac
# resume (#44): one verdict, whether it is judged at once (close file there) or at the re-read; status.sh reads both.
sed -i.bak '/^Waived obligation resume:/d' "$P/PROJECT.md"; rm -f "$P/PROJECT.md.bak"; mkdir -p "$P/docs/progress"; C="$P/docs/progress/STAGE6-CLOSE.md"
( . "$(dirname "$GATE")/lib/resume-template.sh"; mxtk_resume_template /tk ) > "$P/docs/progress/RESUME.md"
for w in "with a close file" "without one"; do
  if [ "$w" = "without one" ]; then [ ! -f "$C" ] || mv "$C" "$C.keep"; else [ -f "$C" ] || { echo '# close' > "$C"; made=1; }; fi
  O="$(run "$P")"; n="$(printf '%s\n' "$O" | grep -c '^Obligation resume .*PENDING')"
  [ "$n" = 1 ] && ok "resume $w: one PENDING line" || bad "resume $w: $n PENDING lines" "$(printf '%s\n' "$O" | grep '^Obligation resume')"
done
V="$(MXTK_NO_FETCH=1 bash "$(dirname "$GATE")/status.sh" "$P" 2>&1 | grep 'obligations pending')"
case "$V" in *"(re-read"*) bad "status.sh shows the re-read note as a verdict" "$V" ;; *"final-look: PENDING"*) ok "status.sh names a re-read obligation by its verdict" ;; *) bad "status.sh" "$V" ;; esac
[ -n "${made:-}" ] || mv "$C.keep" "$C"; rm -f "$C.keep" "$P/docs/progress/RESUME.md"
mv "$P/PROJECT.md.keep" "$P/PROJECT.md"
# Only the process map owed (Stage 3 is not waived here): no candidate, the line says why, and final-look is still re-read.
sed -i.bak '/^Waived artifact process-map:/d; /^Waived obligation final-look:/d' "$P/PROJECT.md"; rm -f "$P/PROJECT.md.bak"; O="$(run "$P")"
case "$O" in *"NOT A RELEASE CANDIDATE — the process map is still owed (Stage 3 "*"final-look PENDING"*) ok "an owed process map holds the RC line back, next to the owed pass" ;; *) bad "RC line with the map owed" "$(printf '%s\n' "$O" | grep 'RELEASE CANDIDATE')" ;; esac
printf '%s\n' "Waived artifact process-map: fixture" "Waived obligation final-look: fixture" >> "$P/PROJECT.md"
# The same register with Stage 2 no longer waived: no BRD validation, Stage 2 PENDING → no candidate.
sed -i.bak '/^Waived stage 2:/d' "$P/PROJECT.md"; rm -f "$P/PROJECT.md.bak"; O="$(run "$P")"
case "$(line "$O" 2)" in *PENDING*) ok "Stage 2 PENDING with its waiver removed" ;; *) bad "Stage 2: $(line "$O" 2)" ;; esac
case "$O" in *"$RCL"*) bad "RC printed while Stage 2 is PENDING" ;; *) ok "no RC line while an earlier stage is PENDING" ;; esac
case "$(line "$O" 6)" in *FAIL*"underlying check: PASS"*) ok "Stage 6 itself unchanged (FAIL, underlying PASS)" ;; *) bad "Stage 6: $(line "$O" 6)" ;; esac
P="$(mkproj t7b auto "$AUTO3" "$AUTO4")"; rm -f "$P/test-report.html"; O="$(run "$P")"
case "$O" in *"RELEASE CANDIDATE"*) bad "RC printed while a Stage 6 check itself is not green: $(line "$O" 6)" ;; *) ok "no RC line while a Stage 6 check is not green" ;; esac
P="$(mkproj t7c auto "| 3 | Module boundaries | CONFIRMED | consentBy: Product owner, consentAt: 2026-11-06 |" "| 4 | Plan | CONFIRMED | consentBy: Product owner, consentAt: 2026-11-06 |")"; O="$(run "$P")"
case "$O" in *"RELEASE CANDIDATE"*) bad "RC line after every decision is confirmed" ;; *) ok "no RC line once confirmed (Stage 6 PASS)" ;; esac

rm -rf "$WORK"
echo ""; echo "passed: $PASS  failed: $FAIL"
[ "$FAIL" -eq 0 ]
