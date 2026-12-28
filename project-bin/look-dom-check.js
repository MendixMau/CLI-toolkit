// look-dom-check.js — mechanical layout checks run inside the same page visit as the screenshot (bin/look-capture.js,
// skills/fast-look.md). Usage: const DC = require('./look-dom-check'); DC.attach(page) once per page; DC.begin(page)
// before a visit; const r = await DC.run(page, width, { okDate }) after the page is ready -> { flags: {check: [samples]} }.
//
// Field run (speed experiment E2, EssentialsBank 2db486e, 392 visits): 6 of 13 known findings, 6 of the 7 that are
// about layout, 0 false flags after tuning on that app; out of sample (e722f1a) every broken/clipped-layout class the
// human rounds r2..r7 needed five rounds to find. It never judges wording, style consistency, wireframe divergence,
// links or data logic: the reviewer still reads every tile. Expect a few false flags per check on a new app.
// Checks (key -> what it flags; PROVEN = had a true positive in the field run, UNPROVEN = no positive case seen yet):
//   hscroll      PROVEN    page scrolls sideways (documentElement/body scrollWidth > viewport)
//   overflow     PROVEN    cell or leaf text clipped (scrollWidth > clientWidth with overflow not visible, or ellipsis)
//   brokenWords  PROVEN    a word (letters/digits; a hyphen is a legal break) laid out on more than one line
//   narrowText   PROVEN    an element whose content box is narrower than its longest word (one-letter-per-line grids)
//   badgeCut     PROVEN    a badge/pill/status label wider than its own box, or crossing a clipping ancestor's edge
//   emptyList    PROVEN    grid/list with 0 rows and no empty-state text (reads ::after content too)
//   badDate      PROVEN    date-like text not matching okDate (default: any d/m/y slash date; set "dateFormat" in
//                          tests/look-recipes.json to the app's format, e.g. "^\\d{1,2} [A-Z][a-z]{2} \\d{4}$")
//   pagerFew     PROVEN    a pager whose buttons are all disabled (the grid fits on one page)
//   colMisalign  PROVEN    a grid header (or hand-built head row) whose x-range misses its first-row cell
//   labelOverlap PROVEN    chart SVG labels overlapping (> 15 %); measured after the chart-idle wait
//   noGap        PROVEN    a button within 0-3 px of a card edge
//   gridScroll   PROVEN    a data grid wider than its box with a NAMED column header past the edge
//   errorText    PROVEN    visible widget error text, 'null', 'undefined'
//   offViewport  (< 768 px) a visible leaf outside the viewport, not in a sideways scroller or the off-canvas nav
//   escapeNav    PROVEN    (>= 768 px) Escape with no popup open closes the open sidebar; its own function, called by
//                          bin/look-capture.js after the shot because it presses a key. Fix: theme/web/js/ham-phone-nav.js
//                          from the UI kit (<toolkit>/bin/ui-kit.sh <project-root> --no-model), then rebuild
//   pageTitle    PROVEN    no page title (browser tab; a popup's header), a stock one ("New page") or the document name.
//                          A title two pages share is found by the packet, which sees every page
//   h1           PROVEN    no visible H1 on a page, or more than one; a popup has its header instead
//   fakeData     PROVEN    text in a list row or field that reads as filler ("Test 2", "asdf", lorem ipsum, "Name 1" and
//                          "Name 2"), or 3+ rows with the same text. Few or no rows: the packet, over all roles
// Accessibility is axe(), not a flag here: it needs axe-core and says why when it did not measure.
//   unlabeled    PROVEN    a field whose label is missing or empty. axe passes an empty one (Mendix still draws its <label>)
//   reqNoMark, console, http   UNPROVEN (no positive case in either field build)
// Producer of what it reads: the live page; consumer of its output: bin/fast-look-packet.py (flags grouped by check
// and page) and the reviewer brief.
'use strict';
const fs = require('fs'), path = require('path');
const { countLists } = require('./demo-coverage');

