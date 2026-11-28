#!/usr/bin/env node
// look-shots.js — the LOOK producer on the Mendix CLI route: every page of a module, as every role that reaches it,
// at 1280 and 390 px, plus the review skeleton the reviewer fills (skills/module-review.md stage 5, ui-loop.md).
//
//   node bin/look-shots.js <Module> [--date YYYY-MM-DD] [--widths 1280,390] [--force]
//        shoots, writes design/ui-reviews/shots/<Module>/manifest.json and the skeleton
//        design/ui-reviews/ui-review-<Module>-<date>.html (one block per page, empty "what I saw" cells)
//   node bin/look-shots.js <Module> --close [--date YYYY-MM-DD]
//        REFUSES (exit 1, names the pages) while a "what I saw" cell is empty or missing; else stamps the
//        headline "N of M pages reviewed". The look obligation (bin/lib/obligation-check.sh) applies the same
//        rule, so a skeleton nobody filled never discharges it.
//   node bin/look-shots.js --final [Module...] [--from-shots] [--date D] [--force]   then   --final --close [--date D]
//        the whole-app final LOOK: design/ui-reviews/final-look-<date>.html, every page of every module, the producer
//        of the final-look obligation (module-review.md § "The final LOOK"); see produceFinal() below
//   node bin/look-shots.js --model-tsv <dir> <Module>...
//        writes <dir>/pages.tsv (Module.Page, url "") and <dir>/widgets.tsv (Module.Page, widget) from the model,
//        for bin/look-ledger.sh shots (which used to read mxcli SHOW PAGES / DESCRIBE PAGE)
//   node bin/look-shots.js --root R --widgets W --pages P --out O [--prev S] <findings.json>...
//        the journey-screenshot attribution look-ledger.sh shots runs (unchanged rule, see attribute() below)
//
// THE DENOMINATOR comes from the model, never from what the browser happened to show: the pages are
// (documents 'Page '<Module>) read through the project's MCP server (MENDIX_MCP_URL + MENDIX_MCP_TOKEN, as
// bin/mcp-call.py; `eval "$(bin/mendix-serve.sh env)"`). Which role reaches which page is derived from the model:
//   home     (navigation-view) home-page entries (a role's own, else the profile default)
//   menu     a menu-item whose page the role may open (page allowedRoles x (security-view) user-role module roles)
//   button   a widget of a reached page whose action opens the page (show-page-action / create-object-action)
// What the model cannot say goes in docs/progress/look-routes.json, which the agent fills:
//   { "users":  { "<UserRole>": "<sign-in name>" },                  who signs in as each role (or JOURNEY_USERS)
//     "routes": { "<Module.Page>": [ { "role": "<UserRole>", "from": "<Module.Page>", "click": "<css selector>" } ]
//                 "<Module.Page>": "unreachable: <why>" } }          a page opened by a microflow, a deep link ...
// A page no route reaches, or reached only by roles nobody can sign in as, is listed UNREACHABLE in the
// manifest and in the report's headline. Never skipped silently: the headline is "K of N", N = every page.
//
// Sign-in: tests/lib.js (login/logout/settle; DEMO_PW and JOURNEY_USERS from the environment as for journeys).
// BASE defaults to http://localhost:8080 here (the Default configuration's runtime port). Playwright resolves the
// way tests/lib.js resolves it (PLAYWRIGHT_PATH or the project's own).
//
// Producer for every consumer (CLAUDE.md "Shipping an instrument" rule 5): the report is read by the `look`
// obligation (bin/lib/obligation-check.sh: VALID AT, PROOF-OF-LOOK, and WHAT-I-SAW once LOOK-SKELETON is present);
// this script is the mandatory LOOK step of skills/ui-loop.md and module-review.md stage 5 on this route.
'use strict';
const fs = require('fs'), path = require('path');

// ── MCP read/apply (the HTTP calls bin/mcp-call.py makes: initialize, initialized, tools/call, DELETE) ───────
async function mcpRead(script) { return mcpCall('read', script); }
async function mcpCall(tool, script) {
  const url = process.env.MENDIX_MCP_URL || 'http://127.0.0.1:7337/mcp', tok = process.env.MENDIX_MCP_TOKEN || '';
  if (!tok) throw new Error('MENDIX_MCP_TOKEN is not set: eval "$(bin/mendix-serve.sh env)" first');
  const hdr = sid => Object.assign({ Authorization: 'Bearer ' + tok, 'Content-Type': 'application/json',
    Accept: 'application/json, text/event-stream' }, sid ? { 'Mcp-Session-Id': sid } : {});
  const last = body => { let m = null; for (let l of body.split(/\r?\n/)) { l = l.trim(); if (l.startsWith('data:')) l = l.slice(5).trim(); if (l.startsWith('{')) { try { m = JSON.parse(l); } catch (e) { /* not json */ } } } return m; };
  const r0 = await fetch(url, { method: 'POST', headers: hdr(), body: JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'initialize',
    params: { protocolVersion: '2025-06-18', capabilities: {}, clientInfo: { name: 'look-shots', version: '1' } } }) });
  const sid = r0.headers.get('mcp-session-id'); await r0.text();
  if (!sid) throw new Error('MCP: no session id from ' + url + ' (HTTP ' + r0.status + ')');
  try {
    await (await fetch(url, { method: 'POST', headers: hdr(sid), body: JSON.stringify({ jsonrpc: '2.0', method: 'notifications/initialized' }) })).text();
    const r = await fetch(url, { method: 'POST', headers: hdr(sid), body: JSON.stringify({ jsonrpc: '2.0', id: 2, method: 'tools/call',
      params: { name: tool, arguments: { script } } }) });
    const msg = last(await r.text());
    if (!msg || !msg.result) throw new Error('MCP protocol error: ' + JSON.stringify(msg).slice(0, 300));
    const text = (msg.result.content || []).filter(c => c.type === 'text').map(c => c.text).join('\n');
    if (msg.result.isError) throw new Error('MCP ' + tool + ' refused: ' + text.slice(0, 300));
    return text;
  } finally { await fetch(url, { method: 'DELETE', headers: hdr(sid) }).catch(() => {}); }
}

