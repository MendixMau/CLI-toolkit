#!/usr/bin/env bash
# Usage: bash tests/wave2/test-journeys-signout.sh [toolkit-root]
#
# project-bin/journeys-lib.js (tests/lib.js): every exit path gives the licence seats back before the browser closes, with
# one shared sign-out (skills/parallel-journeys.md). SIGINT and SIGTERM with idle sessions are J16-J17 of
# test-parallel-journeys.sh; here are the paths that kept a seat, each first seen on a real 11.18 app
# (fixtures/parallel-journeys/CAPTURE.md "Seats left by an exit path").
# No app, no browser: the same playwright-stub.js. A sign-in takes its seat after STUB_LOGIN_MS, a sign-out frees it after
# STUB_LOGOUT_MS, whatever the client does meanwhile. The proof in each case: the browser closed with 0 seats open, and
# as many sign-outs as sign-ins sent.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -f "$TK/project-bin/journeys-lib.js" ] || TK="$(cd "$(dirname "$0")/../.." && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/parallel-journeys"
command -v node >/dev/null 2>&1 || { echo "SKIP: no node"; echo "SCORE: 0/0 nothing to test"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/jsignout.XXXXXX")"; trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2" | head -12; }
export PLAYWRIGHT_PATH="$FX/playwright-stub.js" DEMO_PW=fixture-only LOGIN_RETRY_MS=1 SEAT_WAIT_MS=300
# run <name> <script> [VAR=value ...]: the script beside a fresh tests/lib.js; sets out, rc and the stub's log.
run() {
  local n="$1" js="$2"; shift 2
  P="$WORK/$n"; mkdir -p "$P/tests"; cp "$TK/project-bin/journeys-lib.js" "$P/tests/lib.js"
  printf '{ "admin": "demo_admin", "staff": "demo_staff" }\n' > "$P/tests/users.json"
  printf '%s\n' "const L = require('./tests/lib.js'); const kill = (s, ms) => setTimeout(() => process.kill(process.pid, s), ms), wait = ms => new Promise(r => setTimeout(r, ms));" "$js" > "$P/run.js"
  LOGF="$WORK/$n.log"; out="$(cd "$P" && env STUB_LOG="$LOGF" "$@" node run.js 2>&1)"; rc=$?
}
# clean <signed out>: that many sign-ins were sent, each signed out, and the browser closed on 0 seats.
clean() {
  [ "$(grep -c '"ev":"login-sent"' "$LOGF")" = "$1" ] && [ "$(grep -cE '"ev":"logout","user":"' "$LOGF")" = "$1" ] && grep -q '"ev":"browser-close","open":0' "$LOGF"
}
seen() { printf 'exit %s | %s | %s' "$rc" "$(printf '%s' "$out" | tail -3)" "$(cat "$LOGF")"; }

# Node on Windows ends the process on process.kill(pid, 'SIGINT') without running the handler: no signal to test there.
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) SIG=0; echo "  SKIP S1-S5: Git Bash cannot send a POSIX signal to a native node.exe" ;; *) SIG=1 ;; esac
if [ $SIG = 1 ]; then
  echo "== S1-S5: a signal while a session is on its way in or out =="
  run signin "(async () => { await L.start(); kill('SIGINT', 100); await L.login('admin').catch(() => {}); setInterval(() => {}, 1000); })();" STUB_LOGIN_MS=400
  [ $rc = 130 ] && clean 1 && ok "S1 SIGINT after the login POST, before its answer: waits for it, then signs out (exit 130)" || bad "S1" "$(seen)"
  run oldmode "(async () => { await L.start(); kill('SIGTERM', 100); await L.login('admin').catch(() => {}); setInterval(() => {}, 1000); })();" STUB_LOGIN_MS=400 JOURNEY_TABS=0
  [ $rc = 143 ] && clean 1 && ok "S2 the same in the old mode (JOURNEY_TABS=0), SIGTERM (exit 143)" || bad "S2" "$(seen)"
  run leaving "(async () => { await L.start(); const s = await L.login('rt-user'); kill('SIGTERM', 100); await L.logout(s); setInterval(() => {}, 1000); })();" STUB_LOGOUT_MS=400
  [ $rc = 143 ] && clean 1 && ok "S3 SIGTERM while a journey's own sign-out runs: the browser waits for it, one sign-out sent" || bad "S3" "$(seen)"
  run hup "(async () => { await L.start(); await L.login('admin'); kill('SIGHUP', 10); setInterval(() => {}, 1000); })();"
  [ $rc = 129 ] && clean 1 && ok "S4 SIGHUP (the terminal closed) signs out (exit 129)" || bad "S4" "$(seen)"
  run slow "(async () => { await L.start(); for (const u of ['admin', 'staff', 'rt-1', 'rt-2']) await L.login(u); kill('SIGINT', 10); kill('SIGTERM', 60); setInterval(() => {}, 1000); })();" STUB_LOGOUT_MS_demo_admin=60000 STUB_LOGOUT_MS_demo_staff=60000 CLOSE_TIMEOUT_MS=300
  [ $rc = 130 ] && [ "$(grep -cE '"ev":"logout","user":"(rt-1|rt-2)"' "$LOGF")" = 2 ] && grep -q 'LOGOUT NOT CONFIRMED (session may be stranded): demo_admin' "$P"/tests/results-steps.jsonl \
    && ok "S5 two sign-outs that hang are named and do not cost the other two theirs; a second signal changes nothing" || bad "S5" "$(seen)"