function attach(page) {
  const st = { console: [], http: [] };
  page.__dc = st;
  page.on('console', m => { if (m.type() === 'error') st.console.push(m.text().slice(0, 200)); });
  page.on('pageerror', e => st.console.push('pageerror: ' + String(e.message).slice(0, 200)));
  page.on('response', r => { const s = r.status(); if (s >= 400 && s !== 551) st.http.push(s + ' ' + r.url().replace(/^https?:\/\/[^/]+/, '').slice(0, 120)); });
}
function begin(page) { if (page.__dc) { page.__dc.console = []; page.__dc.http = []; } }

// Runs in the browser. Returns { key: [samples...] } with only non-empty keys.
function CHECK(arg) {
  const width = arg.width; const vw = innerWidth;
  const out = {};
  const add = (k, v) => { (out[k] = out[k] || []); if (out[k].length < 12 && !out[k].includes(v)) out[k].push(v); };
  const vis = e => { if (!e || !e.getBoundingClientRect) return false; const r = e.getBoundingClientRect(); if (r.width < 2 || r.height < 2) return false;
    const cs = getComputedStyle(e); if (cs.visibility === 'hidden' || cs.display === 'none' || +cs.opacity === 0) return false;
    if (cs.clip && cs.clip !== 'auto' && /rect\(0/.test(cs.clip)) return false; return !e.closest('[aria-hidden="true"], .sr-only, .mx-dialog-hidden, script, style, noscript'); };
  const txt = e => (e.innerText || e.textContent || '').trim().replace(/\s+/g, ' ').slice(0, 50);
  const dialogOpen = [...document.querySelectorAll('.modal-dialog')].some(vis);
  // when a popup is open, judge the popup only (the page under it was judged on its own visit)
  const scope = dialogOpen ? [...document.querySelectorAll('.modal-dialog')].filter(vis).pop() : document.body;
  const offCanvas = e => !!e.closest('.region-sidebar, .mx-navigationtree, .sidebar, .mx-scrollcontainer-left');
  const all = [...scope.querySelectorAll('*')].filter(e => !offCanvas(e) || dialogOpen);
  const visAll = all.filter(vis);

  // 1 horizontal page scroll
  const sw = Math.max(document.documentElement.scrollWidth, document.body.scrollWidth);
  if (sw > vw + 1) add('hscroll', `scrollWidth ${sw} > ${vw}`);

  // 2 overflow / clipped text
  const leaves = visAll.filter(e => e.children.length === 0 && e.textContent.trim());
  const cells = visAll.filter(e => e.matches('.td, .th, [role="gridcell"], [role="columnheader"], td, th, .mx-listview > ul > li:not(.mx-listview-empty), .badge, .label'));
  for (const e of new Set([...leaves, ...cells])) {
    const cs = getComputedStyle(e);
    if (e.matches('input, textarea, select')) continue;
    const clipsX = cs.overflowX !== 'visible' || cs.textOverflow === 'ellipsis';
    if (clipsX && e.scrollWidth > e.clientWidth + 1 && e.clientWidth > 0) add('overflow', `${e.className.toString().split(' ')[0] || e.tagName}: ${txt(e)}`);
  }

  // 3 broken words + narrow text
  const tw = document.createTreeWalker(scope, NodeFilter.SHOW_TEXT); let n, words = 0;
  const longest = new Map();
  while ((n = tw.nextNode()) && words < 20000) {
    const el = n.parentElement; const t = n.textContent; if (!t.trim() || !el || !vis(el) || (offCanvas(el) && !dialogOpen)) continue;
    const re = /[\p{L}\p{N}]{2,}/gu; let m;
    while ((m = re.exec(t))) { words++;
      const r = document.createRange(); r.setStart(n, m.index); r.setEnd(n, m.index + m[0].length);
      const rects = [...r.getClientRects()].filter(x => x.width > 0);
      const tops = new Set(rects.map(x => Math.round(x.top)));
      if (tops.size > 1) add('brokenWords', m[0]);
      const wpx = rects.reduce((a, x) => a + x.width, 0);
      const cur = longest.get(el); if (!cur || wpx > cur.w) longest.set(el, { w: wpx, word: m[0] });
    }
  }
  for (const [el, { w, word }] of longest) { if (word.length < 3 || el instanceof SVGElement) continue; const cs = getComputedStyle(el);
    const inner = el.clientWidth - parseFloat(cs.paddingLeft) - parseFloat(cs.paddingRight);
    if (cs.display !== 'inline' && inner > 0 && inner + 4 < w) add('narrowText', `${word} needs ${Math.round(w)}px, box ${Math.round(inner)}px`); }

  // 4 badges cut off
  // a badge is an element classed badge/pill/chip, or the text span of a cell classed as a badge cell
  const isBadge = e => (/(^|[\s-])(badge|pill|chip|label)([\s-]|$)/i.test(e.className.toString()) && !e.matches('.td, td, th, .th, label'))
    || (e.parentElement && /badge|pill/i.test(e.parentElement.className.toString()) && e.matches('span, div') && e.children.length === 0);
  for (const b of visAll.filter(e => isBadge(e) && e.textContent.trim().length < 40)) {
    const r = b.getBoundingClientRect();
    if (b.scrollWidth > b.clientWidth + 1 && b.clientWidth > 0) { add('badgeCut', `${txt(b)} (own box)`); continue; }
    for (let a = b.parentElement; a && a !== document.body; a = a.parentElement) {
      const cs = getComputedStyle(a); if (cs.overflowX === 'visible' && cs.overflow === 'visible') continue;
      const ar = a.getBoundingClientRect(); if (r.right > ar.right + 2 || r.left < ar.left - 2) add('badgeCut', `${txt(b)} (clipped by ${a.className.toString().split(' ')[0] || a.tagName})`); break; }
  }

  // 5 labels and required markers
  const labelOf = i => {
    if (i.getAttribute('aria-label')) return i.getAttribute('aria-label');
    const lb = i.getAttribute('aria-labelledby'); if (lb) { const t = lb.split(/\s+/).map(id => document.getElementById(id)).filter(Boolean).map(x => x.textContent).join(' ').trim(); if (t) return t; }
    if (i.id) { const l = document.querySelector(`label[for="${CSS.escape(i.id)}"]`); if (l && l.textContent.trim()) return l; }
    const wrap = i.closest('label'); if (wrap && wrap.textContent.trim()) return wrap;
    const fg = i.closest('.form-group, .mx-compound-control'); const l2 = fg && fg.querySelector('label, .control-label'); if (l2 && l2.textContent.trim()) return l2;
    if (i.getAttribute('title')) return i.getAttribute('title');
    return null; };
  for (const i of visAll.filter(e => e.matches('input:not([type=hidden]):not([type=button]):not([type=submit]), select, textarea'))) {
    if (i.closest('.widget-datagrid-filter, .mx-grid-search, .pagination, .widget-datagrid-paging')) continue;
    const L = labelOf(i); const name = (i.closest('[class*="mx-name-"]') || i).className.toString().match(/mx-name-\S+/);
    if (!L) { add('unlabeled', name ? name[0] : i.tagName + '[' + (i.type || '') + ']'); continue; }
    const req = i.getAttribute('aria-required') === 'true' || i.required;
    if (req && typeof L !== 'string') { const mark = /\*/.test(L.textContent + getComputedStyle(L, '::after').content + getComputedStyle(L, '::before').content) || /required/.test(L.className);
      if (!mark) add('reqNoMark', txt(L)); }
  }

  // 6 empty lists without empty-state text
  for (const g of visAll.filter(e => e.matches('.widget-datagrid, .mx-datagrid, .mx-listview, .mx-templategrid, table'))) {
    if (g.parentElement && g.parentElement.closest('.widget-datagrid, .mx-datagrid, .mx-listview')) continue;
    const rows = g.querySelectorAll('.widget-datagrid-grid-body .tr, .mx-listview > ul > li:not(.mx-listview-empty), tbody tr, .mx-templategrid-item, [role="row"]:not(:first-child)');
    const realRows = [...rows].filter(r => r.textContent.trim() && !r.matches('.mx-listview-empty, .empty-placeholder') && !r.querySelector('.empty-placeholder'));
    if (realRows.length) continue;
    const empty = g.querySelector('.empty-placeholder, .mx-listview-empty, .widget-datagrid-empty, td.mx-datagrid-data-wrapper');
    const pseudo = [g, ...g.querySelectorAll('*')].map(x => [getComputedStyle(x, '::after').content, getComputedStyle(x, '::before').content]).flat().filter(c => c && c !== 'none' && c !== 'normal' && /[A-Za-z]{3}/.test(c)).join(' ');
    const emptyTxt = (empty ? empty.textContent.trim() : '') + pseudo;
    const head = [...g.querySelectorAll('.th, th, [role="columnheader"]')].map(h => h.textContent).join('');
    const body = g.textContent.replace(head, '').replace(/Currently showing.*$/s, '').trim();
    if (!emptyTxt && body.length < 3) add('emptyList', (g.closest('[class*="mx-name-"]') || g).className.toString().match(/mx-name-\S+/)?.[0] || g.className.toString().split(' ')[0]);
  }

  // 7 date formats
  const ok = arg.okDate ? new RegExp(arg.okDate) : /^(?!\d{1,2}\/\d{1,2}\/\d{2,4}$)/;
  const dateRe = /\b\d{1,2}\/\d{1,2}\/\d{2,4}\b|\b\d{4}-\d{2}-\d{2}\b|\b(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]* \d{1,2}, \d{4}\b|\b\d{1,2}-(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)-\d{2,4}\b|\b\d{1,2}\.\d{1,2}\.\d{4}\b/g;
  const texts = [...leaves.map(e => e.textContent), ...visAll.filter(e => e.matches('input')).map(e => e.value || e.placeholder || '')];
  for (const t of texts) for (const m of (t.match(dateRe) || [])) if (!ok.test(m)) add('badDate', m);

  // 9 off-viewport at phone width
  if (width < 768) {
    const inScroller = e => { for (let a = e.parentElement; a && a !== document.body; a = a.parentElement) { const cs = getComputedStyle(a); if (/(auto|scroll|hidden)/.test(cs.overflowX) && a.scrollWidth > a.clientWidth + 1) return true; } return false; };
    for (const e of leaves) { const r = e.getBoundingClientRect(); if ((r.right > vw + 2 || r.left < -2) && !inScroller(e)) add('offViewport', `${txt(e)} (${Math.round(r.left)}..${Math.round(r.right)})`); }
  }

  // extra: pager shown on a grid that fits on one page: a visible pagination bar whose buttons are all disabled
  for (const pb of visAll.filter(e => e.matches('.pagination-bar, .widget-datagrid-paging-bottom .pagination'))) {
    const bs = [...pb.querySelectorAll('button')]; if (bs.length && bs.every(b => b.disabled)) {
      const g = pb.closest('[class*="mx-name-"]'); const ps = pb.querySelector('.paging-status'); add('pagerFew', `${g ? g.className.toString().match(/mx-name-\S+/)[0] : 'grid'} ${(((ps || pb).textContent.match(/of (\d+)/)) || [])[1] || '?'} rows`); }
  }
  // extra: header/cell column misalignment
  for (const g of visAll.filter(e => e.matches('.widget-datagrid, table, .mx-listview'))) {
    const hs = [...g.querySelectorAll('.th, th, [role="columnheader"]')].filter(vis);
    const row = g.querySelector('.widget-datagrid-grid-body .tr, tbody tr, [role="row"]:not(:first-child)');
    if (!hs.length || !row) continue;
    const cs = [...row.querySelectorAll('.td, td, [role="gridcell"]')].filter(vis);
    if (cs.length !== hs.length) { if (cs.length && hs.length) add('colMisalign', `${hs.length} headers vs ${cs.length} cells`); continue; }
    hs.forEach((h, i) => { const a = h.getBoundingClientRect(), b = cs[i].getBoundingClientRect();
      if (Math.min(a.right, b.right) - Math.max(a.left, b.left) < Math.min(a.width, b.width) * 0.5) add('colMisalign', `${txt(h)} over ${txt(cs[i])}`); });
  }
  // extra: hand-built header row vs data rows (a "head" row and rows sharing its first class, same child count)
  for (const h of visAll.filter(e => /(^|[\s-])head(er)?([\s-]|$)|-head\b/.test(e.className.toString()) && e.children.length >= 2 && !e.closest('.modal-header'))) {
    const tok = [...h.classList].find(c => !/head|mx-name/.test(c)); if (!tok) continue;
    const row = [...document.getElementsByClassName(tok)].find(r => r !== h && !/head/.test(r.className) && r.children.length === h.children.length && vis(r));
    if (!row) continue;
    [...h.children].forEach((hc, i) => { const a = hc.getBoundingClientRect(), b = row.children[i].getBoundingClientRect(); if (a.width < 2 || b.width < 2) return;
      if (Math.min(a.right, b.right) - Math.max(a.left, b.left) < Math.min(a.width, b.width) * 0.5) add('colMisalign', `${txt(hc)} (${Math.round(a.left)}..${Math.round(a.right)}) over ${txt(row.children[i]) || 'cell'} (${Math.round(b.left)}..${Math.round(b.right)})`); });
  }
  // extra: chart/axis labels that overlap each other: SVG text boxes in one svg intersecting by > 15%
  for (const svg of visAll.filter(e => e.tagName.toLowerCase() === 'svg')) {
    const ts = [...svg.querySelectorAll('text')].filter(t => t.textContent.trim()).map(t => ({ t: t.textContent.trim(), r: t.getBoundingClientRect() })).filter(x => x.r.width > 0);
    let hits = 0, ex = '';
    for (let i = 0; i < ts.length; i++) for (let j = i + 1; j < ts.length; j++) { const a = ts[i].r, b = ts[j].r;
      const ix = Math.min(a.right, b.right) - Math.max(a.left, b.left), iy = Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top);
      if (ix > 0 && iy > 0 && ix * iy > 0.15 * Math.min(a.width * a.height, b.width * b.height)) { hits++; ex = ex || `${ts[i].t} / ${ts[j].t}`; } }
    if (hits) add('labelOverlap', `${hits} pairs, e.g. ${ex}`);
  }
  // extra: a button touching a card edge with no gap: vertical gap 0..3 px, overlapping horizontally
  const cards = visAll.filter(e => /card|panel|well/.test(e.className.toString()) || (getComputedStyle(e).boxShadow !== 'none' && e.getBoundingClientRect().width > 150 && !e.matches('.btn, input, textarea, select, .form-control')));
  for (const btn of visAll.filter(e => e.matches('.btn, button')).filter(e => !e.closest('.pagination-bar, .modal-header, .widget-datagrid-header, .column-selector'))) {
    const a = btn.getBoundingClientRect();
    for (const c of cards) { if (c.contains(btn) || btn.contains(c)) continue; const b = c.getBoundingClientRect();
      if (Math.min(a.right, b.right) - Math.max(a.left, b.left) <= 0) continue;
      const gap = Math.min(Math.abs(b.top - a.bottom), Math.abs(a.top - b.bottom));
      if (gap < 4 && (b.top >= a.bottom - 1 || a.top >= b.bottom - 1)) { add('noGap', `${txt(btn)} ${Math.round(gap)}px from ${c.className.toString().split(' ').find(x => !/mx-name/.test(x)) || c.tagName}`); break; } }
  }
  // extra: a data grid that needs sideways scrolling at this width = columns cut at the edge ("cut Status column at 900")
  for (const g of visAll.filter(e => e.matches('.widget-datagrid-content, .widget-datagrid-grid, .mx-datagrid-content-wrapper, .table-responsive'))) {
    if (g.scrollWidth > g.clientWidth + 4 && g.clientWidth > 0) { const hs = [...g.querySelectorAll('.th, th, [role="columnheader"]')].filter(h => h.getBoundingClientRect().right > g.getBoundingClientRect().right + 2).map(txt).filter(Boolean);
      // only a named column past the edge counts: an empty spacer/selector column a few px wide is not a cut column
      if (hs.length) add('gridScroll', `${(g.closest('[class*="mx-name-"]') || g).className.toString().match(/mx-name-\S+/)?.[0] || 'grid'} +${g.scrollWidth - g.clientWidth}px, cut: ${hs.join(', ')}`); } }
  // extra: error text on screen (the judge's shoot.js 'bad' regex): a widget error box or a leaked null/undefined
  for (const e of leaves) { const t = e.textContent.trim(); if (/unable to|exception|error occurred|could not|\bundefined\b|\bnull\b|check (the )?parent widget/i.test(t) && !e.closest('.modal-dialog .mx-dialog-body')) add('errorText', t.slice(0, 70)); }
  // page title and H1. A popup is named by its header; the title and H1 under it belong to the page it was opened from.
  const flat = s => (s || '').replace(/\s+/g, ' ').trim();
  const head = dialogOpen && scope.querySelector('.modal-header');
  const title = dialogOpen ? flat(head ? head.textContent : '').replace(/^\u00d7\s*/, '') : flat(document.title);
  // an app may put its name in front ("App - Orders"): an empty title then leaves the name and the dash
  const own = flat(title.replace(/^.*\s[-|\u2013\u2014](\s|$)/, ''));
  if (!own) add('pageTitle', title ? `empty after "${title}"` : 'none');
  else if (/^(untitled|new page|page ?\d*|title|mendix|to ?do|tbd)$/i.test(own) || /^[A-Z][A-Za-z0-9]*_[A-Za-z0-9_]+$/.test(own)) add('pageTitle', `"${own}"`);
  if (!dialogOpen) { const hs = [...document.querySelectorAll('h1')].filter(vis).map(txt).filter(Boolean);
    // an H1 for screen readers only is rendered but clipped or a pixel wide; one with display: none is there for nobody
    const sr = hs.length ? null : [...document.querySelectorAll('h1')].find(e => flat(e.textContent) && e.getClientRects().length && getComputedStyle(e).visibility !== 'hidden' && !e.closest('[aria-hidden="true"]'));
    if (hs.length !== 1) add('h1', hs.length ? `${hs.length} H1s: ${hs.slice(0, 3).join(' / ')}` : sr ? `for screen readers only: "${flat(sr.textContent).slice(0, 50)}"` : 'no visible H1'); }
  // filler data: whole values only (a heading "Test results" is not data), in list rows and in fields
  const FILL = /^(test(ing)?|asdf\w*|qwerty|foo|bar|foobar|dummy|x{3,}|a{3,}|john doe|jane doe)[\s_-]*\d*$|lorem ipsum|dolor sit amet/i;
  const SERIES = /^(name|customer|client|user|person|employee|supplier|product|item|company|project|task|title|description|text|value|record|entry) ?#?\d+$/i;
  const rowSel = '.widget-datagrid-grid-body [role="row"], .widget-datagrid-grid-body .tr, .mx-listview > ul > li, .widget-gallery-item, .mx-templategrid-item, .mx-datagrid tbody tr';
  const val = [...leaves.filter(e => e.closest(rowSel)).map(e => flat(e.textContent)), ...visAll.filter(e => e.matches('input[type=text], textarea')).map(e => flat(e.value))].filter(Boolean);
  for (const v of val) if (FILL.test(v)) add('fakeData', v.slice(0, 50));
  const series = [...new Set(val.filter(v => SERIES.test(v)))]; if (series.length > 1) add('fakeData', series.slice(0, 3).join(', '));
  const same = new Map(); for (const r of visAll.filter(e => e.matches(rowSel))) { const t = flat(r.textContent); if (t) same.set(r.parentElement, [...(same.get(r.parentElement) || []), t]); }
  for (const ts of same.values()) if (ts.length > 2 && new Set(ts).size === 1) add('fakeData', `${ts.length} rows all "${ts[0].slice(0, 40)}"`);
  return { flags: out, dialog: dialogOpen, words, title, url: location.pathname, h1: [...document.querySelectorAll('h1, .mx-title')].filter(vis).map(txt).slice(0, 2) };
}

