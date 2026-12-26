#!/usr/bin/env node
// demo-coverage.js — on a fresh demo start, does every role see items in every list its menu opens?
// (skills/mendixcli-build-loop.md "Demo data per role"; obligation `demo-coverage` in bin/lib/obligations.tsv.)
//
//   BASE=http://localhost:<port> DEMO_PW=... node bin/demo-coverage.js --started <run-dir|ISO time> [--users anna,mark,hannah] [--out <txt>]
//   node bin/demo-coverage.js --from docs/progress/demo-coverage.json      re-render a saved run, opens no browser
//
// Per role (tests/users.json keys, {"role": "login"}, or --users): sign in through tests/lib.js (password from
// $DEMO_PW only), count the items of every visible list on the home page, then open each menu item the role sees
// (sidebar, top bar, navigation tree; groups expand) and count again. A list is a Data grid 2 (body rows with a cell),
// a list view, a gallery, a template grid or a classic data grid; a list inside another list's item is not counted.
// An empty list prints `empty: <role> <page> (<list names>)` and the run exits 1. Tiles that show a number are not
// lists and are not read: "0 Rejected" can be true.
// A list that is empty on purpose goes in tests/demo-coverage-skip.tsv: `role<TAB>page[/list]<TAB>reason` (role may be
// `*`); it then prints `allowed-empty: ... — <reason>`. A line without a reason is ignored and says so.
// A page that could not be opened, or a role that could not sign in, prints `NOT DONE: <role> <page> — <why>`. A sign-in
// the licence refused (http402) prints `NOT DONE: blocked: <role> licence session limit — <why>`: the password is fine,
// the seats are used up. The generic "Sign in failed." prints `sign-in failed (reason unknown)` (SESSION_CAP below).
// Writes docs/progress/demo-coverage.txt (first line: "<n> of <m> menu pages checked ..." and VALID AT <commit>)
// and the raw counts beside it as demo-coverage.json. Exit: 0 every list has items · 1 an empty list or a NOT DONE
// page · 2 could not run (no roles, no Playwright, no lib).
// --started: when the documented start came up on an EMPTY database: the run-dir of bin/judge-app.sh (its state file has
// the time and the address), or the ISO time of the start the README documents. A test step recorded in
// tests/results.jsonl since then, or no --started, prints `fresh start: NOT PROVEN — <why>` and RESULT: FAIL: tests fill
// lists. Failure (2026-12-23): coverage counted after the journeys read full; the documented start left 38 of 54 empty.
// Producer of the fresh demo start: the project's documented demo start (DemoMode constant, seed) on the release
// package, Stage 6 (bin/judge-app.sh start <app.zip> <run-dir> --env <file> starts one on its own database).
'use strict';
const fs = require('fs'), path = require('path');

// Runs in the page. Returns one row per visible top-level list: {name, kind, items}.
function countLists() {
  const KINDS = [
    ['datagrid', '.widget-datagrid', c => {
      const body = c.querySelector('.widget-datagrid-grid-body') || c;
      return [...body.querySelectorAll('[role=row]')].filter(r => r.closest('.widget-datagrid') === c
        && !r.querySelector('[role=columnheader]') && r.querySelector('[role=gridcell]')).length;
    }],
    // rows are <li class="mx-name-index-N"> straight under the list's own <ul>; an empty list renders one li.mx-listview-empty
    ['listview', '.mx-listview', c => c.querySelectorAll(':scope > ul > li:not(.mx-listview-empty)').length],
    ['gallery', '.widget-gallery', c => [...c.querySelectorAll('.widget-gallery-item')].filter(i => i.closest('.widget-gallery') === c).length],
    ['templategrid', '.mx-templategrid', c => [...c.querySelectorAll('.mx-templategrid-item')].filter(i => i.closest('.mx-templategrid') === c).length],
    ['datagrid-classic', '.mx-datagrid', c => [...c.querySelectorAll('tbody tr')].filter(r => r.closest('.mx-datagrid') === c
      && !/empty/.test(r.className)).length],
  ];
  const ALL = KINDS.map(k => k[1]).join(', ');
  const vis = e => !!(e.offsetParent || (e.getClientRects && e.getClientRects().length));
  const out = [];
  for (const [kind, sel, count] of KINDS) {
    for (const c of document.querySelectorAll(sel)) {
      if (!vis(c) || (c.parentElement && c.parentElement.closest(ALL))) continue;
      const nm = (String(c.className).match(/\bmx-name-([A-Za-z0-9_]+)/) || [, kind])[1];
      out.push({ name: nm, kind, items: count(c) });
    }
  }
  return out;
}