fi

echo "== S6-S9: a thrown error, process.exit() and a normal end =="
run catchexit "(async () => { await L.start(); await L.login('admin'); throw new Error('boom'); })().catch(e => { console.error(e.message); process.exit(1); });"
[ $rc = 1 ] && clean 1 && ok "S6 a throw whose catch calls process.exit(1) without stop(): signed out, exit 1" || bad "S6" "$(seen)"
run uncaught "(async () => { await L.start(); await L.login('admin'); await L.login('rt-user'); setTimeout(() => { throw new Error('boom'); }, 10); })();"
[ $rc = 1 ] && clean 2 && printf '%s' "$out" | grep -q 'Error: boom' && ok "S7 an uncaught error is printed, both sessions signed out, exit 1" || bad "S7" "$(seen)"
run shared "(async () => { await L.start(); const s = await L.login('rt-user'); await L.login('admin'); const a = L.stop(), b = L.stop(); console.log('same', a === b); await Promise.all([a, b, L.logout(s)]); process.exit(0); })();" STUB_LOGOUT_MS=50
[ $rc = 0 ] && clean 2 && printf '%s' "$out" | grep -q '^same true' && ok "S8 two stop() calls and a logout() share one sign-out per session; exit 0 at once after it" || bad "S8" "$(seen)"
run plain "(async () => { await L.start(); try { const s = await L.login('admin'); await L.logout(s); } finally { await L.stop(); } })();"
[ $rc = 0 ] && clean 1 && ! printf '%s' "$out" | grep -q 'before exit' && ok "S9 a normal end (stop() in a finally): signed out once, exit 0, no exit note" || bad "S9" "$(seen)"

echo "== S10: sync names a tests/lib.js that can leave a seat =="
S="$WORK/sync"; mkdir -p "$S/bin" "$S/tests"; cp "$TK/project-bin/mendix-serve.sh" "$S/bin/"; printf '# PROJECT.md\n' > "$S/PROJECT.md"
printf '// a tests/lib.js with JOURNEY_TABS, from before the shared sign-out\n// INTEGRITY_CAPTURE\n' > "$S/tests/lib.js"
w1=$(bash "$TK/bin/sync-project.sh" "$S" --dry-run 2>&1 | grep -c 'tests/lib.js can leave a licence seat held')
cp "$TK/project-bin/journeys-lib.js" "$S/tests/lib.js"; w2=$(bash "$TK/bin/sync-project.sh" "$S" --dry-run 2>&1 | grep -c 'can leave a licence seat held')
[ "$w1" = 1 ] && [ "$w2" = 0 ] && ok "S10 sync warns on a copy without it, not on a current one" || bad "S10 warned $w1 / $w2"

echo "== S11: the scan journeys-run.js prints names a project script that can keep its seat =="
H="$WORK/scan"; mkdir -p "$H/bin" "$H/tests"; cp "$TK/project-bin/harness-scan.sh" "$TK/project-bin/_common.sh" "$H/bin/"
in="await p.fill('#usernameInput', user); await p.fill('#passwordInput', pw); await p.click('#loginButton');"; out='await p.evaluate(() => window.mx.logout());'
printf '%s\n' "$in" "$out" > "$H/tests/nofin.js"; printf '%s\n' "try { $in" "} finally { $out }" > "$H/tests/fin.js"
printf '%s\n' "$in" "await p.goto(BASE + '/logout');" > "$H/tests/get.js"; printf '%s\n' "$in" > "$H/tests/none.js"
printf '%s\n' "const L = require('./lib.js'); const s = await L.login('a'); await L.logout(s);" > "$H/tests/own.js"
i=0; for how in "require('./lib')" "require(path.join(__dirname, 'lib.js'))" "require('../bin/integrity-lib.js')"; do i=$((i+1)); printf '%s\n' "const L = $how; // lands on login.html" > "$H/tests/own$i.js"; done
printf '%s\n' "import L from './lib.js'; // lands on login.html" > "$H/tests/own4.mjs"
got="$(cd "$H" && bash bin/harness-scan.sh 2>&1)"; rc=$?
[ $rc = 1 ] && printf '%s' "$got" | grep -q '^no-finally.*nofin.js' && printf '%s' "$got" | grep -q '^get-logout-only.*get.js' && printf '%s' "$got" | grep -q '^no-sign-out.*none.js' \
  && printf '%s' "$got" | grep -q '^own-sign-out.*fin.js' && ! printf '%s' "$got" | grep -qE 'own[0-9]*\.m?js' && ok "S11 no finally, GET /logout and no sign-out are named; tests/lib.js users are not" || bad "S11" "exit $rc | $got"