// The rows of every list in the page's own content, for the packet's "few or no rows" line. Not on a popup visit (the
// lists under it are judged on their own page), not in the header or side bar (a "signed in as" list has one row).
function LISTS(src) {
  if (document.querySelector('.modal-dialog')) return [];
  const chrome = '.region-topbar, .region-sidebar, .mx-navigationtree, header, nav';
  return new Function('return (' + src + ')()')().filter(l => ![...document.querySelectorAll('.mx-name-' + l.name)].some(e => e.closest(chrome)));
}

// Where a visit ended instead of on its page, or null: a click can land on the sign-in page, on a "not found" page, or (Mendix, for
// a page or object it cannot open) on the home page under a message box. A popup page is
// .mx-window, a message box .mx-dialog-info, -warning or -error. went = the last step was a URL. After a click only a box that
// says "not found" counts: a recipe may open any other box on purpose.
function elsewhere(went) {
  const seen = e => !!e && e.getClientRects().length > 0, flat = e => (e.textContent || '').replace(/\s+/g, ' ').trim();
  if (/\/login\.html$/.test(location.pathname) || seen(document.querySelector('#loginForm, #usernameInput'))) return 'the sign-in page';
  const box = [...document.querySelectorAll('.mx-dialog-info, .mx-dialog-warning, .mx-dialog-error')].find(seen);
  if (box && (went || /not found/i.test(box.textContent))) return `a message box: "${flat(box.querySelector('.modal-body, .mx-dialog-body') || box).slice(0, 80)}"`;
  const h = [document.title, ...[...document.querySelectorAll('h1, h2')].filter(seen).map(flat)].find(t => /^((error )?404( error)?|(404\W+)?((page|file) )?not found)[.!]?$/i.test(t.trim()));
  return h ? `a "${h.trim().slice(0, 60)}" page` : null;
}

