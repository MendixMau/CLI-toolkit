#!/usr/bin/env bash
# Usage: bash tests/wave2/test-parallel-journeys.sh [toolkit-root]
#
# Parallel journeys under the trial session cap (skills/parallel-journeys.md): project-bin/journeys-run.js (lane plan,
# (app-users) and snapshot parsing, the run itself) and project-bin/journeys-lib.js (tab mode, session budget, forced
# sign-out on SIGINT/SIGTERM, the old mode behind JOURNEY_TABS=0). The release strip of the dev session settings is in
# test-release-strip.sh (R19-R21).
# Golden input is CAPTURED (fixtures/parallel-journeys/CAPTURE.md): the MCP answers of the field run (CLI 0.9, 11.18),
# the 7th sign-in's refusal, the field copy's TAGS and measured journey times, and the plan the field run printed.
# No app, no browser: fixtures/parallel-journeys/playwright-stub.js answers sign-in and sign-out as the capture did.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -f "$TK/project-bin/journeys-run.js" ] || TK="$(cd "$(dirname "$0")/../.." && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/parallel-journeys"
command -v node >/dev/null 2>&1 || { echo "SKIP: no node"; echo "SCORE: 0/0 nothing to test"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/parjourney.XXXXXX")"
trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2" | head -8; }
RUN="$TK/project-bin/journeys-run.js"
# A project with the toolkit's lib as tests/lib.js, the captured TAGS and times, and the stub browser.
mkp() {
  local p="$WORK/$1"; mkdir -p "$p/tests" "$p/bin"
  cp "$TK/project-bin/journeys-lib.js" "$p/tests/lib.js"; cp "$FX/journeys.js" "$p/tests/journeys.js"
  cp "$FX/journey-times.json" "$p/tests/journey-times.json"
  printf '{ "admin": "demo_admin", "staff": "demo_staff", "partner": "demo_partner" }\n' > "$p/tests/users.json"
  printf '%s' "$p"
}
export PLAYWRIGHT_PATH="$FX/playwright-stub.js" MENDIX_MCP_URL="http://127.0.0.1:9/mcp" DEMO_PW=fixture-only LOGIN_RETRY_MS=1 SEAT_WAIT_MS=300

echo "== J1-J4: the lane plan of the field copy's TAGS and measured times =="
P=$(mkp plan)
out=$(JOURNEYS_ROOT="$P" node "$RUN" --plan --lanes 4 $(cat "$FX/order.txt") 2>&1); rc=$?
[ $rc = 0 ] && ok "J1 --plan exits 0 with no browser" || bad "J1 exit $rc" "$out"
lane_of() { printf '%s\n' "$out" | grep -E "^(lane|tail) [0-9]+.*[ :,]$1(,|  ?\(| \()" | cut -d: -f1; }
same=1; for set in "T-03 T-05 T-11 T-17" "T-04 T-07" "T-06 T-20" "T-10 T-14"; do
  first=""; for id in $set; do l=$(lane_of "$id"); [ -z "$first" ] && first=$l; [ "$l" = "$first" ] && [ -n "$l" ] || same=0; done
done
[ $same = 1 ] && ok "J2 journeys sharing a touches key share a lane (T-03/T-05/T-11/T-17, T-04/T-07, T-06/T-20, T-10/T-14)" || bad "J2 groups split" "$out"
t1=$(lane_of T-13); [ -n "$t1" ] && [ "$(lane_of T-15)" = "$t1" ] && [ "$(lane_of T-16)" = "$t1" ] && case "$t1" in tail*) true ;; *) false ;; esac \
  && [ "$(lane_of T-19)" != "$t1" ] && case "$(lane_of T-19)" in tail*) true ;; *) false ;; esac \
  && ok "J3 serial T-13/T-15/T-16 (key requests) are one tail line after the lanes; T-19 (own key) a second tail line" || bad "J3 tail" "$out"