if [ $SIG = 1 ]; then
  echo "== S12: SIGINT while look-capture.js workers run: none opens a page beside the sign-out =="
  C="$WORK/look"; mkdir -p "$C/tests"; printf '{ "a": "u_a", "b": "u_b", "c": "u_c", "d": "u_d" }\n' > "$C/tests/users.json"
  node -e 'const p = [...Array(8)].map((_, i) => ({ qname: "M.P" + i, module: "M", name: "P" + i, url: "p" + i, params: [], popup: false, roles: [] })); console.log(JSON.stringify({ pages: p }))' > "$C/inv.json"
  fine=0; seats=""
  for n in 1 3 6 9 14; do
    LOGF="$WORK/look-$n.log"
    (cd "$C" && env BASE=http://stub STUB_LOG="$LOGF" STUB_GOTO_MS=300 STUB_KILL=SIGINT:$n node "$TK/project-bin/look-capture.js" --inventory inv.json --pages M.P0,M.P1,M.P2,M.P3,M.P4,M.P5,M.P6,M.P7 \
      --out "out-$n" --state "state-$n" --n 3 --no-axe) > "$WORK/look-$n.out" 2>&1; rc=$?
    left="$(grep '"ev":"logout"' "$LOGF" | tail -1 | grep -oE '"open":[0-9]+')"; seats="$seats $n:exit $rc $left"
    [ $rc = 130 ] && [ "$left" = '"open":0' ] && [ "$(grep -c '"ev":"login-sent"' "$LOGF")" = 4 ] && fine=$((fine+1))
  done
  [ $fine = 5 ] && ok "S12 4 roles signed in, stopped at 5 moments: 0 seats left, exit 130 each time" || bad "S12 $fine of 5 clean" "$seats | $(tail -2 "$WORK/look-3.out")"
  echo "== S13: integrity-lib.js sends no sign-in while a signal signs the others out =="
  LOGF="$WORK/integ.log"
  (cd "$C" && env BASE=http://stub STUB_LOG="$LOGF" STUB_LOGOUT_MS=300 node -e '
    const I = require(process.argv[1]);
    (async () => { await I.start(); await I.session("a"); process.kill(process.pid, "SIGINT"); await new Promise(r => setTimeout(r, 100)); await I.session("b"); setInterval(() => {}, 1000); })();
  ' "$TK/project-bin/integrity-lib.js") > "$WORK/integ.out" 2>&1; rc=$?
  [ $rc = 130 ] && clean 1 && ok "S13 a session() called after the signal takes no seat; 0 left, exit 130" || bad "S13" "exit $rc | $(tail -2 "$WORK/integ.out") | $(cat "$LOGF")"
fi

echo "== S14-S15: a sign-out on a page without the Mendix client is noted, and the run goes on =="
for tabs in 1 0; do
  run "noclient$tabs" "(async () => { await L.start(); const s = await L.login('rt-user'); await L.logout(s).catch(() => {}); await wait(50); await L.stop(); console.log('went on'); })();" STUB_NO_CLIENT=1 JOURNEY_TABS=$tabs
  n=$((15-tabs)); [ $rc = 0 ] && printf '%s' "$out" | grep -q '^went on' && grep -q 'LOGOUT NOT CONFIRMED (session may be stranded).*logout' "$P/tests/results-steps.jsonl" \
    && ok "S$n JOURNEY_TABS=$tabs: exit 0, the sign-out noted as not confirmed" || bad "S$n JOURNEY_TABS=$tabs" "$(seen)"
done
echo "== S16: sync names a tests/lib.js from before that =="
grep -v 'done.catch(() => {});' "$TK/project-bin/journeys-lib.js" > "$S/tests/lib.js"; w1=$(bash "$TK/bin/sync-project.sh" "$S" --dry-run 2>&1 | grep -c 'without the Mendix client')
cp "$TK/project-bin/journeys-lib.js" "$S/tests/lib.js"; w2=$(bash "$TK/bin/sync-project.sh" "$S" --dry-run 2>&1 | grep -c 'without the Mendix client')
[ "$w1" = 1 ] && [ "$w2" = 0 ] && ok "S16 sync warns on a copy without the guard, not on a current one" || bad "S16 warned $w1 / $w2"

echo "SCORE: $PASS/$((PASS+FAIL))"
[ $FAIL = 0 ]