async function run(page, width, opts) {
  const r = await page.evaluate(CHECK, { width, okDate: (opts && opts.okDate) || null });
  r.lists = await page.evaluate(LISTS, countLists.toString()).catch(() => null);
  const st = page.__dc || { console: [], http: [] };
  if (st.console.length) r.flags.console = [...new Set(st.console)].slice(0, 8);
  if (st.http.length) r.flags.http = [...new Set(st.http)].slice(0, 8);
  return r;
}
// Presses Escape once on a page whose sidebar is open beside the content and says when the sidebar is gone after it
// (null = fine or not applicable). The sidebar is opened again, so the next width is shot as the page loads.
async function escapeNav(page, width) {
  if (width < 768) return null;
  const px = () => page.evaluate(() => new Promise(res => requestAnimationFrame(() => requestAnimationFrame(() => {
    const e = document.querySelector('.mx-scrollcontainer-shrink > .mx-scrollcontainer-toggleable');
    res({ open: !!e && e.parentElement.classList.contains('mx-scrollcontainer-open'), px: e ? Math.round(e.getBoundingClientRect().width) : 0,
      dialog: !!document.querySelector('.modal-dialog') }); }))));
  const a = await px(); if (!a.open || a.dialog) return null;
  await page.keyboard.press('Escape');
  const b = await px(); if (b.open) return null;
  await page.evaluate(() => { const e = document.querySelector('.mx-scrollcontainer-shrink > .mx-scrollcontainer-toggleable');
    const t = e && document.querySelector(`[aria-controls="${e.id}"]`); if (t) t.click(); });
  return `Escape closes the sidebar (${a.px} px before); fix: <toolkit>/bin/ui-kit.sh <project-root> --no-model, then rebuild`;
}
// ---------- accessibility (axe-core, WCAG 2.1 A and AA) ----------
// axeSource(root) -> { src, version } or { why }: axe-core is an npm package of the project, never shipped here. The fix
// goes in tests/ only when Playwright is installed there. Elsewhere (a preinstalled Playwright) an npm install in tests/ would
// fetch the pinned Playwright, whose browser is not there, or write a package.json that keeps sync from writing that pin.
// .mendix-serve/ is ignored by git and no script empties it; delete it by hand and the check reads UNMEASURED again.
function axeSource(root) {
  const dirs = [path.join(root, 'tests'), root, path.join(root, '.mendix-serve'), __dirname];
  const fix = fs.existsSync(path.join(root, 'tests', 'node_modules', 'playwright')) ? '(cd tests && npm i -D axe-core)' : 'npm i --prefix .mendix-serve axe-core';
  try {
    const f = process.env.AXE_PATH || path.join(path.dirname(require.resolve('axe-core', { paths: dirs })), 'axe.min.js');
    const src = fs.readFileSync(f, 'utf8'); let version = '?';
    try { version = JSON.parse(fs.readFileSync(path.join(path.dirname(f), 'package.json'), 'utf8')).version; } catch { /* a copied file */ }
    return { src, version };
  } catch { return { why: 'axe-core is not installed: ' + fix }; }
}
// axe(page, source) -> { rules, bad: [{id, impact, n, where}], minor, widget } or { why }. bad = serious or critical, once per
// rule with the widget names. widget = nodes left out: Mendix's Data grid 2 draws its empty message as a row that is not
// one (aria-required-children, every empty grid of a trial app), which no app can change. 0 rules evaluated is no pass.
async function axe(page, source) {
  if (!source || !source.src) return { why: (source && source.why) || 'axe did not run' };
  try {
    await page.evaluate(source.src);
    const r = await page.evaluate(async () => {
      const box = [...document.querySelectorAll('.modal-dialog')].filter(e => e.getClientRects().length).pop() || document;
      const x = await window.axe.run(box, { runOnly: { type: 'tag', values: ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa'] }, resultTypes: ['violations'] });
      const at = n => { try { return document.querySelector([].concat(n.target).pop()); } catch { return null; } };
      const emptyGrid = (v, n) => { const e = at(n); return v.id === 'aria-required-children' && !!e && e.matches('.widget-datagrid-grid-body') && !!e.querySelector('.empty-placeholder'); };
      const name = n => { const e = at(n), w = e && e.closest('[class*="mx-name-"]'); return w ? w.className.toString().match(/mx-name-[\w-]+/)[0] : [].concat(n.target).join(' ').slice(0, 60); };
      const out = { rules: x.passes.length + x.violations.length + x.incomplete.length, bad: [], minor: 0, widget: 0 };
      for (const v of x.violations) {
        const nodes = v.nodes.filter(n => !emptyGrid(v, n)); out.widget += v.nodes.length - nodes.length; if (!nodes.length) continue;
        if (v.impact !== 'serious' && v.impact !== 'critical') { out.minor++; continue; }
        out.bad.push({ id: v.id, impact: v.impact, n: nodes.length, where: [...new Set(nodes.map(name))].slice(0, 4) });
      }
      return out;
    });
    return r.rules ? r : { why: 'axe evaluated 0 rules' };
  } catch (e) { return { why: 'axe failed: ' + String(e.message).split('\n')[0].slice(0, 100) }; }
}
module.exports = { attach, begin, run, escapeNav, axe, axeSource, elsewhere, CHECK };