// ── s-expressions: what read prints ──────────────────────────────────────────────────────────────────────────
// Atoms: strings (kept as {s:"..."}), symbols and numbers (kept as JS strings), #f/#t, #<ref ...>.
function parseSexp(text) {
  let i = 0; const n = text.length;
  const ws = () => { while (i < n && /\s/.test(text[i])) i++; };
  function read() {
    ws(); const c = text[i];
    if (c === '(') { i++; const l = []; for (;;) { ws(); if (i >= n) throw new Error('unbalanced'); if (text[i] === ')') { i++; return l; } l.push(read()); } }
    if (c === '"') { i++; let s = ''; while (i < n && text[i] !== '"') { if (text[i] === '\\') i++; s += text[i++]; } i++; return { s }; }
    if (c === "'") { i++; return ['quote', read()]; }
    if (c === '#' && text[i + 1] === '<') { const j = text.indexOf('>', i); const a = text.slice(i, j + 1); i = j + 1; return a; }
    const m = /^[^\s()"]+/.exec(text.slice(i, i + 400)); if (!m) throw new Error('bad token at ' + i); i += m[0].length; return m[0];
  }
  return read();
}
// The value of a `(read (dry-run) (revisions a b) (value X))` answer.
function readValue(answer) {
  const t = parseSexp(answer.trim().split('\n')[0].startsWith('(read') ? answer : '(read (value ' + answer + '))');
  const v = Array.isArray(t) && t.find(x => Array.isArray(x) && x[0] === 'value');
  if (!v) throw new Error('no (value ...) in the read answer: ' + answer.slice(0, 200));
  return v[1];
}
const str = x => (x && typeof x === 'object' && !Array.isArray(x) && 's' in x) ? x.s : x;

// Widgets of a page-view tree: [{ name, kind, action, target, caption, clickable, popupScoped }], in tree order.
// A widget is a form (kind name ...) whose name is in (widget-names page), or (widget <Kind> name ...).
const SAFE_ACTIONS = new Set(['show-page-action', 'create-object-action', 'cancel-action', 'close-page-action', 'no-action']);
function widgetsOf(tree, names) {
  const out = [];
  (function walk(f) {
    if (!Array.isArray(f)) return;
    let kind = f[0], name = f[1];
    if (kind === 'widget') { kind = f[1]; name = f[2]; }
    if (typeof name === 'string' && names.has(name)) {
      const act = f.find(x => Array.isArray(x) && typeof x[0] === 'string' && /-action$/.test(x[0]));
      const cap = f.find(x => x && typeof x === 'object' && !Array.isArray(x) && 's' in x);
      const clickable = !!act || /button|link|tab-page|navigation-list-item/.test(String(kind));
      out.push({ name, kind: String(kind), action: act ? act[0] : '', target: act ? (act.filter(x => typeof x === 'string' && /\./.test(x)).pop() || '') : '',
        caption: cap ? cap.s : '', clickable, mayChangeData: !!act && !SAFE_ACTIONS.has(act[0]) });
    }
    for (const x of f) walk(x);
  })(tree);
  return out;
}

// The model facts both tools need, for one module.
async function readModel(mod, read = mcpRead) {
  const pages = readValue(await read(`(map qualified-name (documents 'Page '${mod}))`)).map(String);
  const nav = readValue(await read('(navigation-view)'));
  const sec = readValue(await read('(security-view)'));
  const userRoles = {};   // user role -> [module roles]
  (function walk(f) { if (!Array.isArray(f)) return; if (f[0] === 'user-role') userRoles[f[1]] = (f[2] || []).map(String); f.forEach(walk); })(sec);
  const homes = [], menu = [];
  (function walk(f) {
    if (!Array.isArray(f)) return;
    if (f[0] === 'profile' && !/offline|phone|tablet|native/i.test(String(f[1]))) {
      for (const x of f) {
        if (Array.isArray(x) && x[0] === 'home-page' && typeof x[1] === 'string' && x[1] !== '#f') homes.push({ page: x[1], role: x[2] || '' });
        if (Array.isArray(x) && x[0] === 'menu-item') (function items(m) {
          if (typeof m[2] === 'string' && /\./.test(m[2])) menu.push({ caption: str(m[1]), page: m[2] });
          m.filter(y => Array.isArray(y) && y[0] === 'menu-item').forEach(items);
        })(x);
      }
      return;
    }
    f.forEach(walk);
  })(nav);
  const info = {};
  for (const p of pages) {
    const names = new Set(readValue(await read(`(widget-names '${p})`)).map(str));
    const view = readValue(await read(`(page-view '${p})`));
    const roles = readValue(await read(`(property (element '${p}) 'allowedRoles)`));
    const layout = (Array.isArray(view) && view.find(x => Array.isArray(x) && x[0] === 'layout')) || [];
    const title = (Array.isArray(view) && view.find(x => Array.isArray(x) && x[0] === 'title')) || [];
    info[p] = { widgetNames: [...names], widgets: widgetsOf(view, names), allowedRoles: (Array.isArray(roles) ? roles : []).map(String),
      layout: String(layout[1] || ''), title: str(title[1]) || '', popup: /popup/i.test(String(layout[1] || '')),
      parameters: (Array.isArray(view) ? view : []).filter(x => Array.isArray(x) && x[0] === 'parameter').length };
  }
  return { module: mod, pages, info, userRoles, homes, menu };
}

// Which roles reach which pages: { page: [{ role, steps: [{kind:'home'|'menu'|'click', ...}], how }] }, BFS, shortest.
function deriveRoutes(model, extra = {}) {
  const can = (role, page) => {
    const pr = (model.info[page] || {}).allowedRoles; if (!pr) return true;  // a page of another module: the app decides
    return pr.some(r => (model.userRoles[role] || []).includes(r));
  };
  const roles = Object.keys(model.userRoles);
  const routes = {};
  const add = (page, role, steps, how) => { (routes[page] ||= []); if (!routes[page].some(r => r.role === role)) routes[page].push({ role, steps, how }); };
  for (const role of roles) {
    const own = model.homes.find(h => h.role === role) || model.homes.find(h => !h.role);
    const reached = new Map();   // page -> steps
    if (own) reached.set(own.page, [{ kind: 'home' }]);
    for (const m of model.menu) if (can(role, m.page) && !reached.has(m.page)) reached.set(m.page, [{ kind: 'home' }, { kind: 'menu', caption: m.caption }]);
    const queue = [...reached.keys()];
    while (queue.length) {
      const from = queue.shift(); const fi = model.info[from]; if (!fi) continue;
      for (const w of fi.widgets) {
        if (!w.target || !model.info[w.target] || reached.has(w.target) || !can(role, w.target)) continue;
        if (!/show-page-action|create-object-action/.test(w.action)) continue;
        reached.set(w.target, reached.get(from).concat([{ kind: 'click', selector: '.mx-name-' + w.name, widget: w.name, on: from }]));
        queue.push(w.target);
      }
    }
    for (const [p, steps] of reached) if (model.info[p]) add(p, role, steps, steps.map(s => s.kind === 'home' ? 'home page' : s.kind === 'menu' ? `menu "${s.caption}"` : `${s.on.split('.').pop()} > ${s.widget}`).join(' > '));
  }
  // look-routes.json: agent-supplied routes for what the model cannot say; a string marks a page unreachable.
  const unreachable = {};
  for (const [p, r] of Object.entries(extra.routes || {})) {
    if (typeof r === 'string') { unreachable[p] = r; continue; }
    for (const x of [].concat(r)) {
      const base = (routes[x.from] || []).find(y => y.role === x.role);
      const steps = (base ? base.steps : [{ kind: 'home' }]).concat(x.click ? [{ kind: 'click', selector: x.click, on: x.from || 'home' }] : []);
      add(p, x.role, steps, (base ? base.how : 'home page') + ' > ' + (x.click || '(look-routes.json)') + ' (look-routes.json)');
    }
  }
  return { routes, unreachable };
}

// Users per role: look-routes.json users, then JOURNEY_USERS (tests/lib.js maps role -> user at login).
function usersFor(extra, L) { return Object.assign({}, (L && L.U) || {}, extra.users || {}); }

const ROOT = (() => { const i = process.argv.indexOf('--root'); return i > 0 ? path.resolve(process.argv[i + 1]) : path.resolve(__dirname, '..'); })();
function loadExtra(root = ROOT) {
  const f = path.join(root, 'docs/progress/look-routes.json');
  if (!fs.existsSync(f)) return {};
  return JSON.parse(fs.readFileSync(f, 'utf8'));   // a broken file throws: a typo must not shrink the LOOK
}
function loadLib(root = ROOT) {
  if (!process.env.BASE) process.env.BASE = 'http://localhost:8080';
  return require(path.join(root, 'tests/lib.js'));
}

// Follow a route in a signed-in page. Throws with the step that failed.
async function follow(L, page, steps) {
  for (const s of steps) {
    if (s.kind === 'home') { await page.goto(L.BASE + '/', { waitUntil: 'networkidle' }); await L.settle(page, 1000); }
    else if (s.kind === 'menu') { if (L.nav) await L.nav(page, s.caption); else await localNav(page, s.caption, L); }
    else if (s.kind === 'click') {
      const loc = page.locator(s.selector + ':visible').first();
      if (!(await loc.count())) throw new Error(`route: no visible ${s.selector} on ${s.on} (an empty list? seed data, or add a route in docs/progress/look-routes.json)`);
      await loc.click(); await L.settle(page);
    }
  }
}
async function localNav(page, caption, L) {   // tests/lib.js older than nav(): its rule, short form
  for (let round = 0; round < 2; round++) {
    const items = page.locator('[role="menuitem"]'); const n = await items.count(), vw = (page.viewportSize() || { width: 1440 }).width;
    for (let i = 0; i < n; i++) {
      const it = items.nth(i); if ((await it.innerText().catch(() => '')).trim() !== caption) continue;
      const b = await it.boundingBox().catch(() => null); if (!b || !b.width || b.x < 0 || b.x >= vw) continue;
      if (await it.click({ timeout: 3000 }).then(() => true, () => false)) { await L.settle(page); return; }
    }
    if (round) break;
    await page.locator('.toggle-btn:visible, [class*="mx-name-sidebarToggle"]:visible').first().click({ timeout: 3000 }).catch(() => {});
    await page.waitForTimeout(600);
  }
  throw new Error(`nav: no on-screen menu item "${caption}"`);
}
// How many of the page's model widgets are on screen now: the proof the route landed where it claims.
async function landed(page, info) {
  return page.evaluate(names => names.filter(n => [...document.querySelectorAll('.mx-name-' + CSS.escape(n))].some(e => e.offsetParent !== null)).length,
    info.widgetNames.filter(n => !/^layoutGrid\d*$/.test(n)));
}

function gitHead(root) {
  try { const h = fs.readFileSync(path.join(root, '.git/HEAD'), 'utf8').trim();
    if (!h.startsWith('ref:')) return h.slice(0, 12);
    const ref = h.slice(5).trim(); const f = path.join(root, '.git', ref);
    if (fs.existsSync(f)) return fs.readFileSync(f, 'utf8').trim().slice(0, 12);
    const packed = fs.readFileSync(path.join(root, '.git/packed-refs'), 'utf8').split('\n').find(l => l.endsWith(' ' + ref));
    return packed ? packed.slice(0, 12) : '';
  } catch (e) { return ''; }
}
const esc = s => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
const today = () => new Date().toISOString().slice(0, 10);
const reportPath = (mod, date, root = ROOT) => path.join(root, 'design/ui-reviews', `ui-review-${mod}-${date}.html`);

// The "what I saw" cells: <div class="saw" data-saw="Module.Page">...</div>. Empty = only whitespace/tags inside.
function sawCells(html) {
  const cells = {}; const re = /<div class="saw" data-saw="([^"]+)">([\s\S]*?)<\/div>/g; let m;
  while ((m = re.exec(html))) cells[m[1]] = m[2].replace(/<[^>]*>/g, '').replace(/&nbsp;/g, ' ').trim();
  return cells;
}