// Visible menu captions, in screen order (the same item selectors tests/lib.js menu() clicks).
function menuCaptions() {
  const sel = '.region-sidebar a, .region-topbar a, .mx-navigationtree a, .mx-menubar a, .mx-navbar a, [role="menuitem"]';
  const seen = new Set(), out = [];
  for (const a of document.querySelectorAll(sel)) {
    if (!(a.offsetParent || a.getClientRects().length)) continue;
    const t = (a.innerText || a.textContent || '').replace(/\s+/g, ' ').trim();
    if (!t || t.length > 60 || /^(sign|log)\s*(out|off)$/i.test(t) || seen.has(t)) continue;
    seen.add(t); out.push(t);
  }
  return out;
}

// tests/lib.js menu() when the installed lib has it (an older project copy does not): the visible copy that is on top at
// its centre; when none is, the item's closed group is opened first, one level a round. The sidebar's toggle is never
// clicked here: coverage runs at desktop width, where that would collapse an open sidebar.
async function clickMenu(L, page, caption) {
  if (typeof L.menu === 'function') return L.menu(page, caption);
  const round = cap => {
    const sel = '.region-sidebar a, .region-topbar a, .mx-navigationtree a, .mx-menubar a, .mx-navbar a, [role="menuitem"]';
    // a visible link reads as its CSS shows it (upper case), a hidden one as it is written: compare without case
    const text = a => (a.innerText || a.textContent || '').replace(/\s+/g, ' ').trim().toLowerCase();
    const click = a => {
      const r = a.getBoundingClientRect(); if (!r.width || !r.height) return false;
      const at = document.elementFromPoint(r.x + r.width / 2, r.y + r.height / 2);
      if (!at || !(a.contains(at) || at.contains(a))) return false;
      a.click(); return true;
    };
    const copies = [...document.querySelectorAll(sel)].filter(a => text(a) === cap.toLowerCase());
    if (copies.some(click)) return 'item';
    return copies.some(a => {
      let group = null;
      for (let li = a.parentElement.closest('li'); li; li = li.parentElement.closest('li')) {
        const head = [...li.children].find(c => c !== a && c.matches('a, [role="menuitem"], [role="treeitem"]'));
        if (head && (head.getAttribute('aria-expanded') === 'false' || li.matches('.mx-navigationtree-collapsed, .dropdown:not(.open)'))) group = head;
      }
      return !!group && click(group);
    }) ? 'group' : '';
  };
  let did = await page.evaluate(round, caption);
  for (let n = 0; did === 'group' && n < 4; n++) { await page.waitForTimeout(500); did = await page.evaluate(round, caption); }
  if (did !== 'item') throw new Error(`menu: no visible, uncovered menu item "${caption}"`);
  await L.settle(page, 1000);
}

// The login page's answers (runtime 11.16 deployment/web/js/login_i18n.js): http402 "The current license does not allow
// more users to sign in." is the licence session cap. httpdefault "Sign in failed." is any other status: the trial cap's
// 560 in the field, but not only that, so it is reported as reason unknown. A wrong password reads http401, "The
// username or password you entered is incorrect.", and is neither.
const SESSION_CAP = /does not allow more users to sign in|maximum number of sessions/i, SIGNIN_FAILED = /sign in failed/i;

