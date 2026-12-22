#!/usr/bin/env bash
# Usage: bash tests/wave2/test-warm-testflows.sh [path-to-warm-app.sh]
#
# `bin/warm-app.sh test`: the testflow gate on the warm app. (run-tests!) runs the model the app SERVES, so a rule broken
# and saved after the last start still reads passed; the command must reload first, and refuse unsaved changes.
# Golden input is CAPTURED (fixtures/warm-testflows/CAPTURE.md): the CLI 0.9 answers of the canary app. No app and no
# server: a stub bin/mcp-call.py replays them, and keeps "saved" and "served" apart the way the runtime does.
set -uo pipefail
WA="${1:-$(cd "$(dirname "$0")/../.." && pwd)/project-bin/warm-app.sh}"; PB="$(cd "$(dirname "$WA")" && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/warm-testflows"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/warmtest.XXXXXX")"; trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PY=""; for c in python3 python; do command -v "$c" >/dev/null 2>&1 && "$c" -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' 2>/dev/null && { PY="$c"; break; }; done  # portability-ok: interpreter probe
[ -n "$PY" ] || { echo "SKIP: no Python 3"; exit 0; }
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2" | head -8; }
export FX MXTK_START_FORM='(start-app!)'
mkdir -p "$WORK/path"; printf '#!/bin/sh\nprintf 200\n' > "$WORK/path/curl"; chmod +x "$WORK/path/curl"; export PATH="$WORK/path:$PATH"
# mkp <one|two>: a project, .mpr beside bin/ or under app/. $P/saved names the capture the SAVED model's tests answer.
mkp() {
  P="$WORK/$1-$RANDOM"; local a="$P"; [ "$1" = two ] && a="$P/app"; mkdir -p "$P/bin" "$a"; MPR="$a/Canary.mpr"
  printf 'import os, sys\nprint(open(os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/disk", newline="").read().strip())\n' > "$P/bin/model-impact.py"
  echo Desk.TEST_Parcel_Fee > "$P/disk"      # the testflows of the model on disk (the real reader: W17)
  cp "$PB/warm-app.sh" "$P/bin/"; echo v1 > "$MPR"; echo run-tests-pass > "$P/saved"; : > "$P/calls"; echo apps-saved > "$P/apps"
  printf '#!/bin/sh\nexit 0\n' > "$P/bin/mendix-serve.sh"; chmod +x "$P/bin/mendix-serve.sh"
  cat > "$P/bin/mcp-call.py" <<'PY'
import os, shutil, sys
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); fx = os.environ['FX']; form = sys.argv[2]
with open(root + '/calls', 'a') as f: f.write(form + '\n')
def say(n): sys.stdout.write(open(os.path.join(fx, n + '.txt'), encoding='utf-8').read())
rd = lambda n: open(root + '/' + n).read().strip()
if os.path.exists(root + '/held'): print('error: HTTP 409 already has an agent connected'); sys.exit(2)
if form == '(apps)': say(rd('apps'))
elif form == '(app-status)': say('start-reload')     # the answer a slow start gives once it is done
elif form == '(start-app!)':
    if os.path.exists(root + '/save-during-start'): open(rd('save-during-start'), 'a').write('saved while it was building')
    if os.path.exists(root + '/slow'):
        shutil.copy(root + '/saved', root + '/served'); print('(in-progress "apply" (elapsed 60))'); sys.exit(0)
    shutil.copy(root + '/saved', root + '/served'); say('start-reload')
elif 'check-build!' in form: n = rd('check'); say(n); sys.exit(0)
elif form.startswith('(run-tests!'): n = rd('served'); say(n); sys.exit(1 if n == 'run-tests-unknown' else 0)
else: sys.exit('stub: ' + form)
PY
}
go() { out="$(bash "$P/bin/warm-app.sh" test "$@" 2>&1)"; rc=$?; log="$(tail -1 "$P/docs/progress/GATE-LOG.tsv" 2>/dev/null | cut -f2-4 | tr '\t' ' ')"; }
starts() { grep -c '^(start-app!)' "$P/calls"; }

