#!/usr/bin/env bash
# Usage: bash tests/wave2/test-pick-combo.sh [toolkit-root]
#
# journeys-lib.js pickCombo clicks the VISIBLE copy of a Combo box and a visible option (skills/e2e-locators-that-lie.md
# rule 1), in the open popup when there is one, and never another row's. It took the first match in the DOM: with a hidden copy first (another tab, the page under a popup) the step
# waited on it until the timeout. The markup follows the class names and roles the Combo box widget renders
# (com.mendix.widget.web.Combobox, 11.18 blank app). Needs Playwright and Chromium: SKIP without them, never a pass.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -f "$TK/project-bin/journeys-lib.js" ] || TK="$(cd "$(dirname "$0")/../.." && pwd)"
command -v node >/dev/null 2>&1 || { echo "SCORE: SKIPPED, 0 of 12 cases ran (no node)"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/pickcombo.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/tests"; cp "$TK/project-bin/journeys-lib.js" "$WORK/tests/lib.js"
cat > "$WORK/tests/run.js" <<'JS'
let pw; try { pw = require(process.env.PLAYWRIGHT_PATH || 'playwright'); } catch (e) { console.log('SKIP: no playwright'); process.exit(0); }
const { pickCombo } = require('./lib.js');
// One Combo box: a click on the input opens its menu; a click on an option writes <id>=<option> into #out.
const combo = (name, id, opts, wrap = '') => `<div class="mx-name-${name}" style="${wrap}"><div class="widget-combobox">
  <div class="widget-combobox-input-container form-control" onclick="document.getElementById('m${id}').style.visibility='visible'"><input role="combobox"></div>
  <div id="m${id}" class="widget-combobox-menu" style="visibility:hidden"><ul class="widget-combobox-menu-list" role="listbox">
  ${opts.map(o => `<li class="widget-combobox-item" role="option" onclick="document.getElementById('out').textContent='${id}=${o}'">${o}</li>`).join('')}</ul></div></div></div>`;
// An open popup over the page; script runs with `d` = its element.
const popup = (h, script = '') => `<div class="modal-dialog mx-window mx-window-active" role="dialog" style="position:fixed;inset:0;background:#fff">${h}</div>
  <script>{ const d = [...document.querySelectorAll('.modal-dialog')].pop(); ${script} }</script>`;
const hidden = h => `<div style="display:none">${h}</div>`;
const out = '<p id="out">nothing picked</p>';
const cases = [
  ['P1 one visible Combo box', combo('dept', 'a', ['Sales', 'Finance']), 'a=Finance'],
  ['P2 a hidden copy of the widget comes first', hidden(combo('dept', 'old', ['Sales', 'Finance'])) + combo('dept', 'new', ['Sales', 'Finance']), 'new=Finance'],
  ['P3 a closed menu of another Combo box holds the same option', combo('other', 'x', ['Finance']) + combo('dept', 'b', ['Sales', 'Finance']), 'b=Finance'],
  ['P4 a widget wrapper without a box of its own', combo('dept', 'c', ['Sales', 'Finance'], 'display:contents'), 'c=Finance'],
  ['P5 the same widget on the page under an open popup, still visible', combo('dept', 'page', ['Sales', 'Finance']) +
    `<div style="position:fixed;inset:0;background:#0008"></div><div class="modal-dialog mx-window mx-window-active" role="dialog" style="position:fixed;top:0;left:0;background:#fff">${combo('dept', 'popup', ['Sales', 'Finance'])}</div>`, 'popup=Finance'],
  ['P6 a disabled first row: refused, the next row is not picked', combo('dept', 'row1', ['Finance']).replace('<input ', '<input disabled ').replace(/ onclick="document.getElementById\('mrow1[^"]*"/, '') + combo('dept', 'row2', ['Finance']), 'refused'],
  ['P7 a read-only first row shown as text: refused, the next row is not picked', '<div class="mx-name-dept"><div class="widget-combobox"><div class="widget-combobox-input-container widget-combobox-input-container-disabled form-control-static">Sales</div></div></div>' + combo('dept', 'row2', ['Finance']), 'refused'],
  ['P8 a first row with no input at all: refused, the next row is not picked', '<div class="mx-name-dept"><div class="form-control-static">Sales</div></div>' + combo('dept', 'row2', ['Finance']), 'refused'],
  ['P9 a popup without the widget still closing: waited out, then the page', combo('dept', 'page', ['Finance']) + popup('Saving', 'setTimeout(() => d.remove(), 300)'), 'page=Finance'],
  ['P10 a popup open but not rendered yet: its widget, not the page behind it', combo('dept', 'page', ['Finance']) +
    popup(combo('dept', 'late', ['Finance']), 'const c = d.firstElementChild; c.remove(); setTimeout(() => d.append(c), 500)'), 'late=Finance'],
  ['P11 an open popup that never holds the widget: refused', combo('dept', 'page', ['Finance']) + popup('Other'), 'refused'],
  ['P12 two popups: the top one', popup(combo('dept', 'low', ['Finance'])) + popup(combo('dept', 'top', ['Finance'])), 'top=Finance'],
];
(async () => {
  let b; try { b = await pw.chromium.launch(); } catch (e) { console.log('SKIP: no chromium'); return; }
  for (const [name, html, want] of cases) {
    const page = await b.newPage(); page.setDefaultTimeout(1500);
    await page.setContent(html + out);
    let got; try { await pickCombo(page, 'dept', 'Finance'); got = await page.textContent('#out'); } catch (e) { got = String(e.message).split('\n')[0];
      if (want === 'refused' && await page.textContent('#out') === 'nothing picked') got = 'refused'; }
    console.log((got === want ? 'ok   ' : 'FAIL ') + name + (got === want ? '' : ' -> ' + got));
    await page.close();
  }
  await b.close();
})();
JS
out="$(cd "$WORK" && node tests/run.js 2>&1)"; printf '%s\n' "$out"
# run-all.sh prints this line after "ok": it must say that nothing ran (CI installs no Playwright).
case "$out" in SKIP*) echo "SCORE: SKIPPED, 0 of 12 cases ran (${out#SKIP: })"; exit 0 ;; esac
n=$(printf '%s\n' "$out" | grep -c '^ok ')
echo "SCORE: $n/12"
[ "$n" = 12 ]