diff <(printf '%s\n' "$out" | grep -E '^(lane|tail|estimate)') <(grep -E '^(lane|tail|estimate)' "$FX/plan-lanes4.txt") >/dev/null \
  && ok "J4 the plan equals the one the field run printed (plan-lanes4.txt)" || bad "J4 plan differs from the field run's" "$(diff <(printf '%s\n' "$out" | grep -E '^(lane|tail|estimate)') <(grep -E '^(lane|tail|estimate)' "$FX/plan-lanes4.txt"))"

echo "== J5-J7: untagged, lane cap, the guard on the journeys file =="
node -e '
const { plan } = require(process.argv[1]);
const ids = ["A","B","C","D","E"]; const tags = { A: { touches: ["x"] }, B: { touches: [] }, C: { touches: ["x"] }, D: { serial: true } };
const p = plan(ids, tags, {}, 4);
const ok = p.lanes.some(l => l.ids.join() === "A,C") && p.tail.length === 1 && p.tail[0].ids.join() === "D,E" && p.untagged.join() === "E";
process.exit(ok ? 0 : 1);' "$RUN" && ok "J5 an untagged journey puts the whole tail in one line, in file order" || bad "J5 untagged handling"
out=$(JOURNEYS_ROOT="$P" node "$RUN" --plan --lanes 9 --budget 3 2>&1)
printf '%s\n' "$out" | grep -q 'capped at the session budget 3' && [ "$(printf '%s\n' "$out" | grep -c '^lane ')" -le 3 ] \
  && ok "J6 --lanes above the budget is capped at it" || bad "J6 lane cap" "$out"
Q=$(mkp unguarded); sed -i.bak 's/^if (require.main === module).*$//' "$Q/tests/journeys.js"
out=$(JOURNEYS_ROOT="$Q" node "$RUN" --plan 2>&1); rc=$?
[ $rc = 2 ] && printf '%s\n' "$out" | grep -q 'require.main === module' && ok "J7 a journeys file without the main guard is refused before require (exit 2)" || bad "J7 exit $rc" "$out"

echo "== J8-J9: MCP answers, captured on CLI 0.9 =="
node -e '
const r = require(process.argv[1]), fs = require("fs"), f = n => fs.readFileSync(process.argv[2] + "/" + n, "utf8");
const cap = fs.readFileSync(process.argv[2] + "/cap7.jsonl", "utf8").split("\n").filter(Boolean).map(JSON.parse).find(o => o.appUsers).appUsers;
const a = JSON.stringify([r.parseAppUsers(f("app-users-empty.txt")), r.parseAppUsers(f("app-users-two.txt")), r.parseAppUsers(cap), r.parseAppUsers("error: HTTP 409")]);
process.exit(a === JSON.stringify([[], ["demo_admin", "demo_staff"], ["demo_admin", "demo_staff", "demo_partner", "demo_applicant"], null]) ? 0 : (console.log(a), 1));' "$RUN" "$FX" \
  && ok "J8 (app-users): none, two, the four names at the cap (6 sessions), and an error reads as no answer" || bad "J8 parseAppUsers"
node -e '
const r = require(process.argv[1]), fs = require("fs"), f = n => fs.readFileSync(process.argv[2] + "/" + n, "utf8");
process.exit(JSON.stringify([r.parseSnapshots(f("snapshots-none.txt")), r.parseSnapshots(f("snapshots-seed.txt"))]) === JSON.stringify([[], ["seed"]]) ? 0 : 1);' "$RUN" "$FX" \
  && ok "J9 (app-data-snapshots): none, and seed" || bad "J9 parseSnapshots"

