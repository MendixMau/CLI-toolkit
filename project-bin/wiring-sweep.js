#!/usr/bin/env node
// wiring-sweep.js — does every clickable thing do something (skills/wiring-sweep.md), on the running app.
//
//   node bin/wiring-sweep.js <Module> [--restore per-click|per-page|none] [--only Module.Page]
//   --only re-sweeps one page (after setting up a state for a conditional widget) into sweep-only-<Page>.md; it
//   never replaces sweep.md, whose N is the whole module's.
//
// For every page of the module (the denominator: (documents 'Page '<Module>) through the project's MCP server) and
// every role that reaches it (routes as bin/look-shots.js derives them, plus docs/progress/look-routes.json), and
// for the navigation menu as each role: list every clickable element from the live DOM (buttons, links, menu
// items, tabs, list rows whose list has an action), cross-checked against the model's widget list
// ((page-view 'M.P) + (widget-names 'M.P)), click each one in a fresh page state (the route is walked again before
// every click) and record what happened:
//   navigated | opened a dialog | showed feedback | changed data | NOTHING HAPPENED | error   (plus: not interactable)
// The skill's verdict column maps them: the first four PASS, NOTHING HAPPENED and error FAIL, a model clickable
// widget the DOM never showed UNREACHED (its count stays in the denominator), a role/route that could not be
// opened FAULT.
//
// Denominator: per page and role, every clickable widget of the MODEL (one row per widget: the first instance of
// a widget repeated in list rows is clicked, the count of instances is recorded) plus every DOM clickable no model
// widget owns (layout parts, pluggable-widget internals). "S of N elements exercised" on line 1.
//
// DESTRUCTIVE CLICKS (an action that may change data: microflow, nanoflow, save, delete, or a caption such as
// Delete/Approve/Reject/Submit). Before the sweep, `(save-app-data! 'sweep-<time>)` through MCP apply (the name is
// per run: save-app-data! refuses a taken name and Mendix CLI 11.16.1 has no delete; (app-data-snapshots) lists them). Then:
//   per-click (default)  after each destructive click that sent a request: sign out, (restore-app-data! 'sweep-<time>),
//                        sign in again. Each such click starts from the same data (about 11 s per restore), so an
//                        Approve cannot empty the list the next Reject is judged on.
//   per-page             one restore after each page/role whose destructive clicks sent a request: faster, but a
//                        later click on the same page sees the earlier click's data.
//   none                 destructive elements are NOT clicked; each is listed NOT CLICKED (counted, not exercised).
// If the save fails, destructive elements are not clicked either (NOT CLICKED: no restore point).
//
// Writes .claude/loop/sweep/<Module>/sweep.md (the `sweep` obligation's artifact: denominator on line 1, then
// VALID AT so a model commit makes it stale) and sweep.json beside it. Exit 0 when it ran and every element did
// something; 1 when any element is NOTHING HAPPENED or error (the file is written either way; the sweep obligation
// is FAULT over it until a re-sweep is clean or a person waives it), or when it could not run; 2 on bad usage.
// Needs: the app running, MENDIX_MCP_URL/TOKEN (eval "$(bin/mendix-serve.sh env)"), DEMO_PW, users per role in
// look-routes.json or JOURNEY_USERS, BASE (default http://localhost:8080, the same default as look-shots.js and
// tests/lib.js: the Default configuration's runtime port).
'use strict';
const fs = require('fs'), path = require('path');
const S = require('./look-shots.js');
const ROOT = S.ROOT;

const DESTRUCTIVE_CAPTION = /delete|remove|approve|reject|submit|confirm|send|archive|cancel request/i;
const CLICKABLE = 'button, a[href], [role="button"], [role="link"], [role="menuitem"], [role="tab"], li[class*="mx-name-index-"]';

