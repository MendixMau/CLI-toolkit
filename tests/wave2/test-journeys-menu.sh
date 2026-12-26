#!/usr/bin/env bash
# Usage: bash tests/wave2/test-journeys-menu.sh [toolkit-root]
#
# journeys-lib.js menu() opens a closed menu group and never toggles an open sidebar; demo-coverage.js's own copy, for a
# project whose tests/lib.js has no menu(), does the same.
#   F  evidence: fixtures/journeys-menu/field-{before,after}.jsonl, CAPTURED from a running 11.18 app (CAPTURE.md)
#   M  menu() in Chromium on the menus that app rendered, with the client's click handling and, at phone width, the UI
#      kit's own ham-phone-nav.js: SKIP without Playwright, never a pass
#   C  demo-coverage.js clickMenu() on the same pages
#   S  bin/sync-project.sh names a tests/lib.js with the older menu() (it never overwrites that file)
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -f "$TK/project-bin/journeys-lib.js" ] || TK="$(cd "$(dirname "$0")/../.." && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/journeys-menu"
command -v node >/dev/null 2>&1 || { echo "SCORE: SKIPPED, 0 of 20 cases ran (no node)"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/journeysmenu.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
sync_says() { (cd "$WORK/p" && bash "$SYNC" "$WORK/p" --dry-run 2>&1) | grep -c 'cannot open an item in a closed menu group'; }
SYNC="$(cd "$(dirname "$0")/../.." && pwd)/bin/sync-project.sh"; [ -f "$TK/bin/sync-project.sh" ] && SYNC="$TK/bin/sync-project.sh"
mkdir -p "$WORK/p/tests" "$WORK/p/bin"; cp "$(dirname "$SYNC")/../project-bin/mendix-serve.sh" "$WORK/p/bin/"; echo '# P' > "$WORK/p/PROJECT.md"; S=0; SF=0
sed 's/menuTarget/oldTarget/g' "$TK/project-bin/journeys-lib.js" > "$WORK/p/tests/lib.js"
if [ "$(sync_says)" = 1 ]; then S=$((S+1)); echo "ok   S1 sync names an older menu()"; else SF=1; echo "FAIL S1 sync is silent about an older menu()"; fi
cp "$TK/project-bin/journeys-lib.js" "$WORK/p/tests/lib.js"
if [ "$(sync_says)" = 0 ]; then S=$((S+1)); echo "ok   S2 sync is silent about the current one"; else SF=1; echo "FAIL S2 sync flags the current menu()"; fi
mkdir -p "$WORK/tests"; cp "$TK/project-bin/journeys-lib.js" "$WORK/tests/lib.js"
cat > "$WORK/tests/run.js" <<'JS'
const fs = require('fs'), [, , fx, tk] = process.argv, rd = f => fs.readFileSync(fx + '/' + f, 'utf8');
const say = (n, x, got) => console.log((x ? 'ok   ' : 'FAIL ') + n + (x ? '' : ' -> ' + JSON.stringify(got)));
const field = a => Object.fromEntries(rd(`field-${a}.jsonl`).trim().split('\n').map(l => JSON.parse(l)).map(r => [r.case, r]));
const b = field('before'), a = field('after');
say('F1 before: a closed group is not opened, the open sidebar collapses (positive control)', b['closed group'].result !== 'ok' && b['closed group'].px === 48 && b['closed group'].toggles === 1, b['closed group']);
say('F2 after: group opened, item opened, sidebar still 240 px, no toggle click', a['closed group'].result === 'ok' && a['closed group'].px === 240 && a['closed group'].toggles === 0, a['closed group']);
say('F3 after: every other case opens its item; an item that is not there leaves the sidebar alone', Object.values(a).every(r => r.case === 'no such item' ? r.result !== 'ok' && r.open && !r.toggles : r.result === 'ok'), a);
let pw; try { pw = require(process.env.PLAYWRIGHT_PATH || 'playwright'); } catch (e) { console.log('SKIP: no playwright'); process.exit(0); }
const { menu } = require('./lib.js'), { clickMenu } = require(tk + '/project-bin/demo-coverage.js');
// The client's part (NavigationTree.js, MenuBar.js, ScrollContainer.js, 11.18), on the captured markup.
const client = () => {
  window.toggles = 0; window.picked = []; window.groups = [];
  const cap = l => l.title, bars = () => document.querySelectorAll('.mx-navbar-item.dropdown');
  const setBar = (li, on) => { li.classList.toggle('open', on); li.firstElementChild.setAttribute('aria-expanded', String(on)); };
  document.querySelectorAll('.mx-navigationtree a').forEach(l => l.addEventListener('click', e => {
    e.preventDefault(); e.stopPropagation(); const li = l.parentElement;
    if (!li.classList.contains('mx-navigationtree-has-items')) return window.picked.push('tree ' + cap(l));
    window.groups.push(cap(l)); l.setAttribute('aria-expanded', String(!li.classList.toggle('mx-navigationtree-collapsed')));
  }));
  document.querySelectorAll('.mx-navbar a').forEach(l => l.addEventListener('click', e => {
    e.preventDefault(); e.stopPropagation(); const li = l.parentElement, on = li.classList.contains('open');
    bars().forEach(o => setBar(o, false));
    if (li.classList.contains('dropdown')) { window.groups.push(cap(l)); setBar(li, !on); } else window.picked.push('bar ' + cap(l));
  }));
  document.addEventListener('click', () => bars().forEach(o => setBar(o, false)));
  const t = document.querySelector('.toggle-btn'), box = document.getElementById(t.getAttribute('aria-controls')).parentElement;
  t.addEventListener('click', () => { window.toggles++; t.setAttribute('aria-expanded', String(box.classList.toggle('mx-scrollcontainer-open'))); });
};
(async () => {
  let br; try { br = await pw.chromium.launch(); } catch (e) { console.log('SKIP: no chromium'); return; }
  const phoneNav = fs.readFileSync(tk + '/project-bin/ui-kit/ham-phone-nav.js', 'utf8'), errs = [];
  // One case: a new page, the captured menu, `prep` in the page, then one menu call. Returns what the page saw.
  async function go({ html = 'desktop', width = 1440, item, prep, use = menu }) {
    const p = await br.newPage({ viewport: { width, height: 800 } }); p.setDefaultTimeout(3000); p.on('pageerror', e => errs.push(e.message));
    await p.setContent(`<style>${rd('nav.css')}</style><script>${phoneNav}</script><div id="app"></div>`);
    // Markup and handlers in one task: the kit's script closes the phone sidebar right after, through the toggle.
    await p.evaluate(([h, c]) => { document.getElementById('app').innerHTML = h; (0, eval)('(' + c + ')')(); }, [rd(html + '.html'), String(client)]); await p.waitForTimeout(400);
    if (prep) await p.evaluate(prep);
    const start = await p.evaluate(() => { window.toggles = 0; window.groups = []; return document.querySelector('.region-sidebar').getBoundingClientRect().width; });
    let err = ''; try { await use(p, item); } catch (e) { err = String(e.message).split('\n')[0]; }
    await p.waitForTimeout(400);   // the kit closes a phone sidebar 300 ms after the choice
    const r = await p.evaluate(() => ({ picked: window.picked.join(), groups: window.groups.join(), toggles: window.toggles,
      open: !!document.querySelector('.mx-scrollcontainer-open'), px: Math.round(document.querySelector('.region-sidebar').getBoundingClientRect().width) }));
    await p.close(); return { start, ...r, err };
  }
  const nest = () => { const [x, y] = document.querySelectorAll('.mx-navigationtree-has-items'); x.querySelector('ul').append(y); };   // Reports into Administration
  const L = { settle: async () => {} }, cov = (p, c) => clickMenu(L, p, c);
  const cases = [
    ['M1 desktop, closed group: opened, item clicked, sidebar stays open', { item: 'Supplier list' }, r => r.picked === 'tree Supplier list' && r.groups === 'Administration' && !r.toggles && r.px === 240],
    ['M2 desktop, top-level item: one click, no toggle, no group', { item: 'All requests' }, r => r.picked === 'tree All requests' && !r.groups && !r.toggles && r.px === 240],
    ['M3 a group that is open already is not clicked again', { item: 'Supplier list', prep: () => document.querySelector('a[title="Administration"]').click() }, r => r.picked === 'tree Supplier list' && !r.groups && !r.toggles],
    ['M4 a group in a group: both opened, outer first', { item: 'Archive', prep: nest }, r => r.picked === 'tree Archive' && r.groups === 'Administration,Reports' && !r.toggles],
    ['M5 no such item: refused, the open sidebar is left alone', { item: 'Nope' }, r => /menu: no visible/.test(r.err) && !r.toggles && r.px === 240],
    ['M6 collapsed rail, closed group: sidebar opened once, then the group', { item: 'Archive', prep: () => document.querySelector('.toggle-btn').click() }, r => r.start === 48 && r.picked === 'tree Archive' && r.groups === 'Reports' && r.toggles === 1 && r.px === 240],
    ['M7 collapsed rail, top-level item: its icon is clicked, as before', { item: 'Approvals', prep: () => document.querySelector('.toggle-btn').click() }, r => r.picked === 'tree Approvals' && !r.toggles && r.px === 48],
    ['M8 phone, top-level item: the toggle opens the sidebar, the kit closes it after', { item: 'Approvals', width: 390 }, r => r.start === 0 && r.picked === 'tree Approvals' && r.toggles === 2 && !r.open],
    ['M9 phone, closed group: opened and clicked, the sidebar opened once: the kit keeps it open on the group tap', { item: 'Supplier list', width: 390 }, r => r.start === 0 && r.picked === 'tree Supplier list' && r.groups === 'Administration' && r.toggles === 2 && !r.open],
    ['M10 top bar page: the menu bar submenu opens, the closed sidebar stays closed', { html: 'topbar', item: 'Cost centres' }, r => r.picked === 'bar Cost centres' && r.groups === 'Administration' && !r.toggles && !r.open],
    ['M11 a group below the fold is scrolled to', { item: 'Archive', prep: () => { document.querySelector('.navbar-inner').style.paddingTop = '1500px'; } }, r => r.picked === 'tree Archive' && !r.toggles],
    ['C1 coverage without lib menu(), closed group: opened, sidebar stays open', { use: cov, item: 'Supplier list' }, r => r.picked === 'tree Supplier list' && r.groups === 'Administration' && !r.toggles && r.px === 240],
    ['C2 captions its CSS shows in upper case, closed group', { use: cov, item: 'ARCHIVE', prep: () => { document.querySelector('.mx-navigationtree').style.textTransform = 'uppercase'; } }, r => r.picked === 'tree Archive' && r.groups === 'Reports'],
    ['C3 no such item: refused, sidebar left alone', { use: cov, item: 'Nope' }, r => /menu: no visible/.test(r.err) && !r.toggles && r.px === 240],
  ];
  const got = []; let next = 0;   // four pages at a time
  await Promise.all([0, 1, 2, 3].map(async () => { while (next < cases.length) { const i = next++; got[i] = await go(cases[i][1]); } }));
  cases.forEach(([name, , want], i) => say(name, want(got[i]), got[i]));
  say('P0 the pages ran without a script error', errs.length === 0, errs[0]);
  await br.close();
})();
JS
out="$(cd "$WORK" && node tests/run.js "$FX" "$TK" 2>&1)"; printf '%s\n' "$out"
n=$((S + $(printf '%s\n' "$out" | grep -c '^ok '))); f=$((SF + $(printf '%s\n' "$out" | grep -c '^FAIL ')))
# run-all.sh prints this line after "ok": it must say that the browser cases did not run (CI installs no Playwright).
case "$out" in *SKIP:*) echo "SCORE: browser cases SKIPPED, $n of 20 cases ran"; [ "$f" = 0 ] && [ "$n" = 5 ]; exit ;; esac
echo "SCORE: $n/20"
[ "$n" = 20 ]
