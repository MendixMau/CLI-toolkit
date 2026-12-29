#!/usr/bin/env bash
# Usage: bash tests/wave2/test-auto-layout.sh [toolkit-root]
#
# Studio Pro auto layout for HAM builds: project-bin/layout-app.scm (the Scheme) and `bin/mendix-gate.sh layout`
# (the whole app; the flows of one module: test-module-layout.sh), plus where a project gets them.
# Offline part (always): greps over the script and its wiring; the gate run against a CLI stand-in (named mendix-linux
# so the gate skips the JDK lookup) that replays the CAPTURED outputs in fixtures/auto-layout/ (CAPTURE.md), on both
# layouts (./ and app/): PASS + saved + check; no change = no GATE-LOG row; SKIP on a CLI without layout-microflow!;
# COULD NOT RUN on a check that cannot run; refused on check errors; FAIL on a run that left errors; refused while a
# server holds the project or on a merge marker.
# Live part (MENDIX_LIVE=1 and a mendix CLI): a fresh blank app, the gate's layout, the template microflow's positions,
# mendix check at 0 errors, a re-run that changes no file and writes no GATE-LOG row, and an app with errors refused with nothing saved, and an app with a module
# imported from the command line. ~90 s.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -f "$TK/project-bin/layout-app.scm" ] || TK="$(cd "$(dirname "$0")/../.." && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/auto-layout"
S="$TK/project-bin/layout-app.scm"; GATE="$TK/project-bin/mendix-gate.sh"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/auto-layout.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }

# A1: the script is well-formed, app-owned only, domain models opt-in, and holds no (save!)
bal="$(sed 's/;.*$//' "$S" | tr -cd '()' | awk '{o=gsub(/\(/,"");c=gsub(/\)/,""); print o-c}')"
[ "$bal" = 0 ] && ok "A1 layout-app.scm parentheses balance" || bad "A1 parentheses off by $bal"
grep -q "((property m 'fromAppStore) 'marketplace)" "$S" && grep -q "((eq? (qualified-name m) 'System) 'system)" "$S" \
  && ok "A1 own modules only: not fromAppStore, not System" || bad "A1 no Marketplace/System filter"
grep -q "(property settings 'importState #f) 'Imported) 'imported)" "$S" && grep -q "((not settings) 'protected)" "$S" && grep -q "(property m 'moduleSettings #f)" "$S" \
  && ok "A1 an imported module without the Marketplace mark and a protected module are left out (MML5008)" || bad "A1 imported/protected modules reach layout-microflow!"
grep -q "(cons 'skipped la-skipped) (cons 'modules la-own-modules)" "$S" && ok "A1 the result names every module skipped and laid out" || bad "A1 skipped modules are not named"
for k in Microflows\$Microflow Microflows\$Nanoflow Microflows\$Rule; do
  grep -qF "$k" "$S" && ok "A1 lays out $k" || bad "A1 $k missing"
done
grep -q '(define la-domain-models @@DOMAIN_MODELS@@)' "$S" && grep -q '(if la-domain-models' "$S" \
  && ok "A1 layout-domain-model! only behind @@DOMAIN_MODELS@@" || bad "A1 domain-model layout not opt-in"
sed 's/;.*$//' "$S" | grep -q '(save!)' && bad "A1 the script saves (saving is the gate's / lead's last form)" || ok "A1 no (save!) in the script"

# A2: wiring: installed into projects, named at module close, an idiom row
grep -q 'layout-app.scm' "$TK/bin/lib/install-manifest.sh" && ok "A2 in the install manifest (sync refreshes it)" || bad "A2 not in MXTK_PROJECT_BIN"
grep -q 'for f in $MXTK_PROJECT_BIN; do' "$TK/bin/init-project.sh" && ok "A2 init-project installs bin/layout-app.scm (it copies the install manifest)" || bad "A2 init does not install it"
grep -q '`journeys-run.js --module <M>` does it before the tests, `mendix-gate.sh build release` before the package' "$TK/skills/mendixcli-build-loop.md" && ok "A2 build loop: the module close and the release build lay out" || bad "A2 no build-loop line"
grep -q 'layout-microflow!.*layout-domain-model!.*MML5002' "$TK/skills/mendixcli-idioms.md" && ok "A2 idiom row: both procedures + the Marketplace refusal" || bad "A2 no idiom row"

