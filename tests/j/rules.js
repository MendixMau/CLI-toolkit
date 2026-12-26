// Rules the other journeys leave out: T-814 (BR-02, BR-12, BR-19, BR-25/26, BR-33, BR-35/36, BR-40..43, BR-48, BR-50).
// Expected values come from sources/SPEC.md. Some steps move stored dates with OQL to reach a case the screens cannot make.
const H = require('../helpers.js');
const { L, mcp, fresh, query, T: today, add, W, iso, show, text, dlg, clickBtn, fillField, field, save, msg, closeAll, isOpen, gridRows, openRow, signIn, auditLines } = H;

const n = x => (query(x).match(/\(row /g) || []).length;
const all = (...checks) => { const bad = checks.filter(c => !c[0]).map(c => c[1]); return bad.length ? bad.join('; ') : true; };
const has = (p, name) => p.locator('.region-content').getByRole('button', { name, exact: true }).count();
const oql = s => { const r = mcp('apply', `(execute-app-oql! ${JSON.stringify(s)})`); if (/\berrors\b|\(error/.test(r)) throw new Error('oql failed: ' + r.slice(0, 400)); return r; };
const runFlow = f => mcp('apply', `(run-microflow! '${f})`);
const press = async (p, name) => { await clickBtn(p, name); await L.settle(p, 1200); };
const confirm = async p => { const b = p.locator('.modal-dialog:visible .btn-primary'); if (await b.count()) { await b.last().click(); await L.settle(p, 1500); } };
const openBy = async (p, route, cls, no) => { await L.goto(p, route); await p.locator('.mx-name-' + cls).filter({ hasText: no }).first().click(); await L.settle(p, 1500); };
const openInspection = (p, no) => openBy(p, 'inspections', 'openInspection', no);
const openAction = (p, no) => openBy(p, 'actions', 'openAction', no);
const openPenalty = (p, no) => openBy(p, 'penalties', 'openPenalty', no);
const setSettings = async values => {
  const s = await signIn('admin.wanda', 'administration'); const p = s.page; await clickBtn(p, 'Change settings');
  for (const [f, v] of Object.entries(values)) {
    if (f === 'AutoSync') { await dlg(p).locator('.mx-name-inAutoSync label').filter({ hasText: v ? /^\s*(Yes|On)\s*$/ : /^\s*(No|Off)\s*$/ }).first().click(); await p.waitForTimeout(400); }
    else await fillField(p, f, v);
  }
  await save(p); const m = await msg(p); const open = await isOpen(p); await closeAll(p); await L.logout(s);
  if (open) throw new Error('settings not saved: ' + m);
};
// plan / assign / reschedule through the screens; answers { refused, said }
const answer = async (p, widget) => {
  const refused = (await p.locator('.modal-dialog:visible .mx-name-' + widget).count()) > 0;
  const said = await msg(p); await closeAll(p); return { refused, said };
};
const plan = async (p, est, date, insp) => {
  await L.goto(p, 'inspections'); await clickBtn(p, 'Plan inspection'); await L.pickCombo(p, 'pickEstablishment', est);
  await fillField(p, 'PlannedDate', show(date)); if (insp) await L.pickCombo(p, 'pickInspector', insp);
  await save(p, 'Plan'); return answer(p, 'inPlannedDate');
};
const reschedule = async (p, no, date) => {
  await openInspection(p, no); await clickBtn(p, 'Change date'); await fillField(p, 'PlannedDate', show(date)); await save(p);
  return answer(p, 'inPlannedDate');
};
const dateOf = async (p, no) => { await openInspection(p, no); return (await text(p)).match(/Planned date \| ([^|]+?)(?: \||$)/i)?.[1] || ''; };
const inspectorId = no => query(`//Inspections.Inspection[InspectionNumber='${no}']`).match(/Inspection_Inspector" "(\d*)"/)?.[1] || '';
const numberOf = code => query(`//Inspections.Inspection[Inspections.Inspection_Establishment/Establishments.Establishment/Code='${code}' and State='Planned']`).match(/I-\d{4}/)?.[0];

module.exports = (T, TAGS) => {
  TAGS['T-814'] = { serial: true };

  T['T-814'] = async () => {
    const step = (scenario, name, page, fn) => L.step('T-814', scenario, name, page, fn);
    const want = k => !process.env.RULES_ONLY || process.env.RULES_ONLY.includes(k);

    // a. BR-02: a holiday added later leaves stored dates
    if (want('a')) await fresh();
    if (want('a')) {
      const l = await signIn('lead.amara'); const p = l.page;
      await step('a holiday', 'A-0005 deadline unchanged after a holiday inside its period', p, async () => {
        const deadline = async () => { await openAction(p, 'A-0005'); return (await text(p)).match(/Deadline \| ([^|]+?)(?: \||$)/i)?.[1]; };
        const before = await deadline(); if (before !== show(W(5))) return `precondition: deadline ${before}, expected ${show(W(5))}`;
        const w = await signIn('admin.wanda', 'administration'); const day = W(2);
        await clickBtn(w.page, 'Add holiday'); await fillField(w.page, 'HolidayDate', show(day)); await fillField(w.page, 'Name', 'Late holiday'); await save(w.page);
        const listed = (await text(w.page)).includes(show(day)); await L.logout(w);
        const after = await deadline();
        return all([listed, 'precondition: holiday not listed'], [after === before, `deadline moved from ${before} to ${after}`]);
      });
      await L.logout(l);
    }

    // b. BR-19: a Draft without questions cannot be activated
    if (want('b')) await fresh();
    if (want('b')) {
      const z = await signIn('admin.zeno', 'checklists'); const p = z.page;
      await step('b empty draft', 'activation refused with a friendly message', p, async () => {
        const open = async q => { await L.goto(q, 'checklists'); await openRow(q, 'versionGrid', '3'); };
        await open(p);
        for (let i = 0; i < 12; i++) {
          const b = p.locator('.mx-name-questionEditGrid').getByRole('button', { name: 'Remove', exact: true });
          if (!(await b.count())) break;
          await b.first().click(); await L.settle(p, 800); await confirm(p);
        }
        const left = n('//Checklists.Question[Checklists.Question_ChecklistVersion/Checklists.ChecklistVersion/VersionNumber=3]');
        if (left) return 'precondition: ' + left + ' questions left';
        const w = await signIn('admin.wanda', 'checklists'); await open(w.page);
        let m = '';
        if (await has(w.page, 'Activate')) { await press(w.page, 'Activate'); await confirm(w.page); m = await msg(w.page); await closeAll(w.page); }
        const draft = n("//Checklists.ChecklistVersion[VersionNumber=3 and State='Draft']"); await L.logout(w);
        return all([draft === 1, 'v3 is no longer Draft'], [n("//Checklists.ChecklistVersion[VersionNumber=2 and State='Active']") === 1, 'v2 no longer Active'], [m === '' || /at least one question/i.test(m), 'message "' + m + '"']);
      });
      await L.logout(z);
    }

    // c. BR-50: stale question form
    if (want('c')) await fresh();
    if (want('c')) {
      const z = await signIn('admin.zeno', 'checklists'); const w = await signIn('admin.wanda', 'checklists'); const p = z.page;
      await step('c stale question', 'second save refused, typed text stays', p, async () => {
        const edit = async q => {
          await L.goto(q, 'checklists'); await openRow(q, 'versionGrid', '3');
          await q.locator('.mx-name-questionEditGrid [role=row]').filter({ has: q.locator('[role=gridcell]').filter({ hasText: /^\s*Q1\s*$/ }) }).getByRole('button', { name: 'Edit', exact: true }).click(); await L.settle(q, 1500);
        };
        await edit(p); await edit(w.page);
        await fillField(w.page, 'QuestionText', 'Saved by Wanda first'); await save(w.page);
        if (!n("//Checklists.Question[QuestionText='Saved by Wanda first']")) return 'precondition: first save failed ' + await msg(w.page);
        await fillField(p, 'QuestionText', 'Typed by Zeno later'); await save(p);
        const m = await msg(p);
        const box = p.locator('.modal-dialog:visible').filter({ hasNot: p.locator('.mx-name-inQuestionText') }).getByRole('button', { name: 'OK', exact: true });
        if (await box.count()) { await box.last().click(); await p.waitForTimeout(700); }
        const kept = await field(p, 'QuestionText').inputValue({ timeout: 3000 }).catch(() => '(form closed)'); await closeAll(p);
        return all([/changed/i.test(m), 'message "' + m + '"'], [kept === 'Typed by Zeno later', 'typed text now "' + kept + '"'],
          [n("//Checklists.Question[QuestionText='Saved by Wanda first']") === 1 && !n("//Checklists.Question[QuestionText='Typed by Zeno later']"), "the other save was overwritten"]);
      });
      await L.logout(z); await L.logout(w);
    }

    // d. BR-12, BR-48: plan without inspector, assign, empty
    if (want('d')) await fresh();
    if (want('d')) {
      const a = await signIn('lead.amara'); const p = a.page; let no;
      await step('d inspector', 'plan E-003 without inspector', p, async () => {
        const r = await plan(p, 'E-003', W(3)); no = numberOf('E-003');
        return all([!r.refused && !!no, 'refused: ' + r.said], [!!no && !inspectorId(no), 'has an inspector']);
      });
      await step('d inspector', 'assign ravi', p, async () => {
        await openInspection(p, no); await clickBtn(p, 'Assign inspector'); await L.pickCombo(p, 'pickInspector', 'Ravi'); await save(p);
        const m = await msg(p); await closeAll(p); return !!inspectorId(no) || 'not assigned: ' + m;
      });
      await step('d inspector', 'empty the inspector again', p, async () => {
        await openInspection(p, no); await clickBtn(p, 'Assign inspector');
        const clear = dlg(p).locator('.mx-name-pickInspector .widget-combobox-clear-button');
        if (await clear.count()) await clear.first().click();
        else { const i = dlg(p).locator('.mx-name-pickInspector input').first(); await i.fill(''); await i.press('Tab'); }
        await p.waitForTimeout(900); await save(p); const m = await msg(p); await closeAll(p);
        return !inspectorId(no) || 'still assigned: ' + m;
      });
      await L.logout(a);
      await step('d inspector', 'audit: one Planned line, two Assigned lines', null, async () => {
        const l = (await auditLines()).filter(x => x[3] === no); const ev = l.map(x => x[4]);
        return all([ev.filter(e => e === 'Planned').length === 1, 'Planned lines: ' + ev], [ev.filter(e => e === 'Assigned').length === 2, 'Assigned lines: ' + ev], [ev.length === 3, 'lines: ' + JSON.stringify(l)]);
      });
    }

    // e. BR-12: no fourth inspection on one day, also by rescheduling
    if (want('e')) await fresh();
    if (want('e')) {
      const a = await signIn('lead.amara'); const p = a.page; const D = W(10), E = W(12);
      await step('e workload', 'reschedule to a day with three inspections of the inspector is refused', p, async () => {
        const r1 = await reschedule(p, 'I-0006', D); const r2 = await plan(p, 'E-003', D, 'Ravi'); const r3 = await plan(p, 'E-007', D, 'Ravi');
        if (r1.refused || r2.refused || r3.refused) return 'precondition: ' + [r1.said, r2.said, r3.said].join(' / ');
        await L.goto(p, 'establishments'); await clickBtn(p, 'Add establishment');
        await fillField(p, 'Name', 'Fourth Place'); await fillField(p, 'Address', '4 Fourth Street');
        await L.pickCombo(p, 'inKind', 'Shop'); await L.pickCombo(p, 'inRiskClass', 'Low'); await L.pickCombo(p, 'inSizeClass', 'Small'); await save(p); await closeAll(p);
        const r4 = await plan(p, 'E-008', E, 'Ravi'); const no = numberOf('E-008');
        if (r4.refused || !no) return 'precondition: E-008 not planned: ' + r4.said;
        const r = await reschedule(p, no, D); const now = await dateOf(p, no);
        return all([r.refused && /three inspections/i.test(r.said), 'not refused: ' + r.said], [now === show(E), `${no} now planned ${now}, was ${show(E)}`]);
      });
      await L.logout(a);
    }

    // f. BR-26: no grant of a requested deadline before today
    if (want('f')) await fresh();
    if (want('f')) {
      const a = await signIn('lead.amara'); const p = a.page;
      await step('f extension', 'requested deadline before today cannot be granted', p, async () => {
        await openAction(p, 'A-0003'); if (!(await has(p, 'Grant more time'))) return 'precondition: no Grant button for the lead';
        oql(`UPDATE Inspections.ExtensionRequest SET RequestedDeadline = CAST('${iso(add(today(), -1))} 00:00:00' AS DATETIME) WHERE State = 'Pending'`);
        const before = query("//Inspections.CorrectiveAction[ActionNumber='A-0003']").match(/"Deadline" "([^"]*)"/)?.[1];
        await openAction(p, 'A-0003'); let m = '';
        if (await has(p, 'Grant more time')) { await press(p, 'Grant more time'); const g = p.locator('.modal-dialog:visible').getByRole('button', { name: 'Grant', exact: true }); if (await g.count()) { await g.click(); await L.settle(p, 1500); } m = await msg(p); await closeAll(p); }
        const after = query("//Inspections.CorrectiveAction[ActionNumber='A-0003']").match(/"Deadline" "([^"]*)"/)?.[1];
        return all([n("//Inspections.ExtensionRequest[State='Granted']") === 0, 'the request was Granted'], [after === before, `deadline ${before} -> ${after}`], [m === '' || /today|has passed/i.test(m), 'message "' + m + '"']);
      });
      await L.logout(a);
    }

    // g, h. BR-36: caps of amount and delay factor; a Proposed amount keeps its value
    if (want('g')) await fresh();
    if (want('g')) {
      await setSettings({ RateCritical: '5000', RateMajor: '5000' });
      oql(`UPDATE Inspections.CorrectiveAction SET Deadline = CAST('${iso(add(today(), -120))} 00:00:00' AS DATETIME) WHERE ActionNumber = 'A-0002'`);
      const f = await signIn('legal.fenna'); const p = f.page;
      await step('g caps', 'amount 5,000 and delay factor 1.30', p, async () => {
        await openInspection(p, 'I-0004'); await press(p, 'Create penalty');
        if (!(await p.locator('.mx-name-calculationCard').count())) await openPenalty(p, 'P-0004');
        const c = await text(p, '.mx-name-calculationCard');
        const amount = c.match(/Amount \(EUR\) \| ([\d.,]+)/i)?.[1]?.replace(/,/g, ''); const days = c.match(/Working days overdue \| (\d+), factor ([\d.]+)/i);
        return all([amount === '5000', 'amount ' + amount], [days && Number(days[1]) > 15, 'precondition: days ' + days?.[1]], [days && days[2] === '1.30', 'factor ' + days?.[2]], [n("//Penalties.Penalty[PenaltyNumber='P-0004' and Amount=5000]") === 1, 'stored amount is not 5000: ' + c]);
      });
      await step('h fixed amount', 'P-0002 stays 203 after the rates changed', p, async () => {
        await openPenalty(p, 'P-0002'); const t = await text(p, '.mx-name-calculationCard');
        return all([/Amount \(EUR\) \| 203(?!\d)/i.test(t), t.slice(0, 120)], [n("//Penalties.Penalty[PenaltyNumber='P-0002' and Amount=203]") === 1, 'stored amount changed']);
      });
      await L.logout(f);
    }

    // i. BR-24: cancelling the only open penalty closes an inspection whose actions are all Verified
    if (want('i')) await fresh();
    if (want('i')) {
      oql("UPDATE Inspections.CorrectiveAction SET State = 'Verified' WHERE ActionNumber = 'A-0006'");
      oql("UPDATE Inspections.CorrectiveAction SET State = 'Verified' WHERE ActionNumber = 'A-0007'");
      const f = await signIn('legal.fenna'); const p = f.page;
      await step('i close', 'cancel P-0002 closes I-0009', p, async () => {
        const inState = s => n(`//Inspections.Inspection[InspectionNumber='I-0009' and State='${s}']`) === 1;
        if (!inState('Approved')) return 'precondition: I-0009 not Approved';
        await openPenalty(p, 'P-0002'); await clickBtn(p, 'Withdraw'); await fillField(p, 'Reason', 'Nothing left to fine'); await save(p, 'Withdraw');
        await openPenalty(p, 'P-0002'); await press(p, 'Cancel draft'); await confirm(p); const m = await msg(p); await closeAll(p);
        return all([n("//Penalties.Penalty[PenaltyNumber='P-0002' and State='Cancelled']") === 1, 'P-0002 not Cancelled ' + m], [inState('Closed'), 'I-0009 not Closed']);
      });
      await L.logout(f);
    }

    // j. BR-33 and the timer: automatic synchronisation on and off
    if (want('j')) await fresh();
    if (want('j')) {
      const MOCK = 'http://127.0.0.1:9090/control/';
      const ctl = async (what, body) => (await fetch(MOCK + what, { method: body === undefined ? 'GET' : 'POST', body: body && JSON.stringify(body), headers: { 'Content-Type': 'application/json' } })).json().catch(() => ({}));
      const sent = async () => (await ctl('requests')).requests.length;
      const sample = s => n(`//Laboratory.Sample[SampleNumber='S-0003' and State='${s}']`) === 1;
      await ctl('reset', null); await ctl('mode', { mode: 'failing' });
      const t = await signIn('inspector.tomas'); const p = t.page;
      await step('j autosync', 'precondition: S-0003 in Retry', p, async () => {
        await openInspection(p, 'I-0008'); await clickBtn(p, 'Take sample'); await fillField(p, 'ProductName', 'Fresh tuna'); await dlg(p).getByText('HISTAMINE').click(); await save(p);
        await openInspection(p, 'I-0008'); await p.locator('li').filter({ hasText: 'S-0003' }).filter({ has: p.locator('.mx-name-openSample') }).last().locator('.mx-name-openSample').click(); await L.settle(p, 1200);
        await press(p, 'Hand in'); return sample('Retry') || 'not Retry ' + await msg(p);
      });
      await ctl('mode', { mode: 'normal' });
      await step('j autosync', 'off: the scheduled flow does nothing', null, async () => {
        const before = await sent(); const r = runFlow('Laboratory.SE_Lab_Synchronise');
        return all([/\(finished/.test(r), r.slice(0, 200)], [await sent() === before, 'the laboratory was called'], [sample('Retry'), 'S-0003 left Retry']);
      });
      await step('j autosync', 'on: the retry sample is sent', null, async () => {
        await setSettings({ AutoSync: true }); const r = runFlow('Laboratory.SE_Lab_Synchronise');
        return all([/\(finished/.test(r), r.slice(0, 200)], [sample('Sent') || sample('Completed'), 'S-0003 not Sent']);
      });
      await step('j autosync', 'timer exists: every 10 minutes, enabled', null, async () => {
        const r = mcp('read', "(scheduled-event-view 'Laboratory.SCE_Lab_Synchronise)");
        return (/SE_Lab_Synchronise/.test(r) && /\(minutes-schedule 10\) enabled/.test(r)) || r.slice(0, 400);
      });
      await ctl('reset', null); await L.logout(t);
    }

    // k. BR-48: the daily run works as system
    if (want('k')) await fresh();
    if (want('k')) await step('k daily', 'run as system: one audit line with user system', null, async () => {
      const r = runFlow('Oversight.SE_Daily_Process'); if (!/\(finished/.test(r)) return r.slice(0, 300);
      const l = (await auditLines()).filter(x => x[4] === 'Daily processing run');
      return all([l.length === 1, l.length + ' lines'], [l[0]?.[1] === 'system', 'user ' + l[0]?.[1]]);
    });
    if (want('k')) await step('k daily', 'timer exists: daily 02:00, enabled', null, async () => {
      const r = mcp('read', "(scheduled-event-view 'Oversight.SCE_DailyProcessing)");
      return (/SE_Daily_Process/.test(r) && /\(daily-schedule 2 0\) enabled/.test(r)) || r.slice(0, 400);
    });

    // l. F003: one audit line for Draft made, Draft changed (each question) and Activated
    if (want('l')) await fresh();
    if (want('l')) {
      const z = await signIn('admin.zeno', 'checklists'); const p = z.page;
      await step('l checklist audit', 'Activated, Draft made and one Draft changed line', p, async () => {
        await openRow(p, 'versionGrid', '3'); await press(p, 'Activate'); await confirm(p);
        await L.goto(p, 'checklists'); await press(p, 'Start a draft'); await closeAll(p);
        await L.goto(p, 'checklists'); await openRow(p, 'versionGrid', '4');
        await p.locator('.mx-name-questionEditGrid').getByRole('button', { name: 'Remove', exact: true }).first().click(); await L.settle(p, 800); await confirm(p);
        const l = (await auditLines()).filter(x => /checklist/i.test(x[2])); const c = e => l.filter(x => x[4] === e && x[1] === 'admin.zeno').length;
        return all([c('Activated') === 1, 'Activated ' + c('Activated')], [c('Draft made') === 1, 'Draft made ' + c('Draft made')], [c('Draft changed') === 1, 'Draft changed ' + c('Draft changed')], [l.length >= 3, JSON.stringify(l).slice(0, 300)]);
      });
      await L.logout(z);
    }

    // m. F004, F002: list search and filters
    if (want('m')) await fresh();
    if (want('m')) {
      const a = await signIn('auditor.selma', 'inspections'); const p = a.page;
      const column = async (grid, i) => (await gridRows(p, grid)).filter(r => /^[IE]-\d+$/.test(r[0])).map(r => r[i]);
      const search = async (ph, v) => { const f = p.getByPlaceholder(ph).first(); await f.fill(v); await f.press('Tab'); await L.settle(p, 1500); };
      const choose = async (grid, any, option) => {
        await p.locator(`.mx-name-${grid}`).getByRole('combobox').filter({ hasText: any }).or(p.locator(`.mx-name-${grid} input[placeholder="${any}"], .mx-name-${grid} input[value="${any}"]`)).first().click();
        await p.getByRole('option', { name: option }).first().click(); await L.settle(p, 1500); await p.keyboard.press('Escape');
      };
      await step('m filters', 'inspection list: number, name, state, inspector', p, async () => {
        await search('Search number', '0007'); const byNo = await column('inspectionGrid', 0); await search('Search number', '');
        await search('Search establishment', 'sunny'); const byName = await column('inspectionGrid', 0); await search('Search establishment', '');
        await choose('inspectionGrid', 'State: any', 'Approved'); const byState = await column('inspectionGrid', 3);
        await L.goto(p, 'dashboard'); await L.goto(p, 'inspections');
        await choose('inspectionGrid', 'Inspector: any', /Ravi/); const who = await column('inspectionGrid', 5);
        return all([byNo.join() === 'I-0007', 'number: ' + byNo], [byName.join() === 'I-0007', 'name: ' + byName], [byState.length > 0 && byState.every(x => x === 'Approved'), 'state: ' + byState], [who.length > 0 && who.every(x => /Ravi/.test(x)), 'inspector: ' + who]);
      });
      await step('m filters', 'establishment list: district', p, async () => {
        await L.goto(p, 'establishments'); await choose('establishmentGrid', 'District: any', 'South'); const c = await column('establishmentGrid', 0);
        return c.join() === 'E-004,E-005,E-006' || 'district South: ' + c;
      });
      await L.logout(a);
    }

    // o. BR-45c: a dash for the average when no inspection was approved in the last 90 days
    if (want('o')) await fresh();
    if (want('o')) {
      oql("UPDATE Inspections.Inspection SET State = 'Cancelled' WHERE State = 'Approved'");
      oql("UPDATE Inspections.Inspection SET State = 'Cancelled' WHERE State = 'Closed'");
      const a = await signIn('auditor.selma', 'dashboard'); const p = a.page;
      await step('o average', 'dash when there is no inspection in the period', p, async () => {
        const t = await text(p); return /average[^|]*\| [–-](?: \||$)|(?:^|\| )[–-] \| [^|]*average/i.test(t) || t.slice(0, 500);
      });
      await L.logout(a);
    }
  };
};