for layout in one two; do
  mkp $layout; go Desk
  [ $rc = 0 ] && [ "$log" = "Desk test PASS" ] && grep -q '^GATE test PASS: 1 passed, 0 failed, 0 errors (Desk, warm app' <<<"$out" && ok "W1 ($layout-tree) pass: exit 0, one test line in GATE-LOG" || bad "W1 ($layout) rc $rc log $log" "$out"
  go Desk; [ $rc = 0 ] && [ "$(starts)" = 1 ] && ok "W2 ($layout-tree) a fresh app is not started again" || bad "W2 ($layout) starts $(starts)" "$out"
  # The trap: the rule is broken and saved; the app still serves the old model, whose tests pass (run-tests-stale-pass).
  echo run-tests-fail > "$P/saved"; echo run-tests-stale-pass > "$P/served"; echo version-2 > "$MPR"; go Desk
  [ $rc = 1 ] && [ "$(starts)" = 2 ] && [ "$log" = "Desk test FAIL" ] && grep -q 'failed Desk.TEST_Parcel_Fee: Heavy: expected 12.50, got 13.5' <<<"$out" \
    && ok "W3 ($layout-tree) a stale app is reloaded first, so the broken rule is red" || bad "W3 ($layout) rc $rc starts $(starts)" "$out"
done
mkp one; echo apps-unsaved > "$P/apps"; go Desk
[ $rc = 2 ] && [ "$log" = "Desk test REFUSED" ] && ! grep -q run-tests "$P/calls" && ok "W4 unsaved changes: refused, nothing run" || bad "W4 rc $rc log $log" "$out"
mkp one; echo run-tests-error > "$P/saved"; go
[ $rc = 1 ] && [ "$log" = "all test FAIL" ] && grep -q '1 passed, 0 failed, 1 errors (all testflows' <<<"$out" && grep -q 'error Desk.TEST_Boom: Failed to evaluate' <<<"$out" && ok "W5 an erroring test is red, with its message" || bad "W5 rc $rc" "$out"
mkp one; echo run-tests-none > "$P/saved"; go Administration
[ $rc = 3 ] && [ "$log" = "Administration test PENDING" ] && ok "W6 no testflow ran: PENDING, exit 3, never green" || bad "W6 rc $rc" "$out"
mkp one; echo run-tests-unknown > "$P/saved"; go Desk.TEST_Nope
[ $rc = 2 ] && [ "$log" = "Desk.TEST_Nope test FAULT" ] && ok "W7 an unknown testflow could not run: exit 2" || bad "W7 rc $rc" "$out"
for state in stale fresh; do
  mkp one; [ $state = fresh ] && { go Desk; : > "$P/calls"; }; : > "$P/held"; go Desk
  [ $rc = 4 ] && ! grep -q run-tests "$P/calls" && grep -q "(save!), then (start-app!).*warm-app.sh mark.*(run-tests! 'Desk)" <<<"$out" \
    && ok "W8 the server is held by another client, $state app: exit 4, names the steps in order" || bad "W8 ($state) rc $rc" "$out"
done
mkp one; go "Desk) (save!"; [ $rc = 2 ] && [ ! -s "$P/calls" ] && ok "W9 a name that is not a name reaches no server" || bad "W9 rc $rc" "$out"
# What makes the app stale: every folder the app is built from, never the proxies the start itself generates.
for f in javasource/desk/actions/Fee.java userlib/x.jar vendorlib/y.jar themesource/desk/web/main.scss widgets/w.mpk mprcontents/a/b.mxunit; do
  mkp two; go Desk; mkdir -p "$(dirname "$P/app/$f")"; echo x > "$P/app/$f"; go Desk
  [ "$(starts)" = 2 ] && ok "W10 a changed $f reloads" || bad "W10 $f starts $(starts)" "$out"
