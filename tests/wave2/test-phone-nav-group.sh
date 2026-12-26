#!/usr/bin/env bash
# Usage: bash tests/wave2/test-phone-nav-group.sh [toolkit-root]
#
# At phone width a tap on a menu GROUP keeps the sidebar open, a tap on an item closes it (project-bin/ui-kit/ham-phone-nav.js).
#   F  evidence: fixtures/phone-nav-group/field-{before,after}.jsonl, CAPTURED from a running 11.18 app (CAPTURE.md)
#   U  bin/ui-kit.sh brings the fix to a project with an unedited script of 2026-12-24, and keeps an edited one
#   N  the kit's script in Chromium, touch taps on the menu that app rendered (fixtures/journeys-menu): SKIP without
#      Playwright, never a pass
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -x "$TK/bin/ui-kit.sh" ] || TK="$(cd "$(dirname "$0")/../.." && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/phone-nav-group"; NOW="$TK/project-bin/ui-kit/ham-phone-nav.js"; OLD="$FX/ham-phone-nav.2026-12-24.js"
command -v node >/dev/null 2>&1 || { echo "SCORE: SKIPPED, 0 of 16 cases ran (no node)"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/phonenav.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
n=0; f=0
ok()  { n=$((n+1)); echo "ok   $1"; }
bad() { f=$((f+1)); echo "FAIL $1"; }

W="$WORK/p/app/theme/web"; mkdir -p "$W/js"; : > "$WORK/p/app/App.mpr"; : > "$W/main.scss"
cp "$OLD" "$W/js/ham-phone-nav.js"; out="$("$TK/bin/ui-kit.sh" "$WORK/p" --no-model 2>&1)"
cmp -s "$NOW" "$W/js/ham-phone-nav.js" && case "$out" in *"updated theme/web/js/ham-phone-nav.js"*) true ;; *) false ;; esac \
  && ok "U1 an unedited 2026-12-24 script is updated" || bad "U1 not updated: $out"
# the same file as a Windows checkout has it
awk '{ printf "%s\r\n", $0 }' "$OLD" > "$W/js/ham-phone-nav.js"; "$TK/bin/ui-kit.sh" "$WORK/p" --no-model >/dev/null 2>&1
cmp -s "$NOW" "$W/js/ham-phone-nav.js" && ok "U2 the same with CRLF line ends" || bad "U2 CRLF copy not updated"
{ cat "$OLD"; echo '// edited by the app'; } > "$W/js/ham-phone-nav.js"; out="$("$TK/bin/ui-kit.sh" "$WORK/p" --no-model 2>&1)"
grep -q 'edited by the app' "$W/js/ham-phone-nav.js" && case "$out" in *"keep theme/web/js/ham-phone-nav.js"*"menu group"*) true ;; *) false ;; esac \
  && ok "U3 an edited script is kept, and the run says what it misses" || bad "U3 edited script: $out"

