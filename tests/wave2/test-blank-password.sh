#!/usr/bin/env bash
# Usage: bash tests/wave2/test-blank-password.sh [toolkit-root]
#
# A blank demo password (DEMO_PW unset, empty or spaces) is refused by journeys-lib.js login and integrity-lib.js session
# before the browser opens the login page: it used to be sent, twice, as failed sign-ins. An anonymous page still opens,
# and a password passed by the journey still signs in. The browser is the parallel-journeys stub, with every goto logged.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -f "$TK/project-bin/journeys-lib.js" ] || TK="$(cd "$(dirname "$0")/../.." && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/parallel-journeys"
command -v node >/dev/null 2>&1 || { echo "SKIP: no node"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/blankpw.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/tests" "$WORK/bin"
cp "$TK/project-bin/journeys-lib.js" "$WORK/tests/lib.js"; cp "$TK/project-bin/integrity-lib.js" "$WORK/bin/"
printf '{ "admin": "demo_admin" }\n' > "$WORK/tests/users.json"
cat > "$WORK/pw.js" <<'JS'
const s = require(process.env.STUB); global.gotos = 0;
module.exports = { ...s, chromium: { launch: async o => { const b = await s.chromium.launch(o); return new Proxy(b, { get: (t, k) => k !== 'newContext' ? (typeof t[k] === 'function' ? t[k].bind(t) : t[k]) : async (...a) => {
  const c = await t.newContext(...a), np = c.newPage.bind(c);
  c.newPage = async () => { const p = await np(), g = p.goto.bind(p); p.goto = u => { global.gotos++; return g(u); }; return p; };
  return c; } }); } } };
JS
cat > "$WORK/run.js" <<'JS'
const say = (c, m) => console.log((c ? '  ok   ' : '  FAIL ') + m);
const J = require('./tests/lib.js'), I = require('./bin/integrity-lib.js');
(async () => {
  await J.start(); await I.start();
  for (const [what, v] of [['unset', undefined], ['empty', ''], ['spaces', '  ']]) for (const [lib, go] of [['journeys', () => J.login('admin')], ['integrity', () => I.session('admin', { capture: false })]]) {
    if (v === undefined) delete process.env.DEMO_PW; else process.env.DEMO_PW = v;
    global.gotos = 0; const e = await go().then(() => null, x => x);
    say(e && /DEMO_PW/.test(e.message) && global.gotos === 0, `${lib}: DEMO_PW ${what} is refused before any request (${global.gotos} page loads; ${e ? e.message.slice(0, 80) : 'signed in'})`);
  }
  const c = await J.browser().newContext(), p = await c.newPage(); global.gotos = 0;
  await p.goto(J.BASE + '/'); say(global.gotos === 1, 'an anonymous page opens with no password set');
  const s = await J.login('admin', 'given-by-the-journey').then(x => x, () => null); say(s, 'a password the journey passes itself still signs in');
  await J.stop(); process.exit(0);
})().catch(e => { say(false, e.stack); process.exit(1); });
JS
out="$(cd "$WORK" && env -u DEMO_PW -u INTEGRITY_CREDS STUB="$FX/playwright-stub.js" PLAYWRIGHT_PATH="$WORK/pw.js" LOGIN_RETRY_MS=1 INTEGRITY_ROOT="$WORK" node run.js 2>&1 | grep -v '^{')"
printf '%s\n' "$out"
P=$(printf '%s\n' "$out" | grep -c '^  ok '); echo "blank-password: $P passed, $((8 - P)) failed"
[ "$P" = 8 ]
