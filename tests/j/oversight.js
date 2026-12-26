// Oversight: T-701..T-704 (UC-01, UC-23, UC-25; BR-06, BR-40..47). Expected values come from sources/SPEC.md and the demo data.
const fs = require('fs');
const H = require('../helpers.js');
const { L, fresh, query, T: today, add, W, isWork, moveTo, iso, show, text, dlg, clickBtn, fillField, save, msg, closeAll, gridRows, signIn, auditLines } = H;
const step = L.step;

const n = x => (query(x).match(/\(row /g) || []).length;
const all = (...checks) => { const bad = checks.filter(c => !c[0]).map(c => c[1]); return bad.length ? bad.join('; ') : true; };
const fact = (t, label) => { const m = t.split(' | '); const i = m.findIndex(x => x.toLowerCase() === label.toLowerCase()); return i < 0 ? '(none: ' + label + ')' : m[i + 1]; };
const setDate = async (p, name, value) => { const f = p.locator(`.mx-name-in${name} input`).first(); await f.fill(value); await f.press('Tab'); await p.waitForTimeout(400); };

// ---- daily processing
const runFor = async (p, d) => { await L.goto(p, 'daily-processing'); if (d) await setDate(p, 'ProcessingDate', show(d)); await clickBtn(p, 'Run daily processing'); await L.settle(p, 2000); };
const counts = async p => {
  const t = await text(p, '.mx-name-resultCard');
  return ['Actions became overdue', 'Extension requests lapsed', 'Penalties became late', 'Inspections planned'].map(l => fact(t, l)).join();
};
const snapshot = () => [n("//Inspections.CorrectiveAction[State='Overdue']"), n("//Inspections.ExtensionRequest[State='Lapsed']"), n("//Penalties.Penalty[State='Late']"), n('//Inspections.Inspection')].join();

// ---- dashboard: the value of the tile with this label, per group
const tiles = async (p, group, labels) => { const t = await text(p, '.mx-name-' + group); return labels.map(l => fact(t, l).replace(/,(?=\d{3})/g, '')); };
const dashboard = async p => ({
  state: (await tiles(p, 'stateFigures', ['Planned', 'In progress', 'Submitted', 'Approved', 'Closed', 'Cancelled'])).join(),
  ratings: (await tiles(p, 'ratingFigures', ['Rating A', 'Rating B', 'Rating C', 'Rating D', 'Not rated'])).join(),
  key: await tiles(p, 'keyFigures', ['Overdue actions', 'Average final score, last 90 days', 'Establishments past their due date', 'Samples waiting more than 5 days', 'Penalties to be paid (EUR)']),
});
const KEY = ['overdue', 'average', 'past due', 'waiting samples', 'amount due'];
const figures = (d, want) => all(...Object.entries(want).map(([k, v]) => { const got = k in d ? d[k] : d.key[KEY.indexOf(k)]; return [got === v, `${k} ${got}, expected ${v}`]; }));

// ---- CSV (BR-46, BR-47)
const HEADER = 'inspection_number,establishment_code,establishment_name,district,type,state,planned_date,inspection_date,inspector,final_score,rating,critical_count,overdue_actions';
function parse(s) {
  const rows = []; let row = [], v = '', q = false;
  for (let i = 0; i < s.length; i++) {
    const c = s[i];
    if (q) { if (c === '"') { if (s[i + 1] === '"') { v += '"'; i++; } else q = false; } else v += c; }
    else if (c === '"') q = true; else if (c === ',') { row.push(v); v = ''; }
    else if (c === '\n') { row.push(v); rows.push(row); row = []; v = ''; }
    else if (c !== '\r') v += c;
  }
  if (v !== '' || row.length) { row.push(v); rows.push(row); }
  return rows;
}
async function download(p, from, to) {
  await L.goto(p, 'export'); if (from) await setDate(p, 'FromDate', show(from)); if (to) await setDate(p, 'ToDate', show(to));
  const [d] = await Promise.all([p.waitForEvent('download', { timeout: 15000 }), p.getByRole('button', { name: 'Download CSV', exact: true }).click()]);
  const raw = fs.readFileSync(await d.path(), 'utf8').replace(/^\uFEFF/, '');
  const rows = parse(raw);
  return { raw, header: rows[0].join(), rows: rows.slice(1), numbers: rows.slice(1).map(r => r[0]).join(' ') };
}
function expectedRows() {
  const t = today(); let w0 = t; while (!isWork(w0)) w0 = add(w0, -1);
  const d = k => iso(add(t, k));
  const E2 = 'E-002,Harbour Fish Market,North', E3 = 'E-003,Mill Lane Bakery,North', E6 = 'E-006,Grand Regent Hotel,South';
  return [
    `I-0001,${E2},Routine,Closed,${d(-400)},${d(-400)},inspector.ravi,73.3,C,1,0`,
    `I-0002,${E3},Routine,Closed,${d(-300)},${d(-300)},inspector.elke,100.0,A,0,0`,
    `I-0003,${E3},Routine,Closed,${d(-120)},${d(-120)},inspector.elke,100.0,A,0,0`,
    `I-0004,${E2},Routine,Approved,${d(-20)},${d(-20)},inspector.ravi,45.8,D,1,1`,
    `I-0005,${E2},Follow-up,Planned,${iso(W(3, w0))},,,,,0,0`,
    `I-0006,E-001,Golden Ladle Bistro,North,Routine,Planned,${iso(w0)},,inspector.ravi,,,0,0`,
    `I-0007,E-004,Sunny Days Nursery Kitchen,South,Routine,Submitted,${d(-1)},${d(-1)},inspector.tomas,88.0,B,0,0`,
    `I-0008,${E6},Follow-up,In progress,${d(-7)},${d(-7)},inspector.tomas,,,0,0`,
    `I-0009,E-005,Station Kiosk,South,Routine,Approved,${d(-30)},${d(-30)},inspector.tomas,81.9,B,0,2`,
    `I-0010,${E6},Routine,Approved,${d(-60)},${d(-60)},inspector.tomas,39.8,D,2,3`,
  ];
}

module.exports = (T, TAGS) => {
  for (const id of ['T-701', 'T-702', 'T-704']) TAGS[id] = { serial: true };

  T['T-701'] = async () => {
    await fresh();
    const w = await signIn('admin.wanda', 'daily-processing'); const p = w.page;
    const run = (name, fn) => step('T-701', 'daily', name, p, fn);
    await run('the processing date is filled in with today at first', async () => {
      await L.goto(p, 'daily-processing'); const v = await p.locator('.mx-name-inProcessingDate input').inputValue(); return v === show(today()) || 'field holds "' + v + '"';
    });
    for (const [name, d] of [['T-1', add(today(), -1)], ['T+61', add(today(), 61)]]) {
      await run(name + ' refused, nothing changes', async () => {
        const before = snapshot(); await runFor(p, d); const m = await msg(p); const kept = await p.locator('.mx-name-inProcessingDate input').inputValue(); await closeAll(p);
        return all([/at most 60 days|today or a date/i.test(m), 'message "' + m + '"'], [snapshot() === before, `data ${before} -> ${snapshot()}`], [kept === show(d), 'typed date now ' + kept]);
      });
    }
    await run('run today: 1 overdue, 1 lapsed, 1 late, 1 planned', async () => {
      await runFor(p); const c = await counts(p); return c === '1,1,1,1' || 'result ' + c + ' ' + await msg(p);
    });
    await run('A-0003 Overdue, request Lapsed, P-0003 Late with surcharge 244, due 2681', async () => all(
      [n("//Inspections.CorrectiveAction[ActionNumber='A-0003' and State='Overdue']") === 1, 'A-0003 not Overdue'],
      [n("//Inspections.ExtensionRequest[State='Lapsed']") === 1, 'request not Lapsed'],
      [n("//Penalties.Penalty[PenaltyNumber='P-0003' and State='Late' and LateSurcharge=244 and AmountDue=2681]") === 1, 'P-0003: ' + query("//Penalties.Penalty[PenaltyNumber='P-0003']").slice(0, 300)]));
    const planned = () => query("//Inspections.Inspection[Inspections.Inspection_Establishment/Establishments.Establishment/Code='E-007']");
    await run('one Routine inspection for E-007 on T+10 moved to a working day, no inspector', async () => {
      const rows = planned(); await L.goto(p, 'daily-processing');
      const s = await signIn('lead.amara', 'inspections'); const g = (await gridRows(s.page, 'inspectionGrid')).filter(r => r.join(' ').includes('Corner Deli')); await L.logout(s);
      const d = show(moveTo(add(today(), 10)));
      return all([(rows.match(/\(row /g) || []).length === 1, 'inspections of E-007: ' + rows.slice(0, 300)], [g.length === 1 && g[0].includes(d) && g[0].includes('Routine') && g[0].includes('Planned'), `expected ${d}, grid ${JSON.stringify(g)}`]);
    });
    await run('a second run: 0, 0, 0, 0 and no second surcharge', async () => {
      const before = snapshot(); await runFor(p); const c = await counts(p);
      return all([c === '0,0,0,0', 'result ' + c], [snapshot() === before, `data ${before} -> ${snapshot()}`], [n("//Penalties.Penalty[PenaltyNumber='P-0003' and LateSurcharge=244 and AmountDue=2681]") === 1, 'P-0003 changed']);
    });
    await run('T+60 is accepted', async () => {
      await runFor(p, add(today(), 60)); const m = await msg(p); const c = await counts(p).catch(() => ''); await closeAll(p);
      return (/^\d+,\d+,\d+,\d+$/.test(c) && !/at most 60/i.test(m)) || `counts "${c}", message "${m}"`;
    });
    await L.logout(w);
  };

  T['T-702'] = async () => {
    await fresh();
    const run = (name, page, fn) => step('T-702', 'dashboard', name, page, fn);
    const s = await signIn('auditor.selma', 'dashboard'); const p = s.page;
    await run('auditor: states, key figures, ratings', p, async () => figures(await dashboard(p),
      { state: '2,1,1,3,3,0', ratings: '1,1,0,2,3', overdue: '6', average: '55.8', 'past due': '2', 'waiting samples': '1', 'amount due': '2437' }));
    await run('auditor filtered on South: average 60.9', p, async () => {
      await L.pickCombo(p, 'pickDistrict', 'South'); await L.settle(p, 2000);
      return figures(await dashboard(p), { average: '60.9', state: '0,1,1,2,0,0', ratings: '0,1,0,1,1', overdue: '5', 'past due': '1', 'amount due': '2437' });
    });
    await L.logout(s);
    const a = await signIn('lead.amara', 'dashboard');
    await run('lead.amara: average 45.8, overdue 1', a.page, async () => figures(await dashboard(a.page),
      { average: '45.8', overdue: '1', state: '2,0,0,1,3,0', ratings: '1,0,0,1,2', 'past due': '1', 'waiting samples': '0', 'amount due': '0' }));
    await L.logout(a);
    const b = await signIn('lead.bjorn', 'dashboard');
    await run('lead.bjorn (conflict on E-003): Closed 1, rating A 0', b.page, async () => figures(await dashboard(b.page),
      { state: '2,0,0,1,1,0', ratings: '0,0,0,1,2', average: '45.8', overdue: '1' }));
    await L.logout(b);
  };

  T['T-704'] = async () => {
    await fresh();
    const run = (name, page, fn) => step('T-704', 'export', name, page, fn);
    const s = await signIn('auditor.selma', 'export'); const p = s.page;
    await run('selma: header of 13 columns, 10 rows sorted, every value', p, async () => {
      const f = await download(p); const want = expectedRows(); const got = f.rows.map(r => r.join());
      const bad = want.map((w, i) => w === got[i] ? '' : `expected [${w}] got [${got[i]}]`).filter(Boolean);
      return all([f.header === HEADER, 'header ' + f.header], [got.length === 10, got.length + ' rows'], [bad.length === 0, bad.slice(0, 2).join(' ')]);
    });
    await run('from = to = T-20 gives I-0004 only', p, async () => {
      const d = add(today(), -20); const f = await download(p, d, d); return all([f.header === HEADER, 'header'], [f.numbers === 'I-0004', 'rows ' + f.numbers]);
    });
    await L.logout(s);
    for (const [user, want] of [['lead.amara', 'I-0001 I-0002 I-0003 I-0004 I-0005 I-0006'], ['lead.bjorn', 'I-0001 I-0004 I-0005 I-0006']]) {
      const u = await signIn(user, 'export');
      await run(`${user}: ${want.split(' ').length} rows`, u.page, async () => { const f = await download(u.page); return f.numbers === want || 'rows ' + f.numbers; });
      await L.logout(u);
    }
    // E-007 has no inspection in the demo data: daily processing plans one, then the lead renames the establishment
    const w = await signIn('admin.wanda', 'daily-processing'); await runFor(w.page); await L.logout(w);
    const a = await signIn('lead.amara', 'establishments'); const q = a.page; const name = '=Deli, "A"';
    await run('a name that starts with = and holds a comma and quotes is quoted and prefixed', q, async () => {
      await q.locator('.mx-name-establishmentGrid [role=row]').filter({ hasText: 'E-007' }).getByRole('button').first().click(); await L.settle(q, 1500);
      await clickBtn(q, 'Edit'); await fillField(q, 'Name', name); await save(q);
      if (n("//Establishments.Establishment[Code='E-007' and starts-with(Name,'=Deli')]") !== 1) return 'precondition: not renamed ' + await msg(q);
      const f = await download(q); const line = f.raw.split(/\r?\n/).find(l => l.includes('E-007')) || ''; const row = f.rows.find(r => r[1] === 'E-007') || [];
      return all([line.includes('"\'=Deli, ""A"""'), 'line ' + line], [row[2] === "'" + name, 'value ' + row[2]], [row.length === 13, row.length + ' columns']);
    });
    for (const sign of ['+', '-', '@']) {
      await run(`a name that starts with ${sign} gets a single quote`, q, async () => {
        await L.goto(q, 'establishments'); await q.locator('.mx-name-establishmentGrid [role=row]').filter({ hasText: 'E-007' }).getByRole('button').first().click(); await L.settle(q, 1500);
        await clickBtn(q, 'Edit'); await fillField(q, 'Name', sign + 'Deli'); await save(q); const m = await msg(q); await closeAll(q);
        const row = (await download(q)).rows.find(r => r[1] === 'E-007') || [];
        return row[2] === "'" + sign + 'Deli' || `value ${row[2]} ${m}`;
      });
    }
    await run('every download wrote one CSV exported audit line', null, async () => {
      const l = (await auditLines()).filter(x => x[4] === 'CSV exported'); const who = l.map(x => x[1]);
      return (who.filter(u => u === 'auditor.selma').length === 2 && who.filter(u => u === 'lead.bjorn').length === 1) || 'CSV exported lines: ' + who.join();
    });
    await L.logout(a);
  };
};