async function produce(mod, opt) {
  const L = loadLib(); const extra = loadExtra();
  const date = opt.date || today(); const rep = reportPath(mod, date);
  if (fs.existsSync(rep) && !opt.force && Object.values(sawCells(fs.readFileSync(rep, 'utf8'))).some(Boolean))
    throw new Error(`${path.relative(ROOT, rep)} already has "what I saw" text: pass --force to re-shoot over it, or --date for a new report`);
  await L.start();
  let man;
  try { man = await shoot(mod, opt, L, extra, rep); } finally { await L.stop(); }
  fs.mkdirSync(path.dirname(rep), { recursive: true });
  fs.writeFileSync(rep, skeleton(man));
  printShot(man, mod);
  console.log(`Skeleton: ${path.relative(ROOT, rep)} — open every PNG, write what you saw in each page's cell, then: node bin/look-shots.js ${mod} --close --date ${date}`);
}

// Shoot every page of one module (L started by the caller); writes shots/<Module>/manifest.json, returns it.
// Shot paths in the manifest are relative to design/ui-reviews/, where both the module and the final report live.
async function shoot(mod, opt, L, extra, rep) {
  const model = await readModel(mod);
  const { routes, unreachable } = deriveRoutes(model, extra);
  const users = usersFor(extra, L);
  const widths = (opt.widths || '1280,390').split(',').map(Number);
  const shotDir = path.join(ROOT, 'design/ui-reviews/shots', mod); fs.mkdirSync(shotDir, { recursive: true });
  const man = { module: mod, generated: new Date().toISOString(), validAt: gitHead(ROOT), base: L.BASE, widths,
    denominator: `(documents 'Page '${mod})`, roles: Object.keys(model.userRoles), pages: [] };
  {
    for (const p of model.pages) {
      const entry = { page: p, title: model.info[p].title, layout: model.info[p].layout, allowedRoles: model.info[p].allowedRoles, views: [], notes: [] };
      man.pages.push(entry);
      if (unreachable[p]) { entry.unreachable = unreachable[p] + ' (look-routes.json)'; continue; }
      const rs = routes[p] || [];
      if (!rs.length) { entry.unreachable = 'no route: not a home page, not in the menu, no button of a reached page opens it; add it to docs/progress/look-routes.json'; continue; }
      for (const r of rs) {
        if (!users[r.role]) { entry.notes.push(`role ${r.role} reaches it (${r.how}) but nobody signs in as ${r.role}: add "users": {"${r.role}": "<name>"} to docs/progress/look-routes.json`); continue; }
        let s;
        try {
          for (const w of widths) {
            // one browser context per width (ui-loop.md "One width per run, set at context creation")
            if (s) { await L.logout(s); s = null; }
            s = await L.login(users[r.role]);
            // The width is set BEFORE the route loads the app again (follow() starts with a fresh page load) in a context
            // of its own: Atlas's off-canvas sidebar does not re-collapse on a resize (ui-loop.md "The screenshot harness").
            const H = w >= 1000 ? 800 : 844;
            await s.page.setViewportSize({ width: w, height: H });
            await follow(L, s.page, r.steps);
            const seen = await landed(s.page, model.info[p]);
            // Mendix scrolls inside its own container, so a full-page capture shows only the viewport. Grow the
            // viewport's HEIGHT to the content, then cut it into viewport-sized folds: a tall single shot reaches the
            // reviewer shrunk and unreadable (ui-loop.md step 2). At most 4 folds; more are named in a note.
            const h = await s.page.evaluate(() => Math.max(...[...document.querySelectorAll('.mx-scrollcontainer-middle, .region-content, .modal-body, body')].map(e => e.scrollHeight || 0)));
            const folds = Math.max(1, Math.ceil((h - 20) / H));   // 20 px of slack: a page that fits is one fold
            if (folds > 1) { await s.page.setViewportSize({ width: w, height: Math.min(folds, 4) * H }); await L.settle(s.page, 400); }
            const base = `${p.split('.').pop()}-${r.role}-${w}`, files = [];
            for (let k = 0; k < Math.min(folds, 4); k++) {
              const file = path.join(shotDir, base + (k ? `-fold${k + 1}` : '') + '.png');
              await s.page.screenshot({ path: file, clip: { x: 0, y: k * H, width: w, height: H } });
              files.push(path.relative(path.dirname(rep), file).split(path.sep).join('/'));
            }
            if (folds > 4) entry.notes.push(`${r.role} @${w}: content is ${folds} folds high; folds 5-${folds} not shot (scroll and look)`);
            entry.views.push({ role: r.role, user: users[r.role], route: r.how, width: w, shot: files[0], folds: files,
              bytes: fs.statSync(path.join(path.dirname(rep), files[0])).size, widgetsOnScreen: seen, widgetsInModel: model.info[p].widgetNames.filter(n => !/^layoutGrid\d*$/.test(n)).length });
            if (!seen) entry.notes.push(`${r.role} @${w}: none of the page's widgets is on screen after the route: the shot may show another page`);
          }
        } catch (e) { entry.notes.push(`${r.role}: route failed: ${String(e.message).split('\n')[0]}`); }
        finally { if (s) await L.logout(s).catch(() => {}); }
      }
      if (!entry.views.length && !entry.unreachable) entry.unreachable = 'every route failed or had no user: ' + entry.notes.join('; ');
    }
  }
  fs.writeFileSync(path.join(shotDir, 'manifest.json'), JSON.stringify(man, null, 2) + '\n');
  return man;
}