// In-page: the clickable elements of a scope, each attributed to the nearest model widget name.
function enumerateInPage({ scopeSel, sel, names, listsWithAction, navOnly }) {
  const vis = e => e.getClientRects().length > 0 && getComputedStyle(e).visibility !== 'hidden';
  const scope = navOnly ? document : ([...document.querySelectorAll(scopeSel)].filter(vis).pop() || document.body);
  const nameSet = new Set(names), out = [], seen = {};
  for (const el of scope.querySelectorAll(sel)) {
    const r = el.getBoundingClientRect();
    if (!r.width || !r.height || !vis(el)) continue;
    if (el.matches('.mx-resizer')) continue;   // a dialog's resize handles: role=button, but dragged, never clicked
    if (navOnly !== (el.getAttribute('role') === 'menuitem')) { if (navOnly) continue; if (el.closest('.region-topbar, .region-sidebar, .mx-navbar, .mx-navigationtree')) continue; }
    if (navOnly && (r.x < 0 || r.x >= innerWidth)) continue;          // off-canvas copy of the menu
    let w = '', n = el;
    while (n && n !== document.body) {
      const c = [...(n.classList || [])].find(x => x.startsWith('mx-name-') && nameSet.has(x.slice(8)));
      if (c) { w = c.slice(8); break; }
      n = n.parentElement;
    }
    const isRow = el.matches('li[class*="mx-name-index-"]');
    if (isRow && !listsWithAction.includes(w)) continue;               // a row of a list with no click action
    if (!isRow && el.closest('li[class*="mx-name-index-"]') && w && listsWithAction.includes(w)) continue;
    const text = (el.innerText || el.getAttribute('title') || el.getAttribute('aria-label') || '').trim().replace(/\s+/g, ' ').slice(0, 40);
    const key = w ? 'w:' + w : 'd:' + el.tagName.toLowerCase() + ':' + (el.getAttribute('role') || '') + ':' + text;
    seen[key] = (seen[key] || 0) + 1;
    if (seen[key] > 1) { const o = out.find(x => x.key === key); if (o) o.instances++; continue; }
    out.push({ key, widget: w, text, tag: el.tagName.toLowerCase(), instances: 1, disabled: !!(el.disabled || el.getAttribute('aria-disabled') === 'true') });
  }
  return out;
}
// In-page: mark the first element with that key so Playwright can click it.
function markInPage({ scopeSel, sel, names, listsWithAction, navOnly, key }) {
  document.querySelectorAll('[data-wiring-sweep]').forEach(e => e.removeAttribute('data-wiring-sweep'));
  const vis = e => e.getClientRects().length > 0 && getComputedStyle(e).visibility !== 'hidden';
  const scope = navOnly ? document : ([...document.querySelectorAll(scopeSel)].filter(vis).pop() || document.body);
  const nameSet = new Set(names);
  for (const el of scope.querySelectorAll(sel)) {
    const r = el.getBoundingClientRect();
    if (!r.width || !r.height || !vis(el)) continue;
    if (el.matches('.mx-resizer')) continue;   // a dialog's resize handles: role=button, but dragged, never clicked
    if (navOnly !== (el.getAttribute('role') === 'menuitem')) { if (navOnly) continue; if (el.closest('.region-topbar, .region-sidebar, .mx-navbar, .mx-navigationtree')) continue; }
    if (navOnly && (r.x < 0 || r.x >= innerWidth)) continue;
    let w = '', n = el;
    while (n && n !== document.body) { const c = [...(n.classList || [])].find(x => x.startsWith('mx-name-') && nameSet.has(x.slice(8))); if (c) { w = c.slice(8); break; } n = n.parentElement; }
    const isRow = el.matches('li[class*="mx-name-index-"]');
    if (isRow && !listsWithAction.includes(w)) continue;
    if (!isRow && el.closest('li[class*="mx-name-index-"]') && w && listsWithAction.includes(w)) continue;
    const text = (el.innerText || el.getAttribute('title') || el.getAttribute('aria-label') || '').trim().replace(/\s+/g, ' ').slice(0, 40);
    const k = w ? 'w:' + w : 'd:' + el.tagName.toLowerCase() + ':' + (el.getAttribute('role') || '') + ':' + text;
    if (k === key) { el.setAttribute('data-wiring-sweep', '1'); return true; }
  }
  return false;
}
// In-page: the observable state a click is judged against.
function stateInPage(names) {
  // offsetParent is null for position:fixed elements (every Mendix dialog): client rects, not offsetParent
  const vis = e => e.getClientRects().length > 0 && getComputedStyle(e).visibility !== 'hidden';
  const modals = [...document.querySelectorAll('.modal-dialog')].filter(vis);
  const pageWidgets = names.filter(n => [...document.querySelectorAll('.mx-name-' + CSS.escape(n))].some(vis)).sort().join(',');
  const fb = [...document.querySelectorAll('.mx-validation-message, .alert, .alert-danger, .mx-toast, [role="alert"]')].filter(vis).map(e => e.innerText.trim()).join(' | ');
  const last = modals[modals.length - 1];
  return { url: location.href, title: document.title, modals: modals.length, pageWidgets, feedback: fb,
    topModalText: last ? last.innerText.trim().replace(/\s+/g, ' ').slice(0, 160) : '',
    topModalIsPage: last ? names.some(n => last.querySelector('.mx-name-' + CSS.escape(n))) || !!last.querySelector('[class*="mx-name-"]:not([class*="mx-name-index"]) input, .mx-dataview') : false,
    expanded: document.querySelectorAll('[aria-expanded="true"]').length,   // a dropdown, a combo box list
    // a sort changes no text length: the header's aria-sort and the order of the rows' text do change
    sorts: [...document.querySelectorAll('[aria-sort]')].map(x => x.getAttribute('aria-sort')).join(','),
    rowOrder: [...document.querySelectorAll('[role="row"], .mx-listview-item, .mx-datagrid tbody tr')].filter(vis)
      .slice(0, 50).map(x => x.innerText.trim().replace(/\s+/g, ' ').slice(0, 60)).join('|'),
    textLen: document.body.innerText.length };
}