echo "== J10-J12: a full run in 4 lanes on the stub (tab mode) =="
R=$(mkp run); export STUB_LOG="$WORK/run.log"
out=$(cd "$R" && JOURNEYS_ROOT="$R" node "$RUN" --lanes 4 --no-restore 2>&1); rc=$?
[ $rc = 0 ] && printf '%s\n' "$out" | grep -q '^journeys-run: 21 PASS, 0 FAIL' && ok "J10 21 of 21 journeys PASS in 4 lanes + tail, exit 0" || bad "J10 exit $rc" "$(printf '%s\n' "$out" | tail -5)"
node -e '
const lines = require("fs").readFileSync(process.argv[1], "utf8").split("\n").filter(Boolean).map(JSON.parse);
const runs = new Set(lines.map(l => l.run));
const ok = lines.length === 21 && runs.size === 1 && lines.every(l => Object.keys(l).join() === "t,run,id,status,scenario,step" && l.status === "PASS");
process.exit(ok ? 0 : 1);' "$R/tests/results.jsonl" && ok "J11 tests/results.jsonl keeps its shape {t, run, id, status, scenario, step}, one run id" || bad "J11 results shape" "$(head -2 "$R/tests/results.jsonl")"
logins=$(grep -c '"ev":"login"' "$STUB_LOG"); stranded=$(grep '"ev":"context-close"' "$STUB_LOG" | grep -vc '"stranded":null')
printf '%s\n' "$out" | grep -q 'peak sessions 3 of budget 5' && [ "$logins" = 3 ] && [ "$stranded" = 0 ] \
  && ok "J12 tab mode: 3 sign-ins for 21 journeys over 3 roles, peak 3 of 5, every context signed out before close" || bad "J12 logins $logins stranded $stranded" "$(printf '%s\n' "$out" | tail -2)"

X=$(mkp crash); export STUB_LOG="$WORK/crash.log"; before=$(node -e 'console.log(require(process.argv[1])["T-18"])' "$X/tests/journey-times.json")
out=$(cd "$X" && CRASH_ID=T-18 JOURNEYS_ROOT="$X" node "$RUN" --lanes 2 --no-restore T-18 T-01 2>&1); rc=$?
after=$(node -e 'const t=require(process.argv[1]); console.log(t["T-18"], t["T-01"] < 5000)' "$X/tests/journey-times.json")
[ $rc = 1 ] && [ "$after" = "$before true" ] && grep -q '"id":"T-18","status":"FAIL"' "$X/tests/results.jsonl" \
  && ok "J20 a crashed journey is a FAIL (exit 1) and keeps its last good time; a completed one records its new time" || bad "J20 rc $rc times $after (T-18 was $before)" "$out"

I=$(mkp integ); export STUB_LOG="$WORK/integ.log" ATTACH_LOG="$WORK/attach.log"
printf '%s\n' "module.exports = { attach: (page, who) => require('fs').appendFileSync(process.env.ATTACH_LOG, who + '\\n') };" > "$I/bin/integrity-lib.js"
out=$(cd "$I" && INTEGRITY_CAPTURE=1 JOURNEYS_ROOT="$I" node "$RUN" --lanes 4 --no-restore 2>&1); rc=$?
n=$(grep -c . "$ATTACH_LOG" 2>/dev/null); other=$(grep -cvE '^(admin|staff|partner)$' "$ATTACH_LOG" 2>/dev/null)
[ $rc = 0 ] && [ "${n:-0}" -ge 21 ] && [ "$other" = 0 ] \
  && ok "J21 INTEGRITY_CAPTURE: every tab is attached ($n), as the role key the journey passed (integrity-lib matches sessions by it)" || bad "J21 rc $rc attached ${n:-0}, other $other" "$(sort "$ATTACH_LOG" 2>/dev/null | uniq -c | head -5)"

echo "== J13-J15: the session budget, and the licence cap's refusal =="
B=$(mkp budget); export STUB_LOG="$WORK/budget.log"
cat > "$B/budget.js" <<'EOF'
const L = require('./tests/lib.js');
(async () => { await L.start(); const out = [];
  const a = await L.login('rt-one'), b = await L.login('rt-two');                       // runtime-made users, both in use
  try { await L.login('rt-three'); out.push('third: signed in'); } catch (e) { out.push('third: ' + e.message.split('.')[0]); }
  await L.logout(b);                                                                     // a runtime-made user's last tab: signed out
  const c = await L.login('rt-three'); out.push('after logout: signed in, open ' + L.sessions.open);
  await L.logout(a); await L.logout(c);
  const r1 = await L.login('admin'); await L.logout(r1); const r2 = await L.login('staff'); await L.logout(r2);   // role users stay, idle
  const r3 = await L.login('partner'); out.push('idle evicted, open ' + L.sessions.open); await L.logout(r3);
  await L.stop(); out.push('stopped, open ' + L.sessions.open); console.log(out.join('\n')); })();
