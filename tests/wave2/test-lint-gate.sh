#!/usr/bin/env bash
# Usage: bash test-lint-gate.sh [path-to-mendix-gate.sh]
#
# Fixture for `bin/mendix-gate.sh lint` (project-bin/mendix-gate.sh). No Mendix CLI needed: `lint --from` parses a
# captured output. Golden input is CAPTURED, never hand-written (fixtures/mendix-check-gnu/, all Mendix CLI 11.16.1,
# Linux x64; verbatim, the probe's "$ cmd" and "[exit=...]" wrapper lines cut off):
#   probe-blank-wdb-info.txt     `mendix check --gnu -w -d -b --info` on a blank app (probe 01-check-blank.txt)
#   probe-blank-plain.txt        `mendix check --gnu` on the same app: warnings and notes NOT shown
#   probe-positive-wdb-info.txt  same flags after adding an entity with no access rule (probe 02-positive-control.txt)
#   r2s-errors-wdb-info.txt      scratch project r2s: positive control plus a microflow with two real errors
#   build1-final-check-all.txt   a built one-module app at Stage 6 close (field run build1, quality/final)
#   build1-final-module-names.txt  the same app, `--module-names Requisitions`
#   vendor-repro-cw8561-ham-codes.txt   copy of the vendor-repro blank app, taken before its CW8561 was fixed; admin role renamed away from
#                                adminUserRoleName and security production: `--gnu -w -d -b --info --ham-codes`
#   vendor-repro-cw8561-wdb-info.txt    the same app, the same flags WITHOUT --ham-codes (byte-identical: --gnu
#                                already shows the CLI's own codes)
#   vendor-repro-cw8561-mx-w{,-ham-codes}.txt  the same app in mx text, `check -w` without/with --ham-codes
#   ../merge-marker/modeler-merge-marker  the 0-byte file `mendix merge` left beside MINE's .mpr on a conflict (case 14)
# Every count asserted below was read from the CLI's own summary lines and cross-checked by grep here.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SUT="${1:-$HERE/../../project-bin/mendix-gate.sh}"
[ -f "$SUT" ] || { echo "SKIP: subject not found at $SUT"; echo "SCORE: 0/0 nothing to test"; exit 0; }
FX="$HERE/fixtures/mendix-check-gnu"
P=0; F=0
ok()  { P=$((P+1)); echo "  ok   - $1"; }
bad() { F=$((F+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2" | head -12; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/lint-gate.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
PROBE_ALL=Administration,FeedbackModule,WebActions,NanoflowCommons,DataWidgets,MyFirstModule,Atlas_Core,Atlas_Web_Content,System
BUILD_ALL=Administration,FeedbackModule,WebActions,NanoflowCommons,DataWidgets,Requisitions,Atlas_Core,Atlas_Web_Content,System
mk() { rm -rf "$WORK/p"; mkdir -p "$WORK/p/bin"; cp "$SUT" "$WORK/p/bin/mendix-gate.sh"; cp "$(dirname "$SUT")/mendix-bin.sh" "$WORK/p/bin/"; }
G() { MENDIX_BIN=/nonexistent/mendix sh "$WORK/p/bin/mendix-gate.sh" "$@"; }
lint() { local f=$1 own=$2 all=$3; shift 3; G lint "$@" --from "$FX/$f" --modules "$own" --all-modules "$all"; }
has() { printf '%s\n' "$1" | grep -qF -- "$2"; }

# 0. the captures are self-consistent: code-bearing lines == the CLI's own summary totals
for f in probe-blank-wdb-info probe-positive-wdb-info r2s-errors-wdb-info build1-final-check-all build1-final-module-names; do
  n=$(grep -cE ' \[[A-Z]+[0-9]+\]$' "$FX/$f.txt")
  s=$(grep -E '^mendix check: (storage issues|diagnostics): ' "$FX/$f.txt" | grep -oE '[0-9]+ (error|warning|deprecation|note)' | awk '{t+=$1} END{print t+0}')
  [ "$n" = "$s" ] && ok "$f: $n finding lines = the CLI summary total" || bad "$f: $n finding lines vs summary $s"
done

# 1. blank app, no baseline: 8 in-scope warnings fail, notes counted, Marketplace/System named as not reviewed
mk; out=$(lint probe-blank-wdb-info.txt.MISSING MyFirstModule "$PROBE_ALL" 2>&1); rc=$?
[ $rc = 2 ] && ok "a missing --from file is COULD NOT RUN (exit 2)" || bad "missing --from file exit $rc" "$out"
out=$(lint probe-blank-wdb-info.txt MyFirstModule "$PROBE_ALL" r1); rc=$?
[ $rc = 1 ] && has "$out" "GATE lint FAIL: 0 of 8 findings at warning or worse accepted, 8 new" && ok "blank, no baseline: FAIL, 0 of 8 accepted (exit 1)" || bad "blank no baseline" "$out"
has "$out" "notes: 4 (" && ok "blank: 4 notes counted and printed" || bad "blank notes" "$out"
has "$out" "not reviewed (System/Marketplace): 25 finding(s)" && has "$out" "Atlas_Core 10" && ok "blank: 25 Marketplace/System findings named as not reviewed" || bad "blank foreign" "$out"
has "$out" "CW8536 warning  ProjectSecurity/Security\$ProjectSecurity.enableDemoUsers" && ok "app-level (ProjectSecurity) finding is in scope" || bad "app-level scope" "$out"
has "$out" "CW0029" && bad "a Marketplace module's CW0029 leaked into scope" "$out" || ok "Marketplace CW0029 kept out of scope"
l=$(tail -1 "$WORK/p/docs/progress/LINT-LOG.tsv" | cut -f2-9)
[ "$l" = "$(printf 'r1\tFAIL\t8\t0\t8\t4\t25\tMyFirstModule')" ] && ok "LINT-LOG.tsv line: r1 FAIL 8 0 8 4 25" || bad "LINT-LOG line" "$l"
tail -1 "$WORK/p/docs/progress/GATE-LOG.tsv" | cut -f2-4 | grep -qx "$(printf 'r1\tlint\tFAIL')" && ok "GATE-LOG.tsv row with gate lint" || bad "GATE-LOG row" "$(tail -1 "$WORK/p/docs/progress/GATE-LOG.tsv")"

# 2. --accept: reason required; 5 lines make the blank app PASS 8 of 8; duplicate is a no-op
out=$(G lint --accept CW7654 Project 2>&1); rc=$?
[ $rc = 2 ] && ok "--accept without --reason refused (exit 2)" || bad "--accept no reason exit $rc" "$out"
G lint --accept CW7654 Project --reason "CLI reads up to 11.16.0" >/dev/null
G lint --accept CW7665 'ProjectSettings//Settings$WorkflowsProjectSettingsPart' --reason "template storage" >/dev/null
G lint --accept CW8305 '*' --count 4 --reason "run-settings.scm writes them" >/dev/null
G lint --accept CW8446 MyFirstModule.Home_Web --reason "home page not built yet" >/dev/null
G lint --accept CW8536 '*' --reason "demo users: owner decision" >/dev/null
out=$(G lint --accept CW8536 '*' --reason again); has "$out" "already accepted" && ok "duplicate --accept is a no-op" || bad "dup accept" "$out"
[ "$(grep -vc '^code' "$WORK/p/docs/progress/LINT-ACCEPTED.tsv")" = 5 ] && ok "baseline holds 5 lines" || bad "baseline lines" "$(cat "$WORK/p/docs/progress/LINT-ACCEPTED.tsv")"
out=$(lint probe-blank-wdb-info.txt MyFirstModule "$PROBE_ALL" r2); rc=$?
[ $rc = 0 ] && has "$out" "GATE lint PASS: 8 of 8 findings at warning or worse accepted, 0 new" && ok "blank with baseline: PASS 8 of 8 (exit 0)" || bad "blank with baseline" "$out"

# 3. positive control: exactly the one new CW8437, by location
out=$(lint probe-positive-wdb-info.txt MyFirstModule "$PROBE_ALL" r3); rc=$?
n=$(printf '%s\n' "$out" | grep -c '^  C[A-Z][0-9]')
[ $rc = 1 ] && [ "$n" = 1 ] && has "$out" "CW8437 warning  DomainModel of MyFirstModule/Entity 'ProbeNoAccess'" && has "$out" "8 of 9" \
  && ok "positive control: FAIL with exactly 1 new finding, CW8437 on ProbeNoAccess" || bad "positive control (rc $rc, $n new)" "$out"

# 4. output without -w / --info: never a pass
out=$(lint probe-blank-plain.txt MyFirstModule "$PROBE_ALL" r4); rc=$?
[ $rc = 2 ] && has "$out" "COULD NOT RUN" && has "$out" "the CLI summary says 0, 32, 0, 5" && ok "hidden warnings (no -w): COULD NOT RUN, parsed 0 vs summary 32 warnings" || bad "plain output" "$out"
printf 'not a check output\n' > "$WORK/junk.txt"
out=$(G lint --from "$WORK/junk.txt" --modules MyFirstModule --all-modules "$PROBE_ALL"); rc=$?
[ $rc = 2 ] && has "$out" "no summary lines" && ok "no summary lines: COULD NOT RUN" || bad "junk" "$out"

# 5. errors are never accepted, whatever the baseline says
G lint --accept CE0109 '*' --reason "try to accept an error" >/dev/null
out=$(lint r2s-errors-wdb-info.txt MyFirstModule "$PROBE_ALL" r5); rc=$?
[ $rc = 1 ] && has "$out" "CE0109 error  MyFirstModule.LintBroken/End event" && has "$out" "CE7823 error" && has "$out" "8 of 11" \
  && ok "real errors CE0109/CE7823 fail even with CE0109 in the baseline" || bad "errors" "$out"
has "$out" "baseline lines that matched nothing" && has "$out" "CE0109" && ok "a baseline line that matched nothing is printed as stale" || bad "stale line" "$out"

# 6. a built app (field run build1): CW0094 and CW8442 (credential-named constant value committed) are caught
mk; out=$(lint build1-final-check-all.txt Requisitions "$BUILD_ALL" r6); rc=$?
[ $rc = 1 ] && has "$out" "0 of 9" && has "$out" "CW0094 warning  Requisitions.ADM_Assert_Departments/Action activity" && has "$out" "CW8442 warning  ProjectSettings/Constant value" \
  && ok "build1 final: 9 in scope, CW0094 and CW8442 reported" || bad "build1 final" "$out"
has "$out" "notes: 17 (" && has "$out" "25 finding(s)" && ok "build1 final: 17 notes, 25 not reviewed" || bad "build1 counts" "$out"
out=$(lint build1-final-module-names.txt Requisitions "$BUILD_ALL" r7); rc=$?
[ $rc = 1 ] && has "$out" "0 of 2" && has "$out" "notes: 14 (" && has "$out" "not reviewed (System/Marketplace): 0 finding(s)" \
  && ok "build1 --module-names capture: 2 in scope, 14 notes, 0 not reviewed" || bad "build1 module-names" "$out"

# 7. docs/progress/lint-modules overrides the own-module list (no CLI needed when --all-modules is given)
mk; mkdir -p "$WORK/p/docs/progress"; printf '# owned\nMyFirstModule\nAtlas_Core\n' > "$WORK/p/docs/progress/lint-modules"
out=$(G lint --from "$FX/probe-blank-wdb-info.txt" --all-modules "$PROBE_ALL" r8); rc=$?
has "$out" "MyFirstModule,Atlas_Core [docs/progress/lint-modules]" && has "$out" "0 of 18" && has "$out" "not reviewed (System/Marketplace): 15 finding(s)" && ok "lint-modules adds Atlas_Core: 18 in scope (8 + its 10 warnings), 15 not reviewed" || bad "lint-modules" "$out"

# 8. --accept-current seeds only a missing baseline
mk; out=$(G lint --accept-current --reason "adopt" --from "$FX/probe-blank-wdb-info.txt" --modules MyFirstModule --all-modules "$PROBE_ALL"); rc=$?
[ $rc = 0 ] && has "$out" "with 8 line(s)" && ok "--accept-current seeds 8 unique (code, key) lines (CW8305 once per named setting)" || bad "accept-current" "$out"
grep -qxF "$(printf 'CW8305\tProjectSettings/Custom setting '"'"'DTAPMode'"'"'\t1\tadopt')" "$WORK/p/docs/progress/LINT-ACCEPTED.tsv" \
  && ok "--accept-current writes the named key and count: CW8305 'DTAPMode' x1" || bad "accept-current count" "$(cat "$WORK/p/docs/progress/LINT-ACCEPTED.tsv")"
out=$(lint probe-blank-wdb-info.txt MyFirstModule "$PROBE_ALL" r9); [ $? = 0 ] && ok "seeded baseline passes the same output" || bad "seeded pass" "$out"
out=$(G lint --accept-current --reason again --from "$FX/probe-blank-wdb-info.txt" --modules MyFirstModule --all-modules "$PROBE_ALL" 2>&1); rc=$?
[ $rc = 2 ] && has "$out" "only seeds a missing baseline" && ok "--accept-current refuses when a baseline exists" || bad "accept-current twice" "$out"

# 9. counts: a rise at an accepted location fails; old 3-column files read as count 1
B="$WORK/p/docs/progress/LINT-ACCEPTED.tsv"
mk; mkdir -p "$WORK/p/docs/progress"
printf 'code\tlocation\tcount\treason\n' > "$B"
printf '%s\t%s\t%s\t%s\n' CW8305 '*' 3 three CW7654 Project 1 a CW7665 'ProjectSettings//Settings$WorkflowsProjectSettingsPart' 1 b \
  CW8446 MyFirstModule.Home_Web 1 c CW8536 'ProjectSecurity/Security$ProjectSecurity.enableDemoUsers' 1 d >> "$B"
out=$(lint probe-blank-wdb-info.txt MyFirstModule "$PROBE_ALL" c1); rc=$?
[ $rc = 1 ] && has "$out" "7 of 8" && has "$out" "[over the baseline count: 3 accepted at *]" \
  && ok "count 3 at a key with 4 findings: FAIL, the 4th is new and says over the count" || bad "count rise" "$out"
out=$(G lint --accept CW8305 '*' --reason again); has "$out" "already accepted" && ok "--accept on an existing line without --count changes nothing" || bad "accept no count" "$out"
out=$(G lint --accept CW8305 '*' --count 5 --reason x); has "$out" "count 3 -> 5" && ok "--accept --count 5 sets the count" || bad "accept count" "$out"
out=$(lint probe-blank-wdb-info.txt MyFirstModule "$PROBE_ALL" c2); rc=$?
[ $rc = 0 ] && has "$out" "8 of 8" && has "$out" "lower the count" && has "$out" "4 of 5" && ok "count 5 for 4 findings: PASS, line printed as one to lower (4 of 5)" || bad "count lower" "$out"
out=$(G lint --accept CW8305 '*' --count 0 --reason x 2>&1); rc=$?
[ $rc = 2 ] && ok "--count 0 refused (exit 2)" || bad "count 0 exit $rc" "$out"
# an old file (field run build2's shape: code, location, reason; no count column)
printf 'code\tlocation\treason\n' > "$B"
printf '%s\t%s\t%s\n' CW8305 '*' old CW7654 Project old CW7665 '*' old CW8446 MyFirstModule.Home_Web old CW8536 '*' old >> "$B"
out=$(lint probe-blank-wdb-info.txt MyFirstModule "$PROBE_ALL" c3); rc=$?
[ $rc = 1 ] && has "$out" "5 of 8" && [ "$(printf '%s\n' "$out" | grep -c 'over the baseline count: 1 accepted at \*')" = 3 ] \
  && ok "old file: a line without a count accepts 1 (CW8305 * now FAILs 3 of its 4: the documented flip)" || bad "old file" "$out"
G lint --accept CW8305 '*' --count 4 --reason old >/dev/null
grep -qxF "$(printf 'CW8305\t*\t4\told')" "$B" && ok "--count on an old line adds the count column, keeps the reason" || bad "old line rewrite" "$(cat "$B")"
out=$(lint probe-blank-wdb-info.txt MyFirstModule "$PROBE_ALL" c4); [ $? = 0 ] && has "$out" "8 of 8" && ok "mixed old and new lines: PASS 8 of 8" || bad "mixed" "$out"

# 10. the baseline init --blank seeds (bin/init-project.sh, LINT-SEED block) passes a blank app and nothing more
INIT="$HERE/../../bin/init-project.sh"
if [ -f "$INIT" ] && grep -q 'LINT-SEED-BEGIN' "$INIT"; then
  mk; mkdir -p "$WORK/p/docs/progress"
  sed -n '/# LINT-SEED-BEGIN/,/# LINT-SEED-END/p' "$INIT" | sed 's/} | write_new .*/} > "$B"/' > "$WORK/seed.sh"
  B="$B" bash -c ". '$WORK/seed.sh'"
  [ "$(grep -vc '^code' "$B")" = 8 ] && ok "init seed: 8 lines" || bad "init seed lines" "$(cat "$B")"
  awk -F'\t' 'NR>1 && ($4 !~ /toolkit run settings|blank template/) {exit 1}' "$B" && ok "init seed: every reason names its cause (toolkit run settings / blank template)" || bad "init seed reasons" "$(cat "$B")"
  out=$(lint probe-blank-wdb-info.txt MyFirstModule "$PROBE_ALL" s1); rc=$?
  [ $rc = 0 ] && has "$out" "8 of 8 findings at warning or worse accepted, 0 new" && ok "init seed: the blank app's first lint PASSES 8 of 8" || bad "init seed blank" "$out"
  out=$(lint probe-positive-wdb-info.txt MyFirstModule "$PROBE_ALL" s2); rc=$?
  [ $rc = 1 ] && has "$out" "8 of 9" && has "$out" "CW8437" && ok "init seed: an entity with no access rule still FAILs (CW8437)" || bad "init seed positive" "$out"
else bad "no LINT-SEED block in $INIT"; fi

# 11. C2 (independent review 2026-11-27): CW8442/CW8305/CW0094 keys name their element. Captured on a copy of field
#     run build1 (CLI 11.16.1): build1-constant-added.txt = a second credential-named constant (ApiToken) with a shared
#     value; build1-constant-swapped.txt = DemoPassword's shared value removed and ApiToken's added (same count).
mk; G lint --accept-current --reason base --from "$FX/build1-final-check-all.txt" --modules Requisitions --all-modules "$BUILD_ALL" >/dev/null
B="$WORK/p/docs/progress/LINT-ACCEPTED.tsv"
grep -qF "ProjectSettings/Constant value 'Requisitions.DemoPassword'" "$B" && grep -qF "Requisitions.ADM_Assert_Departments/Action activity 'Fail'" "$B" \
  && ok "named keys: CW8442 carries the constant, CW0094 the variable" || bad "named keys" "$(cat "$B")"
out=$(lint build1-final-check-all.txt Requisitions "$BUILD_ALL" n1); [ $? = 0 ] && has "$out" "9 of 9" && ok "build1 final with its own baseline: PASS 9 of 9" || bad "build1 self" "$out"
out=$(lint build1-constant-swapped.txt Requisitions "$BUILD_ALL" n2); rc=$?
[ $rc = 1 ] && has "$out" "8 of 9" && has "$out" "CW8442 warning  ProjectSettings/Constant value 'Requisitions.ApiToken'" && has "$out" "CW8442	ProjectSettings/Constant value 'Requisitions.DemoPassword'" \
  && ok "swapped constant (same count, new element): FAIL, ApiToken new, DemoPassword line stale" || bad "swapped constant (rc $rc)" "$out"
out=$(lint build1-constant-added.txt Requisitions "$BUILD_ALL" n3); rc=$?
[ $rc = 1 ] && has "$out" "9 of 10" && has "$out" "'Requisitions.ApiToken'" && ok "added constant: FAIL 9 of 10, ApiToken new" || bad "added constant (rc $rc)" "$out"
out=$(G lint --accept CW8442 'ProjectSettings/Constant value' --reason x 2>&1); rc=$?
[ $rc = 2 ] && has "$out" "names its element" && ok "--accept of a nameless CW8442 key refused (exit 2)" || bad "nameless accept (rc $rc)" "$out"
# a pre-2026-11-27 nameless line: matches nothing and says which key to accept
printf 'code\tlocation\tcount\treason\n' > "$B"
printf '%s\t%s\t%s\t%s\n' CW7654 Project 1 a CW7665 'ProjectSettings//Settings$WorkflowsProjectSettingsPart' 1 b CW8305 '*' 4 c \
  CW8446 Requisitions.Home_Web 1 d CW0094 'Requisitions.ADM_Assert_Departments/Action activity' 1 old CW8442 'ProjectSettings/Constant value' 1 old >> "$B"
out=$(lint build1-final-check-all.txt Requisitions "$BUILD_ALL" n4); rc=$?
[ $rc = 1 ] && has "$out" "7 of 9" && has "$out" "names no element" && [ "$(printf '%s\n' "$out" | grep -c 'names no element: re-accept')" = 2 ] \
  && ok "nameless CW0094/CW8442 lines from before: FAIL 7 of 9, each named for re-accepting (the documented flip)" || bad "legacy nameless (rc $rc)" "$out"

# 12. C12: --accept-current never seeds an error (it can never be accepted) and says so
mk; out=$(G lint --accept-current --reason x --from "$FX/r2s-errors-wdb-info.txt" --modules MyFirstModule --all-modules "$PROBE_ALL"); rc=$?
B="$WORK/p/docs/progress/LINT-ACCEPTED.tsv"
[ $rc = 0 ] && ! grep -q '^CE' "$B" && has "$out" "2 error(s) NOT seeded" && ok "--accept-current: 2 errors not seeded, said out loud" || bad "accept-current errors (rc $rc)" "$out $(cat "$B")"

# 13. --ham-codes (r11): the CLI's own CW8561 (adminUserRoleName names no user role) is a lint finding. In --gnu
#     output it shows with or without the flag (captures identical); in mx text only with it. The gate passes it.
grep -q -- '--gnu -w -d -b --info --ham-codes' "$SUT" && ok "the gate runs check with --ham-codes" || bad "gate check call lacks --ham-codes"
VR_ALL=Administration,FeedbackModule,WebActions,Customers,NanoflowCommons,DataWidgets,MyFirstModule,Atlas_Core,ModA,Atlas_Web_Content,System
cmp -s "$FX/vendor-repro-cw8561-ham-codes.txt" "$FX/vendor-repro-cw8561-wdb-info.txt" && ok "--gnu output identical with and without --ham-codes (11.16.1)" || bad "gnu captures differ"
[ "$(grep -c CW8561 "$FX/vendor-repro-cw8561-mx-w.txt")" = 0 ] && [ "$(grep -c CW8561 "$FX/vendor-repro-cw8561-mx-w-ham-codes.txt")" = 1 ] \
  && ok "mx text: CW8561 only with --ham-codes (0 vs 1)" || bad "mx-text CW8561 counts"
n=$(grep -cE ' \[[A-Z]+[0-9]+\]$' "$FX/vendor-repro-cw8561-ham-codes.txt")
[ "$n" = 51 ] && ok "vendor-repro capture: 51 finding lines = the CLI summary (2+37 warnings, 3+9 notes)" || bad "vendor-repro lines $n"
mk; out=$(lint vendor-repro-cw8561-ham-codes.txt MyFirstModule,Customers,ModA "$VR_ALL" r13); rc=$?
[ $rc = 1 ] && has "$out" "CW8561 warning  ProjectSecurity  The administrator user role is 'ShopAdmin', but no user role has that name" \
  && ok "CW8561 (app-level ProjectSecurity) reported as a new lint finding" || bad "CW8561 (rc $rc)" "$out"

# 14. merge marker (r14): check and build FAIL while a modeler-merge-marker sits beside the .mpr. The marker is the
#     CAPTURED file `mendix merge` (CLI 11.16.1, exit 2 ManualResolutionRequired) left in runs/probe-existing/mine2
#     (fixtures/merge-marker/, 0 bytes). Both layouts. Without it: unchanged (no CLI here: exit 2, no FAIL logged).
MM="$HERE/fixtures/merge-marker/modeler-merge-marker"
[ -f "$MM" ] && [ ! -s "$MM" ] && ok "captured marker present (0 bytes, as mendix merge wrote it)" || bad "captured marker missing or not empty"
for lay in root app; do
  mk; ad="$WORK/p"; [ $lay = app ] && ad="$WORK/p/app"; mkdir -p "$ad"; : > "$ad/App.mpr"; GL="$WORK/p/docs/progress/GATE-LOG.tsv"
  out=$(G check r1 2>&1); rc=$?
  [ $rc = 2 ] && ! grep -q 'FAIL' "$GL" && ! has "$out" "merge" && ok "$lay layout, no marker: check unchanged (exit 2, no FAIL line)" || bad "$lay no marker (rc $rc)" "$out"
  cp "$MM" "$ad/"
  for g in check build; do
    out=$(G $g r1 2>&1); rc=$?
    [ $rc = 1 ] && has "$out" "GATE $g FAIL: unresolved merge: $ad/modeler-merge-marker" && has "$out" "skills/mendixcli-existing-app.md" \
      && [ "$(printf '%s\n' "$out" | grep -c .)" = 1 ] && tail -1 "$GL" | grep -qE "^[0-9-]+ [0-9:]+	r1	$g	FAIL	0$" \
      && ok "$lay layout, marker: $g FAIL in one line, GATE-LOG r1 $g FAIL" || bad "$lay marker $g (rc $rc)" "$out $(tail -1 "$GL")"
  done
  out=$(G all r1 2>&1); rc=$?
  [ $rc = 1 ] && ! has "$out" "GATE lint" && ok "$lay layout, marker: all stops at the check FAIL" || bad "$lay all (rc $rc)" "$out"
  rm "$ad/modeler-merge-marker"; out=$(G check r1 2>&1); rc=$?
  [ $rc = 2 ] && ok "$lay layout, marker removed (the remedy): back to the unchanged path" || bad "$lay removed (rc $rc)" "$out"
done

echo ""
echo "SCORE: $P/$((P+F))"
[ "$F" -eq 0 ]
