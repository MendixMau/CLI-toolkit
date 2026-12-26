// Reads the running app for tests/contract.sh and tests/restart.sh: demo | change | kept | fresh | users. Exit 0 = as expected.
const H = require('./h.js');
const { U, login, logout, menu, pickCombo, day, show } = H;
const what = process.argv[2], flat = s => s.replace(/\s+/g, ' ');
(async () => {
  await H.start(); let bad = '';
  try {
    if (what === 'users') { // all demo users of sources/README.md, three at a time; a wrong password is refused
      const all = [...new Set(Object.values(U))], one = async u => { const s = await login(u); if (!await s.page.locator('.mx-name-btnSignOut:visible, .region-topbar button:visible').count()) bad += ' ' + u; await logout(s); };
      for (let i = 0; i < all.length; i += 3) await Promise.all(all.slice(i, i + 3).map(one));
      const r = await fetch((process.env.BASE || 'http://localhost:8080') + '/xas/', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'login', params: { username: U.lead, password: process.env.DEMO_PW + 'x' } }) });
      if (r.status !== 401) bad += ' wrong password gives ' + r.status;
      console.log('  ' + all.length + ' users'); await H.stop(); process.exit(bad ? (console.log(bad), 1) : 0);
    }
    const a = await login(U.auditor), p = a.page; await menu(p, 'Audit trail'); await H.settle(p, 900);
    const lines = (await H.rows(p, 'gridAudit').allInnerTexts()).map(flat), loaded = lines.filter(x => /demo data/i.test(x)).length;
    await menu(p, 'Inspections'); await H.fill(p, 'gridInspectionsFilter1', 'I-0010'); await H.settle(p, 900); const last = await H.rows(p, 'gridInspections').count(); await logout(a);
    if (loaded !== 1 || last !== 1) bad = `demo data: ${loaded} audit lines, I-0010 ${last} times`;
    const s = await login(U.leadSouth2), q = s.page; await menu(q, 'Conflicts'); await H.settle(q, 900);
    if (what === 'change') { await H.click(q, 'btnDeclareAConflict'); await pickCombo(q, 'fldEstablishment', 'Station Kiosk'); await H.fill(q, 'fldReasonText', 'Contract proof'); await H.click(q, 'btnSave'); }
    const n = await H.row(q, 'gridOwnConflicts', 'Contract proof').count(), want = what === 'change' || what === 'kept' ? 1 : 0;
    if (n !== want) bad += ` the change is there ${n} times, expected ${want}`;
    if ((what === 'demo' || what === 'fresh') && lines.length !== 1) bad += ` ${lines.length} audit lines, expected 1`;
    await logout(s);
  } catch (e) { bad = String(e.message).split('\n')[0]; }
  await H.stop(); if (bad) console.log('  ' + what + ': ' + bad); process.exit(bad ? 1 : 0);
})();