EOF
out=$(cd "$B" && SESSION_BUDGET=2 node budget.js 2>&1)
printf '%s\n' "$out" | grep -q '^third: session budget: 2 of 2 sessions open (rt-one, rt-two) and none idle; refused to sign in rt-three' \
  && ok "J13 a 3rd session under budget 2 is refused by name, before any sign-in reaches the runtime" || bad "J13" "$out"
printf '%s\n' "$out" | grep -q '^after logout: signed in, open 2' && printf '%s\n' "$out" | grep -q '^idle evicted, open 2' && printf '%s\n' "$out" | grep -q '^stopped, open 0' \
  && grep -q 'session budget 2 reached: signing out idle demo_admin' "$B/tests/results-steps.jsonl" \
  && [ "$(grep -c '"ev":"login"' "$STUB_LOG")" = 6 ] \
  && ok "J14 a freed seat is reused; at the budget the least recently used idle user is signed out; stop() leaves 0 open" || bad "J14" "$out | $(cat "$B/tests/results-steps.jsonl" 2>/dev/null | tail -3)"
C=$(mkp cap); export STUB_LOG="$WORK/cap.log"
cat > "$C/cap.js" <<'EOF'
const L = require('./tests/lib.js');
(async () => { await L.start(); try { await L.login('admin'); console.log('signed in'); } catch (e) { console.log(e.message); } await L.stop(); })();
EOF
out=$(cd "$C" && STUB_CAP=0 node cap.js 2>&1)
printf '%s\n' "$out" | grep -q '^login failed for demo_admin (licence session cap, HTTP 560): Sign in failed\.' \
  && grep -q 'licence session cap (HTTP 560' "$C/tests/results-steps.jsonl" \
  && ok "J15 the 7th sign-in's captured answer (HTTP 560, \"Sign in failed.\") is named as the licence cap, retried once, then thrown" || bad "J15" "$out"

echo "== J16-J17: forced sign-out on SIGINT and SIGTERM =="
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) SIGS=""; echo "  SKIP J16-J17: Git Bash cannot send a POSIX signal to a native node.exe (Ctrl-C in the console still reaches the handler)" ;; *) SIGS="INT TERM" ;; esac
for sig in $SIGS; do
  K=$(mkp "sig$sig"); export STUB_LOG="$WORK/sig$sig.log"
  cat > "$K/hang.js" <<'EOF'
const L = require('./tests/lib.js');
(async () => { await L.start(); await L.login('admin'); await L.login('rt-user'); console.log('READY'); setInterval(() => {}, 1000); })();
EOF
  ( cd "$K" && exec node hang.js > "$K/out.txt" 2>&1 ) & pid=$!
  for _ in $(seq 1 100); do grep -q READY "$K/out.txt" 2>/dev/null && break; sleep 0.1; done
  kill -"$sig" $pid 2>/dev/null
  wait $pid; rc=$?
  want=130; [ $sig = TERM ] && want=143
  outs=$(grep -cE '"ev":"logout","user":"(demo_admin|rt-user)"' "$STUB_LOG")
  [ "$rc" = "$want" ] && [ "$outs" = 2 ] && ! grep '"ev":"context-close"' "$STUB_LOG" | grep -vq '"stranded":null' \
    && grep -q "SIG$sig: signing out 2 session(s) before exit" "$K/tests/results-steps.jsonl" \
    && ok "J$([ $sig = INT ] && echo 16 || echo 17) SIG$sig: both sessions signed out (logout POST each), exit $want" || bad "J SIG$sig rc $rc logouts $outs" "$(cat "$STUB_LOG" "$K/out.txt" 2>/dev/null | tail -6)"
