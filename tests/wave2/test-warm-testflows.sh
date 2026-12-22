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
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2" | head -8; }
export FX MXTK_START_FORM='(start-app!)'
mkdir -p "$WORK/path"; printf '#!/bin/sh\nprintf 200\n' > "$WORK/path/curl"; chmod +x "$WORK/path/curl"; export PATH="$WORK/path:$PATH"
# mkp <one|two>: a project, .mpr beside bin/ or under app/. $P/saved names the capture the SAVED model's tests answer.
mkp() {
  P="$WORK/$1-$RANDOM"; local a="$P"; [ "$1" = two ] && a="$P/app"; mkdir -p "$P/bin" "$a"; MPR="$a/Canary.mpr"
  cp "$PB/warm-app.sh" "$P/bin/"; echo v1 > "$MPR"; echo run-tests-pass > "$P/saved"; : > "$P/calls"; echo apps-saved > "$P/apps"
  printf '#!/bin/sh\nexit 0\n' > "$P/bin/mendix-serve.sh"; chmod +x "$P/bin/mendix-serve.sh"
  cat > "$P/bin/mcp-call.py" <<'PY'
import os, shutil, sys
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); fx = os.environ['FX']; form = sys.argv[2]
with open(root + '/calls', 'a') as f: f.write(form + '\n')
def say(n): sys.stdout.write(open(os.path.join(fx, n + '.txt'), encoding='utf-8').read())
rd = lambda n: open(root + '/' + n).read().strip()
if form == '(apps)': say(rd('apps'))
elif form == '(start-app!)':
    if os.path.exists(root + '/held'): print('error: HTTP 409 already has an agent connected'); sys.exit(2)
    shutil.copy(root + '/saved', root + '/served'); say('start-reload')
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
mkp one; : > "$P/held"; go Desk
[ $rc = 4 ] && ! grep -q run-tests "$P/calls" && grep -q 'mcp__mendix__apply' <<<"$out" && ok "W8 the server is held by another client: exit 4, says what to run" || bad "W8 rc $rc" "$out"
mkp one; go "Desk) (save!"; [ $rc = 2 ] && [ ! -s "$P/calls" ] && ok "W9 a name that is not a name reaches no server" || bad "W9 rc $rc" "$out"

echo "passed $PASS, failed $FAIL"
[ "$FAIL" -eq 0 ]
