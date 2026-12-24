#!/usr/bin/env bash
# Usage: bash tests/wave2/test-escape-nav.sh [toolkit-root]
#
# Escape at desktop width keeps the sidebar open (project-bin/ui-kit/ham-phone-nav.js), the LOOK sees it when it does not
# (look-dom-check.js escapeNav), and bin/ui-kit.sh brings the guard to a project that has the older script.
#   E  evidence: fixtures/escape-nav/field-{before,after}.json, CAPTURED from a running 11.18 app (CAPTURE.md)
#   G  the guard's own code on a small DOM stand-in with the client's listener (always; Node only)
#   B  guard and escapeNav in Chromium on the shell markup the app rendered: SKIP without Playwright, never a pass
#   U  bin/ui-kit.sh: an unedited older copy is updated, an edited one is kept and named
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -x "$TK/bin/ui-kit.sh" ] || TK="$(cd "$(dirname "$0")/../.." && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/escape-nav"
command -v node >/dev/null 2>&1 || { echo "SKIP: no node"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/escapenav.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
tally() { local l; while IFS= read -r l; do case "$l" in "ok   "*) ok "${l#ok   }" ;; "SKIP"*) printf '  %s\n' "$l" ;; "") ;; *) bad "${l#FAIL }" ;; esac; done; }

tally < <(node - "$FX" <<'JS' 2>&1
const fs = require('fs'), d = process.argv[2], rd = a => JSON.parse(fs.readFileSync(`${d}/field-${a}.json`, 'utf8'))[a];
const b = rd('before'), a = rd('after'), c = (n, x) => console.log((x ? 'ok   ' : 'FAIL ') + n);
c('E1 before: Escape at 1440 and 768 closes the sidebar, a second one does not restore it (positive control)',
  !b['1440 Escape'].open && b['1440 Escape'].px === 48 && !b['1440 second Escape'].open && !b['768 Escape'].open);
c('E2 after: open at 240 px at 1440 and 768, also on the second Escape', ['1440 Escape', '1440 second Escape', '768 Escape'].every(k => a[k].open && a[k].px === 240));
c('E3 after: no frame drew it narrower', a.minFrame[0] === 240 && a.minFrame[1]);
c('E4 after: an input keeps the focus, 0 blur events', a['typing, Escape'].focus === 'mx-name-probeInput' && a.blurs === 0);
c('E5 popup, dropdown and column menu still close on Escape', a['popup dropdown Escape'].dlg === 0 && a['plain popup Escape'].dlg === 0 && a['column menu open'].combo === 1 && a['column menu Escape'].combo === 0);
c('E6 a sidebar the user closed stays closed', !a['Escape while closed'].open);
c('E7 phone width (767, 390) is the same in both arms: Escape closes it', ['767 load', '767 Escape', '390 Escape'].every(k => !a[k].open && JSON.stringify(a[k]) === JSON.stringify(b[k])) && a['390 opened'].open);
const look = a => fs.readFileSync(`${d}/look-${a}.jsonl`, 'utf8').trim().split('\n').map(l => JSON.parse(l)).filter(r => !r.popup).map(r => !!r.check.flags.escapeNav);
c('E8 the LOOK capture flags the app built without the guard, and not the one built with it', look('before').join() === 'true' && look('after').join() === 'false');
JS
)

cat > "$WORK/g.js" <<'JS'
// The client's part, as read in ScrollContainer.js and ActionButton.js (11.18): a bubble keydown listener on document
// closes an open sidebar on Escape; the toggle focuses itself, then toggles.
const fs = require('fs'), vm = require('vm'), src = fs.readFileSync(process.argv[2], 'utf8');
function run({ width = 1440, mode = 'shrink', open = true, guard = true, key = 'Escape' }) {
  const s = { open, focused: 0, clicks: 0 }, cap = [], bub = [];
  const cls = () => ['mx-scrollcontainer-' + mode, ...(s.open ? ['mx-scrollcontainer-open'] : [])];
  const region = { id: 'sc-toggleable', parentElement: { classList: { contains: c => cls().includes(c) } } };
  class Btn { focus() { s.focused++; } click() { s.clicks++; this.focus(); s.open = !s.open; } } const btn = new Btn();
  const document = { documentElement: {}, addEventListener() {}, getElementById: i => (i === region.id ? region : null),
    querySelector: q => (q.includes('aria-controls="sc-toggleable"') ? btn : null),
    querySelectorAll: q => (q.split(' > ')[0].split('.').filter(Boolean).every(c => cls().includes(c)) ? [region] : []) };
  const window = { innerWidth: width, addEventListener: (t, f, c) => { if (t === 'keydown') (c ? cap : bub).push(f); } };
  if (guard) vm.runInNewContext(src, { window, document, MutationObserver: class { observe() {} disconnect() {} }, setTimeout });
  const e = { key }; cap.forEach(f => f(e)); if (key === 'Escape' && s.open) s.open = false; bub.forEach(f => f(e));
  return { ...s, ownFocus: Object.prototype.hasOwnProperty.call(btn, 'focus') };
}
const c = (n, x) => console.log((x ? 'ok   ' : 'FAIL ') + n); let r;
c('G1 without the guard the stand-in closes the sidebar (positive control)', !run({ guard: false }).open);
r = run({}); c('G2 1440: open after Escape, one click, focus not taken, the toggle left as it was', r.open && r.clicks === 1 && r.focused === 0 && !r.ownFocus);
c('G3 768: open after Escape', run({ width: 768 }).open);
r = run({ width: 767 }); c('G4 767: closed by Escape, as before', !r.open && r.clicks === 0);
r = run({ open: false }); c('G5 closed by the user: Escape leaves it closed', !r.open && r.clicks === 0);
c('G6 push and slide sidebars cover the page: Escape still closes them', !run({ mode: 'push' }).open && !run({ mode: 'slide' }).open);
c('G7 another key does nothing', run({ key: 'Tab' }).clicks === 0);
JS
tally < <(node "$WORK/g.js" "$TK/project-bin/ui-kit/ham-phone-nav.js" 2>&1)