done
mkp two; mkdir -p "$P/app/javasource/desk/proxies"; go Desk; echo x > "$P/app/javasource/desk/proxies/Parcel.java"; go Desk
[ "$(starts)" = 1 ] && ok "W11 a regenerated proxy does not" || bad "W11 starts $(starts)" "$out"
mkp one; echo "$MPR" > "$P/save-during-start"; go Desk; rm "$P/save-during-start"; go Desk
[ "$(starts)" = 2 ] && ok "W12 a save while the app was starting reads stale after it" || bad "W12 starts $(starts)" "$out"
mkp one; echo run-tests-none > "$P/apps"; go Desk
[ $rc = 2 ] && [ "$log" = "Desk test FAULT" ] && ! grep -q run-tests "$P/calls" && ok "W13 (apps) that does not say saved is not a yes: exit 2" || bad "W13 rc $rc log $log" "$out"
mkp two; : > "$P/app/modeler-merge-marker"; go Desk
[ $rc = 1 ] && [ "$log" = "Desk test FAIL" ] && [ ! -s "$P/calls" ] && ok "W14 an unresolved merge: FAIL, nothing run" || bad "W14 rc $rc" "$out"
mkp one; : > "$P/slow"; go Desk
[ $rc = 0 ] && [ "$(starts)" = 1 ] && grep -q '^(app-status)' "$P/calls" && ok "W15 a start that answers (in-progress ...) is waited for, not sent again" || bad "W15 rc $rc starts $(starts)" "$out"
# A git pull under a running server: the server does not know a testflow the files hold, and ran the others (field: a
# red one was skipped and the run read PASS, 2 passed).
mkp one; printf 'Desk.TEST_Parcel_Fee\nDesk.TEST_Pulled\nOther.TEST_x\n' > "$P/disk"; go Desk
[ $rc = 2 ] && [ "$log" = "Desk test FAULT" ] && grep -q '1 of 2 testflows on disk ran; not known to the MCP server: Desk.TEST_Pulled\.' <<<"$out" \
  && ok "W16 a testflow on disk that did not run: exit 2, named, never green" || bad "W16 rc $rc" "$out"
# The same pull, same testflow names, a changed rule: the unchanged list of names must not make it green. The stub ASSUMES
# that a start serves the files on disk; W18a checks that on the captured run (pull-under-server.txt): the server's own
# view says 12.50 before and after the start, the test of the served app says 13.5.
C="$FX/pull-under-server.txt"
[ "$(grep -c '^(read .*(2 end "12.50")' "$C")" = 2 ] && grep -q '(applied reload)' "$C" && grep -q 'expected 12.50, got 13.5' "$C" \
  && ok "W18a captured: after a pull the start serves the files, not the server's memory" || bad "W18a" "$(cut -c1-200 "$C")"
mkp two; go Desk; a=$rc; echo run-tests-fail > "$P/saved"; echo pulled > "$MPR"; go Desk
[ "$a$rc" = 01 ] && [ "$(starts)" = 2 ] && [ "$log" = "Desk test FAIL" ] && ok "W18 files changed under the server, same names: reloaded from disk, red" || bad "W18 $a $rc" "$out"
mkp one; printf 'Desk.TEST_Parcel_Fee\r\n' > "$P/disk"; sed -i.bak 's/\.strip())/.strip(" "), end="")/' "$P/bin/model-impact.py"; go Desk
"$PY" "$P/bin/model-impact.py" | grep -q "$(printf '\r')" && [ $rc = 0 ] && ok "W19 a list with CRLF line ends (Python on Windows) still matches" || bad "W19 rc $rc" "$out"
mkp one; echo 'import sys; print("Desk.TEST_x"); sys.exit("no *.mpr with mprcontents/")' > "$P/bin/model-impact.py"; go Desk
[ $rc = 2 ] && [ "$log" = "Desk test FAULT" ] && grep -q 'could not be listed (no \*.mpr with mprcontents/)' <<<"$out" && ok "W20 a model it cannot list: exit 2, says why" || bad "W20 rc $rc" "$out"
# A build into deployment/web under the running app changes no model file (field: mendix-gate.sh build, then `up` read
# fresh over the production stylesheet).
mkp two; W="$P/app/deployment/web"; mkdir -p "$W/dist"; echo dev > "$W/theme.compiled.css"; echo i > "$W/dist/index.js"; go Desk; a=$(starts)
go Desk; b=$(starts); echo production > "$W/theme.compiled.css"
st="$(bash "$P/bin/warm-app.sh" status)"; go Desk
[ "$a$b$(starts)" = 112 ] && grep -q 'stale — another build' <<<"$st" && ok "W21 a build under the running app: stale, reloaded; no build: fresh" || bad "W21 $a $b $(starts)" "$st"
echo "== warm-app.sh check: the row gate, on captured answers =="
ck() { mkp "${2:-one}"; echo "$1" > "$P/check"; out="$(bash "$P/bin/warm-app.sh" check 07 2>&1)"; rc=$?; log="$(tail -1 "$P/docs/progress/GATE-LOG.tsv" | cut -f2-4 | tr '\t' ' ')"; }
for l in one two; do ck check-pass $l; [ $rc = 0 ] && [ "$log" = "07 check PASS" ] && [ "$(starts)" = 0 ] && ok "K1 ($l-tree) clean: exit 0, a check line for the row, the app is not started" || bad "K1 ($l) rc $rc log $log" "$out"; done
# The two errors `mendix app check` does not report: its captured output says 0 errors on the same model files.
ck check-ce0161; [ $rc = 1 ] && [ "$log" = "07 check FAIL" ] && grep -q 'FAIL: 1 error(s)' <<<"$out" && grep -q 'CE0161 .*Desk.Parcel.*Error(s) in XPath constraint' <<<"$out" && grep -q 'diagnostics: 0 errors' "$FX/app-check-ce0161.txt" \
  && ok "K2 a wrong XPath in an access rule is red (app check: 0 errors)" || bad "K2 rc $rc" "$out"