# A3: the captures say what the gate relies on
grep -q '(saved saved)' "$FX/run-blank-first.txt" && grep -q '(saved saved)' "$FX/run-sampleappc-rerun.txt" \
  && ok "A3 captured PASS runs end in (saved saved)" || bad "A3 captures lack (saved saved)"
grep -q 'not-saved' "$FX/run-errors-not-saved.txt" && ! grep -q '(saved ' "$FX/run-errors-not-saved.txt" \
  && ok "A3 captured run with errors: not-saved, no (saved ...)" || bad "A3 error capture"
grep -q '(revisions 0 0)' "$FX/run-sampleappc-rerun.txt" && ok "A3 captured re-run changed nothing (idempotent)" || bad "A3 re-run capture changed something"
b="$(tr -cd '(' < "$FX/positions-ACT_Posting_Retry-before.txt" | wc -c)"; a="$(tr -cd '(' < "$FX/positions-ACT_Posting_Retry-after.txt" | wc -c)"
[ "$a" = "$b" ] && ! cmp -s "$FX/positions-ACT_Posting_Retry-before.txt" "$FX/positions-ACT_Posting_Retry-after.txt" \
  && ok "A3 ACT_Posting_Retry: same $((b-1)) objects, new positions" || bad "A3 positions capture ($b vs $a)"

# A4: the gate against the stand-in, both layouts
mkdir -p "$WORK/stub"
cat > "$WORK/stub/mendix-linux" <<'STUB'
#!/bin/sh
# replays captures: AL_CHECK (file, exit AL_CHECK_RC) for check; AL_RUN for run-scheme; --help answers so mendix_lang says scheme
case "$1" in
  check) cat "$AL_CHECK"; exit "${AL_CHECK_RC:-0}" ;;
  run-scheme) [ "${2:-}" = --help ] && exit 0; cat > "$AL_DIR/stdin.scm"; : > "$AL_DIR/ran"; cat "$AL_RUN"; exit 0 ;;
  *) echo "stand-in: $1 not captured" >&2; exit 2 ;;
esac
STUB
chmod +x "$WORK/stub/mendix-linux"
mk() {  # mk <dir of the .mpr, relative to the project>
  rm -rf "$WORK/p"; mkdir -p "$WORK/p/bin" "$WORK/p/$1"
  for f in mendix-gate.sh mendix-bin.sh mendix-java.sh layout-app.scm; do cp "$TK/project-bin/$f" "$WORK/p/bin/"; done
  printf '#!/bin/sh\nexit 3\n' > "$WORK/p/bin/mendix-serve.sh"; chmod +x "$WORK/p/bin/mendix-serve.sh"   # not running
  : > "$WORK/p/$1/App.mpr"; rm -f "$WORK/ran"
}
G() { MENDIX_BIN="$WORK/stub/mendix-linux" AL_DIR="$WORK" sh "$WORK/p/bin/mendix-gate.sh" "$@" 2>&1; }