cat > "$WORK/run.js" <<'JS'
const fs = require('fs'), [, , fx, now, old] = process.argv, rd = f => fs.readFileSync(fx + '/' + f, 'utf8');
const say = (n, x, got) => console.log((x ? 'ok   ' : 'FAIL ') + n + (x ? '' : ' -> ' + JSON.stringify(got)));
const field = a => Object.fromEntries(rd(`field-${a}.jsonl`).trim().split('\n').map(l => JSON.parse(l)).map(r => [r.width + ' ' + r.case, r]));
const b = field('before'), a = field('after'), both = k => [a['390 ' + k], a['767 ' + k]];
say('F1 before: a tap on a group closes the sidebar at 390 and 767 (positive control)', ['390', '767'].every(w => !b[w + ' group tapped'].open && b[w + ' group tapped'].group === 'true'), b);
say('F2 after: the sidebar stays open and the child item can be tapped', both('group tapped').every(r => r.open && r.px === 240 && r.childTappable), a);
say('F3 after: also on the caret, and when a tap closes the group', both('group tapped on its caret').every(r => r.open && r.group === 'false') && both('open group tapped again').every(r => r.open), a);
say('F4 after: a tap on an item opens its page and closes the sidebar', [...both('child item tapped'), ...both('top-level item tapped')].every(r => !r.open && !r.px && /All requests/.test(r.title)), a);
let pw; try { pw = require(process.env.PLAYWRIGHT_PATH || 'playwright'); } catch (e) { console.log('SKIP: no playwright'); process.exit(0); }
// The client's part (NavigationTree.js, MenuBar.js, ScrollContainer.js, 11.18), on the captured markup.
const client = () => {
  window.picked = []; window.toggles = 0;
  document.querySelectorAll('.region-sidebar a').forEach(l => l.addEventListener('click', e => {
    e.preventDefault(); e.stopPropagation(); const li = l.parentElement, tree = li.classList.contains('mx-navigationtree-has-items');
    if (!tree && !li.classList.contains('dropdown')) return window.picked.push(l.title);
    const on = tree ? !li.classList.toggle('mx-navigationtree-collapsed') : li.classList.toggle('open');
    if (l.hasAttribute('aria-expanded')) l.setAttribute('aria-expanded', String(on));
  }));
  const t = document.querySelector('.toggle-btn'), box = document.getElementById(t.getAttribute('aria-controls')).parentElement;
  t.addEventListener('click', () => { window.toggles++; box.classList.toggle('mx-scrollcontainer-open'); });
};
(async () => {
  let br; try { br = await pw.chromium.launch(); } catch (e) { console.log('SKIP: no chromium'); return; }
  const menu = '/../journeys-menu/', errs = [];
  const boxes = '.caret { display: inline-block; width: 12px; height: 12px; } .region-sidebar .mx-navbar > ul { display: block; }';   // test only: Atlas's part
  const item = (t, more = '') => `.region-sidebar a[title="${t}"]${more}`, grp = 'Administration', kid = 'Supplier list';
  // One case: a new page, the captured menu, `prep` in the page, the sidebar opened, then the taps. Returns the state after each.
  async function go({ js = now, width = 390, prep, taps }) {
    const p = await br.newPage({ viewport: { width, height: 800 }, hasTouch: true }); p.setDefaultTimeout(3000); p.on('pageerror', e => errs.push(e.message));
    await p.setContent(`<style>${rd(menu + 'nav.css')}${boxes}</style><script>${fs.readFileSync(js, 'utf8')}</script><div id="app"></div>`);
    await p.evaluate(([h, bar, pre, c]) => { document.getElementById('app').innerHTML = h; window.bar = bar; if (pre) (0, eval)('(' + pre + ')')(); (0, eval)('(' + c + ')')(); },
      [rd(menu + 'desktop.html'), rd(menu + 'topbar.html'), prep && String(prep), String(client)]);
    await p.waitForTimeout(300); if (width < 768) await p.tap('.toggle-btn');
    const out = [];
    for (const t of taps) { let err; await p.tap(t).catch(e => { err = e.message.split('\n')[0]; }); await p.waitForTimeout(450);   // the kit closes the sidebar 300 ms after an item
      out.push(await p.evaluate(e => ({ open: !!document.querySelector('.mx-scrollcontainer-open'), picked: window.picked.join(), toggles: window.toggles, err: e }), err)); }
    const kidShown = await p.isVisible(item('Supplier list')); await p.close(); return { out, last: out[out.length - 1], kidShown };
  }
  const noAria = () => document.querySelectorAll('.region-sidebar a').forEach(a => a.removeAttribute('aria-expanded'));
  const barIn = () => { const d = document.createElement('div'); d.innerHTML = window.bar; document.querySelector('.region-sidebar .mx-scrollcontainer-wrapper').replaceChildren(d.querySelector('.mx-navbar')); document.querySelector('.region-sidebar .mx-navbar').classList.remove('hidden-xs'); };
  const cases = [
    ['N1 the script before the fix closes the sidebar on a group (positive control)', { js: old, taps: [item(grp)] }, r => !r.last.open && !r.last.picked],
    ['N2 group: sidebar open, its items shown', { taps: [item(grp)] }, r => r.last.open && r.kidShown],
    ['N3 a tap on the caret of the group: the same', { taps: [item(grp, ' .caret')] }, r => r.last.open && r.kidShown],
    ['N4 a second tap closes the group, not the sidebar', { taps: [item(grp), item(grp)] }, r => r.last.open && !r.kidShown],
    ['N5 group, then its item: opened in one go, sidebar closed after', { taps: [item(grp), item(kid)] }, r => r.last.picked === kid && !r.last.open && r.last.toggles === 3],
    ['N6 top-level item: sidebar closed after, as before', { taps: [item('Approvals')] }, r => r.last.picked === 'Approvals' && !r.last.open],
    ['N7 a group without aria-expanded is known by its class', { prep: noAria, taps: [item(grp)] }, r => r.last.open && r.kidShown],
    ['N8 a menu bar in the sidebar: its submenu keeps it open', { prep: barIn, taps: [item(grp)] }, r => r.last.open && r.kidShown],
  ];
  const got = await Promise.all(cases.map(c => go(c[1])));
  cases.forEach(([name, , want], i) => say(name, want(got[i]), got[i]));
  say('N0 the pages ran without a script error', errs.length === 0, errs[0]);
  await br.close();
})();
JS
out="$(node "$WORK/run.js" "$FX" "$NOW" "$OLD" 2>&1)"; printf '%s\n' "$out"
n=$((n + $(printf '%s\n' "$out" | grep -c '^ok '))); f=$((f + $(printf '%s\n' "$out" | grep -c '^FAIL ')))
# run-all.sh prints this line after "ok": it must say that the browser cases did not run (CI installs no Playwright).
case "$out" in *SKIP:*) echo "SCORE: browser cases SKIPPED, $n of 16 cases ran"; [ "$f" = 0 ] && [ "$n" = 7 ]; exit ;; esac
echo "SCORE: $n/16"
[ "$n" = 16 ]