ck check-java; [ $rc = 1 ] && grep -q 'compile-error "javasource/desk/actions/Label.java" 32 "not a statement"' <<<"$out" && grep -q 'FAIL: 2 error(s)' <<<"$out" && grep -q 'diagnostics: 0 errors' "$FX/app-check-java.txt" \
  && ok "K3 a Java compile error is red, with file and line, each once (app check: 0 errors)" || bad "K3 rc $rc" "$out"
ck check-ce0109; [ $rc = 1 ] && grep -q CE0109 <<<"$out" && grep -q CE7823 <<<"$out" && ok "K4 the CLI's own rules count too (CE7823 beside MxBuild's CE0109)" || bad "K4 rc $rc" "$out"
sed 's/(passed #f).*/(passed #t)))))/' "$FX/check-ce0109.txt" > "$WORK/cli-only.txt"; FX0=$FX
mkdir -p "$WORK/fx"; cp "$FX"/*.txt "$WORK/fx/"; cp "$WORK/cli-only.txt" "$WORK/fx/cli-only.txt"; echo '(apply (revisions 1 1) (value (() (something-else))))' > "$WORK/fx/odd.txt"; export FX="$WORK/fx"
ck cli-only; [ $rc = 1 ] && ok "K5 a CLI error MxBuild passes is red" || bad "K5 rc $rc" "$out"
ck odd; [ $rc = 2 ] && [ "$log" = "07 check FAULT" ] && ok "K6 an answer without a build verdict: exit 2, never green" || bad "K6 rc $rc" "$out"
FX="$FX0"; mkp one; echo check-pass > "$P/check"; echo apps-unsaved > "$P/apps"; out="$(bash "$P/bin/warm-app.sh" check 07 2>&1)"; rc=$?
[ $rc = 2 ] && ! grep -q check-build "$P/calls" && ok "K7 unsaved changes: refused" || bad "K7 rc $rc" "$out"
mkp one; : > "$P/held"; out="$(bash "$P/bin/warm-app.sh" check 07 2>&1)"; rc=$?
[ $rc = 4 ] && grep -q "app-diagnostics 'error) (check-build!)) through mcp__mendix__apply" <<<"$out" && ok "K8 the server is held: exit 4, names the call to make" || bad "K8 rc $rc" "$out"
got="$("$PY" "$PB/model-impact.py" testflows "$FX/model" | tr '\n' ' ')"
[ "$got" = "Desk.TEST_Label Desk.TEST_Parcel_Fee Desk.TEST_Pulled " ] && ok "W17 model-impact.py lists the 3 testflows of the captured model, not its microflow" || bad "W17" "$got"

echo "passed $PASS, failed $FAIL"
[ "$FAIL" -eq 0 ]