function printShot(man, label) {
  const shot = man.pages.filter(e => e.views.length).length, un = man.pages.filter(e => e.unreachable);
  console.log(`LOOK ${label}: ${shot} of ${man.pages.length} page(s) shot (${man.pages.reduce((a, e) => a + e.views.length, 0)} screenshot(s) at ${man.widths.join(' and ')} px); ${un.length} UNREACHABLE`);
  for (const e of man.pages) {
    for (const v of e.views) console.log(`  SHOT  ${e.page}  ${v.role}@${v.width}  ${v.shot}${(v.folds || []).length > 1 ? ' +' + (v.folds.length - 1) + ' fold(s)' : ''}  (${v.widgetsOnScreen} of ${v.widgetsInModel} model widgets on screen; ${v.route})`);
    if (e.unreachable) console.log(`  UNREACHABLE  ${e.page}  ${e.unreachable}`);
    for (const n of e.notes) console.log(`  NOTE  ${e.page}  ${n}`);
  }
}

function skeleton(man) {
  const n = man.pages.length, un = man.pages.filter(e => e.unreachable);
  const out = [`<!doctype html><html><head><meta charset="utf-8"><title>LOOK ${esc(man.module)}</title>`,
    '<style>body{font:14px/1.45 system-ui,sans-serif;margin:16px;max-width:1400px}img{max-width:100%;border:1px solid #ccc}.row{display:flex;gap:12px;flex-wrap:wrap}.row figure{margin:0;flex:1 1 300px}.saw{border:2px dashed #b00;padding:8px;min-height:3em;white-space:pre-wrap}.un{color:#b00}</style></head><body>',
    `<h1>LOOK — module ${esc(man.module)}</h1>`,
    `<p class="headline">0 of ${n} pages reviewed (module ${esc(man.module)}; denominator ${esc(man.denominator)}; ${un.length} unreachable${un.length ? ': ' + un.map(e => esc(e.page)).join(', ') : ''}) — skeleton, not reviewed yet</p>`,
    `<p>VALID AT: ${esc(man.validAt || 'unknown')}</p>`,
    `<p>LOOK-SKELETON: look-shots.js ${n} page(s), ${man.widths.join('+')} px, ${esc(man.generated)}</p>`,
    '<p>Every PNG below was taken by bin/look-shots.js. Open each one, compare it to its wireframe, and write what you SAW (layout, cut labels, empty states, alignment, what is wrong) in the dashed cell. A cell left empty keeps the look obligation FAULT.</p>'];
  pageBlocks(man.pages, out);
  out.push('</body></html>');
  return out.join('\n') + '\n';
}