for lay in . app; do
  mk "$lay"
  out="$(AL_CHECK="$FX/check-sampleappc-after.txt" AL_RUN="$FX/run-blank-first.txt" G layout m1)"; rc=$?
  [ "$rc" = 0 ] && case "$out" in *"GATE layout PASS: (flows 1) (domain-models 0) (errors ())"*"; saved"*"GATE check PASS"*) true ;; *) false ;; esac \
    && ok "A4[$lay] layout PASS, result named, saved, then check" || bad "A4[$lay] PASS path (rc $rc): $out"
  grep -q $'m1\tlayout\tPASS' "$WORK/p/docs/progress/GATE-LOG.tsv" && ok "A4[$lay] GATE-LOG has the layout line" || bad "A4[$lay] no GATE-LOG line"
  grep -q '(list la-result (if (null? la-errors) (save!)' "$WORK/stdin.scm" && grep -q '(define la-domain-models #f)' "$WORK/stdin.scm" \
    && ok "A4[$lay] the run saves only without errors; domain models off by default" || bad "A4[$lay] run script: $(tail -2 "$WORK/stdin.scm")"

  mk "$lay"
  out="$(AL_CHECK="$FX/check-sampleappc-after.txt" AL_RUN="$FX/run-sampleappc-rerun.txt" G layout m1b)"; rc=$?
  [ "$rc" = 0 ] && [ -e "$WORK/ran" ] && [ "$(wc -l < "$WORK/p/docs/progress/GATE-LOG.tsv")" -le 1 ] && case "$out" in *"layout: PASS (no change)"*) true ;; *) false ;; esac \
    && case "$out" in *"GATE check"*) false ;; *) true ;; esac \
    && ok "A4[$lay] (revisions 0 0): PASS (no change), no check, no GATE-LOG row (Stage 6 proofs stay fresh)" || bad "A4[$lay] no-change (rc $rc): $out"

  mk "$lay"
  out="$(AL_CHECK="$FX/check-sampleappc-after.txt" AL_RUN="$FX/run-unbound.txt" G layout m1c)"; rc=$?
  [ "$rc" = 0 ] && [ "$(wc -l < "$WORK/p/docs/progress/GATE-LOG.tsv")" -le 1 ] && case "$out" in *"layout: SKIP (needs Mendix CLI 0.0.7-beta+"*) true ;; *) false ;; esac \
    && ok "A4[$lay] CLI without layout-microflow!: SKIP, exit 0, no GATE-LOG row" || bad "A4[$lay] unbound (rc $rc): $out"

  mk "$lay"
  out="$(AL_CHECK="$FX/check-could-not-run.txt" AL_CHECK_RC=1 AL_RUN="$FX/run-blank-first.txt" G layout m1d)"; rc=$?
  [ "$rc" = 2 ] && [ ! -e "$WORK/ran" ] && case "$out" in *"GATE layout COULD NOT RUN"*) true ;; *) false ;; esac \
    && ok "A4[$lay] check could not open the model: COULD NOT RUN, exit 2, not 'errors'" || bad "A4[$lay] could-not-run (rc $rc): $out"
  mk "$lay"
  out="$(AL_CHECK="$FX/check-sampleappc-after.txt" AL_CHECK_RC=2 AL_RUN="$FX/run-blank-first.txt" G layout m1e)"; rc=$?
  [ "$rc" = 2 ] && [ ! -e "$WORK/ran" ] && case "$out" in *"COULD NOT RUN: mendix check exit 2"*) true ;; *) false ;; esac \
    && ok "A4[$lay] check exit 2: COULD NOT RUN, exit 2" || bad "A4[$lay] check exit 2 (rc $rc): $out"

  mk "$lay"
  out="$(AL_CHECK="$FX/check-errors.txt" AL_CHECK_RC=1 AL_RUN="$FX/run-sampleappc-rerun.txt" G layout m2)"; rc=$?
  [ "$rc" = 1 ] && [ ! -e "$WORK/ran" ] && case "$out" in *"GATE layout REFUSED"*"nothing applied"*) true ;; *) false ;; esac \
    && ok "A4[$lay] check errors before: REFUSED, no run, exit 1" || bad "A4[$lay] refusal (rc $rc): $out"

  mk "$lay"
  out="$(AL_CHECK="$FX/check-sampleappc-after.txt" AL_RUN="$FX/run-errors-not-saved.txt" G layout m3)"; rc=$?
  [ "$rc" = 1 ] && case "$out" in *"GATE layout FAIL"*"nothing saved"*) true ;; *) false ;; esac \
    && ok "A4[$lay] a run that left errors: FAIL, exit 1" || bad "A4[$lay] not-saved path (rc $rc): $out"
done

mk app; printf '#!/bin/sh\nexit 0\n' > "$WORK/p/bin/mendix-serve.sh"
out="$(AL_CHECK="$FX/check-sampleappc-after.txt" AL_RUN="$FX/run-sampleappc-rerun.txt" G layout m4)"; rc=$?
[ "$rc" = 2 ] && [ ! -e "$WORK/ran" ] && case "$out" in *"MCP server holds the project"*"layout --body"*) true ;; *) false ;; esac \
  && ok "A5 server holds the project: exit 2, points to layout --body, no run" || bad "A5 server (rc $rc): $out"
out="$(G layout --body)"
case "$out" in "(import"*|*$'\n(import'*) bad "A5 --body keeps the import line" ;; *) ok "A5 --body drops the import line" ;; esac
case "$out" in *"(define la-domain-models #f)"*) ok "A5 --body: domain models off" ;; *) bad "A5 --body default" ;; esac
case "$(G layout --body --domain-models)" in *"(define la-domain-models #t)"*) ok "A5 --body --domain-models: on" ;; *) bad "A5 --domain-models" ;; esac