function classify(before, after, net, errs) {
  const dataChanged = net.some(r => r.changed), sent = net.filter(r => !/^(logout|retrieve)/.test(r.action));
  const notes = [];
  if (sent.length) notes.push('request: ' + [...new Set(sent.map(r => r.action))].join('+') + (dataChanged ? ' (data changed)' : ' (no data change)'));
  if (errs.length || net.some(r => r.status >= 400 && !MX_FEEDBACK.has(r.status)) || (after.modals > before.modals && /error occurred|an error|exception/i.test(after.topModalText)))
    return ['error', notes.concat(errs.slice(0, 1), after.topModalText ? ['dialog: ' + after.topModalText.slice(0, 80)] : []).join('; ')];
  if (after.url !== before.url || after.title !== before.title) return ['navigated', notes.concat([after.title !== before.title ? 'title: ' + after.title : 'url: ' + after.url]).join('; ')];
  if (after.modals < before.modals) return ['navigated', notes.concat(['closed the dialog']).join('; ')];
  if (after.modals > before.modals && after.topModalIsPage) return ['opened a dialog', notes.concat(['dialog: ' + after.topModalText.slice(0, 60)]).join('; ')];
  if (after.modals > before.modals) return ['showed feedback', notes.concat(['message: ' + after.topModalText.slice(0, 80)]).join('; ')];
  if (after.feedback && after.feedback !== before.feedback) return ['showed feedback', notes.concat(['message: ' + after.feedback.slice(0, 80)]).join('; ')];
  if (after.pageWidgets !== before.pageWidgets) return ['navigated', notes.concat(['the page content changed to another widget set']).join('; ')];
  if (dataChanged) return ['changed data', notes.join('; ')];
  if (after.expanded !== before.expanded) return ['showed feedback', notes.concat(['opened a list in place (aria-expanded)']).join('; ')];
  // third field build (review 2026-11-27): a Data grid 2 sort header sends a request, changes no data and no text
  // length, and read NOTHING HAPPENED. A changed aria-sort or row order is the sort the user sees.
  if ((after.sorts || '') !== (before.sorts || '')) return ['showed feedback', notes.concat(['sorted in place (aria-sort ' + (before.sorts || 'none') + ' -> ' + (after.sorts || 'none') + ')']).join('; ')];
  if ((after.rowOrder || '') !== (before.rowOrder || '')) return ['showed feedback', notes.concat(['the rows changed order in place']).join('; ')];
  if (after.textLen !== before.textLen) return ['showed feedback', notes.concat(['the page changed in place']).join('; ')];
  return ['NOTHING HAPPENED', notes.concat(['no URL, dialog, message, page or data change']).join('; ')];
}
// rejudgeMenu: a menu item that read NOTHING HAPPENED, clicked again from another item's page (mid -> back).
// Back on the title it was clicked on = it opens the page already open: N/A (by design), effect "already here".
function rejudgeMenu(before, mid, back, otherCaption) {
  const [eff] = classify(mid, back, [], []);
  if (eff === 'navigated' && back.title === before.title)
    return ['N/A (by design)', 'already here', 'opens the page that was already open (' + before.title + '); from ' + otherCaption + ' it navigated back to it'];
  if (eff === 'navigated') return ['PASS', 'navigated', 'from ' + otherCaption + ': title ' + back.title];
  return null;
}
// The Mendix runtime answers a refused save (validation) with HTTP 551 and user-facing feedback with 560 (seen in the
// field run: an empty form's Save answered 551 and showed "Enter a title."). Those are feedback, not errors.
const MX_FEEDBACK = new Set([551, 560]);
const VERDICT = { 'navigated': 'PASS', 'opened a dialog': 'PASS', 'showed feedback': 'PASS', 'changed data': 'PASS', 'NOTHING HAPPENED': 'FAIL', 'error': 'FAIL', 'not interactable': 'FAIL' };