function readSkips(file) {
  const skips = [], bad = [];
  let txt = ''; try { txt = fs.readFileSync(file, 'utf8'); } catch (e) { return { skips, bad }; }
  for (const ln of txt.split(/\r?\n/)) {
    if (!ln.trim() || /^\s*#/.test(ln)) continue;
    const [role, page, reason] = ln.split('\t').map(s => (s || '').trim());
    if (!role || !page || !reason) { bad.push(ln.trim()); continue; }
    skips.push({ role, page, reason });
  }
  return { skips, bad };
}

// freshness(started, base, resultsFile, now) -> {started, source, tests, why}. why = the reason it is not proven, else ''.
function freshness(started, base, resultsFile, now) {
  const f = { started: '', source: '', tests: 0, why: '' }, port = u => (String(u).match(/:(\d+)\/?$/) || [])[1];
  if (!started) return { ...f, why: 'no --started <run-dir or ISO time>: nobody said when the documented start came up' };
  f.started = started; f.source = 'time given by the caller';
  const state = path.join(started, '.judge-app');
  if (fs.existsSync(state)) {
    const kv = Object.fromEntries(fs.readFileSync(state, 'utf8').split(/\r?\n/).filter(l => l.includes('=')).map(l => [l.slice(0, l.indexOf('=')), l.slice(l.indexOf('=') + 1)]));
    f.started = kv.STARTED || ''; f.source = 'bin/judge-app.sh, empty database';
    if (port(kv.BASE) !== port(base)) f.why = `the app counted (${base}) is not the one started there (${kv.BASE})`;
  }
  const t0 = /^\d{4}-\d\d-\d\dT/.test(f.started) ? Date.parse(f.started) : NaN;
  if (isNaN(t0) || t0 > now) return { ...f, why: `--started ${started} is neither a judge-app.sh run-dir nor an ISO time in the past` };
  let txt = ''; try { txt = fs.readFileSync(resultsFile, 'utf8'); } catch (e) { /* no test ran yet */ }
  for (const ln of txt.split('\n')) {
    let r; try { r = JSON.parse(ln); } catch (e) { continue; }
    if (r && /^(PASS|FAIL)$/.test(r.status) && Date.parse(r.t) >= t0) f.tests++;
  }
  if (f.tests && !f.why) f.why = `${f.tests} test step(s) ran since the start at ${f.started}: restart on an empty database and count first`;
  return f;
}

// render(run, skips) -> {text, code}. run = {base, at, commit, fresh (absent in a run saved before 2026-12-23), roles: [{role, login, signedIn, why, pages: [{page, lists, why}]}]}
function render(run, sk) {
  const skips = (sk && sk.skips) || [], bad = (sk && sk.bad) || [];
  const allowed = (role, page, list) => skips.find(s => (s.role === '*' || s.role === role)
    && (s.page === page || s.page === page + '/' + list));
  const lines = [], detail = [];
  let total = 0, checked = 0, nLists = 0, nEmpty = 0, rolesOk = 0;
  for (const r of run.roles || []) {
    const who = r.login && r.login !== r.role ? `${r.role} (${r.login})` : r.role;
    if (!r.signedIn) {
      total++;
      const why = r.why || '';
      lines.push(SESSION_CAP.test(why) ? `NOT DONE: blocked: ${who} licence session limit — ${why}; sign out stale sessions or start on an empty database, then re-run`
        : SIGNIN_FAILED.test(why) ? `NOT DONE: ${who} (sign-in) — sign-in failed (reason unknown; the runtime log says why): ${why}`
        : `NOT DONE: ${who} (sign-in) — ${why || 'could not sign in'}`);
      continue;
    }
    rolesOk++;
    for (const p of r.pages || []) {
      total++;
      if (p.why) { lines.push(`NOT DONE: ${who} ${p.page} — ${p.why}`); continue; }
      checked++;
      const lists = p.lists || [];
      nLists += lists.length;
      const empty = lists.filter(l => !l.items);
      const real = empty.filter(l => !allowed(r.role, p.page, l.name) && !allowed(r.login, p.page, l.name));
      const ok = empty.filter(l => !real.includes(l));
      if (real.length) { nEmpty += real.length; lines.push(`empty: ${who} ${p.page} (${real.map(l => l.name).join(', ')})`); }
      for (const l of ok) {
        const s = allowed(r.role, p.page, l.name) || allowed(r.login, p.page, l.name);
        lines.push(`allowed-empty: ${who} ${p.page} (${l.name}) — ${s.reason}`);
      }
      detail.push(lists.length ? `items: ${who} ${p.page} ${lists.map(l => l.name + '=' + l.items).join(' ')}` : `no list: ${who} ${p.page}`);
    }
  }
  for (const b of bad) lines.push(`skip line ignored (needs role<TAB>page<TAB>reason): ${b}`);
  const nRoles = (run.roles || []).length;
  const fr = run.fresh, stale = !!(fr && fr.why);
  if (fr) lines.unshift(stale ? `fresh start: NOT PROVEN — ${fr.why}` : `fresh start: yes — started ${fr.started} (${fr.source}), 0 test steps since`);
  const pass = !nEmpty && checked === total && total > 0 && !stale;
  const head = `demo-coverage: ${checked} of ${total} menu pages checked as ${rolesOk} of ${nRoles} roles on ${stale ? 'a start NOT proven fresh' : 'a fresh demo start'}; `
    + `${nEmpty} empty of ${nLists} lists. VALID AT ${run.commit || 'unknown'}`;
  const text = [head, `base: ${run.base || '?'} · run: ${run.at || '?'}`, ...lines, ...detail,
    `RESULT: ${pass ? 'PASS' : 'FAIL'}${nEmpty ? ` — ${nEmpty} empty list(s): seed them (build loop "Demo data per role") or add a reasoned line to tests/demo-coverage-skip.tsv` : ''}`].join('\n') + '\n';
  return { text, code: pass ? 0 : 1 };
}

async function collect(L, roles, U) {
  const run = { base: L.BASE, at: new Date().toISOString(), roles: [] };
  await L.start();
  try {
    for (const role of roles) {
      const r = { role, login: U[role] || role, signedIn: false, pages: [] };
      run.roles.push(r);
      let s;
      try { s = await L.login(role); r.signedIn = true; } catch (e) { r.why = String(e.message).split('\n')[0].slice(0, 160); continue; }
      const page = s.page;
      const count = async () => {
        await L.settle(page, 1200);
        let lists = await page.evaluate(countLists);
        if (lists.some(l => !l.items)) { await page.waitForTimeout(2500); lists = await page.evaluate(countLists); }  // late data
        return lists;
      };
      try {
        const home = { page: '(home)', url: page.url(), lists: await count() };
        r.pages.push(home);
        const queue = await page.evaluate(menuCaptions), done = new Set();
        while (queue.length) {
          const cap = queue.shift();
          if (done.has(cap)) continue;
          done.add(cap);
          try {
            await clickMenu(L, page, cap);
            const url = page.url(), lists = await count();
            // the menu item that opens the home page is the home page: counted once, under its caption (same URL and
            // the same lists with the same counts; a client without page URLs shows index.html for every page)
            const sig = ls => JSON.stringify(ls.map(l => [l.name, l.items]));
            if (home.page === '(home)' && url === home.url && sig(lists) === sig(home.lists)) home.page = cap + ' (home)';
            else r.pages.push({ page: cap, url, lists });
            for (const c of await page.evaluate(menuCaptions)) if (!done.has(c) && !queue.includes(c)) queue.push(c);  // expanded group
          } catch (e) { r.pages.push({ page: cap, why: String(e.message).split('\n')[0].slice(0, 160) }); }
        }
      } finally { await L.logout(s).catch(() => {}); }
    }
  } finally { await L.stop(); }
  return run;
}

async function main() {
  const argv = process.argv.slice(2), opt = {};
  for (let i = 0; i < argv.length; i++) { const m = argv[i].match(/^--(users|out|from|skip|started)$/); if (m) opt[m[1]] = argv[++i]; }
  const ROOT = path.resolve(__dirname, '..');
  const out = path.resolve(opt.out || path.join(ROOT, 'docs/progress/demo-coverage.txt'));
  const skipFile = opt.skip || path.join(ROOT, 'tests/demo-coverage-skip.tsv');
  let run;
  if (opt.from) {
    try { run = JSON.parse(fs.readFileSync(opt.from, 'utf8')); } catch (e) { console.error('demo-coverage: cannot read ' + opt.from + ': ' + e.message); return 2; }
  } else {
    let L;
    for (const f of [path.join(ROOT, 'tests/lib.js'), path.join(__dirname, 'journeys-lib.js')]) if (fs.existsSync(f)) { L = require(f); break; }
    if (!L) { console.error('demo-coverage: no tests/lib.js (bin/init-project.sh installs it)'); return 2; }
    let U = {}; try { U = JSON.parse(fs.readFileSync(path.join(ROOT, 'tests/users.json'), 'utf8')); } catch (e) { /* none */ }
    const roles = opt.users ? opt.users.split(',').map(s => s.trim()).filter(Boolean) : Object.keys(U);
    if (!roles.length) { console.error('demo-coverage: no roles: fill tests/users.json ({"role": "login"}) or pass --users a,b,c'); return 2; }
    if (!process.env.DEMO_PW) { console.error('demo-coverage: DEMO_PW is not set (the demo password, from the environment only)'); return 2; }
    const fresh = freshness(opt.started, L.BASE, path.join(ROOT, 'tests/results.jsonl'), Date.now());
    if (fresh.why) console.error('demo-coverage: this run will not count, fresh start NOT PROVEN: ' + fresh.why);
    try { run = await collect(L, roles, U); run.fresh = fresh; } catch (e) { console.error('demo-coverage: could not run: ' + String(e.message).split('\n')[0]); return 2; }
    try { run.commit = require('child_process').execFileSync('git', ['-C', ROOT, 'rev-parse', '--short', 'HEAD'], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim(); } catch (e) { run.commit = ''; }
    fs.mkdirSync(path.dirname(out), { recursive: true });
    fs.writeFileSync(out.replace(/\.txt$/, '') + '.json', JSON.stringify(run, null, 2) + '\n');
  }
  const { text, code } = render(run, readSkips(skipFile));
  fs.mkdirSync(path.dirname(out), { recursive: true });
  fs.writeFileSync(out, text);
  process.stdout.write(text);
  return code;
}

if (require.main === module) main().then(c => process.exit(c), e => { console.error('demo-coverage: ' + e.message); process.exit(2); });
module.exports = { countLists, menuCaptions, clickMenu, render, readSkips, freshness };