mk app; : > "$WORK/p/app/modeler-merge-marker"
out="$(AL_CHECK="$FX/check-sampleappc-after.txt" AL_RUN="$FX/run-sampleappc-rerun.txt" G layout m5)"; rc=$?
[ "$rc" = 1 ] && [ ! -e "$WORK/ran" ] && case "$out" in *"GATE layout FAIL: unresolved merge"*) true ;; *) false ;; esac \
  && ok "A6 merge marker: FAIL before any run" || bad "A6 merge marker (rc $rc): $out"

# A7: Mendix CLI 0.0.11-beta, its commands in groups (app check, script run) and its own captures (fixtures/auto-layout/cli-0.0.11)
cat > "$WORK/stub/mendix11-linux" <<'STUB'
#!/bin/sh
# replays 0.0.11-beta: --help lists the groups (so mendix_cmds picks them); `check` and `run-scheme` are unknown there
case "$1 ${2:-}" in
  "--help ") printf 'Usage  mendix <group> <command>\n  app check           Check the app\n  script run          Run a Scheme script\n' ;;
  "app check") cat "$AL_CHECK"; exit "${AL_CHECK_RC:-0}" ;;
  "script run") cat > "$AL_DIR/stdin.scm"; : > "$AL_DIR/ran"; cat "$AL_RUN"; exit 0 ;;
  "app build") cat "$AL_BUILD"; exit 12 ;;
  *) echo "error: unknown command $1" >&2; exit 2 ;;
esac
STUB
chmod +x "$WORK/stub/mendix11-linux"; F11="$FX/cli-0.0.11"
G11() { MENDIX_BIN="$WORK/stub/mendix11-linux" AL_DIR="$WORK" sh "$WORK/p/bin/mendix-gate.sh" "$@" 2>&1; }
for lay in . app; do
  mk "$lay"
  out="$(AL_CHECK="$F11/check-after.txt" AL_RUN="$F11/run-blank-first.txt" G11 layout n1)"; rc=$?
  [ "$rc" = 0 ] && case "$out" in *"GATE layout PASS: (flows 1) (domain-models 0) (errors ())"*"; saved"*"GATE check PASS: mendix app check: diagnostics: 0 errors"*) true ;; *) false ;; esac \
    && ok "A7[$lay] 0.0.11: layout PASS (app-saved, (saved #t)), result named, then app check" || bad "A7[$lay] PASS path (rc $rc): $out"
  grep -q "(length (diagnostics (ref m 'Module) 'error))" "$WORK/stdin.scm" && ok "A7[$lay] 0.0.11 gets (diagnostics (ref m 'Module) 'error) as written" || bad "A7[$lay] script sent: $(grep -o '(diagnostics[^ ]* (ref m' "$WORK/stdin.scm")"
  mk "$lay"
  out="$(AL_CHECK="$F11/check-after.txt" AL_RUN="$F11/run-blank-rerun-nochange.txt" G11 layout n2)"; rc=$?
  [ "$rc" = 0 ] && [ "$(wc -l < "$WORK/p/docs/progress/GATE-LOG.tsv")" -le 1 ] && case "$out" in *"layout: PASS (no change): (flows 1)"*) true ;; *) false ;; esac \
    && ok "A7[$lay] 0.0.11 (revisions 0 0) + (saved #t): PASS (no change), no GATE-LOG row" || bad "A7[$lay] no-change (rc $rc): $out"
  mk "$lay"
  out="$(AL_CHECK="$F11/check-errors.txt" AL_CHECK_RC=1 AL_RUN="$F11/run-blank-first.txt" G11 layout n3)"; rc=$?
  [ "$rc" = 1 ] && [ ! -e "$WORK/ran" ] && case "$out" in *"GATE layout REFUSED"*) true ;; *) false ;; esac \
    && ok "A7[$lay] 0.0.11 check errors ('mendix app check: diagnostics: 2 errors'): REFUSED" || bad "A7[$lay] refusal (rc $rc): $out"
  mk "$lay"
  out="$(AL_CHECK="$F11/check-after.txt" AL_RUN="$F11/run-errors-not-saved.txt" G11 layout n4)"; rc=$?
  [ "$rc" = 1 ] && case "$out" in *"GATE layout FAIL"*"nothing saved"*) true ;; *) false ;; esac \
    && ok "A7[$lay] 0.0.11 a run that left errors: FAIL" || bad "A7[$lay] not-saved (rc $rc): $out"
  mk "$lay"
  out="$(AL_CHECK="$F11/check-errors.txt" AL_CHECK_RC=1 G11 check n5)"; rc=$?
  [ "$rc" = 1 ] && case "$out" in *"GATE check FAIL: mendix app check: diagnostics: 2 errors"*"error: Undefined variable 'Nope'. [CE0109]"*) true ;; *) false ;; esac \
    && ok "A7[$lay] 0.0.11 check gate FAIL names the summary and the error lines" || bad "A7[$lay] check FAIL (rc $rc): $out"