async function main() {
  const a = process.argv.slice(2);
  const flag = k => { const i = a.indexOf(k); return i >= 0 ? a[i + 1] : ''; };
  const mod = a.find((x, i) => !x.startsWith('--') && !(i > 0 && /^--(restore|only|root)$/.test(a[i - 1])));
  if (!mod) { console.error('usage: node bin/wiring-sweep.js <Module> [--restore per-click|per-page|none] [--only Module.Page]'); process.exit(2); }
  const restoreMode = flag('--restore') || 'per-click';
  if (!/^(per-click|per-page|none)$/.test(restoreMode)) { console.error('--restore: per-click, per-page or none'); process.exit(2); }
  const only = flag('--only');
  const L = S.loadLib(), extra = S.loadExtra();
  const model = await S.readModel(mod);
  const { routes, unreachable } = S.deriveRoutes(model, extra);
  const users = S.usersFor(extra, L);
  const rows = [];   // { state, element, widget, kind, text, instances, verdict, effect, observed }
  let restorePoint = false, restores = 0;
  // save-app-data! refuses a name that is taken and there is no delete: one snapshot per run, named by its time.
  const snap = 'sweep-' + new Date().toISOString().replace(/[-:T]/g, '').slice(0, 14);
  if (restoreMode !== 'none') {
    try { await S.mcpCall('apply', `(save-app-data! '${snap})`); restorePoint = true; console.log(`restore point: (save-app-data! '${snap}) taken`); }
    catch (e) { console.log('restore point NOT taken (' + String(e.message).slice(0, 120) + '): destructive elements will not be clicked'); }
  }
  const restore = async () => { const t = Date.now(); await S.mcpCall('apply', `(restore-app-data! '${snap})`); restores++; return Date.now() - t; };
  await L.start();
  let s = null;
  const signIn = async role => { if (s) { await L.logout(s).catch(() => {}); s = null; } s = await L.login(users[role]); return s.page; };
  try {
    const states = [];
    for (const p of model.pages) {
      if (only && p !== only) continue;
      const info = model.info[p];
      const clickW = info.widgets.filter(w => w.clickable);
      if (unreachable[p] || !(routes[p] || []).some(r => users[r.role])) {
        const why = unreachable[p] || ((routes[p] || []).length ? 'no user for ' + routes[p].map(r => r.role).join('/') : 'no route');
        for (const w of clickW) rows.push({ state: p.split('.').pop() + ' (no role)', element: w.name, kind: w.kind, text: w.caption, instances: 0, verdict: 'UNREACHED', effect: '', observed: 'page unreachable: ' + why });
        continue;
      }
      for (const r of routes[p]) if (users[r.role]) states.push({ page: p, role: r.role, steps: r.steps, how: r.how, info, clickW });
    }
    // the navigation menu, once per role that has a user: items whose page is in this module
    const navRoles = [...new Set(states.map(x => x.role))];
    for (const role of navRoles) {
      const items = model.menu.filter(m => m.page.startsWith(mod + '.') && (routes[m.page] || []).some(r => r.role === role));
      const home = (model.homes.find(h => h.role === role) || model.homes.find(h => !h.role) || {}).page;
      if (items.length) states.push({ page: '(navigation menu)', role, steps: [{ kind: 'home' }], how: 'home page', nav: true, items, home });
    }
    for (const st of states) {
      const label = (st.nav ? 'navigation menu' : st.page.split('.').pop()) + ' as ' + st.role;
      const names = st.nav ? [] : st.info.widgetNames;
      const listsWithAction = st.nav ? [] : st.info.widgets.filter(w => /list-view|data-grid|gallery/.test(w.kind) && w.action).map(w => w.name);
      const arg = { scopeSel: st.info && st.info.popup ? '.modal-dialog' : '.region-content, .mx-placeholder', sel: CLICKABLE, names, listsWithAction, navOnly: !!st.nav };
      let page;
      try { page = await signIn(st.role); await S.follow(L, page, st.steps); }
      catch (e) { rows.push({ state: label, element: '(route)', kind: '', text: '', instances: 0, verdict: 'FAULT', effect: '', observed: 'could not open: ' + String(e.message).split('\n')[0] }); continue; }
      const found = await page.evaluate(enumerateInPage, arg);
      // model cross-check: every clickable model widget is a row, found or not
      const targets = [];
      if (st.nav) {
        for (const m of st.items) { const f = found.find(x => x.text === m.caption); targets.push({ key: f ? f.key : null, element: 'menu "' + m.caption + '"', kind: 'menu-item', text: m.caption, instances: f ? f.instances : 0, destructive: false, model: true, disabled: f && f.disabled }); }
        for (const f of found) if (!st.items.some(m => m.caption === f.text)) targets.push({ key: f.key, element: f.tag + ' "' + f.text + '"', kind: 'menu-item (no model item of this module)', text: f.text, instances: f.instances, destructive: false, model: false, disabled: f.disabled });
      } else {
        for (const w of st.clickW) {
          const f = found.find(x => x.widget === w.name);
          targets.push({ key: f ? f.key : null, element: w.name, kind: w.kind + (w.action ? ' ' + w.action : ''), text: w.caption, instances: f ? f.instances : 0,
            destructive: w.mayChangeData || DESTRUCTIVE_CAPTION.test(w.caption || ''), model: true, disabled: f && f.disabled });
        }
        for (const f of found) if (!f.widget || !st.clickW.some(w => w.name === f.widget))
          targets.push({ key: f.key, element: (f.widget ? f.widget + ' > ' : '') + f.tag + (f.text ? ' "' + f.text + '"' : ''), kind: 'DOM only (no clickable model widget)', text: f.text, instances: f.instances,
            destructive: DESTRUCTIVE_CAPTION.test(f.text || ''), model: false, disabled: f.disabled });
      }
      let dirty = false;
      for (const t of targets) {
        const row = { state: label, element: t.element, kind: t.kind, text: t.text, instances: t.instances, verdict: '', effect: '', observed: '' };
        rows.push(row);
        if (!t.key) { row.verdict = 'UNREACHED'; row.observed = 'in the model, not on screen for ' + st.role + ' (conditional visibility, an empty list, or a state the sweep did not set up)'; continue; }
        if (t.disabled) { row.verdict = 'FAIL'; row.effect = 'not interactable'; row.observed = 'disabled; record the state that explains it to re-mark N/A (by design)'; continue; }
        if (t.destructive && (!restorePoint || restoreMode === 'none')) { row.verdict = 'NOT CLICKED'; row.observed = 'destructive and ' + (restoreMode === 'none' ? '--restore none' : 'no restore point'); continue; }
        try {
          await S.follow(L, page, st.steps);                       // fresh page state for every element
          if (st.nav) {   // a menu item is judged from ANOTHER page: clicking the page you are on shows nothing by design
            const here = await page.evaluate(() => document.title);
            const other = st.items.find(m => m.caption !== t.text && !here.endsWith(m.caption));
            if (here.includes(t.text) || (st.home && st.home === (st.items.find(m => m.caption === t.text) || {}).page)) {
              if (!other) { row.verdict = 'N/A (by design)'; row.observed = 'the only menu item of this module for ' + st.role + ' is the page already open'; continue; }
              await (L.nav ? L.nav(page, other.caption) : S.localNav(page, other.caption, L));
            }
          }
          if (!st.nav && !(await page.evaluate(markInPage, Object.assign({ key: t.key }, arg)))) { row.verdict = 'FAULT'; row.observed = 'element not found again after the reset'; continue; }
          const before = await page.evaluate(stateInPage, names);
          const net = [], errs = [];
          const onResp = async resp => {
            if (!resp.url().includes('/xas/')) return;
            let action = 'xas'; try { action = JSON.parse(resp.request().postData() || '{}').action || 'xas'; } catch (e) { /* not json */ }
            let changed = false;
            try { const b = JSON.parse(await resp.text()); changed = !!((b.commits && b.commits.length) || (b.deletes && b.deletes.length) || (b.changes && Object.keys(b.changes).length)); } catch (e) { /* not json */ }
            net.push({ action, status: resp.status(), changed });
          };
          const onCons = m => { if (m.type() === 'error' && !/status of (551|560)\b/.test(m.text())) errs.push('console: ' + m.text().slice(0, 100)); };   // the client's validation/feedback answers
          const onErr = e => errs.push('page error: ' + String(e.message).slice(0, 100));
          page.on('response', onResp); page.on('console', onCons); page.on('pageerror', onErr);
          try {   // a menu item through tests/lib.js nav(): the on-screen copy of the menu, the sidebar opened when needed
            if (st.nav) { if (L.nav) await L.nav(page, t.text); else await S.localNav(page, t.text, L); }
            else await page.locator('[data-wiring-sweep="1"]').first().click({ timeout: 5000 });
          }
          catch (e) { row.verdict = 'FAIL'; row.effect = 'not interactable'; row.observed = String(e.message).split('\n')[0].slice(0, 100); }
          await L.settle(page, 900);
          page.off('response', onResp); page.off('console', onCons); page.off('pageerror', onErr);
          if (!row.verdict) {
            const after = await page.evaluate(stateInPage, names);
            [row.effect, row.observed] = classify(before, after, net, errs);
            row.verdict = VERDICT[row.effect];
          }
          // A menu item that showed nothing may open the page already open (build3: "Home" as ShopAdmin, whose home
          // page it is). Judge it once more from another menu item's page: landing on the title it was on = already here.
          if (st.nav && row.effect === 'NOTHING HAPPENED') {
            const other = st.items.find(m => m.caption !== t.text);
            if (other) {
              try {
                await (L.nav ? L.nav(page, other.caption) : S.localNav(page, other.caption, L)); await L.settle(page, 900);
                const mid = await page.evaluate(stateInPage, names);
                await (L.nav ? L.nav(page, t.text) : S.localNav(page, t.text, L)); await L.settle(page, 900);
                const back = await page.evaluate(stateInPage, names);
                const j = rejudgeMenu(before, mid, back, other.caption);
                if (j) [row.verdict, row.effect, row.observed] = j;
              } catch (e) { row.observed += '; re-judge from another menu item failed: ' + String(e.message).split('\n')[0].slice(0, 80); }
            }
          }
          await L.closeDialogs(page);
          const wrote = net.some(r => !/^(logout|retrieve)/.test(r.action));
          if (t.destructive && wrote) {
            if (restoreMode === 'per-click') {
              await L.logout(s).catch(() => {}); s = null;
              const ms = await restore(); row.observed += `; data restored (${(ms / 1000).toFixed(1)} s)`;
              page = await signIn(st.role);
            } else dirty = true;
          }
        } catch (e) { row.verdict = row.verdict || 'FAULT'; row.observed = (row.observed ? row.observed + '; ' : '') + 'sweep error: ' + String(e.message).split('\n')[0].slice(0, 120); }
      }
      if (dirty) { await L.logout(s).catch(() => {}); s = null; const ms = await restore(); console.log(`restored after ${label} (${(ms / 1000).toFixed(1)} s)`); }
    }
  } finally { if (s) await L.logout(s).catch(() => {}); await L.stop(); }
  // Exit 1 when any element is NOTHING HAPPENED or error (independent re-review 2026-11-27: it exited 0 always,
  // so a red sweep read as a pass to anything that reads the exit code). The file is written either way.
  if (write(mod, model, rows, restoreMode, restorePoint ? snap : '', restores, only)) process.exitCode = 1;
}