cat > "$WORK/b.js" <<'JS'
let pw; try { pw = require(process.env.PLAYWRIGHT_PATH || 'playwright'); } catch (e) { console.log('SKIP B: no playwright'); process.exit(0); }
const fs = require('fs'), [, , guard, dc] = process.argv, DC = require(dc);
const html = (js, mode = 'shrink', extra = '') => `<div class="mx-scrollcontainer-top region-topbar"><button class="toggle-btn mx-name-sidebarToggle3" aria-controls="sc-toggleable">=</button></div>
<div id="h" class="mx-scrollcontainer mx-scrollcontainer-horizontal mx-scrollcontainer-open mx-scrollcontainer-${mode}"><div id="sc-toggleable" class="mx-scrollcontainer-left region-sidebar mx-scrollcontainer-toggleable"></div></div><input id="i">${extra}
<style>.region-sidebar{width:48px;height:9px}.mx-scrollcontainer-open>.region-sidebar{width:240px}</style>
<script>const h=document.getElementById('h'),t=document.querySelector('.toggle-btn');t.onclick=()=>{t.focus();h.classList.toggle('mx-scrollcontainer-open')};
document.addEventListener('keydown',e=>{if(e.key==='Escape'&&!document.querySelector('.modal-dialog'))h.classList.remove('mx-scrollcontainer-open')});${js}</script>`;
const c = (n, x, got) => console.log((x ? 'ok   ' : 'FAIL ') + n + (x ? '' : ' -> ' + got));
(async () => {
  let b; try { b = await pw.chromium.launch(); } catch (e) { console.log('SKIP B: no chromium'); return; }
  const js = fs.readFileSync(guard, 'utf8'), errs = []; let p, r;
  // A new page per case: setContent on the same page keeps the script scope, and a second `const h` throws there, which
  // left B3-B7 without their listeners and green (review of #180). A page error now fails the run (B0).
  const load = async (...a) => { if (p) await p.close(); p = await b.newPage({ viewport: { width: 1440, height: 900 } });
    p.on('pageerror', e => errs.push(e.message)); await p.setContent(html(...a)); };
  const isOpen = () => p.evaluate(() => h.classList.contains('mx-scrollcontainer-open'));
  await load(''); r = await DC.escapeNav(p, 1440); c('B1 escapeNav flags the page without the guard', /240 px/.test(r || ''), r);
  c('B2 escapeNav opens the sidebar again', await isOpen());
  await load(js); r = await DC.escapeNav(p, 1440); c('B3 escapeNav: nothing to flag with the guard', r === null && await isOpen(), r);
  await p.focus('#i'); await p.keyboard.press('Escape'); c('B4 an input keeps the focus', await p.evaluate(() => document.activeElement.id) === 'i');
  await load(''); c('B5 escapeNav does not run below 768 px', await DC.escapeNav(p, 390) === null && await isOpen());
  await load('', 'shrink', '<div class="modal-dialog">x</div>'); c('B6 escapeNav leaves an open popup alone', await DC.escapeNav(p, 1440) === null);
  await load('', 'push'); c('B7 escapeNav leaves a push sidebar alone', await DC.escapeNav(p, 1440) === null && await isOpen());
  c('B0 the pages ran without a script error', errs.length === 0, errs[0]);
  await b.close();
})();
JS
tally < <(node "$WORK/b.js" "$TK/project-bin/ui-kit/ham-phone-nav.js" "$TK/project-bin/look-dom-check.js" 2>&1)
grep -q 'DC.escapeNav(p, w)' "$TK/project-bin/look-capture.js" && ok "B8 look-capture.js runs escapeNav" || bad "B8 look-capture.js does not run escapeNav"

W="$WORK/p/app/theme/web"; mkdir -p "$W/js"; : > "$WORK/p/app/App.mpr"; : > "$W/main.scss"
cp "$FX/ham-phone-nav.2026-12-23.js" "$W/js/ham-phone-nav.js"
out="$("$TK/bin/ui-kit.sh" "$WORK/p" --no-model 2>&1)"
cmp -s "$TK/project-bin/ui-kit/ham-phone-nav.js" "$W/js/ham-phone-nav.js" && case "$out" in *"updated theme/web/js/ham-phone-nav.js"*) true ;; *) false ;; esac \
  && ok "U1 an unedited older script is updated" || bad "U1 older script not updated: $out"
out="$("$TK/bin/ui-kit.sh" "$WORK/p" --no-model 2>&1)"; case "$out" in *ham-phone-nav*) bad "U2 a second run speaks again: $out" ;; *) ok "U2 a second run is silent about it" ;; esac
{ cat "$FX/ham-phone-nav.2026-12-23.js"; echo '// edited by the app'; } > "$W/js/ham-phone-nav.js"
out="$("$TK/bin/ui-kit.sh" "$WORK/p" --no-model 2>&1)"
grep -q 'edited by the app' "$W/js/ham-phone-nav.js" && case "$out" in *"keep theme/web/js/ham-phone-nav.js"*) true ;; *) false ;; esac \
  && ok "U3 an edited script is kept, and the run says so" || bad "U3 edited script: $out"

echo "test-escape-nav: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