done
# 0.0.11 without MxBuild: the hint names the app's version, 11.18.0 (the default) and 11.17.1 for an 11.17 app, and the
# 11.17.0 refusal; the MENDIX_ENGINE=11.17 workaround is gone (fixtures/cli-0.9 tests the 0.9 form of the same hint)
mk app; mkdir -p "$WORK/p/app/mprcontents"
out="$(AL_BUILD="$F11/build-no-toolchain.txt" G11 build n7)"; rc=$?
[ "$rc" = 1 ] && case "$out" in *"GATE build FAIL"*"toolchain download <the app's Mendix version>"*"11.18.0 for an 11.18 app"*"11.17.1 for an 11.17 app"*"refuses an 11.17.0 MxBuild"*) true ;; *) false ;; esac \
  && ! printf '%s\n' "$out" | grep -qE 'MENDIX_ENGINE=11.17|no MxBuild 11.18.0' \
  && ok "A7 0.0.11 build without MxBuild: hint names 11.18.0, 11.17.1 for 11.17 apps and the 11.17.0 refusal, no 11.17 workaround" || bad "A7 build hint (rc $rc): $out"
# the 0.0.7 stand-in above got the 0.0.7 name: the shell rewrote (diagnostics m ...) to (diagnostics-of m ...)
mk app; AL_CHECK="$FX/check-sampleappc-after.txt" AL_RUN="$FX/run-blank-first.txt" G layout n6 >/dev/null
grep -q "(length (diagnostics-of (ref m 'Module) 'error))" "$WORK/stdin.scm" && ok "A7 0.0.7 gets (diagnostics-of (ref m 'Module) 'error)" || bad "A7 0.0.7 script: $(grep -o '(diagnostics[^ ]* (ref m' "$WORK/stdin.scm")"

# A8: captured on 0.9.0-beta (fixtures/auto-layout/cli-0.9): one imported module ended the old run; now it is skipped by name
F09="$FX/cli-0.9"
mk app; out="$(AL_CHECK="$F11/check-after.txt" AL_RUN="$F09/run-imported-module-old-script.txt" G11 layout q1)"; rc=$?
[ "$rc" = 1 ] && case "$out" in *MML5008*"GATE layout FAIL"*) true ;; *) false ;; esac \
  && ok "A8 the captured refusal is a FAIL that shows MML5008" || bad "A8 refusal (rc $rc): $out"
for k in "imported PartsLib" "protected GuardLib"; do
  mk app; out="$(AL_CHECK="$F11/check-after.txt" AL_RUN="$F09/run-${k%% *}-module-skipped.txt" G11 layout q2)"; rc=$?
  [ "$rc" = 0 ] && case "$out" in *"GATE layout PASS: (flows 1)"*"(skipped ($k)"*"(modules MyFirstModule)"*"; saved"*) true ;; *) false ;; esac \
    && ok "A8 the gate line names ($k) as skipped and MyFirstModule as laid out" || bad "A8 $k (rc $rc): $out"
done
mk app; out="$(AL_CHECK="$F11/check-after.txt" AL_RUN="$F09/run-all-own-modules-imported.txt" G11 layout q3)"; rc=$?
[ "$rc" = 0 ] && case "$out" in *PASS*) false ;; *"layout: SKIP (nothing laid out"*"(imported MyFirstModule)"*) true ;; *) false ;; esac \
  && [ "$(wc -l < "$WORK/p/docs/progress/GATE-LOG.tsv")" -le 1 ] \
  && ok "A8 every own module marked imported: SKIP that names it, exit 0, never PASS" || bad "A8 empty (modules) (rc $rc): $out"