// One <section> per page: UNREACHABLE/NOTE lines, the PNGs per role, PROOF-OF-LOOK per view, an empty WHAT-I-SAW cell.
// Shared by the module skeleton and the final (whole-app) skeleton, so the obligation parses both the same way.
function pageBlocks(pages, out) {
  for (const e of pages) {
    out.push(`<section class="page" id="${esc(e.page)}"><h2>${esc(e.page)}${e.title ? ' — ' + esc(e.title) : ''}</h2>`);
    if (e.unreachable) out.push(`<p class="un">UNREACHABLE: ${esc(e.unreachable)}</p>`);
    for (const nt of e.notes) out.push(`<p class="un">NOTE: ${esc(nt)}</p>`);
    const byRole = {};
    for (const v of e.views) (byRole[v.role] ||= []).push(v);
    for (const [role, vs] of Object.entries(byRole)) {
      out.push(`<p>Role ${esc(role)} (${esc(vs[0].user)}), route: ${esc(vs[0].route)}</p><div class="row">`);
      for (const v of vs) for (const [k, f] of (v.folds || [v.shot]).entries()) out.push(`<figure><img src="${esc(f)}" alt="${esc(e.page)} ${v.width}px fold ${k + 1}"><figcaption>${v.width}px${(v.folds || []).length > 1 ? ', fold ' + (k + 1) + ' of ' + v.folds.length : ''}</figcaption></figure>`);
      out.push('</div>');
      for (const v of vs) out.push(`<p>PROOF-OF-LOOK: ${e.page} = ${v.shot}</p>`);
    }
    out.push(`<p>What I saw (${esc(e.page)}):</p><div class="saw" data-saw="${esc(e.page)}"></div></section>`);
  }
}

function close(mod, opt) {
  const rep = reportPath(mod, opt.date || today());
  if (!fs.existsSync(rep)) { console.error(`look --close: ${path.relative(ROOT, rep)} not found (run node bin/look-shots.js ${mod} first, or pass --date)`); return 2; }
  let html = fs.readFileSync(rep, 'utf8');
  const manf = path.join(ROOT, 'design/ui-reviews/shots', mod, 'manifest.json');
  const man = fs.existsSync(manf) ? JSON.parse(fs.readFileSync(manf, 'utf8')) : null;
  const pages = man ? man.pages.map(e => e.page) : [...html.matchAll(/<section class="page" id="([^"]+)"/g)].map(m => m[1]);
  const cells = sawCells(html);
  const missing = pages.filter(p => !(p in cells)), empty = pages.filter(p => p in cells && !cells[p]);
  if (missing.length || empty.length) {
    console.error(`look --close: REFUSED — ${pages.length - missing.length - empty.length} of ${pages.length} "what I saw" cells filled;` +
      (empty.length ? ` EMPTY: ${empty.join(', ')};` : '') + (missing.length ? ` MISSING (no WHAT-I-SAW cell): ${missing.join(', ')};` : '') +
      ' open each PNG and write what you saw. The look obligation refuses the same report.');
    return 1;
  }
  const un = man ? man.pages.filter(e => e.unreachable) : [];
  const reviewed = pages.length - un.length;
  html = html.replace(/<p class="headline">[^<]*<\/p>/, `<p class="headline">${reviewed} of ${pages.length} pages reviewed (module ${esc(mod)}; denominator (documents 'Page '${esc(mod)}); ${un.length} unreachable${un.length ? ': ' + un.map(e => esc(e.page)).join(', ') : ''})</p>`);
  fs.writeFileSync(rep, html);
  console.log(`look --close: ${reviewed} of ${pages.length} pages reviewed, ${un.length} unreachable; every cell filled. ${path.relative(ROOT, rep)}`);
  return 0;
}