function write(mod, model, rows, restoreMode, restorePoint, restores, only) {
  const dir = path.join(ROOT, '.claude/loop/sweep', mod); fs.mkdirSync(dir, { recursive: true });
  const n = rows.length, ex = rows.filter(r => r.effect).length;
  const cnt = v => rows.filter(r => r.effect === v || r.verdict === v).length;
  const states = [...new Set(rows.map(r => r.state))];
  const cell = x => String(x == null ? '' : x).replace(/\|/g, '/').replace(/\n/g, ' ');
  const lines = [
    `${ex} of ${n} elements exercised (module ${mod}; ${model.pages.length} page(s) from (documents 'Page '${mod}), ${states.length} page/role state(s); N = every clickable model widget + every DOM-only clickable + menu items); ` +
    `${cnt('NOTHING HAPPENED')} NOTHING HAPPENED, ${cnt('error')} error, ${cnt('not interactable')} not interactable, ${cnt('UNREACHED')} UNREACHED, ${cnt('NOT CLICKED')} NOT CLICKED, ${cnt('FAULT')} FAULT`,
    '', `VALID AT: ${S.gitHead(ROOT) || 'unknown'}`, '',
    `Instrument: bin/wiring-sweep.js (Playwright via tests/lib.js), ${new Date().toISOString()}. Destructive clicks: --restore ${restoreMode}` +
    (restorePoint ? `, restore point (save-app-data! '${restorePoint}), ${restores} restore(s)` : ', no restore point: destructive elements not clicked') + '.',
    'Read as: these elements are wired to something. Not that the something is correct (skills/wiring-sweep.md).', '',
    '| Page as role | Element | Kind | Text | Instances | Verdict | Effect | Observed |', '|---|---|---|---|---|---|---|---|',
    ...rows.map(r => `| ${cell(r.state)} | ${cell(r.element)} | ${cell(r.kind)} | ${cell(r.text)} | ${r.instances} | ${r.verdict} | ${cell(r.effect)} | ${cell(r.observed)} |`), '',
    '## NOTHING HAPPENED and error rows', ''];
  const bad = rows.filter(r => r.effect === 'NOTHING HAPPENED' || r.effect === 'error');
  lines.push(...(bad.length ? bad.map(r => `- ${r.effect}: ${r.state} / ${r.element}${r.text ? ' "' + r.text + '"' : ''} — ${r.observed}`) : ['- none']));
  lines.push('', '## Not exercised', '');
  const nx = rows.filter(r => !r.effect);
  lines.push(...(nx.length ? nx.map(r => `- ${r.verdict}: ${r.state} / ${r.element} — ${r.observed}`) : ['- none']));
  // --only sweeps one page: its N is not the module's, so it never replaces sweep.md (the obligation's artifact).
  const base = only ? 'sweep-only-' + only.split('.').pop() : 'sweep';
  if (only) lines[0] = lines[0].replace(' elements exercised (', ' elements exercised ON ONE PAGE (--only ' + only + '; not the module sweep; ');
  fs.writeFileSync(path.join(dir, base + '.md'), lines.join('\n') + '\n');
  fs.writeFileSync(path.join(dir, base + '.json'), JSON.stringify({ module: mod, restoreMode, restores, rows }, null, 2) + '\n');
  console.log(lines[0]);
  for (const r of rows) console.log(`  ${r.verdict.padEnd(11)} ${(r.effect || '-').padEnd(16)} ${r.state} / ${r.element}  ${r.observed.slice(0, 110)}`);
  console.log('Wrote ' + path.relative(ROOT, path.join(dir, base + '.md')));
  return bad.length;
}

module.exports = { classify, rejudgeMenu, VERDICT, write };
if (require.main === module) main().catch(e => { console.error('wiring-sweep: ' + String(e && e.message || e)); process.exit(1); });