mk app; out="$(AL_CHECK="$F11/check-after.txt" AL_RUN="$F09/run-own-module-no-flows.txt" G11 layout q4)"; rc=$?
[ "$rc" = 0 ] && case "$out" in *"layout: PASS (no change): (flows 0)"*"(modules MyFirstModule)"*) true ;; *) false ;; esac \
  && ok "A8 an own module without flows: still PASS (no change)" || bad "A8 no flows (rc $rc): $out"

# A9: what the CLI's layout leaves (fixtures/auto-layout/tidy): labels in the parameter row, the line of an empty branch
T="$FX/tidy"
grep -q '(layout-microflow! f) (la-tidy! f)' "$S" && ok "A9 every flow is tidied right after its layout" || bad "A9 la-tidy! does not follow layout-microflow!"
grep -q "(diagnostics (ref m 'Module) 'error)" "$S" && grep -q 'User (Module), User (UserRole)' "$T/run-old-script-name-clash.txt" \
  && ok "A9 a module with the name of a user role: the module is asked for by type" || bad "A9 (diagnostics m ...) is ambiguous for such a module"
mk app; out="$(AL_CHECK="$F11/check-after.txt" AL_RUN="$T/run-first.txt" G11 layout r1)"; rc=$?
[ "$rc" = 0 ] && case "$out" in *"GATE layout PASS: (flows 5)"*"(modules MyFirstModule User)"*"; saved"*) true ;; *) false ;; esac \
  && ok "A9 captured run that tidied: PASS" || bad "A9 tidied run (rc $rc): $out"
mk app; out="$(AL_CHECK="$F11/check-after.txt" AL_RUN="$T/run-rerun.txt" G11 layout r2)"; rc=$?
[ "$rc" = 0 ] && case "$out" in *"layout: PASS (no change): (flows 5)"*) true ;; *) false ;; esac \
  && ok "A9 captured re-run: no change" || bad "A9 re-run (rc $rc): $out"
grep -q -- '--fuel 4000000000 --time-limit 300 2>&1 | grep -v .^Picked up' "$GATE" && ok "A9 a big app does not run out of steps" || bad "A9 the layout run has the CLI's default step limit"

