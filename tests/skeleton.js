// Walking skeleton: sign in, open the nav item, fill the form, run the action, find the row.
// `node tests/skeleton.js` must pass; `node tests/skeleton.js --broken` (nav item renamed) must fail.
const L = require('./lib.js');
const H = require('./helpers.js');
const NAV = process.argv.includes('--broken') ? 'Inspektions' : 'Inspections';
(async () => {
  let ok = false;
  try {
    await H.fresh();
    const s = await H.signIn('lead.amara');
    const p = s.page;
    await L.menu(p, NAV);
    await p.locator('.mx-name-planInspection').click();
    await L.pickCombo(p, 'pickEstablishment', 'E-003');
    await H.fillField(p, 'PlannedDate', H.show(H.W(1)));
    await p.waitForTimeout(500);
    require('fs').mkdirSync('docs/looks', { recursive: true });
    if (NAV === 'Inspections') await p.screenshot({ path: 'docs/looks/00-skeleton.png' });
    await H.save(p, 'Plan');
    await p.waitForTimeout(1500);
    const n = H.query("//Inspections.Inspection[InspectionNumber='I-0011']");
    console.log('data: ' + H.flat(JSON.stringify(await n)).slice(0, 300));
    ok = (await H.gridRows(p, 'inspectionGrid')).some(r => r.includes('I-0011') && r.includes('Planned'));
    console.log(ok ? "1 Inspection where InspectionNumber = 'I-0011'" : 'row I-0011 not found');
    await L.logout(s);
  } catch (e) { console.log('FAIL ' + String(e.message).split('\n').slice(0, 6).join(' | ')); }
  console.log(ok ? 'PASS skeleton' : 'FAIL skeleton');
  await L.stop();
  process.exit(ok ? 0 : 1);
})();
