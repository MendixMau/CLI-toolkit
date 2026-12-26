// Penalties: T-601..T-607 (UC-18..20, BR-35..39, table 5.4). Expected values come from sources/SPEC.md and the demo data.
const H = require('../helpers.js');
const { L, fresh, query, T: today, add, W, isWork, show, text, dlg, clickBtn, fillField, save, msg, closeAll, gridRows, signIn, auditLines, isOpen } = H;
const step = L.step;

const n = x => (query(x).match(/\(row /g) || []).length;
const nAs = (x, user) => (query(x, user).match(/\(row /g) || []).length;
const PEN = (no, cond) => `//Penalties.Penalty[PenaltyNumber='${no}'${cond ? ' and ' + cond : ''}]`;
const inState = (no, s) => n(PEN(no, `State='${s}'`)) === 1;
const all = (...checks) => { const bad = checks.filter(c => !c[0]).map(c => c[1]); return bad.length ? bad.join('; ') : true; };
const has = (p, name) => p.locator('.region-content').getByRole('button', { name, exact: true }).count();
const fact = (t, label) => { const m = t.split(' | '); const i = m.findIndex(x => x.toLowerCase() === label.toLowerCase()); return i < 0 ? '(no fact ' + label + ')' : m[i + 1]; };
const openInspection = async (p, no) => { await L.goto(p, 'inspections'); await p.locator('.mx-name-openInspection').filter({ hasText: no }).first().click(); await L.settle(p, 1500); };
const openPenalty = async (p, no) => { await L.goto(p, 'penalties'); await p.locator('.mx-name-openPenalty').filter({ hasText: no }).first().click(); await L.settle(p, 1500); };
const state = p => text(p, '.mx-name-dvHead');
const amount = async p => fact(await text(p, '.mx-name-calculationCard'), 'Amount (EUR)').replace(/,/g, '');
const confirm = async p => { const b = p.locator('.modal-dialog:visible .btn-primary'); if (await b.count()) { await b.last().click(); await L.settle(p, 1500); } };
const draftForm = async (p, values) => { await clickBtn(p, 'Change draft'); for (const [f, v] of Object.entries(values)) await fillField(p, f, v); await save(p); };
const press = async (p, name) => { await clickBtn(p, name); await L.settle(p, 1200); };
// Return / Withdraw: the reason popup
const withReason = async (p, cap, reason) => { await clickBtn(p, cap); if (reason !== '') await fillField(p, 'Reason', reason); await save(p, cap); };
const daily = async () => {
  const s = await signIn('admin.wanda', 'daily-processing'); await clickBtn(s.page, 'Run daily processing'); await L.settle(s.page, 2000);
  await closeAll(s.page); await L.logout(s);
};
const createOn = async (p, insp) => { await openInspection(p, insp); await clickBtn(p, 'Create penalty'); await L.settle(p, 1500); };
const setSetting = async (field, value) => {
  const s = await signIn('admin.wanda', 'administration'); await clickBtn(s.page, 'Change settings'); await fillField(s.page, field, value); await save(s.page);
  const m = await msg(s.page); await closeAll(s.page); await L.logout(s); return m;
};

module.exports = (T, TAGS) => {
  for (const id of ['T-601', 'T-602', 'T-603', 'T-604', 'T-606', 'T-607']) TAGS[id] = { serial: true };

  T['T-601'] = async () => {
    await fresh();
    const f = await signIn('legal.fenna'); const p = f.page; const stale = await signIn('legal.fenna');
    const run = (name, fn) => step('T-601', 'create', name, p, fn);
    await run('no create on I-0007 (Submitted) or I-0009 (has P-0002)', async () => {
      await L.goto(p, 'inspections'); let a = 0;   // a legal officer sees only Approved and Closed inspections (BR-03)
      if (await p.locator('.mx-name-openInspection').filter({ hasText: 'I-0007' }).count()) { await openInspection(p, 'I-0007'); a = await has(p, 'Create penalty'); }
      await openInspection(p, 'I-0009'); const b = await has(p, 'Create penalty');
      return all([a === 0, 'offered on I-0007'], [b === 0, 'offered on I-0009']);
    });
    await openInspection(stale.page, 'I-0004');
    await run('create on I-0004: P-0004 Draft, B 400, F 1.5, R 1.25, n 4, amount 810', async () => {
      await createOn(p, 'I-0004'); if (!(await p.locator('.mx-name-calculationCard').count())) await openPenalty(p, 'P-0004');
      const h = await state(p); const c = await text(p, '.mx-name-calculationCard');
      return all([/P-0004/.test(h) && /draft/i.test(h), 'head ' + h], [fact(c, 'Base for the overdue actions (EUR)') === '400', 'B ' + fact(c, 'Base for the overdue actions (EUR)')],
        [/^1[.,]50?$/.test(fact(c, 'Size factor')), 'F ' + fact(c, 'Size factor')], [/^1\.25/.test(fact(c, 'Repeat factor')), 'R ' + fact(c, 'Repeat factor')],
        [/^4,/.test(fact(c, 'Working days overdue')), 'n ' + fact(c, 'Working days overdue')], [(await amount(p)) === '810', 'amount ' + await amount(p)]);
    });
    await run('a second create (stale inspection page) is refused', async () => {
      const q = stale.page; if (!(await has(q, 'Create penalty'))) return 'precondition: the stale tab has no button';
      await clickBtn(q, 'Create penalty'); await L.settle(q, 1500); const m = await msg(q); await closeAll(q);
      const count = n("//Penalties.Penalty[Penalties.Penalty_Inspection/Inspections.Inspection/InspectionNumber='I-0004']");
      await openInspection(p, 'I-0004');
      return all([count === 1, count + ' penalties on I-0004'], [/already has a penalty|record has changed/i.test(m), 'message "' + m + '"'], [(await has(p, 'Create penalty')) === 0, 'button still offered']);
    });
    await L.logout(stale); await L.logout(f);
  };

  T['T-602'] = async () => {
    await fresh(); await daily();
    const f = await signIn('legal.fenna'); const p = f.page;
    const run = (name, fn) => step('T-602', 'amount', name, p, fn);
    await run('draft after the run: B 550, n 4, amount 1114', async () => {
      await createOn(p, 'I-0004'); if (!(await p.locator('.mx-name-calculationCard').count())) await openPenalty(p, 'P-0004');
      const c = await text(p, '.mx-name-calculationCard');
      return all([fact(c, 'Base for the overdue actions (EUR)') === '550', 'B ' + fact(c, 'Base for the overdue actions (EUR)')], [/^4,/.test(fact(c, 'Working days overdue')), 'n ' + fact(c, 'Working days overdue')], [(await amount(p)) === '1114', 'amount ' + await amount(p)]);
    });
    await run('p = -10 gives 1002', async () => { await draftForm(p, { AdjustmentPercentage: '-10', AdjustmentReason: 'First offence on this point' }); return all([(await amount(p)) === '1002', 'amount ' + await amount(p) + ' ' + await msg(p)]); });
    await run('p = +20 gives 1337', async () => { await draftForm(p, { AdjustmentPercentage: '20' }); return all([(await amount(p)) === '1337', 'amount ' + await amount(p) + ' ' + await msg(p)]); });
    for (const [name, pct, reason, re] of [['p = 21 refused', '21', 'Too high', /-20 to 20/], ['p = -21 refused', '-21', 'Too low', /-20 to 20/], ['p = 5 without reason refused', '5', '', /reason/i]]) {
      await run(name, async () => {
        await clickBtn(p, 'Change draft'); await fillField(p, 'AdjustmentPercentage', pct); await fillField(p, 'AdjustmentReason', reason); await save(p);
        const open = await isOpen(p); const m = await msg(p); const kept = await H.field(p, 'AdjustmentPercentage').inputValue().catch(() => ''); await closeAll(p);
        await openPenalty(p, 'P-0004');
        return all([open && re.test(m), 'message "' + m + '"'], [kept === pct, 'typed value "' + kept + '"'], [(await amount(p)) === '1337', 'amount now ' + await amount(p)]);
      });
    }
    await run('propose without motivation refused or not offered', async () => {
      if (await has(p, 'Propose')) { await press(p, 'Propose'); const m = await msg(p); await closeAll(p); if (!/motivation/i.test(m)) return 'no motivation message: ' + m; }
      return inState('P-0004', 'Draft') || 'P-0004 left Draft';
    });
    await run('with motivation: Proposed, amount 1337', async () => {
      await draftForm(p, { Motivation: 'Actions were not carried out in time' }); await press(p, 'Propose'); await openPenalty(p, 'P-0004');
      return all([inState('P-0004', 'Proposed'), 'state ' + await state(p) + await msg(p)], [(await amount(p)) === '1337', 'amount ' + await amount(p)]);
    });
    await L.logout(f);
  };

  T['T-603'] = async () => {
    await fresh();
    const f = await signIn('legal.fenna'); const h = await signIn('legal.hugo'); const fp = f.page, hp = h.page;
    const run = (name, page, fn) => step('T-603', 'approval', name, page, fn);
    await run('fenna sees no approve on her own P-0002', fp, async () => { await openPenalty(fp, 'P-0002'); return all([(await has(fp, 'Approve')) === 0, 'Approve offered'], [(await has(fp, 'Return')) === 0, 'Return offered']); });
    await run('hugo returns without reason: refused', hp, async () => {
      await openPenalty(hp, 'P-0002'); await withReason(hp, 'Return', ''); const m = await msg(hp); const open = await isOpen(hp); await closeAll(hp);
      return all([open && /reason/i.test(m), 'message "' + m + '"'], [inState('P-0002', 'Proposed'), 'state changed']);
    });
    await run('hugo returns with reason: Draft', hp, async () => {
      await openPenalty(hp, 'P-0002'); await withReason(hp, 'Return', 'Motivation too thin'); await openPenalty(hp, 'P-0002');
      return all([inState('P-0002', 'Draft'), 'state ' + await state(hp) + await msg(hp)], [(await text(hp, '.mx-name-calculationCard')).includes('Motivation too thin'), 'return reason not shown']);
    });
    await run('fenna proposes again; hugo approves: Approved, final T, due T+30, amount due 203', hp, async () => {
      await openPenalty(fp, 'P-0002'); await press(fp, 'Propose'); if (!inState('P-0002', 'Proposed')) return 'not proposed: ' + await msg(fp);
      await openPenalty(hp, 'P-0002'); await press(hp, 'Approve'); await openPenalty(hp, 'P-0002'); const t = await text(hp, '.mx-name-paymentCard');
      return all([inState('P-0002', 'Approved'), 'state ' + await state(hp) + await msg(hp)], [fact(t, 'Final approval date') === show(today()), 'final ' + fact(t, 'Final approval date')],
        [fact(t, 'Due date') === show(add(today(), 30)), 'due ' + fact(t, 'Due date')], [fact(t, 'Amount due (EUR)') === '203', 'amount due ' + fact(t, 'Amount due (EUR)')]);
    });
    await L.logout(f); await L.logout(h);

    await fresh();
    const f2 = await signIn('legal.fenna'); const p = f2.page;
    await run('withdraw without reason refused, with reason: Draft', p, async () => {
      await openPenalty(p, 'P-0002'); await withReason(p, 'Withdraw', ''); const m = await msg(p); await closeAll(p);
      if (!(/reason/i.test(m) && inState('P-0002', 'Proposed'))) return 'without reason: "' + m + '"';
      await openPenalty(p, 'P-0002'); await withReason(p, 'Withdraw', 'Wrong motivation'); return inState('P-0002', 'Draft') || 'not Draft: ' + await msg(p);
    });
    await run('a Proposed amount ignores a later rate change', p, async () => {
      await openPenalty(p, 'P-0002'); await press(p, 'Propose'); if (!inState('P-0002', 'Proposed')) return 'not proposed: ' + await msg(p);
      const m = await setSetting('RateMajor', '900');
      if (n("//Core.AppSettings[RateMajor=900]") !== 1) return 'precondition: rate not changed ' + m;
      await openPenalty(p, 'P-0002'); const a = await amount(p);
      const hh = await signIn('legal.hugo'); await openPenalty(hh.page, 'P-0002'); await press(hh.page, 'Approve'); await openPenalty(hh.page, 'P-0002');
      const due = fact(await text(hh.page, '.mx-name-paymentCard'), 'Amount due (EUR)'); await L.logout(hh);
      return all([a === '203', 'amount shown after rate change ' + a], [due === '203', 'amount due after approval ' + due]);
    });
    await L.logout(f2);

    await fresh();
    const f3 = await signIn('legal.fenna'); const q = f3.page;
    await run('cancel a Draft: Cancelled, a new penalty is possible', q, async () => {
      await openPenalty(q, 'P-0002'); await withReason(q, 'Withdraw', 'Redo'); await openPenalty(q, 'P-0002'); await clickBtn(q, 'Cancel draft'); await confirm(q);
      if (!inState('P-0002', 'Cancelled')) return 'not Cancelled: ' + await msg(q);
      await createOn(q, 'I-0009');
      return all([n("//Penalties.Penalty[State='Draft' and Penalties.Penalty_Inspection/Inspections.Inspection/InspectionNumber='I-0009']") === 1, 'no new draft: ' + await msg(q)]);
    });
    await L.logout(f3);
  };

  T['T-604'] = async () => {
    await fresh(); await daily();
    const f = await signIn('legal.fenna'); const h = await signIn('legal.hugo'); const fp = f.page, hp = h.page;
    const run = (name, page, fn) => step('T-604', 'second', name, page, fn);
    const hugoApproves = async () => { await openPenalty(hp, 'P-0004'); await press(hp, 'Approve'); };
    await run('1114 proposed by fenna, hugo approves: Awaiting second approval', hp, async () => {
      await createOn(fp, 'I-0004'); await openPenalty(fp, 'P-0004'); await draftForm(fp, { Motivation: 'Actions were not carried out in time' }); await press(fp, 'Propose');
      if (!inState('P-0004', 'Proposed')) return 'not proposed: ' + await msg(fp);
      await hugoApproves(); await openPenalty(hp, 'P-0004');
      return all([inState('P-0004', 'AwaitingSecondApproval'), 'state ' + await state(hp) + await msg(hp)], [(await amount(hp)) === '1114', 'amount ' + await amount(hp)], [(await has(hp, 'Approve')) === 0, 'hugo still offered Approve']);
    });
    const a = await signIn('lead.amara'); const b = await signIn('lead.bjorn');
    await run('amara (approved I-0004) cannot give the second approval', a.page, async () => {
      await openPenalty(a.page, 'P-0004'); return all([(await has(a.page, 'Approve')) === 0, 'Approve offered to amara'], [(await has(a.page, 'Return')) === 0, 'Return offered to amara']);
    });
    await run('bjorn returns: Draft, first approval lapses', b.page, async () => {
      if (n(PEN('P-0004', 'Penalties.Penalty_FirstApprover/Core.Profile')) !== 1) return 'precondition: first approver not readable';
      await openPenalty(b.page, 'P-0004'); await withReason(b.page, 'Return', 'Check the base'); await openPenalty(b.page, 'P-0004');
      return all([inState('P-0004', 'Draft'), 'state ' + await state(b.page) + await msg(b.page)], [n(PEN('P-0004', 'Penalties.Penalty_FirstApprover/Core.Profile')) === 0, 'first approval kept']);
    });
    await run('proposed and approved again: bjorn approves: Approved', b.page, async () => {
      await openPenalty(fp, 'P-0004'); await press(fp, 'Propose'); await hugoApproves();
      if (!inState('P-0004', 'AwaitingSecondApproval')) return 'redo: not awaiting second';
      await openPenalty(b.page, 'P-0004'); await press(b.page, 'Approve'); await openPenalty(b.page, 'P-0004'); const t = await text(b.page, '.mx-name-paymentCard');
      return all([inState('P-0004', 'Approved'), 'state ' + await state(b.page) + await msg(b.page)], [fact(t, 'Due date') === show(add(today(), 30)), 'due ' + fact(t, 'Due date')], [fact(t, 'Amount due (EUR)').replace(/,/g, '') === '1114', 'amount due ' + fact(t, 'Amount due (EUR)')]);
    });
    await L.logout(a); await L.logout(b); await L.logout(f); await L.logout(h);

    for (const [limit, want] of [['810', 'AwaitingSecondApproval'], ['811', 'Approved']]) {
      await fresh(); await setSetting('SecondApprovalThreshold', limit);
      const f2 = await signIn('legal.fenna'); const h2 = await signIn('legal.hugo');
      await run(`threshold ${limit}: an 810 penalty becomes ${want}`, h2.page, async () => {
        await createOn(f2.page, 'I-0004'); await openPenalty(f2.page, 'P-0004'); await draftForm(f2.page, { Motivation: 'Actions were not carried out in time' }); await press(f2.page, 'Propose');
        await openPenalty(h2.page, 'P-0004'); const am = await amount(h2.page); await press(h2.page, 'Approve');
        return all([am === '810', 'amount ' + am], [inState('P-0004', want), 'not ' + want + ': ' + await msg(h2.page)]);
      });
      await L.logout(f2); await L.logout(h2);
    }
  };

  T['T-606'] = async () => {
    await fresh();
    const i10 = s => n(`//Inspections.Inspection[InspectionNumber='I-0010' and State='${s}']`) === 1;
    const pt = await signIn('contact.petra'); const c = await signIn('lead.celia');
    const openAction = async (p, no) => { await L.goto(p, 'actions'); await p.locator('.mx-name-openAction').filter({ hasText: no }).first().click(); await L.settle(p, 1500); };
    await step('T-606', 'close', 'petra reports A-0008..10, celia verifies: I-0010 stays Approved', c.page, async () => {
      for (const no of ['A-0008', 'A-0009', 'A-0010']) {
        await openAction(pt.page, no); await clickBtn(pt.page, 'Report as done'); await fillField(pt.page, 'Note', 'Done'); await save(pt.page, 'Report as done');
        await openAction(c.page, no); await clickBtn(c.page, 'Verify'); await confirm(c.page);
      }
      const v = n("//Inspections.CorrectiveAction[State='Verified' and Inspections.CorrectiveAction_Inspection/Inspections.Inspection/InspectionNumber='I-0010']");
      return all([v === 3, v + ' of 3 verified ' + await msg(c.page)], [i10('Approved'), 'I-0010 not Approved with P-0003 open']);
    });
    await L.logout(pt); await L.logout(c);
    const h = await signIn('legal.hugo'); const f = await signIn('legal.fenna'); const p = f.page;
    await step('T-606', 'settle', 'hugo (conflict on E-006) sees no P-0003', h.page, async () => {
      await L.goto(h.page, 'penalties'); const t = await text(h.page);
      return all([t.includes('P-0002'), 'control: P-0002 not listed'], [!t.includes('P-0003'), 'P-0003 listed'], [nAs(PEN('P-0003'), 'legal.hugo') === 0, 'P-0003 readable as hugo']);
    });
    const settle = async d => { await openPenalty(p, 'P-0003'); await clickBtn(p, 'Settle'); await fillField(p, 'SettledOn', show(d)); await save(p, 'Settle'); };
    for (const [name, d] of [['T+1', add(today(), 1)], ['T-32', add(today(), -32)]]) {
      await step('T-606', 'settle', name + ' refused', p, async () => {
        await settle(d); const m = await msg(p); const open = await isOpen(p); await closeAll(p);
        return all([open && /future|before the final approval/i.test(m), 'message "' + m + '"'], [inState('P-0003', 'Approved'), 'state changed'], [i10('Approved'), 'I-0010 changed']);
      });
    }
    await step('T-606', 'settle', 'T accepted: Settled, I-0010 Closed', p, async () => {
      await settle(today()); const m = await msg(p); await openPenalty(p, 'P-0003'); const t = await text(p, '.mx-name-paymentCard');
      return all([inState('P-0003', 'Settled'), 'not Settled ' + m], [fact(t, 'Settled on') === show(today()), 'settled on ' + fact(t, 'Settled on')], [i10('Closed'), 'I-0010 not Closed']);
    });
    await L.logout(h); await L.logout(f);
  };

  T['T-607'] = async () => {
    await fresh();
    const h = await signIn('legal.hugo'); const hp = h.page;
    await step('T-607', 'conflict', 'hugo returns P-0002 with reason', hp, async () => {
      await openPenalty(hp, 'P-0002'); await withReason(hp, 'Return', 'Motivation too thin'); return inState('P-0002', 'Draft') || 'not Draft ' + await msg(hp);
    });
    const tab1 = await signIn('legal.fenna'); const tab2 = await signIn('legal.fenna', 'conflicts'); const p = tab1.page, q = tab2.page;
    await openPenalty(p, 'P-0002');
    await step('T-607', 'conflict', 'fenna declares a conflict on E-005: P-0002 gone for her', q, async () => {
      if (nAs(PEN('P-0002'), 'legal.fenna') !== 1) return 'precondition: fenna does not see P-0002';
      await clickBtn(q, 'Declare conflict'); await L.pickCombo(q, 'pickEstablishment', 'E-005'); await fillField(q, 'Reason', 'A relative works there'); await save(q, 'Declare');
      const m = await msg(q); await L.goto(q, 'penalties'); const t = await text(q);
      return all([t.includes('P-0001'), 'control: P-0001 not listed ' + m], [!t.includes('P-0002'), 'P-0002 still listed'], [nAs(PEN('P-0002'), 'legal.fenna') === 0, 'still readable']);
    });
    await step('T-607', 'conflict', 'the stale page of the conflicted creator changes nothing', p, async () => {
      let m = '';
      if (!(await has(p, 'Change draft'))) return 'precondition: the stale page has no Change draft button';
      if (await has(p, 'Change draft')) {
        await clickBtn(p, 'Change draft');
        if (await H.field(p, 'Motivation').count()) { await fillField(p, 'Motivation', 'Changed while conflicted'); await save(p); }
        m += await msg(p); await closeAll(p);
      }
      if (await has(p, 'Cancel draft')) { await clickBtn(p, 'Cancel draft'); await confirm(p); m += ' / ' + await msg(p); await closeAll(p); }
      return all([inState('P-0002', 'Draft'), 'state changed'], [n(PEN('P-0002', "Motivation='Changed while conflicted'")) === 0, 'motivation changed: ' + m], [/may not|only|conflict|record has changed/i.test(m), 'no refusal message: "' + m + '"']);
    });
    await L.logout(tab1); await L.logout(tab2);
    await step('T-607', 'conflict', 'hugo cancels the draft of the conflicted creator', hp, async () => {
      await openPenalty(hp, 'P-0002'); await clickBtn(hp, 'Cancel draft'); await confirm(hp); return inState('P-0002', 'Cancelled') || 'not Cancelled ' + await msg(hp);
    });
    const f2 = await signIn('legal.fenna'); const pt = await signIn('contact.petra', 'my-establishments'); const c = pt.page;
    const petraSees = async () => { await L.goto(c, 'my-establishments'); const t = await text(c); return { t, rows: nAs(PEN('P-0004'), 'contact.petra') }; };
    await step('T-607', 'contact', 'petra does not see a Draft penalty', c, async () => {
      await createOn(f2.page, 'I-0004'); if (!inState('P-0004', 'Draft')) return 'no draft P-0004 ' + await msg(f2.page);
      const s = await petraSees(); return all([s.t.includes('P-0001'), 'control: P-0001 not shown'], [!s.t.includes('P-0004') && s.rows === 0, 'Draft visible to contact']);
    });
    await step('T-607', 'contact', 'petra does not see a Proposed penalty', c, async () => {
      await openPenalty(f2.page, 'P-0004'); await draftForm(f2.page, { Motivation: 'Actions were not carried out in time' }); await press(f2.page, 'Propose');
      if (!inState('P-0004', 'Proposed')) return 'not proposed ' + await msg(f2.page);
      const s = await petraSees(); return all([s.t.includes('P-0001'), 'control: P-0001 not shown'], [!s.t.includes('P-0004') && s.rows === 0, 'Proposed visible to contact']);
    });
    await L.logout(f2); await L.logout(pt); await L.logout(h);
  };
};
