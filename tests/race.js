// T-16: BR-50 and BR-51. The same event twice at the same moment, by one user with two tabs and by two users. Exit 0 PASS, 1 FAIL.
const H = require('./helpers.js');
const { as, open, click, W, text, popup, err, fill, combo, rowText, list, audit, plan, inspect, addEstablishment, today, eq, must, quiet, mock } = H;
const S = (name, fn) => H.step('T-16', 'race', name, null, async () => { await fn(); });
const uniq = p => H.uniq(p + ' ');
const both = (...f) => Promise.all(f.map(g => g().catch(e => String(e.message).split('\n')[0])));
const press = (p, n) => W(p, n).last().click({ timeout: 8000, noWaitAfter: true });
const count = (a, re) => a.filter(t => re.test(t)).length;
(async () => {
  await H.start(); let bad = 0;
  const only = process.argv.slice(2).map(Number); let k = 0; // node tests/race.js 1 3 runs steps 1 and 3
  const run = async (n, f) => { if (only.length && !only.includes(++k)) return; const r = await S(n, f); if (r === false) bad++; };
  await run('two leads plan the same establishment', async () => {
    const n = uniq('RacePlan'); await addEstablishment('lead.amara', n);
    const prep = async p => { await H.menu(p, 'Inspections'); await click(p, 'planButton'); await combo(p, 'establishmentInput', n); };
    await as('lead.amara', a => as('lead.bjorn', async b => { await prep(a); await prep(b); await both(() => press(a, 'saveButton'), () => press(b, 'saveButton')); await a.waitForTimeout(2500); must([await err(a), await err(b)].filter(Boolean).length === 1, 'exactly one is refused'); }));
    await as('auditor.selma', async p => { await list(p, 'Inspections', 'searchFilter', n); eq(count(await rowText(p), /I-\d/), 1, 'inspections'); });
  });
  await run('two leads approve, each with a double click', async () => {
    const n = uniq('RaceAppr'); await addEstablishment('lead.amara', n); const x = await as('lead.amara', p => plan(p, n, today(), 'Ravi Castellan')); await inspect('inspector.ravi', x, { Q1: 'a', Q3: 'b' });
    await as('lead.amara', a => as('lead.bjorn', async b => { for (const p of [a, b]) await open(p, 'Inspections', 'searchFilter', x); await both(() => W(a, 'approveButton').dblclick({ noWaitAfter: true }), () => W(b, 'approveButton').dblclick({ noWaitAfter: true })); await a.waitForTimeout(3000); }));
    await as('auditor.selma', async p => { await open(p, 'Inspections', 'searchFilter', x); eq(count(await rowText(p), /A-\d/), 2, 'actions'); await list(p, 'Inspections', 'searchFilter', n); eq(count(await rowText(p), /Follow-up/), 1, 'follow-ups'); eq(count(await audit(p, x, 'Inspection'), /Approved Submitted Approved/), 1, 'audit lines'); });
  });
  await run('one sample handed in from two tabs has one request id', async () => {
    await mock('POST', '/control/mode', { mode: 'slow', slowSeconds: 2 });
    const n = uniq('RaceLab'); await addEstablishment('lead.celia', n); const x = await as('lead.celia', p => plan(p, n, today(), 'Tomas Iriarte')); let s;
    await as('inspector.tomas', async p => { await open(p, 'Inspections', 'searchFilter', x); await click(p, 'startButton'); await click(p, 'takeSampleButton'); await fill(p, 'productInput', 'Tart'); await H.radio(p, 'testInput', 'Listeria'); await click(p, 'saveButton'); const go = async q => { await open(q, 'Inspections', 'searchFilter', x); await q.locator('.mx-name-sampleGrid .tr', { hasText: 'Tart' }).locator('.td').first().click(); await W(q, 'handInButton').waitFor(); }; await go(p); await as('inspector.tomas', async q => { await go(q); s = (await text(q, 'pageTitle')).split(' ')[0]; await both(() => press(p, 'handInButton'), () => press(q, 'handInButton')); await q.waitForTimeout(5000); }); });
    await mock('POST', '/control/mode', { mode: 'normal' });
    const r = (await mock('GET', '/control/requests')).requests.filter(q => JSON.stringify(q.body || '').includes(s)); eq(r.length, 1, 'calls to the laboratory');
  });
  await run('a double click on Save adds one establishment', async () => {
    const n = uniq('RaceSave');
    await as('lead.amara', async p => { await H.menu(p, 'Establishments'); await click(p, 'addButton'); await fill(p, 'nameInput', n); await fill(p, 'addressInput', '1 Test Lane'); await H.radio(p, 'kindInput', 'Shop'); await H.radio(p, 'riskInput', 'High'); await H.radio(p, 'sizeInput', 'Small'); await W(p, 'saveButton').last().dblclick({ noWaitAfter: true }); await p.waitForTimeout(2500); await list(p, 'Establishments', 'searchFilter', n); eq(count(await rowText(p), /E-\d/), 1, 'establishments'); });
  });
  await run('an inspection is not cancelled while its sample is being handed in', async () => {
    const n = uniq('RaceSend'); await addEstablishment('lead.celia', n); const x = await as('lead.celia', p => plan(p, n, today(), 'Tomas Iriarte'));
    await as('inspector.tomas', async p => { await open(p, 'Inspections', 'searchFilter', x); await click(p, 'startButton'); await click(p, 'takeSampleButton'); await fill(p, 'productInput', 'Pie'); await H.radio(p, 'testInput', 'Listeria'); await click(p, 'saveButton'); await p.locator('.mx-name-sampleGrid .tr', { hasText: 'Pie' }).locator('.td').first().click(); await W(p, 'handInButton').waitFor();
      await as('lead.celia', async l => { await open(l, 'Inspections', 'searchFilter', x); await click(l, 'cancelInspectionButton'); await fill(l, 'reasonInput', 'Shop closed'); await mock('POST', '/control/mode', { mode: 'slow', slowSeconds: 4 }); await press(p, 'handInButton'); await p.waitForTimeout(800); await click(l, 'saveButton'); const m = await err(l); await mock('POST', '/control/mode', { mode: 'normal' }); must(/being handed in/.test(m), 'message: ' + m); });
      await p.waitForTimeout(5000); await H.reload(p); must(/Sent/.test(await text(p, 'stateBadge')), 'the sample is ' + await text(p, 'stateBadge')); });
  });
  await run('an action on an old screen is refused and says so', async () => {
    const n = uniq('RaceOld'); await addEstablishment('lead.amara', n); const x = await as('lead.amara', p => plan(p, n, today()));
    await as('lead.bjorn', async b => { await open(b, 'Inspections', 'searchFilter', x); await as('lead.amara', async a => { await open(a, 'Inspections', 'searchFilter', x); await click(a, 'cancelInspectionButton'); await fill(a, 'reasonInput', 'Not needed'); await click(a, 'saveButton'); }); await click(b, 'rescheduleButton'); await click(b, 'saveButton'); must(/has changed/.test(await err(b)), 'message: ' + await err(b)); });
  });
  await H.stop(); process.exit(bad ? 1 : 0);
})().catch(async e => { console.error(e.message); await H.stop().catch(() => {}); process.exit(2); });
