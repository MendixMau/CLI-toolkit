// tests/sweep.js [role,role] : wiring sweep (skills/wiring-sweep.md). Every clickable thing of every page, clicked once from a fresh visit;
// a click must change the address, the page or send a request. Writes tests/sweep/<role>.json. Changes demo data: restore the seed after it.
const fs = require('fs'); const H = require('./h.js'); const { L, idle } = H;
const REC = require('./look-recipes.json').pages; const URLS = { 'Core.Establishment_Overview': 'establishments', 'Core.Conflict_Overview': 'conflicts', 'Core.Holiday_Overview': 'holidays', 'Core.Admin_Settings': 'settings', 'Core.Audit_Overview': 'audit-trail', 'Inspections.Inspection_Overview': 'inspections', 'Inspections.Action_Overview': 'actions', 'Inspections.Checklist_Overview': 'checklists', 'Inspections.LabLog_Overview': 'laboratory', 'Inspections.MyEstablishments': 'my-establishments', 'Enforcement.Home': 'start', 'Enforcement.Dashboard': 'dashboard', 'Enforcement.DailyProcessing': 'daily-processing', 'Enforcement.Penalty_Overview': 'penalties' };
const w = (p, n) => p.locator(`.mx-name-${n}:visible`).first();
async function reach(p, page) {
  await p.goto(L.BASE + '/p/' + (URLS[page] || REC[page].steps[0].go)); await idle(p, 250); if (URLS[page]) return;
  for (const s of REC[page].steps.slice(1)) {
    if (s.click) await w(p, s.click).click({ timeout: 4000 });
    if (s.first) await p.locator(`[class*="mx-name-"][class*="${s.first}"] [role=row] [role=gridcell]:visible`).first().click({ timeout: 4000 });
    if (s.row) await p.locator(`[class*="${s.row[0]}"] [role=row]`).filter({ hasText: s.row[1] }).locator('[role=gridcell]').first().click({ timeout: 4000 });
    await idle(p, 300);
  }
}
const SEL = 'button, a[href], [role=tab], .sp-row, [role=row] [role=gridcell].clickable, [role=row].clickable [role=gridcell]';
const list = p => p.evaluate(sel => { const root = [...document.querySelectorAll('.modal-dialog')].filter(x => x.getClientRects().length).pop() || document.querySelector('.sp-page'); if (!root) return []; const seen = {}, out = [];
  for (const e of root.querySelectorAll(sel)) { if (!e.getClientRects().length) continue; const n = e.closest('[class*="mx-name-"]'); const name = n ? (n.className.match(/mx-name-([\w-]+)/) || [])[1] : ''; const t = (e.innerText || e.getAttribute('aria-label') || '').trim().split('\n')[0].slice(0, 40); const inRow = !!e.closest('[role=row], li'); const key = name + '|' + (inRow ? '' : t); if (seen[key]) continue; seen[key] = 1; e.setAttribute('data-sweep', key); out.push({ key, text: t, disabled: e.disabled || e.getAttribute('aria-disabled') === 'true' || e.classList.contains('disabled') }); } return out; }, SEL);
const sig = p => p.evaluate(() => location.href + '|' + document.body.innerText + '|' + document.querySelectorAll('*').length + '|' + [...document.querySelectorAll('[aria-expanded],[aria-sort]')].map(x => (x.getAttribute('aria-expanded') || '') + (x.getAttribute('aria-sort') || '')).join());
(async () => {
  { await L.start(); const p = await H.as('fenna'); await H.menu(p, 'Penalties'); if (!await H.rows(p, 'P-0004').count()) { await H.openInsp(p, 'I-0004'); await H.click(p, 'Create penalty'); } await H.byeAll(); await L.stop(); }   // a Draft, so that Penalty_Edit has a record
  const roles = (process.argv[2] || 'tomas,celia,fenna,oliver,selma,wanda').split(','); await L.start(); fs.mkdirSync('tests/sweep', { recursive: true });
  await Promise.all(roles.map(async role => {
    const s = await L.login(role); const p = s.page; const res = []; let net = 0; p.on('request', r => { if (/xas|download/.test(r.url())) net++; });
    // the menu of this role
    await p.goto(L.BASE + '/'); await idle(p, 500); const items = await p.locator('.region-sidebar a:visible').allInnerTexts();
    for (const m of items) { const a = p.url(), b = await sig(p); await p.locator('.region-sidebar a:visible').filter({ hasText: m.trim() }).first().click(); await idle(p, 300); res.push({ page: 'menu', key: m.trim(), verdict: (p.url() !== a || await sig(p) !== b || p.url().includes('/p/')) ? 'PASS' : 'FAIL' }); }
    for (const page of [...Object.keys(URLS), ...Object.keys(REC)]) {
      if (REC[page] && REC[page].roles && !REC[page].roles.includes(role)) continue;
      let els; try { await reach(p, page); els = await list(p); } catch (e) { res.push({ page, key: '(page)', verdict: 'NOT REACHED', why: e.message.split('\n')[0].slice(0, 90) }); continue; }
      if (!els.length) { res.push({ page, key: '(page)', verdict: 'NO ACCESS' }); continue; }
      for (const e of els) {
        if (e.disabled) { res.push({ page, ...e, verdict: 'N/A', why: 'disabled by its state' }); continue; }
        try {
          await L.closeDialogs(p); await reach(p, page); await list(p); const b = await sig(p); const n0 = net; const bad = []; const con = m => { if (m.type() === 'error') bad.push(m.text().slice(0, 120)); }; p.on('console', con);
          await p.locator(`[data-sweep="${e.key}"]`).first().click({ timeout: 4000 }); await idle(p, 350); const a = await sig(p); p.off('console', con);
          const crash = /An error has occurred|contact your system administrator/i.test(a);
          res.push({ page, ...e, verdict: crash ? 'FAIL' : a !== b || net > n0 ? 'PASS' : 'FAIL', why: crash ? 'error page' : [a.split('|')[0] !== b.split('|')[0] && 'address', a !== b && 'page', net > n0 && 'request'].filter(Boolean).join('+') || 'nothing happened', console: bad.length ? bad.slice(0, 2) : undefined });
        } catch (x) { res.push({ page, ...e, verdict: 'NOT CLICKED', why: x.message.split('\n')[0].slice(0, 110) }); }
      }
    }
    fs.writeFileSync(`tests/sweep/${role}.json`, JSON.stringify(res, null, 1)); const c = {}; for (const r of res) c[r.verdict] = (c[r.verdict] || 0) + 1; console.log(role, JSON.stringify(c)); await L.logout(s).catch(() => {});
  })); await L.stop();
})().catch(e => { console.error(e.message); process.exit(1); });