done

echo "== J18-J19: the old mode (JOURNEY_TABS=0) and the dev session settings =="
O=$(mkp old); export STUB_LOG="$WORK/old.log"
out=$(cd "$O" && JOURNEY_TABS=0 JOURNEYS_ROOT="$O" node "$RUN" --lanes 4 --no-restore 2>&1); rc=$?
[ $rc = 0 ] && printf '%s\n' "$out" | grep -q 'JOURNEY_TABS=0 (one context per sign-in).*running 1 lane' && printf '%s\n' "$out" | grep -q '^journeys-run: 21 PASS, 0 FAIL' \
  && [ "$(grep -c '"ev":"login"' "$STUB_LOG")" = 21 ] && [ "$(grep -c '"ev":"logout","user":"' "$STUB_LOG")" = 21 ] \
  && ok "J18 JOURNEY_TABS=0: one lane, one sign-in and one confirmed sign-out per journey (the old harness), 21 PASS" || bad "J18 exit $rc" "$(printf '%s\n' "$out" | tail -4)"
rs="$TK/project-bin/run-settings.scm"
grep -q '(if (rs-has? "SessionTimeout") '"'"'() (list (rs-setting "SessionTimeout" "60000")))' "$rs" \
  && grep -q '(if (rs-has? "ClusterManagerActionInterval") '"'"'() (list (rs-setting "ClusterManagerActionInterval" "10000")))' "$rs" \
  && ok "J19 run-settings.scm writes SessionTimeout 60000 and ClusterManagerActionInterval 10000 unless the project set its own" || bad "J19 run-settings.scm"

echo "== J22-J25: carried-over sessions (fresh, anonymous, expiry) and the LRU race =="
F=$(mkp fresh); export STUB_LOG="$WORK/fresh.log"
cat > "$F/fresh.js" <<'JS'
const L = require('./tests/lib.js');
(async () => { await L.start(); const out = [];
  const a = await L.login('admin'); await L.logout(a);
  const b = await L.login('admin', null, { fresh: true }); out.push('fresh new context ' + (b.context !== a.context) + ', open ' + L.sessions.open);
  try { await L.login('admin', null, { fresh: true }); out.push('fresh in use: signed in'); } catch (e) { out.push('fresh in use: ' + e.message.split(';')[0]); }
  await L.logout(b); await L.stop(); out.push('stopped, open ' + L.sessions.open); console.log(out.join('\n')); })();
JS
out=$(cd "$F" && node fresh.js 2>&1)
printf '%s\n' "$out" | grep -q '^fresh new context true, open 1' && printf '%s\n' "$out" | grep -q '^fresh in use: fresh sign-in of demo_admin: 1 journey(s) still use its session' \
  && printf '%s\n' "$out" | grep -q '^stopped, open 0' && [ "$(grep -c '"ev":"login","user":"demo_admin"' "$STUB_LOG")" = 2 ] \
  && [ "$(grep -c '"ev":"logout","user":"demo_admin"' "$STUB_LOG")" = 2 ] && ! grep '"ev":"context-close"' "$STUB_LOG" | grep -vq '"stranded":null' \
  && ok "J22 login(user, pw, {fresh:true}) signs the idle session out first and signs in anew; while a journey uses it, refused by name" || bad "J22" "$out | $(cat "$STUB_LOG")"
N=$(mkp anon); export STUB_LOG="$WORK/anon.log"
cat > "$N/anon.js" <<'JS'
const L = require('./tests/lib.js');
(async () => { await L.start(); const out = [];
  const a = await L.login('admin'); a.context._appSignOut(true); await L.logout(a);     // the app's Sign out, anonymous access on
  const b = await L.login('admin'); out.push('who ' + await b.page.evaluate(() => window.mx.session.getUserObject().get('Name')) + ', open ' + L.sessions.open);
  await L.logout(b);
  const c = await L.login('staff'); c.context._appSignOut(false); await L.logout(c);   // anonymous access off: login.html
  const d = await L.login('staff'); out.push('expired: who ' + await d.page.evaluate(() => window.mx.session.getUserObject().get('Name')) + ', open ' + L.sessions.open);
  await L.logout(d); await L.stop(); out.push('stopped, open ' + L.sessions.open); console.log(out.join('\n')); })();
JS
out=$(cd "$N" && node anon.js 2>&1)
printf '%s\n' "$out" | grep -q '^who demo_admin, open 1' && printf '%s\n' "$out" | grep -q '^expired: who demo_staff, open 2' && printf '%s\n' "$out" | grep -q '^stopped, open 0' \
  && grep -q 'the session of demo_admin had turned anonymous' "$N/tests/results-steps.jsonl" && grep -q 'the session of demo_staff had expired' "$N/tests/results-steps.jsonl" \
  && [ "$(grep -v context-close "$STUB_LOG" | tail -1 | grep -c '"open":0')" = 1 ] \
  && ok "J23 a reused session that turned anonymous (no mx.session user) or expired (login.html) is signed in again; the runtime ends at 0 seats" || bad "J23" "$out | $(tail -4 "$STUB_LOG")"
N=$(mkp other); export STUB_LOG="$WORK/other.log"
cat > "$N/other.js" <<'JS'
const L = require('./tests/lib.js');
(async () => { await L.start(); const who = s => s.page.evaluate(() => window.mx.session.getUserObject().get('Name'));
  const a = await L.login('admin'); a.context._appSignOut(true);                       // the journey signs in as someone else through the app
  await a.page.fill('#usernameInput', 'demo_partner'); await a.page.fill('#passwordInput', 'x'); await a.page.click('#loginButton');
  const left = await who(a); await L.logout(a);
  const b = await L.login('admin'); console.log('left ' + left + ', then ' + await who(b)); await L.logout(b); await L.stop(); })();
JS
out=$(cd "$N" && node other.js 2>&1)
printf '%s\n' "$out" | grep -q '^left demo_partner, then demo_admin$' && grep -q 'the session of demo_admin belongs to demo_partner' "$N/tests/results-steps.jsonl" \
  && grep -q '"ev":"logout","user":"demo_partner"' "$STUB_LOG" && [ "$(grep -v context-close "$STUB_LOG" | tail -1 | grep -c '"open":0')" = 1 ] \
  && ok "J32 a reused session that now belongs to another user is signed out and in again, read as the 11.18 client gives the name" || bad "J32" "$out"
Z=$(mkp lru); export STUB_LOG="$WORK/lru.log"
cat > "$Z/lru.js" <<'JS'
const L = require('./tests/lib.js');
(async () => { await L.start(); const out = [];
  const a = await L.login('admin'); await L.logout(a); const s = await L.login('staff'); await L.logout(s);   // both idle, admin least recently used
  const [x, p] = await Promise.all([L.login('admin').catch(e => e), L.login('partner').catch(e => e)]);        // budget 2: partner must evict someone
  out.push('admin ' + (x instanceof Error ? 'FAILED ' + x.message.split('\n')[0] : 'ok') + ', partner ' + (p instanceof Error ? 'FAILED ' + p.message : 'ok'));
  await L.stop(); console.log(out.join('\n')); })();
JS
out=$(cd "$Z" && SESSION_BUDGET=2 node lru.js 2>&1)
printf '%s\n' "$out" | grep -q '^admin ok, partner ok' && grep -q 'signing out idle demo_staff to sign in demo_partner' "$Z/tests/results-steps.jsonl" \
  && ! grep -q 'signing out idle demo_admin' "$Z/tests/results-steps.jsonl" \
  && ok "J24 LRU race: a user whose login() is under way is not idle; the budget evicts the next idle user (staff), not it" || bad "J24" "$out | $(grep note "$Z/tests/results-steps.jsonl" | tail -3)"
E=$(mkp expire); export STUB_LOG="$WORK/expire.log"
cat > "$E/expire.js" <<'JS'
const L = require('./tests/lib.js');
(async () => { await L.start(); const out = [];
  const a = await L.login('admin'), b = await L.login('staff');          // budget 2, both in use
  a.context._appSignOut(false);                                           // admin's session ends on the runtime
  const p = L.login('partner').then(() => 'partner ok', e => 'partner refused');   // waits for a seat
  await new Promise(r => setTimeout(r, 50));
  const a2 = await L.login('admin').then(() => 'admin ok', e => 'admin refused: ' + e.message.split('.')[0]);
  out.push(a2 + ', ' + await p + ', peak ' + L.sessions.peak); await L.stop(); console.log(out.join('\n')); })();
JS
out=$(cd "$E" && SESSION_BUDGET=2 SEAT_WAIT_MS=1500 STUB_LOGIN_MS=400 node expire.js 2>&1)
maxopen=$(grep '"ev":"login"' "$STUB_LOG" | grep '"status":200' | sed 's/.*"open":\([0-9]*\).*/\1/' | sort -n | tail -1)
printf '%s\n' "$out" | grep -q '^admin ok, partner refused, peak 2' && [ "$maxopen" = 2 ] \
  && ok "J25 a re-sign-in after expiry takes its seat through the budget: a waiting sign-in cannot slip in, the runtime never holds 3 of budget 2" || bad "J25 max open $maxopen" "$out"

echo "== J26-J27: Python on Windows (the Microsoft Store stub exits 9009), and none at all =="
node -e '
const { mcp } = require(process.argv[1]); const calls = [];
const fake = table => (cmd, args) => { calls.push([cmd, ...args.slice(0, args.length - 3)].join(" ")); return table[cmd]; };
delete process.env.PYTHON;
const store = { status: 9009, stdout: "", stderr: "Python was not found; run without arguments to install from the Microsoft Store, or disable this shortcut from Settings > Manage App Execution Aliases.\r\n" };
const r1 = mcp("read", "(app-users)", fake({ python3: store, python: { error: Object.assign(new Error("spawn python ENOENT"), { code: "ENOENT" }) }, py: { status: 0, stdout: "(read (value ()))", stderr: "" } }));   // portability-ok: a fake spawn table; these names are the subject under test
const c1 = calls.join("|"); calls.length = 0;
const r2 = mcp("read", "(app-users)", fake({ python3: store, python: store, py: { status: 103, stdout: "", stderr: "No suitable Python runtime found\r\n" } }));   // portability-ok: a fake spawn table; these names are the subject under test
const r3 = mcp("read", "(app-users)", fake({ python3: { status: 1, stdout: "", stderr: "mcp-call: connection refused" } }));   // portability-ok: a fake spawn table; these names are the subject under test
const ok = r1.ok && c1 === "python3|python|py -3" && !r2.ok && r2.noPython && /tried python3 \(exit 9009/.test(r2.out) && /py -3/.test(r2.out) && !r3.ok && !r3.noPython;   // portability-ok: a fake spawn table; these names are the subject under test
process.exit(ok ? 0 : (console.log(JSON.stringify([r1, c1, r2, r3])), 1));' "$RUN" \
  && ok "J26 python3 = the Store stub (exit 9009) and python missing: py -3 runs it; none a Python 3: named as such; mcp-call.py's own error stays an answer" || bad "J26 mcp python fallback"   // portability-ok: a fake spawn table; these names are the subject under test
W=$(mkp nopy); mkdir -p "$WORK/nopy-bin"; ln -s "$(command -v node)" "$WORK/nopy-bin/node"
out=$(cd "$W" && PATH="$WORK/nopy-bin" PYTHON= JOURNEYS_ROOT="$W" STUB_LOG="$WORK/nopy.log" "$WORK/nopy-bin/node" "$RUN" --lanes 1 T-18 2>&1)
seat=$(printf '%s\n' "$out" | grep -c 'SKIPPED the seat check before the run (no Python 3 for bin/mcp-call.py: tried python3 (not found)')   # portability-ok: asserts the message that names each interpreter tried
[ "$seat" -ge 1 ] \
  && printf '%s\n' "$out" | grep -q 'SKIPPED the restore of snapshot "seed"' \
  && ok "J27 no Python at all: the seat check and the restore say SKIPPED, and the run goes on" || bad "J27" "$out"

echo "== J28: sync names a tests/lib.js without tab mode =="
S="$WORK/sync"; mkdir -p "$S/bin" "$S/tests"; cp "$TK/project-bin/mendix-serve.sh" "$S/bin/"; printf '# PROJECT.md\n' > "$S/PROJECT.md"
printf '// a tests/lib.js installed before tab mode\n// INTEGRITY_CAPTURE\n' > "$S/tests/lib.js"
bash "$TK/bin/sync-project.sh" "$S" --dry-run > "$WORK/sync.txt" 2>&1; w1=$(grep -c 'tests/lib.js has no tab mode (JOURNEY_TABS)' "$WORK/sync.txt")
cp "$TK/project-bin/journeys-lib.js" "$S/tests/lib.js"; bash "$TK/bin/sync-project.sh" "$S" --dry-run > "$WORK/sync.txt" 2>&1; w2=$(grep -c 'no tab mode' "$WORK/sync.txt")
[ "$w1" = 1 ] && [ "$w2" = 0 ] && ok "J28 sync warns when tests/lib.js predates tab mode (naming the copy), and not on a current one" || bad "J28 warned $w1 / $w2"

echo "== J29-J31: a run with nothing side by side says so, with the reason =="
O=$(mkp onelane); export STUB_LOG="$WORK/onelane.log"
one() { (cd "$O" && JOURNEYS_ROOT="$O" node "$RUN" --plan "$@" 2>&1); }
out=$(one --lanes 1); out2=$(one --lanes 3); out3=$(one T-18)
printf '%s\n' "$out" | grep -q 'ONE LANE.*--lanes 1 was given: <say why>' && ! printf '%s\n' "$out2$out3" | grep -q 'ONE LANE' \
  && ok "J29 --lanes 1 is named and asks why; 3 lanes, or a single journey, say nothing" || bad "J29" "$out | $out2 | $out3"
out=$(one --lanes 3 --budget 1); out2=$(JOURNEY_TABS=0 one --lanes 3)
printf '%s\n' "$out" | grep -q 'ONE LANE.*the session budget is 1' && printf '%s\n' "$out2" | grep -q 'ONE LANE.*JOURNEY_TABS=0' \
  && ok "J30 budget 1 and JOURNEY_TABS=0 are each named as the reason" || bad "J30" "$out | $out2"
mkdir -p "$O/docs/progress"; cat > "$O/docs/progress/TEST-PLAN.md" <<'MD'
| ID | Module | Kind | Test | Run |
|---|---|---|---|---|
MD
for id in $(cd "$O" && node -e 'console.log(Object.keys(require("./tests/journeys.js").T).join(" "))'); do echo "| $id | Shop | journey | x | |" >> "$O/docs/progress/TEST-PLAN.md"; done
sed 's/^module\.exports *= *{.*/module.exports = { T, TAGS: {} };/' "$O/tests/journeys.js" > "$O/j.tmp" && mv "$O/j.tmp" "$O/tests/journeys.js"
out=$(one --lanes 3 --module all); out2=$(one --lanes 3)
printf '%s\n' "$out" | grep -q 'for docs/progress/STAGE6-CLOSE.md: one lane: no journey has a TAGS entry' && printf '%s\n' "$out2" | grep -q 'ONE LANE' && ! printf '%s\n' "$out2" | grep -q STAGE6 \
  && ok "J31 --module all with no tags prints the line for STAGE6-CLOSE.md; a plain run names the reason only" || bad "J31" "$out | $out2"

echo "SCORE: $PASS/$((PASS+FAIL))"
[ $FAIL = 0 ]