# L (live, opt-in)
if [ "${MENDIX_LIVE:-0}" = 1 ]; then
  . "$TK/project-bin/mendix-bin.sh"; resolve_mendix_bin || true
  if [ -x "${MENDIX:-}" ]; then
    mendix_cmds   # MX_RUN/MX_CREATE/MX_CHECK: 0.0.11-beta groups (script run) or 0.0.7 flat names (run-scheme)
    pos='(import (scheme base) (mendix)) (map (lambda (o) (let ((e (element o))) (cons (car e) (cdr (assq (quote relativeMiddlePoint) (cdr e)))))) (select (ref (quote MyFirstModule.MyFirstLogic)) (selector Microflows$Microflow (part objectCollection) (part objects))))'
    lv() { mkdir -p "$1/bin"; for f in mendix-gate.sh mendix-bin.sh mendix-java.sh mendix-serve.sh layout-app.scm; do cp "$TK/project-bin/$f" "$1/bin/"; done
           "$MENDIX" $MX_CREATE --app-name "$2" --output-dir "$1/app" >/dev/null 2>&1; }
    L="$WORK/live"; lv "$L" LayoutKit
    out="$(MENDIX_BIN="$MENDIX" "$L/bin/mendix-gate.sh" layout live 2>&1)"; rc=$?
    [ "$rc" = 0 ] && case "$out" in *"GATE layout PASS: (flows 1)"*"saved"*"GATE check PASS: mendix "*"check: diagnostics: 0 errors"*) true ;; *) false ;; esac \
      && ok "L1 blank app: 1 own flow laid out, saved, check 0 errors" || bad "L1 (rc $rc): $out"
    p="$("$MENDIX" $MX_RUN "$L/app/LayoutKit.mpr" -e "$pos" -n --value 2>&1 | grep -v '^Picked up' | tail -1)"
    [ "$p" = "((StartEvent 110 269) (EndEvent 180 269) (Microflows\$Annotation 292 154))" ] \
      && ok "L2 MyFirstLogic at the captured positions (was StartEvent -88 199)" || bad "L2 positions: $p"
    s1="$(cd "$L/app" && find mprcontents -type f -exec cksum {} + | sort -k3)"
    n1="$(wc -l < "$L/docs/progress/GATE-LOG.tsv")"
    out="$(MENDIX_BIN="$MENDIX" "$L/bin/mendix-gate.sh" layout live2 2>&1)"
    s2="$(cd "$L/app" && find mprcontents -type f -exec cksum {} + | sort -k3)"
    [ "$s1" = "$s2" ] && [ "$(wc -l < "$L/docs/progress/GATE-LOG.tsv")" = "$n1" ] && case "$out" in *"PASS (no change)"*) true ;; *) false ;; esac \
      && ok "L3 re-run: PASS (no change), no unit changed, no GATE-LOG row" || bad "L3 re-run: $out"
    E="$WORK/err"; lv "$E" ErrKit
    "$MENDIX" $MX_RUN "$E/app/ErrKit.mpr" -e "(import (scheme base) (mendix)) (create-microflow! 'MyFirstModule '(microflow ACT_Broken (returns Boolean) (1 change Nope (set MyFirstModule.X.Y \"1\")) (2 end \"true\"))) (save!)" >/dev/null 2>&1
    out="$(MENDIX_BIN="$MENDIX" "$E/bin/mendix-gate.sh" layout err 2>&1)"; rc=$?
    p="$("$MENDIX" $MX_RUN "$E/app/ErrKit.mpr" -e "$pos" -n --value 2>&1 | grep -v '^Picked up' | tail -1)"
    [ "$rc" = 1 ] && case "$out" in *"GATE layout REFUSED"*) true ;; *) false ;; esac && case "$p" in *"(StartEvent -88 199)"*) true ;; *) false ;; esac \
      && ok "L4 app with errors: REFUSED, nothing moved" || bad "L4 (rc $rc) $out / $p"
    # L5: the template module of a second app, imported as PartsLib from the command line (0.9: no Marketplace mark, imported)
    I="$WORK/imp"; lv "$I" LayoutKit; lv "$WORK/src" PartsKit
    if "$MENDIX" legacy create-module-package "$WORK/src/app/PartsKit.mpr" MyFirstModule >/dev/null 2>&1 \
       && "$MENDIX" legacy module-import --module-name PartsLib "$WORK/src/app/MyFirstModule.mpk" "$I/app/LayoutKit.mpr" >/dev/null 2>&1; then
      out="$(MENDIX_BIN="$MENDIX" "$I/bin/mendix-gate.sh" layout imp 2>&1)"; rc=$?
      [ "$rc" = 0 ] && case "$out" in *"GATE layout PASS: (flows 1)"*"(skipped (imported PartsLib)"*"(modules MyFirstModule)"*"GATE check PASS"*) true ;; *) false ;; esac \
        && ok "L5 an imported module without the Marketplace mark: own flow laid out, PartsLib skipped by name" || bad "L5 (rc $rc): $out"
    else ok "L5 skipped (this CLI has no legacy create-module-package/module-import)"; fi
    # L6: the small app of the tidy captures, laid out by this script: the captured places, then no change
    D="$WORK/tidy"; lv "$D" LayoutKit; "$MENDIX" $MX_RUN "$D/app/LayoutKit.mpr" "$T/make.scm" >/dev/null 2>&1
    out="$(MENDIX_BIN="$MENDIX" "$D/bin/mendix-gate.sh" layout tidy 2>&1)"; rc=$?
    p="$("$MENDIX" $MX_RUN "$D/app/LayoutKit.mpr" "$T/positions.scm" -n --value 2>&1 | grep -v '^Picked up')"
    [ "$rc" = 0 ] && [ "$p" = "$(cat "$T/positions-after.txt")" ] && case "$out" in *"GATE check PASS"*) true ;; *) false ;; esac \
      && ok "L6 labels and note apart, empty branches over the top, short names and the loop left alone, check 0 errors" || bad "L6 (rc $rc) $out / $p"
    out="$(MENDIX_BIN="$MENDIX" "$D/bin/mendix-gate.sh" layout tidy2 2>&1)"
    case "$out" in *"PASS (no change)"*) ok "L6 re-run: PASS (no change)" ;; *) bad "L6 re-run: $out" ;; esac
  else ok "L skipped (MENDIX_LIVE=1 but no mendix CLI)"; fi
fi

echo "test-auto-layout: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
