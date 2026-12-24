// tests/controls.js : one deliberately wrong expectation per rung (skills/journey-proof.md). Each must go red; a control that stays green means the journeys prove nothing.
const H = require('./h.js'); const { L, as, eq, has, menu, rows, row, badge, body, click, refused, field, iso, day } = H; const out = [];
const red = async (rung, what, right, wrong) => { let a = 'green', b = 'green'; try { await right(); } catch (e) { a = 'RED: ' + e.message.split('\n')[0].slice(0, 120); } try { await wrong(); } catch { b = 'red'; } const ok = a === 'green' && b === 'red'; out.push(ok); console.log(`${ok ? 'PASS' : 'FAIL'} control ${rung}: ${what} | right expectation ${a}, wrong expectation ${b}`); };
(async () => {
  await L.start(); const v = await as('selma'); v.setDefaultTimeout(4000);
  await menu(v, 'Inspections');
  await red('ui-landing', 'the page that opens', async () => { await v.locator('.sp-page h1', { hasText: 'Inspections' }).waitFor({ timeout: 4000 }); }, async () => { await v.locator('.sp-page h1', { hasText: 'Penalties' }).waitFor({ timeout: 2500 }); });
  await H.openInsp(v, 'I-0004');
  await red('ui-text', 'the state of I-0004', async () => eq(await badge(v), 'Approved', 'state'), async () => eq(await badge(v), 'Closed', 'state'));
  await red('data-target', 'the actions of I-0004', async () => has((await rows(v, /A-\d{4}/).allInnerTexts()).join(), 'A-0002'), async () => has((await rows(v, /A-\d{4}/).allInnerTexts()).join(), 'A-0008'));
  const a = await as('amara'); const n0 = async () => { await menu(a, 'Establishments'); return rows(a, /E-\d{3}/).count(); }; const before = await n0(); await H.newEstablishment(a, L.uniq('Control Cafe '), { risk: 'Low' }); const after = await n0();
  await red('data-delta', 'one more establishment', async () => eq(after - before, 1, 'delta'), async () => eq(after - before, 2, 'delta'));
  await red('trace-negative', 'a refused save changes nothing', async () => { await click(a, 'New establishment'); await click(a, 'Save'); await field(a, 'Give a name'); await click(a, 'Cancel'); eq(await n0(), after, 'rows'); }, async () => { eq(await n0(), before, 'rows'); });
  await red('outcome', 'who saved it, read by the auditor', async () => { const t = await H.audit(v, 'E-0'); has(t[0], 'lead.amara'); }, async () => { const t = await H.audit(v, 'E-0'); has(t[0], 'lead.celia'); });
  await H.byeAll(); await L.stop(); const k = out.filter(Boolean).length; console.log(`controls: ${k} of ${out.length} behaved as they must`); process.exit(k === out.length ? 0 : 1);
})().catch(e => { console.error(e.message); process.exit(1); });
