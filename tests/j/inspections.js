// Inspections journeys (TEST-PLAN T-401, T-402, T-404..T-407, T-409..T-415). Expectations come from sources/SPEC.md.
const h = require('../helpers.js');
const { L, fresh, query, T: today, add, W, moveTo, show } = h;

// ---- page helpers
const flat = s => s.replace(/\s*\n\s*/g, ' | ').replace(/\t/g, ' | ');
const body = async page => flat(await page.locator('.region-content').first().innerText());
const dlg = page => page.locator('.modal-dialog:visible').last();
const dlgText = async page => (await dlg(page).count()) ? flat(await dlg(page).innerText()) : '';
const wait = page => L.settle(page, 700);
async function btn(page, name, scope) { await (scope || page).getByRole('button', { name, exact: true }).first().click(); await wait(page); }
const has = async (page, name) => (await page.getByRole('button', { name, exact: true }).locator('visible=true').count()) > 0;
async function closeAll(page) {
  for (let i = 0; i < 4 && await dlg(page).count(); i++) {
    const b = dlg(page).locator('button').filter({ hasText: /^(OK|Cancel|Back|×)$/ }).last();
    await b.click().catch(() => {}); await page.waitForTimeout(500);
  }
}
async function fill(page, widget, value) {
  await dlg(page).locator('.mx-name-' + widget).locator('input, textarea').first().fill(value);
  await page.keyboard.press('Tab'); await page.waitForTimeout(400);
}
const userOf = async (name, width) => {
  const s = await L.login(name, undefined, { fresh: true });
  if (width) { await s.page.setViewportSize({ width, height: width < 600 ? 844 : 1024 }); await s.page.reload({ waitUntil: 'networkidle' }); await wait(s.page); }
  return s;
};
const gridText = async page => (await page.locator('.mx-name-inspectionGrid').first().innerText());
async function rows(page) {
  await L.goto(page, 'inspections');
  return (await page.locator('.mx-name-inspectionGrid [role=row]').allInnerTexts()).map(flat);
}
const row = async (page, key) => (await rows(page)).find(r => r.includes(key)) || '';
async function open(page, num) {
  await L.goto(page, 'inspections');
  await page.locator('.mx-name-openInspection').filter({ hasText: num }).first().click(); await wait(page);
}
async function openEstab(page, code) {
  await L.goto(page, 'establishments');
  await page.getByText(code, { exact: true }).first().click(); await wait(page);
}
async function openAction(page, num) {
  await L.goto(page, 'actions');
  await page.locator('.mx-name-openAction').filter({ hasText: num }).first().click(); await wait(page);
}
async function auditLines(page, number) {
  await L.goto(page, 'audit-trail');
  const box = page.getByRole('textbox', { name: /Record number/i }).or(page.getByPlaceholder('Record number')).first();
  await box.fill(number); await page.waitForTimeout(900); await wait(page);
  return (await page.locator('.mx-name-auditGrid [role=row]').allInnerTexts()).map(flat).filter(r => r.includes(number));
}
// Plan through the Inspections page. refused = the form is still open; said = what the dialog shows.
async function plan(page, { est, date, insp }) {
  await closeAll(page);
  await L.goto(page, 'inspections');
  await btn(page, 'Plan inspection');
  await L.pickCombo(page, 'pickEstablishment', est);
  await fill(page, 'inPlannedDate', show(date));
  if (insp) await L.pickCombo(page, 'pickInspector', insp);
  await page.waitForTimeout(400);
  await btn(page, 'Plan', dlg(page));
  const refused = (await page.locator('.modal-dialog:visible .mx-name-inPlannedDate').count()) > 0;
  const said = await dlgText(page);
  const typed = refused ? await page.locator('.modal-dialog:visible .mx-name-inPlannedDate input').inputValue() : '';
  return { refused, said, typed };
}
async function assign(page, num, insp) {
  await closeAll(page);
  await open(page, num);
  await btn(page, 'Assign inspector');
  await L.pickCombo(page, 'pickInspector', insp);
  await page.waitForTimeout(400);
  await btn(page, 'Save', dlg(page));
  const refused = (await page.locator('.modal-dialog:visible .mx-name-pickInspector').count()) > 0;
  const said = await dlgText(page);
  return { refused, said };
}
// Reason popup opened by `opener`; confirm with `confirm`.
async function reason(page, opener, confirm, text) {
  await btn(page, opener);
  if (text !== undefined) await fill(page, 'inReason', text);
  await btn(page, confirm, dlg(page));
  return { refused: (await page.locator('.modal-dialog:visible .mx-name-inReason').count()) > 0, said: await dlgText(page) };
}
async function confirmed(page, opener, ok) {
  await btn(page, opener);
  await btn(page, ok, dlg(page));
  return dlgText(page);
}
const question = (page, code) => page.locator('.mx-name-answerList li').filter({ hasText: code + ',' }).first();
async function answer(page, code, value) { await btn(page, value, question(page, code)); }
async function remark(page, code, text) {
  await question(page, code).locator('textarea').fill(text); await page.keyboard.press('Tab'); await wait(page);
}
const CODES = ['Q1', 'Q2', 'Q3', 'Q4', 'Q5', 'Q6', 'Q7', 'Q8'];
async function answerAll(page, nc = [], na = []) {
  for (const c of CODES) {
    const v = nc.includes(c) ? 'Non-compliant' : na.includes(c) ? 'Not applicable' : 'Compliant';
    await answer(page, c, v);
    if (v === 'Non-compliant') await remark(page, c, 'Seen during the visit ' + c);
  }
}
async function submit(page) { const said = await confirmed(page, 'Submit inspection', 'Submit'); await closeAll(page); return said; }
const scores = t => ({
  checklist: (/Checklist score \| ([\d.]+)/.exec(t) || [])[1], final: (/Final score \| ([\d.]+)/.exec(t) || [])[1],
  rating: (/\| Rating \| ([ABCD])(?= \||$)/.exec(t) || [])[1],
});
const wantScore = (t, final, rating) => {
  const s = scores(t);
  return (s.final === final && s.checklist === final && s.rating === rating && /Submitted/.test(t)) || `expected Submitted ${final} ${rating}, seen ${JSON.stringify(s)}: ${t.slice(0, 120)}`;
};
const addMonths = (d, n) => {
  const last = new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth() + n + 1, 0)).getUTCDate();
  return new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth() + n, Math.min(d.getUTCDate(), last)));
};
const nextSaturday = () => add(today(), ((6 - today().getUTCDay() + 7) % 7) || 7);
const all = (...checks) => { for (const [ok, msg] of checks) if (!ok) return msg; return true; };