// ── the final LOOK (module-review.md § "The final LOOK"; obligation final-look, design/ui-reviews/final-look-*.html) ──
// Every page of every module, as every role, in ONE report stamped VALID AT the commit the shots were taken on.
//   --final [Module...]               shoots each module now (as the module mode does) and writes the final skeleton
//   --final [Module...] --from-shots  assembles from the modules' existing shots/<Module>/manifest.json (no app needed);
//                                     refused unless every manifest carries the same VALID AT (one model, one look)
//   --final --close                   refuses while a WHAT-I-SAW cell is empty; else stamps "K of N pages, R of T roles"
// Modules: the arguments, else every design/ui-reviews/shots/<Module>/manifest.json (--from-shots), else (shooting)
// every module of the model's pages (MCP: the modules of (documents 'Page)).
const finalPath = (date, root = ROOT) => path.join(root, 'design/ui-reviews', `final-look-${date}.html`);
function rolesOf(man) {   // every user role of the app; a manifest older than the roles field: the roles it names
  if (man.roles && man.roles.length) return man.roles;
  const r = new Set();
  for (const e of man.pages) { for (const v of e.views) r.add(v.role); for (const n of e.notes) { const m = /^role (\S+) reaches it/.exec(n); if (m) r.add(m[1]); } }
  return [...r];
}
const PARTIAL_SCOPE = 'modules with shots (not the whole app: a module never shot is not counted)';
function finalHeadline(pages, roles, signed, mods, reviewed, scope = 'whole app') {
  const un = pages.filter(e => e.unreachable);
  return `${reviewed} of ${pages.length} pages reviewed, ${signed.length} of ${roles.length} roles signed in (${signed.map(esc).join(', ') || 'none'}${roles.length > signed.length ? '; no sign-in for ' + roles.filter(r => !signed.includes(r)).map(esc).join(', ') : ''}) — ${esc(scope)}, modules ${mods.map(esc).join(', ')}; denominator (documents 'Page '&lt;Module&gt;) per module; ${un.length} unreachable${un.length ? ': ' + un.map(e => esc(e.page)).join(', ') : ''}`;
}
function finalSkeleton(mans, validAt, date, scope = 'whole app') {
  const pages = mans.flatMap(m => m.pages), mods = mans.map(m => m.module);
  const roles = [...new Set(mans.flatMap(rolesOf))], signed = [...new Set(pages.flatMap(e => e.views.map(v => v.role)))];
  const out = [`<!doctype html><html><head><meta charset="utf-8"><title>Final LOOK ${esc(date)}</title>`,
    '<style>body{font:14px/1.45 system-ui,sans-serif;margin:16px;max-width:1400px}img{max-width:100%;border:1px solid #ccc}.row{display:flex;gap:12px;flex-wrap:wrap}.row figure{margin:0;flex:1 1 300px}.saw{border:2px dashed #b00;padding:8px;min-height:3em;white-space:pre-wrap}.un{color:#b00}</style></head><body>',
    `<h1>Final LOOK — ${esc(scope)} (${mods.length} module(s))</h1>`,
    `<p class="headline">${finalHeadline(pages, roles, signed, mods, 0, scope)} — skeleton, not reviewed yet</p>`,
    `<p>VALID AT: ${esc(validAt || 'unknown')}</p>`,
    `<p>ROLES: ${roles.map(esc).join(', ')}</p>`,
    `<p>LOOK-SKELETON: look-shots.js --final ${pages.length} page(s), ${esc(mans.map(m => m.module + '@' + m.generated).join(' '))}</p>`,
    '<p>Every PNG below was taken by bin/look-shots.js. This is the read-only pass over every page as every role after the last model commit: open each one, check it against the earlier modules\' fixes and every Displayed fact in PROJECT.md, and write what you SAW in the dashed cell. A cell left empty keeps the final-look obligation FAULT.</p>'];
  for (const m of mans) out.push(`<p>Module ${esc(m.module)}: ${m.pages.length} page(s), shot ${esc(m.generated)} at ${esc((m.widths || []).join('+'))} px, VALID AT ${esc(m.validAt || 'unknown')}</p>`);
  pageBlocks(pages, out);
  out.push('</body></html>');
  return out.join('\n') + '\n';
}
async function allModules(read = mcpRead) {
  const pages = readValue(await read("(map qualified-name (documents 'Page))")).map(String);
  return [...new Set(pages.map(p => p.split('.')[0]))];
}
async function produceFinal(mods, opt) {
  const date = opt.date || today(), rep = finalPath(date);
  if (fs.existsSync(rep) && !opt.force && Object.values(sawCells(fs.readFileSync(rep, 'utf8'))).some(Boolean))
    throw new Error(`${path.relative(ROOT, rep)} already has "what I saw" text: pass --force to rebuild it, or --date for a new report`);
  const shots = path.join(ROOT, 'design/ui-reviews/shots');
  const mans = []; let scope = 'whole app';
  if (opt.fromShots) {
    if (!mods.length) {
      scope = PARTIAL_SCOPE;
      console.log('NOTE: --from-shots with no module named counts only the modules with shots; a module never shot is not counted. A whole-app denominator needs --final without --from-shots.');
    }
    if (!mods.length) mods = fs.existsSync(shots) ? fs.readdirSync(shots).filter(m => fs.existsSync(path.join(shots, m, 'manifest.json'))).sort() : [];
    if (!mods.length) throw new Error('--from-shots: no design/ui-reviews/shots/<Module>/manifest.json; shoot first (node bin/look-shots.js --final)');
    for (const m of mods) {
      const f = path.join(shots, m, 'manifest.json');
      if (!fs.existsSync(f)) throw new Error(`--from-shots: ${path.relative(ROOT, f)} not found: node bin/look-shots.js ${m} first`);
      mans.push(JSON.parse(fs.readFileSync(f, 'utf8')));
    }
    const stamps = [...new Set(mans.map(m => m.validAt || ''))];
    if (stamps.length !== 1 || !stamps[0])
      throw new Error(`--from-shots: the modules were shot at different (or unknown) commits (${mans.map(m => m.module + '@' + (m.validAt || '?')).join(', ')}): a final LOOK is one model; re-shoot with --final`);
    const head = gitHead(ROOT);
    if (head && head !== stamps[0]) console.log(`NOTE: the shots are VALID AT ${stamps[0]}, HEAD is ${head}: a model commit after ${stamps[0]} makes this report stale (final-look owed again)`);
  } else {
    const L = loadLib(), extra = loadExtra();
    if (!mods.length) mods = await allModules();
    await L.start();
    try { for (const m of mods) mans.push(await shoot(m, opt, L, extra, rep)); } finally { await L.stop(); }
  }
  const validAt = opt.fromShots ? mans[0].validAt : gitHead(ROOT);
  fs.mkdirSync(path.dirname(rep), { recursive: true });
  fs.writeFileSync(rep, finalSkeleton(mans, validAt, date, scope));
  for (const m of mans) printShot(m, m.module);
  console.log(`Final skeleton: ${path.relative(ROOT, rep)} (${mans.reduce((a, m) => a + m.pages.length, 0)} page(s), ${mods.length} module(s), VALID AT ${validAt || 'unknown'}) — open every PNG, write what you saw in each cell, then: node bin/look-shots.js --final --close --date ${date}`);
}
function closeFinal(opt) {
  const date = opt.date || today(), rep = finalPath(date);
  if (!fs.existsSync(rep)) { console.error(`look --final --close: ${path.relative(ROOT, rep)} not found (run node bin/look-shots.js --final first, or pass --date)`); return 2; }
  let html = fs.readFileSync(rep, 'utf8');
  const mods = [...html.matchAll(/<p>Module ([^:<]+): /g)].map(m => m[1]);
  const pages = [...html.matchAll(/<section class="page" id="([^"]+)"/g)].map(m => m[1]);
  const cells = sawCells(html);
  const missing = pages.filter(p => !(p in cells)), empty = pages.filter(p => p in cells && !cells[p]);
  if (missing.length || empty.length) {
    console.error(`look --final --close: REFUSED — ${pages.length - missing.length - empty.length} of ${pages.length} "what I saw" cells filled;` +
      (empty.length ? ` EMPTY: ${empty.join(', ')};` : '') + (missing.length ? ` MISSING (no WHAT-I-SAW cell): ${missing.join(', ')};` : '') +
      ' open each PNG and write what you saw. The final-look obligation refuses the same report.');
    return 1;
  }
  // Everything from the REPORT, never from today's manifests: a manifest re-shot or removed since the skeleton was
  // written would change which pages count as unreachable (independent review of r17).
  const entries = [...html.matchAll(/<section class="page" id="([^"]+)">([\s\S]*?)<\/section>/g)].map(m => ({ page: m[1],
    unreachable: /<p class="un">UNREACHABLE: /.test(m[2]),
    views: [...m[2].matchAll(/<p>Role (\S+) \(/g)].map(r => ({ role: r[1] })) }));
  const rl = /<p>ROLES: ([^<]*)<\/p>/.exec(html);
  const signed = [...new Set(entries.flatMap(e => e.views.map(v => v.role)))];
  const roles = rl ? rl[1].split(',').map(x => x.trim()).filter(Boolean) : signed;
  const un = entries.filter(e => e.unreachable);
  const scope = html.includes(PARTIAL_SCOPE) ? PARTIAL_SCOPE : 'whole app';
  html = html.replace(/<p class="headline">[\s\S]*?<\/p>/, `<p class="headline">${finalHeadline(entries, roles, signed, mods, pages.length - un.length, scope)}</p>`);
  fs.writeFileSync(rep, html);
  console.log(`look --final --close: ${pages.length - un.length} of ${pages.length} pages reviewed, ${signed.length} of ${roles.length} roles signed in, ${un.length} unreachable; every cell filled. ${path.relative(ROOT, rep)}`);
  return 0;
}

