// Every menu page as every role, 1280 and 390 px: name and role shown, right page marked active, no error
// dialog, no sideways scroll, deep link marks the same item. One line per page to tests/sweep.json.
const fs = require('fs'), path = require('path'); const L = require('./lib.js');
const ITEMS = { Home: 'home', 'My establishments': 'my-establishments', Dashboard: 'dashboard', Establishments: 'establishments', Inspections: 'inspections', 'Corrective actions': 'actions', Penalties: 'penalties', Checklists: 'checklists', 'Conflicts of interest': 'conflicts', 'Laboratory log': 'laboratory-log', Export: 'export', 'Audit trail': 'audit-trail', Administration: 'administration', 'Daily processing': 'daily-processing' };
const USERS = ['inspector.tomas', 'lead.amara', 'legal.fenna', 'contact.petra', 'auditor.selma', 'admin.wanda'];
const rows = []; let bad = 0;
const look = p => p.evaluate(() => { const vis = e => e && e.getClientRects().length > 0 && getComputedStyle(e).visibility !== 'hidden';
  // the theme marks the item of the page (class nav-<page> on the page) with a bold face and a lighter ground
  const act = [...document.querySelectorAll('.mx-navigationtree a')].filter(e => +getComputedStyle(e).fontWeight >= 600).map(e => e.textContent.trim()).filter(Boolean);
  return { h1: (document.querySelector('h1') || {}).innerText || '', act: [...new Set(act)], over: document.documentElement.scrollWidth - innerWidth, dlg: [...document.querySelectorAll('.modal-dialog')].filter(vis).length, demo: [...document.querySelectorAll('.mx-demouserswitcher')].filter(vis).length, body: document.body.innerText.replace(/\s+/g, ' ').slice(0, 400) }; });
(async () => {
  await L.start();
  for (const u of USERS) for (const w of [1280, 390]) {
    const s = await L.login(u), p = s.page; await p.setViewportSize({ width: w, height: w === 390 ? 844 : 800 }); await p.reload(); await L.settle(p).catch(() => 0); await p.waitForTimeout(1200);
    const land = await look(p);
    const seen = await p.evaluate(names => { const t = [...document.querySelectorAll('nav a, .mx-navigationtree a, .mx-menubar a')].map(e => (e.textContent || '').trim()); return names.filter(n => t.includes(n)); }, Object.keys(ITEMS));
    const own = await p.evaluate(() => /Sign out/i.test(document.body.textContent));
    rows.push({ u, w, page: '(landing)', ...land, items: seen, signOut: own }); if (land.act.length !== 1) bad++;
    for (const n of seen) { await p.goto(L.BASE + '/p/' + ITEMS[n]); await L.settle(p).catch(() => 0); await p.waitForTimeout(700);
      const r = await look(p); const ok = r.act.includes(n) && r.act.length === 1 && r.over <= 0 && !r.dlg && !r.demo && r.h1; if (!ok) bad++;
      rows.push({ u, w, page: n, ok: !!ok, ...r }); }
    await L.logout(s);
  }
  fs.writeFileSync(path.join(__dirname, 'sweep.json'), JSON.stringify(rows, null, 1)); console.log(rows.length + ' looks, ' + bad + ' bad'); for (const r of rows) if (r.ok === false || (r.page === '(landing)' && r.act.length !== 1)) console.log(r.u, r.w, r.page, JSON.stringify([r.h1, r.act, r.over, r.dlg]).slice(0, 200));
  await L.stop();
})().catch(e => { console.log('FAIL', e.message); process.exit(1); });