module.exports = (T) => {

  T['T-401'] = async () => {
    await fresh();
    const s = await userOf('lead.amara'); const p = s.page;
    const run = (n, f) => L.step('T-401', 'plan an inspection', n, p, f);
    for (const [name, date, re] of [['yesterday refused', add(today(), -1), /before today|past/i], ['today+61 refused', add(today(), 61), /60/], ['next Saturday refused', nextSaturday(), /working day|weekend/i]]) {
      await run(name, async () => {
        const r = await plan(p, { est: 'E-003', date, insp: 'Ravi' });
        await closeAll(p);
        const n = (await rows(p)).filter(x => x.includes('I-0011')).length;
        return all([r.refused && re.test(r.said), `not refused with a message: ${r.said.slice(0, 200)}`], [r.typed === show(date), 'typed date lost: ' + r.typed], [n === 0, 'an inspection was saved']);
      });
    }
    await run('plan E-003 today with ravi', async () => {
      const r = await plan(p, { est: 'E-003', date: today(), insp: 'Ravi' });
      await closeAll(p);
      const x = await row(p, 'I-0011');
      return all([!r.refused, 'refused: ' + r.said], [/Mill Lane Bakery/.test(x) && /Routine/.test(x) && /Planned/.test(x) && x.includes(show(today())) && /Ravi Castellan/.test(x), 'row I-0011: ' + x]);
    });
    await run('second plan for E-003 refused', async () => {
      const r = await plan(p, { est: 'E-003', date: W(3), insp: '' });
      await closeAll(p);
      const n = (await rows(p)).filter(x => x.includes('Mill Lane') && /Planned/.test(x)).length;
      return all([r.refused && /open inspection|already/i.test(r.said), 'not refused: ' + r.said.slice(0, 200)], [n === 1, n + ' planned rows for E-003']);
    });
    await L.logout(s);
    const a = await userOf('auditor.selma');
    await L.step('T-401', 'plan an inspection', 'one Planned audit line naming the inspector', a.page, async () => {
      const l = await auditLines(a.page, 'I-0011');
      return (l.length === 1 && /Planned/.test(l[0]) && /Ravi Castellan/.test(l[0])) || 'audit lines: ' + JSON.stringify(l);
    });
    await L.logout(a);
  };

  T['T-402'] = async () => {
    await fresh();
    const s = await userOf('lead.amara'); const p = s.page;
    const run = (n, f) => L.step('T-402', 'who can be assigned', n, p, f);
    await run('I-0005: ravi refused (rotation)', async () => {
      const r = await assign(p, 'I-0005', 'Ravi'); await closeAll(p);
      const x = await row(p, 'I-0005');
      return all([r.refused && /last two|somebody else|rotation/i.test(r.said), 'not refused: ' + r.said], [!/Ravi/.test(x), 'ravi saved: ' + x]);
    });
    // BR-52: not offering him and refusing him on Save are equally right
    await run('I-0005: tomas (South) not offered or refused', async () => {
      await open(p, 'I-0005'); await btn(p, 'Assign inspector');
      await p.locator('.modal-dialog:visible .mx-name-pickInspector input').first().click(); await p.waitForTimeout(700);
      const opts = await p.locator('[role=option]:visible').allInnerTexts();
      await p.keyboard.press('Escape'); await closeAll(p);
      if (!opts.some(o => /Elke/.test(o))) return 'elke not offered: ' + opts.join(', ');
      if (!opts.some(o => /Tomas/.test(o))) return true;
      const r = await assign(p, 'I-0005', 'Tomas'); await closeAll(p);
      return all([r.refused && /district/i.test(r.said), 'not refused: ' + r.said], [!/Tomas/.test(await row(p, 'I-0005')), 'tomas saved']);
    });
    await run('I-0005: elke accepted', async () => {
      const r = await assign(p, 'I-0005', 'Elke'); await closeAll(p);
      const x = await row(p, 'I-0005');
      return all([!r.refused, 'refused: ' + r.said], [/Elke Brandvold/.test(x), 'row: ' + x]);
    });
    await run('E-003: elke refused (rotation)', async () => {
      const r = await plan(p, { est: 'E-003', date: W(5), insp: 'Elke' }); await closeAll(p);
      return all([r.refused && /last two|somebody else|rotation/i.test(r.said), 'not refused: ' + r.said.slice(0, 200)], [!(await row(p, 'I-0011')), 'saved']);
    });
    await run('E-001: elke refused (conflict)', async () => {
      const r = await assign(p, 'I-0006', 'Elke'); await closeAll(p);
      const x = await row(p, 'I-0006');
      // BR-06: an inspector with a conflict cannot be chosen; a refusal message is what the app may answer
      return all([r.refused && /conflict/i.test(r.said), 'not refused: ' + r.said], [/Ravi/.test(x), 'row: ' + x]);
    });
    await run('add E-008 and E-009', async () => {
      for (const n of ['E-008', 'E-009']) {
        await L.goto(p, 'establishments'); await btn(p, 'Add establishment');
        await fill(p, 'inName', 'Journey Place ' + n); await fill(p, 'inAddress', '2 Test Street, Harrowmere');
        await L.pickCombo(p, 'inKind', 'Shop'); await L.pickCombo(p, 'inRiskClass', 'Low'); await L.pickCombo(p, 'inSizeClass', 'Small');
        await p.waitForTimeout(400); await btn(p, 'Save', dlg(p)); await closeAll(p);
      }
      await L.goto(p, 'establishments'); const t = await body(p);
      return (t.includes('E-008') && t.includes('E-009')) || 'not listed: ' + t.slice(0, 300);
    });
    await run('workload: three with ravi on W+5', async () => {
      for (const est of ['E-003', 'E-007', 'E-008']) {
        const r = await plan(p, { est, date: W(5), insp: 'Ravi' }); await closeAll(p);
        if (r.refused) return est + ' refused: ' + r.said;
      }
      const n = (await rows(p)).filter(x => x.includes(show(W(5))) && /Ravi/.test(x)).length;
      return n === 3 || n + ' rows for ravi on W+5';
    });
    await run('workload: fourth refused', async () => {
      const r = await plan(p, { est: 'E-009', date: W(5), insp: 'Ravi' }); await closeAll(p);
      const n = (await rows(p)).filter(x => x.includes(show(W(5))) && /Ravi/.test(x)).length;
      return all([r.refused && /three/i.test(r.said), 'not refused: ' + r.said.slice(0, 200)], [n === 3, n + ' rows']);
    });
    await L.logout(s);
  };

  T['T-404'] = async () => {
    await fresh();
    let s = await userOf('lead.amara'); let p = s.page;
    const run = (n, f) => L.step('T-404', 'reschedule and cancel', n, p, f);
    await run('reschedule I-0005 to W+6', async () => {
      await open(p, 'I-0005'); await btn(p, 'Change date');
      await fill(p, 'inPlannedDate', show(W(6))); await btn(p, 'Save', dlg(p)); await closeAll(p);
      await open(p, 'I-0005'); const t = await body(p);
      return t.includes('Planned date | ' + show(W(6))) || t.slice(0, 500);
    });
    await run('cancel without reason refused', async () => {
      await open(p, 'I-0005');
      const r = await reason(p, 'Cancel inspection', 'Cancel inspection', '   '); await closeAll(p);
      await open(p, 'I-0005'); const t = await body(p);
      return all([r.refused && /reason/i.test(r.said.replace('Give a reason', '').replace('Reason *', '')), 'not refused: ' + r.said], [!/Cancelled/.test(t), 'cancelled anyway']);
    });
    await run('amara cancels I-0005: no further action', async () => {
      await open(p, 'I-0005');
      const r = await reason(p, 'Cancel inspection', 'Cancel inspection', 'Owner closed for works'); await closeAll(p);
      await open(p, 'I-0005'); const t = await body(p);
      const offered = [];
      for (const b of ['Change date', 'Cancel inspection', 'Assign inspector', 'Approve', 'Return']) if (await has(p, b)) offered.push(b);
      return all([!r.refused, r.said], [/Cancelled/.test(t), t.slice(0, 200)], [!offered.length, 'still offered: ' + offered]);
    });
    await run('new plan for E-002 accepted', async () => {
      const r = await plan(p, { est: 'E-002', date: W(3), insp: '' }); await closeAll(p);
      const x = await row(p, 'I-0011');
      return all([!r.refused, 'refused: ' + r.said], [/Harbour Fish Market/.test(x) && /Planned/.test(x), 'row: ' + x]);
    });
    await L.logout(s);
    s = await userOf('auditor.selma'); p = s.page;
    await run('audit: Rescheduled and Cancelled lines', async () => {
      const l = await auditLines(p, 'I-0005');
      return (l.some(x => /Rescheduled/.test(x)) && l.filter(x => /Cancelled/.test(x)).length === 1) || JSON.stringify(l);
    });
    await L.logout(s);
    s = await userOf('lead.celia'); p = s.page;
    await run('celia cancels I-0008', async () => {
      await open(p, 'I-0008');
      const r = await reason(p, 'Cancel inspection', 'Cancel inspection', 'Kitchen closed'); await closeAll(p);
      await open(p, 'I-0008'); const t = await body(p);
      return all([!r.refused, r.said], [/Cancelled/.test(t) && !(await has(p, 'Cancel inspection')), t.slice(0, 200)]);
    });
    await run('S-0002 stays Sent (data)', async () => {
      const q = query("//Laboratory.Sample[SampleNumber='S-0002']");
      return (/\bSent\b/.test(q) && !/Cancelled/.test(q)) || q.slice(0, 250);
    });
    await run('S-0002 shown as Sent on I-0008 (needs Laboratory screens)', async () => {
      await open(p, 'I-0008'); const t = await body(p);
      return /S-0002[^]*Sent/.test(t) || 'sample not on the inspection page';
    });
    await L.logout(s);
  };

  T['T-405'] = async () => {
    await fresh();
    let s = await userOf('inspector.ravi', 768); let p = s.page;
    const run = (n, f) => L.step('T-405', 'start and save answers', n, p, f);
    await run('start I-0006 on a 768 px tablet', async () => {
      await open(p, 'I-0006'); await btn(p, 'Start inspection'); await closeAll(p);
      await open(p, 'I-0006'); const t = await body(p);
      const n = await p.locator('.mx-name-answerList li').count();
      return all([/In progress/.test(t), t.slice(0, 200)], [t.includes('Inspection date | ' + show(today())), 'inspection date: ' + (/Inspection date \| [^|]+/.exec(t) || [])[0]],
        [/Checklist version \| 2\b/.test(t), 'version'], [n === 8, n + ' questions']);
    });
    await run('save 3 answers, sign in again: kept', async () => {
      await answer(p, 'Q1', 'Compliant'); await answer(p, 'Q2', 'Non-compliant'); await remark(p, 'Q2', 'Kept remark'); await answer(p, 'Q3', 'Not applicable');
      await L.logout(s);
      s = await userOf('inspector.ravi', 768); p = s.page;
      await open(p, 'I-0006');
      const sel = [];
      for (const [c, v] of [['Q1', 'Compliant'], ['Q2', 'Non-compliant'], ['Q3', 'Not applicable']]) {
        const cls = await question(p, c).getByRole('button', { name: v, exact: true }).getAttribute('class');
        if (!/sel-/.test(cls)) sel.push(c);
      }
      const rem = await question(p, 'Q2').locator('textarea').inputValue();
      const t = await body(p);
      return all([!sel.length, 'not selected after sign-in: ' + sel], [rem === 'Kept remark', 'remark: ' + rem], [/3 of 8 answered/.test(t), 'progress missing']);
    });
    await L.logout(s);
    s = await userOf('auditor.selma'); p = s.page;
    await run('answers write no audit line', async () => {
      const l = await auditLines(p, 'I-0006');
      return (l.length === 1 && /Started/.test(l[0])) || JSON.stringify(l);
    });
    await L.logout(s);
    s = await userOf('lead.amara'); p = s.page;
    await run('amara assigns elke to I-0005 (W+3)', async () => {
      const r = await assign(p, 'I-0005', 'Elke'); await closeAll(p);
      return !r.refused || r.said;
    });
    await L.logout(s);
    s = await userOf('inspector.elke', 768); p = s.page;
    await run('elke: no start before the planned date', async () => {
      await open(p, 'I-0005'); const t = await body(p);
      return all([/E-002/.test(t), t.slice(0, 200)], [!(await has(p, 'Start inspection')), 'Start offered before the planned date']);
    });
    await L.logout(s);
  };

  T['T-406'] = async () => {
    await fresh();
    const s = await userOf('inspector.ravi'); const p = s.page;
    const run = (n, f) => L.step('T-406', 'submit refusals', n, p, f);
    const stillOpen = async () => { await open(p, 'I-0006'); return /In progress/.test(await body(p)); };
    await run('one unanswered: refused', async () => {
      await open(p, 'I-0006'); await btn(p, 'Start inspection'); await closeAll(p); await open(p, 'I-0006');
      for (const c of CODES.slice(0, 7)) await answer(p, c, 'Compliant');
      const said = await submit(p);
      return all([/no answer/i.test(said), 'said: ' + said], [await stillOpen(), 'submitted']);
    });
    await run('Q1 NC with spaces-only remark: refused, typed remark stays', async () => {
      await answer(p, 'Q8', 'Compliant');
      await answer(p, 'Q3', 'Non-compliant'); await remark(p, 'Q3', 'Soap is missing');
      await answer(p, 'Q1', 'Non-compliant'); await remark(p, 'Q1', '   ');
      const said = await submit(p);
      const kept = await question(p, 'Q3').locator('textarea').inputValue();
      return all([/remark/i.test(said), 'said: ' + said], [kept === 'Soap is missing', 'Q3 remark: ' + kept], [await stillOpen(), 'submitted']);
    });
    await run('all Not applicable: refused', async () => {
      for (const c of CODES) await answer(p, c, 'Not applicable');
      const said = await submit(p);
      return all([/at least one|not applicable/i.test(said), 'said: ' + said], [await stillOpen(), 'submitted']);
    });
    await run('then submit works', async () => {
      await answerAll(p);
      await submit(p); await open(p, 'I-0006'); const t = await body(p);
      return (/Submitted/.test(t) && !(await has(p, 'Submit inspection'))) || t.slice(0, 200);
    });
    await L.logout(s);
  };

  T['T-407'] = async () => {
    for (const [name, nc, na, final, rating] of [['all Compliant 100.0 A', [], [], '100.0', 'A'], ['Q3+Q4 NC 75.9 B', ['Q3', 'Q4'], [], '75.9', 'B'],
      ['Q1 NC 75.9 C (critical cap)', ['Q1'], [], '75.9', 'C'], ['Q3,Q7 NA, Q6 NC 92.6 A', ['Q6'], ['Q3', 'Q7'], '92.6', 'A']]) {
      await fresh();
      const s = await userOf('inspector.ravi'); const p = s.page;
      await L.step('T-407', 'score examples', name, p, async () => {
        await open(p, 'I-0006'); await btn(p, 'Start inspection'); await closeAll(p); await open(p, 'I-0006');
        await answerAll(p, nc, na);
        const said = await submit(p); await open(p, 'I-0006');
        const r = wantScore(await body(p), final, rating);
        return r === true ? true : r + ' ' + said;
      });
      await L.logout(s);
    }
  };

  // One sample with result FAIL: the laboratory mock (port 9090) gives the result, the control call is made by this test only.
  T['T-408'] = async () => {
    await fresh();
    const s = await userOf('inspector.ravi'); const p = s.page;
    await L.step('T-408', 'score with a failed sample', '89.6 minus 10 is 79.6, rating C', p, async () => {
      await open(p, 'I-0006'); await btn(p, 'Start inspection'); await closeAll(p); await open(p, 'I-0006');
      await answerAll(p, ['Q6'], ['Q3', 'Q4', 'Q5', 'Q7']);
      await btn(p, 'Take sample'); await h.fillField(p, 'ProductName', 'Cold soup'); await h.dlg(p).getByText('LISTERIA').click(); await h.save(p);
      await open(p, 'I-0006'); await p.locator('.mx-name-openSample').first().click(); await L.settle(p, 1200);
      await btn(p, 'Hand in'); await L.settle(p, 1500);
      const r = await fetch('http://127.0.0.1:9090/control/complete', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ sampleNumber: 'S-0003', result: 'FAIL' }) });
      if (!r.ok) return 'the mock did not complete S-0003: ' + r.status;
      await btn(p, 'Synchronise with laboratory'); await L.settle(p, 1500); await closeAll(p); await open(p, 'I-0006');
      const said = await submit(p); await open(p, 'I-0006');
      const s = scores(await body(p)); return (s.checklist === '89.6' && s.final === '79.6' && s.rating === 'C') || JSON.stringify(s) + ' ' + said;
    });
    await L.logout(s);
  };

  T['T-409'] = async () => {
    await fresh();
    let s = await userOf('lead.celia'); let p = s.page;
    const run = (n, f) => L.step('T-409', 'return and resubmit', n, p, f);
    await run('return without reason refused', async () => {
      await open(p, 'I-0007');
      const r = await reason(p, 'Return', 'Return to inspector', '  '); await closeAll(p);
      await open(p, 'I-0007'); const t = await body(p);
      return all([r.refused && /reason/i.test(r.said.replace('Give a reason', '').replace('Reason *', '')), 'not refused: ' + r.said], [/Submitted/.test(t), t.slice(0, 200)]);
    });
    await run('return with reason: In progress, scores emptied, answers kept', async () => {
      await open(p, 'I-0007');
      const r = await reason(p, 'Return', 'Return to inspector', 'Check pest control again'); await closeAll(p);
      await open(p, 'I-0007'); const t = await body(p); const sc = scores(t);
      return all([!r.refused, r.said], [/In progress/.test(t), t.slice(0, 200)], [!sc.final && !sc.checklist && !sc.rating, 'still shown: ' + JSON.stringify(sc)],
        [/Q5,[^]*?Non-compliant[^]*?Remark: Seen during the visit/.test(t), 'Q5 answer lost']);
    });
    await L.logout(s);
    s = await userOf('inspector.tomas', 768); p = s.page;
    await run('tomas fixes Q5 and resubmits: 100.0 A', async () => {
      await open(p, 'I-0007'); await answer(p, 'Q5', 'Compliant');
      const said = await submit(p); await open(p, 'I-0007');
      const r = wantScore(await body(p), '100.0', 'A');
      return r === true ? true : r + ' ' + said;
    });
    await L.logout(s);
  };

  T['T-410'] = async () => {
    await fresh();
    const s = await userOf('lead.celia'); const p = s.page;
    const run = (n, f) => L.step('T-410', 'approve with one Major', n, p, f);
    await run('approve I-0007', async () => {
      await open(p, 'I-0007');
      await confirmed(p, 'Approve', 'Approve'); await closeAll(p);
      await open(p, 'I-0007'); const t = await body(p);
      return all([/Approved/.test(t) && scores(t).rating === 'B', t.slice(0, 200)], [t.includes('Approval date | ' + show(today())), 'approval date']);
    });
    await run('one Major action A-0011, deadline 10 working days', async () => {
      await open(p, 'I-0007'); const t = await body(p);
      const n = await p.locator('.mx-name-actionList li').count();
      const card = n ? flat(await p.locator('.mx-name-actionList li').first().innerText()) : '';
      return all([n === 1, n + ' actions'], [/A-0011 Pest control is recorded/.test(card) && /Major/.test(card) && /Open/.test(card), card], [card.includes('Deadline ' + show(W(10))), `want ${show(W(10))}: ${card}`]);
    });
    await run('E-004 rating B, next due = inspection date + 6 months', async () => {
      await openEstab(p, 'E-004'); const t = await body(p);
      const due = show(moveTo(addMonths(add(today(), -1), 6)));
      return all([/Rating \| B\b/i.test(t), 'rating: ' + t.slice(0, 300)], [t.includes(due), `want next due ${due}: ${t.slice(0, 300)}`]);
    });
    await run('no follow-up planned', async () => {
      const r = await rows(p);
      return !r.some(x => /I-0011/.test(x)) || 'new inspection: ' + r.find(x => /I-0011/.test(x));
    });
    await L.logout(s);
  };

  T['T-411'] = async () => {
    for (const [part, nc] of [['Critical', ['Q1']], ['clean', []]]) {
      await fresh();
      let s = await userOf('inspector.ravi'); let p = s.page;
      const run = (n, f) => L.step('T-411', part === 'Critical' ? 'approve with a Critical' : 'approve all Compliant', n, p, f);
      await run(part + ': ravi carries out and submits I-0006', async () => {
        await open(p, 'I-0006'); await btn(p, 'Start inspection'); await closeAll(p); await open(p, 'I-0006');
        await answerAll(p, nc); await submit(p); await open(p, 'I-0006');
        return /Submitted/.test(await body(p)) || 'not submitted';
      });
      await L.logout(s);
      s = await userOf('lead.amara'); p = s.page;
      if (part === 'Critical') {
        await run('approved, rating C', async () => {
          await open(p, 'I-0006'); await confirmed(p, 'Approve', 'Approve'); await closeAll(p);
          await open(p, 'I-0006'); const t = await body(p);
          return (/Approved/.test(t) && scores(t).rating === 'C') || t.slice(0, 200) + JSON.stringify(scores(t));
        });
        await run('Critical action due in 2 working days', async () => {
          await open(p, 'I-0006');
          const c = (await p.locator('.mx-name-actionList li').allInnerTexts()).map(flat);
          return (c.length === 1 && /Critical/.test(c[0]) && c[0].includes('Deadline ' + show(W(2)))) || `want ${show(W(2))}: ${JSON.stringify(c)}`;
        });
        await run('Follow-up planned T+14 moved to a working day, no inspector', async () => {
          const x = await row(p, 'I-0011'); const day = show(moveTo(add(today(), 14)));
          return (/Golden Ladle/.test(x) && /Follow-up/.test(x) && /Planned/.test(x) && x.includes(day) && !/Ravi|Elke/.test(x)) || `want ${day}: ${x}`;
        });
        await run('E-001 next due + 3 months', async () => {
          await openEstab(p, 'E-001'); const t = await body(p); const due = show(moveTo(addMonths(today(), 3)));
          return (/Rating \| C\b/i.test(t) && t.includes(due)) || `want C, ${due}: ${t.slice(0, 300)}`;
        });
      } else {
        await run('all Compliant: straight to Closed, A', async () => {
          await open(p, 'I-0006'); await confirmed(p, 'Approve', 'Approve'); await closeAll(p);
          await open(p, 'I-0006'); const t = await body(p);
          const n = await p.locator('.mx-name-actionList li').filter({ hasText: /A-\d{4}/ }).count();   // an empty list view has a placeholder item
          return (/Closed/.test(t) && scores(t).rating === 'A' && n === 0 && !(await row(p, 'I-0011'))) || `${n} actions; ${t.slice(0, 200)}`;
        });
        await run('E-001 next due + 12 months', async () => {
          await openEstab(p, 'E-001'); const t = await body(p); const due = show(moveTo(addMonths(today(), 12)));
          return (/Rating \| A\b/i.test(t) && t.includes(due)) || `want A, ${due}: ${t.slice(0, 300)}`;
        });
      }
      await L.logout(s);
    }
  };

  const state = async page => (await body(page));
  async function reportDone(page, num, note) {
    await openAction(page, num); await btn(page, 'Report as done');
    if (note !== undefined) await fill(page, 'inNote', note);
    await btn(page, 'Report as done', dlg(page));
    return { refused: (await page.locator('.modal-dialog:visible .mx-name-inNote').count()) > 0, said: await dlgText(page) };
  }
  const actionState = async (page, num) => {
    await openAction(page, num);
    return flat(await page.locator('.region-content .mx-name-dvHead').first().innerText());
  };

  T['T-412'] = async () => {
    await fresh();
    let s = await userOf('contact.petra'); let p = s.page;
    const run = (n, f) => L.step('T-412', 'report, verify, close', n, p, f);
    await run('report without note refused', async () => {
      const r = await reportDone(p, 'A-0002', '  '); await closeAll(p);
      const st = await actionState(p, 'A-0002');
      return (r.refused && /Overdue/.test(st)) || `refused=${r.refused} ${r.said} state ${st}`;
    });
    await run('petra reports A-0002, A-0003, A-0005', async () => {
      for (const n of ['A-0002', 'A-0003', 'A-0005']) {
        const r = await reportDone(p, n, 'Fixed ' + n); await closeAll(p);
        const st = await actionState(p, n);
        if (r.refused || !/Reported/.test(st)) return `${n}: ${r.said} / ${st}`;
      }
      return true;
    });
    await run('A-0003 request is Lapsed', async () => {
      await openAction(p, 'A-0003'); const t = await state(p);
      return /Request state \| Lapsed/i.test(t) || t.slice(-300);
    });
    await L.logout(s);
    s = await userOf('inspector.ravi'); p = s.page;
    await run('after three verifications I-0004 stays Approved', async () => {
      for (const n of ['A-0002', 'A-0003', 'A-0005']) {
        await openAction(p, n); await confirmed(p, 'Verify', 'Verify'); await closeAll(p);
        const st = await actionState(p, n);
        if (!/Verified/.test(st)) return n + ': ' + st;
      }
      const x = await row(p, 'I-0004');
      return (/Approved/.test(x) && !/Closed/.test(x)) || 'row: ' + x;
    });
    await run('fourth verification closes I-0004', async () => {
      await openAction(p, 'A-0004'); await confirmed(p, 'Verify', 'Verify'); await closeAll(p);
      const x = await row(p, 'I-0004');
      return /Closed/.test(x) || 'row: ' + x;
    });
    await L.logout(s);
  };

  T['T-413'] = async () => {
    await fresh();
    let s = await userOf('lead.amara'); let p = s.page;
    const run = (n, f) => L.step('T-413', 'reject a report', n, p, f);
    await run('reject A-0004 without reason refused', async () => {
      await openAction(p, 'A-0004');
      const r = await reason(p, 'Reject', 'Reject report', '  '); await closeAll(p);
      const st = await actionState(p, 'A-0004');
      return (r.refused && /Reported/.test(st)) || `refused=${r.refused} ${r.said} ${st}`;
    });
    await run('with reason: Open', async () => {
      await openAction(p, 'A-0004');
      const r = await reason(p, 'Reject', 'Reject report', 'Surfaces still dirty'); await closeAll(p);
      const st = await actionState(p, 'A-0004'); const t = await body(p);
      return (!r.refused && /Open/.test(st) && !/Overdue/.test(st) && t.includes('Surfaces still dirty')) || `${r.said} ${st}`;
    });
    await run('Verified action A-0001 offers nothing (lead)', async () => {
      await openAction(p, 'A-0001'); const offered = [];
      for (const b of ['Report as done', 'Ask for more time', 'Verify', 'Reject', 'Grant more time', 'Refuse']) if (await has(p, b)) offered.push(b);
      return (/Verified/.test(await body(p)) && !offered.length) || 'offered: ' + offered;
    });
    await L.logout(s);
    s = await userOf('contact.petra'); p = s.page;
    await run('petra reports A-0010', async () => {
      const r = await reportDone(p, 'A-0010', 'Done now'); await closeAll(p);
      const st = await actionState(p, 'A-0010');
      return (!r.refused && /Reported/.test(st)) || `${r.said} ${st}`;
    });
    await run('Verified action A-0001 offers nothing (contact)', async () => {
      await openAction(p, 'A-0001');
      return (!(await has(p, 'Report as done')) && !(await has(p, 'Ask for more time'))) || 'contact is offered an event';
    });
    await L.logout(s);
    s = await userOf('inspector.tomas'); p = s.page;
    await run('tomas rejects the late A-0010: Overdue', async () => {
      await openAction(p, 'A-0010');
      const r = await reason(p, 'Reject', 'Reject report', 'Not done'); await closeAll(p);
      const st = await actionState(p, 'A-0010');
      return (!r.refused && /Overdue/.test(st)) || `${r.said} ${st}`;
    });
    await L.logout(s);
  };

  async function askTime(page, num, date, why) {
    await openAction(page, num); await btn(page, 'Ask for more time');
    await fill(page, 'inRequestedDeadline', show(date)); await fill(page, 'inReason', why);
    await btn(page, 'Ask for more time', dlg(page));
    return { refused: (await page.locator('.modal-dialog:visible .mx-name-inRequestedDeadline').count()) > 0, said: await dlgText(page) };
  }

  T['T-414'] = async () => {
    await fresh();
    let s = await userOf('contact.petra', 390); let p = s.page;
    const run = (n, f) => L.step('T-414', 'ask for and decide on more time', n, p, f);
    await run('A-0005: W+16 refused', async () => {
      const r = await askTime(p, 'A-0005', W(16), 'Labels on order'); await closeAll(p);
      await openAction(p, 'A-0005'); const t = await body(p);
      return (r.refused && /not later than|at most|10 working/i.test(r.said) && !/Request state/.test(t)) || `refused=${r.refused} ${r.said}`;
    });
    await run('A-0005: W+15 accepted', async () => {
      const r = await askTime(p, 'A-0005', W(15), 'Labels on order'); await closeAll(p);
      await openAction(p, 'A-0005'); const t = await body(p);
      return (!r.refused && /Request state \| Pending/i.test(t) && t.includes(show(W(15)))) || `${r.said} ${t.slice(-250)}`;
    });
    await run('A-0005: no second request', async () => {
      await openAction(p, 'A-0005');
      return !(await has(p, 'Ask for more time')) || 'a second request is offered';
    });
    await run('A-0002 (Critical) and A-0003 (asked) offer none', async () => {
      const bad = [];
      for (const n of ['A-0002', 'A-0003']) { await openAction(p, n); if (await has(p, 'Ask for more time')) bad.push(n); }
      return !bad.length || 'offered on ' + bad;
    });
    await L.logout(s);
    s = await userOf('lead.amara'); p = s.page;
    await run('refuse A-0005 without reason refused', async () => {
      await openAction(p, 'A-0005');
      const r = await reason(p, 'Refuse', 'Refuse more time', '  '); await closeAll(p);
      await openAction(p, 'A-0005'); const t = await body(p);
      return (r.refused && /Request state \| Pending/i.test(t)) || `refused=${r.refused} ${r.said}`;
    });
    await run('grant A-0003: deadline W+4', async () => {
      await openAction(p, 'A-0003'); await confirmed(p, 'Grant more time', 'Grant'); await closeAll(p);
      await openAction(p, 'A-0003'); const t = await body(p);
      return (t.includes('Deadline | ' + show(W(4))) && /Request state \| Granted/i.test(t)) || t.slice(0, 700);
    });
    await L.logout(s);
    s = await userOf('auditor.selma'); p = s.page;
    await run('two audit lines for the grant', async () => {
      const l = await auditLines(p, 'A-0003');
      const g = l.filter(x => /Granted|Extension granted/i.test(x));
      return g.length === 2 || JSON.stringify(l);
    });
    await L.logout(s);
  };

  T['T-415'] = async () => {
    await fresh();
    let s = await userOf('contact.petra', 390); let p = s.page;
    const run = (n, f) => L.step('T-415', 'contact sees only the own', n, p, f);
    const NAMES = /Ravi|Castellan|Elke|Brandvold|Tomas|Iriarte|Yuna|Amara|Quist|Celia|Marchetti|Dario|Penhale|Bjorn|Fenna|Hugo|inspector\.|lead\./;
    const mine = async () => { await L.goto(p, 'my-establishments'); return body(p); };
    const uniqSorted = (t, re) => [...new Set(t.match(re) || [])].sort().join(' ');
    let petra = '';
    await run('petra: establishments and inspections', async () => {
      petra = await mine();
      const e = uniqSorted(petra, /E-\d{3}/g); const i = uniqSorted(petra, /I-\d{4}/g);
      return (e === 'E-002 E-003 E-006' && i === 'I-0001 I-0002 I-0003 I-0004 I-0010') || `${e} / ${i}`;
    });
    await run('petra: no sample, no approver or inspector name, result pages too', async () => {
      const seen = [petra];
      await mine();
      const n = await p.locator('.mx-name-openResult').count();
      for (let k = 0; k < n; k++) {
        await mine(); await p.locator('.mx-name-openResult').nth(k).click(); await wait(p); seen.push(await body(p));
      }
      const t = seen.join(' | ');
      return (n === 5 && !NAMES.test(t) && !/S-\d{4}|sample/i.test(t)) || `${n} results; ${(NAMES.exec(t) || /S-\d{4}|sample/i.exec(t) || [])[0]}`;
    });
    await run('petra: inspection pages of others are closed to her', async () => {
      await L.goto(p, 'inspections'); const t = await p.locator('body').innerText();
      return !/I-0005|I-0007/.test(t) || 'inspection list visible: ' + t.slice(0, 200);
    });
    await L.logout(s);
    s = await userOf('contact.oliver', 390); p = s.page;
    await run('oliver: E-001 and E-004, not I-0007', async () => {
      const t = await mine(); const e = uniqSorted(t, /E-\d{3}/g);
      return (e === 'E-001 E-004' && !/I-0007|I-0006/.test(t) && !/P-000/.test(t)) || `${e}: ${t.slice(0, 300)}`;
    });
    await L.logout(s);
    s = await userOf('contact.quinn', 390); p = s.page;
    await run('quinn: empty text', async () => {
      const t = await mine();
      return (/No establishment is linked/i.test(t) && !/E-\d{3}|I-\d{4}|A-\d{4}/.test(t)) || t.slice(0, 300);
    });
    await L.logout(s);
    s = await userOf('contact.petra', 390); p = s.page;
    await run('petra: penalties P-0001 and P-0003, not P-0002 (needs Penalties)', async () => {
      const t = await mine(); const pen = uniqSorted(t, /P-\d{4}/g);
      return pen === 'P-0001 P-0003' || `penalties seen: "${pen}"`;
    });
    await L.logout(s);
  };
};