async function modelTsv(dir, mods) {
  fs.mkdirSync(dir, { recursive: true });
  const pages = [], widgets = [];
  for (const m of mods) {
    for (const p of readValue(await mcpRead(`(map qualified-name (documents 'Page '${m}))`)).map(String)) {
      pages.push(p + '\t');   // page URLs: not read here; the attribution falls back to "one page has the widget"
      for (const w of readValue(await mcpRead(`(widget-names '${p})`)).map(str)) widgets.push(p + '\t' + w);
    }
  }
  fs.writeFileSync(path.join(dir, 'pages.tsv'), pages.join('\n') + (pages.length ? '\n' : ''));
  fs.writeFileSync(path.join(dir, 'widgets.tsv'), widgets.join('\n') + (widgets.length ? '\n' : ''));
  console.log(`${pages.length} page(s), ${widgets.length} widget row(s) from the model`);
}

// ── journey-screenshot attribution (look-ledger.sh shots): unchanged rule ────────────────────────────────────
// A journey step is evidence for page P only if the step REACHED, its screenshot is on disk and >= 10 KB, and P
// is the ONE page whose widget set holds every `.mx-name-X` the step landed on (several: the shot URL picks one).
// When unsure, do not claim: an unclaimed page is listed UNREACHED, which is a visible cost; a wrong claim is a
// LOOK that never happened.
function attribute(argv) {
  const opt = {}; const files = [];
  for (let i = 0; i < argv.length; i++) { if (/^--(root|widgets|pages|out|prev)$/.test(argv[i])) opt[argv[i].slice(2)] = argv[++i]; else files.push(argv[i]); }
  const tsv = f => { try { return fs.readFileSync(f, 'utf8').split(/\r?\n/).filter(Boolean).map(l => l.split('\t')); } catch (e) { return []; } };
  const widgets = {}; for (const [p, w] of tsv(opt.widgets)) (widgets[p] ||= new Set()).add(w);
  const urls = {}; for (const [p, u] of tsv(opt.pages)) if (u) urls[p] = u.trim();
  const urlMatches = (page, shotUrl) => {
    const pat = urls[page]; if (!pat) return false;
    let pathname; try { pathname = new URL(shotUrl).pathname; } catch (e) { return false; }
    const re = new RegExp('(^|/)' + pat.replace(/^\/+/, '').split('/').map(s => /^\{.*\}$/.test(s) ? '[^/]+' : s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('/') + '/?$');
    return re.test(pathname);
  };
  const rows = new Map();
  for (const fp of files) {
    let j; try { j = JSON.parse(fs.readFileSync(fp, 'utf8')); } catch (e) { continue; }
    for (const w of j.walks || []) for (const st of w.steps || []) {
      if (!st.reached || !st.shot || !st.shot.file) continue;
      const toks = [...String((st.expects || {}).landsOn || '').matchAll(/\.mx-name-([A-Za-z0-9_]+)/g)].map(m => m[1]);
      if (!toks.length) continue;
      let img = path.isAbsolute(st.shot.file) ? st.shot.file : path.resolve(opt.root || '.', st.shot.file);
      if (!fs.existsSync(img)) img = path.join(path.dirname(path.resolve(fp)), path.basename(st.shot.file));
      let sz = 0; try { sz = fs.statSync(img).size; } catch (e) { continue; }
      if (sz < 10240) continue;
      let cand = Object.keys(widgets).filter(p => toks.every(t => widgets[p].has(t)));
      if (cand.length > 1) cand = cand.filter(p => urlMatches(p, st.shot.url || ''));
      if (cand.length !== 1) continue;
      const mt = Math.floor(fs.statSync(img).mtimeMs / 1000);
      rows.set(cand[0] + '\t' + img, [cand[0], img.replace(/\\/g, '/'), mt, w.journey || '', st.n || ''].join('\t'));
    }
  }
  const prevRows = [];
  for (const r of tsv(opt.prev)) {
    if (r.length < 7) continue;
    let mt = -1; try { mt = Math.floor(fs.statSync(r[3]).mtimeMs / 1000); } catch (e) { /* image gone: dropped */ }
    if (mt === Number(r[4]) && !rows.has(r[2] + '\t' + r[3])) prevRows.push(r);
  }
  const now = new Date();
  const out = [...rows.values()].sort().map(r => { const [p, img, mt, jn, n] = r.split('\t');
    return [Math.floor(now / 1000), now.toISOString().replace(/\.\d+Z$/, 'Z'), p, img, mt, jn, n].join('\t'); }).concat(prevRows.map(r => r.join('\t')));
  fs.writeFileSync(opt.out, out.length ? out.join('\n') + '\n' : '');
  console.log(out.length + ' journey screenshot(s) attributed to ' + new Set(out.map(r => r.split('\t')[2])).size + ' page(s)');
}

module.exports = { localNav, mcpRead, mcpCall, parseSexp, readValue, widgetsOf, readModel, deriveRoutes, usersFor, loadExtra, loadLib, follow, landed, gitHead, sawCells, skeleton, pageBlocks, finalSkeleton, finalHeadline, rolesOf, ROOT };

if (require.main === module) {
  const a = process.argv.slice(2);
  const flag = k => { const i = a.indexOf(k); return i >= 0 ? (a[i + 1] || '') : ''; };
  const run = async () => {
    if (a.includes('--widgets')) return attribute(a);
    if (a[0] === '--model-tsv') return modelTsv(a[1], a.slice(2));
    if (a.includes('--final')) {
      const mods = a.filter((x, i) => !x.startsWith('--') && !(i > 0 && /^--(date|widths|root)$/.test(a[i - 1])));
      if (a.includes('--close')) process.exit(closeFinal({ date: flag('--date') }));
      return produceFinal(mods, { date: flag('--date'), widths: flag('--widths'), force: a.includes('--force'), fromShots: a.includes('--from-shots') });
    }
    const mod = a.find((x, i) => !x.startsWith('--') && !(i > 0 && /^--(date|widths|root)$/.test(a[i - 1])));
    if (!mod) { console.error('usage: node bin/look-shots.js <Module> [--date D] [--widths 1280,390] [--force] | <Module> --close [--date D] | --final [Module...] [--from-shots] [--date D] [--force] | --final --close [--date D] | --model-tsv <dir> <Module>...'); process.exit(2); }
    if (a.includes('--close')) process.exit(close(mod, { date: flag('--date') }));
    await produce(mod, { date: flag('--date'), widths: flag('--widths'), force: a.includes('--force') });
  };
  run().catch(e => { console.error('look-shots: ' + String(e && e.message || e)); process.exit(1); });
}
