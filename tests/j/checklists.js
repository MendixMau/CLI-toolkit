// Checklists: T-301..T-304 (activate by another administrator, draft editing, started inspections keep their version, race)
const H = require('../helpers.js');
const { L, fresh, query, T: today, show, text, dlg, clickBtn, fillField, field, save, msg, closeAll, gridRows, openRow, signIn, auditLines } = H;
const step = L.step;

const n = x => (query(x).match(/\(row /g) || []).length;
const drafts = () => n("//Checklists.ChecklistVersion[State='Draft']");
const answers = no => n(`//Inspections.Answer[Inspections.Answer_Inspection/Inspections.Inspection/InspectionNumber='${no}']`);
const versions = async p => { await L.goto(p, 'checklists'); return gridRows(p, 'versionGrid'); };
const openVersion = async (p, v) => { await L.goto(p, 'checklists'); await openRow(p, 'versionGrid', v); };
// [order, code, text, severity, points] of the version on screen, draft (editable) or not
const questions = async p => { const g = (await p.locator('.mx-name-questionEditGrid').count()) ? 'questionEditGrid' : 'questionGrid'; return (await gridRows(p, g)).map(r => r.slice(0, 5)); };
const activate = async p => {
  await openVersion(p, '3'); await clickBtn(p, 'Activate');
  await p.locator('.modal-dialog .btn-primary').last().click(); await L.settle(p, 1500);
};
const rowButton = async (p, code, name) => { await p.locator('.mx-name-questionEditGrid [role=row]').filter({ has: p.locator('[role=gridcell]').filter({ hasText: new RegExp('^\\s*' + code + '\\s*$') }) }).getByRole('button', { name, exact: true }).click(); await L.settle(p, 1200); };
const startInspection = async (p, no) => {
  await L.goto(p, 'inspections'); await openRow(p, 'inspectionGrid', no); await clickBtn(p, 'Start inspection');
  const confirm = p.locator('.modal-dialog:visible .btn-primary'); if (await confirm.count()) { await confirm.last().click(); await L.settle(p, 1500); }
};
const shownQuestions = async (p, no) => { await L.goto(p, 'inspections'); await openRow(p, 'inspectionGrid', no); return p.locator('.mx-name-answerList .sp-question').count(); };

module.exports = (T) => {
  T['T-301'] = async () => {
    await fresh();
    const w = await signIn('admin.wanda', 'checklists'); const z = await signIn('admin.zeno', 'checklists');
    await step('T-301', 'activate', 'draft-9-questions-93', w.page, async () => {
      await openVersion(w.page, '3'); const q = await questions(w.page); const sum = q.reduce((s, r) => s + Number(r[4]), 0);
      return (q.length === 9 && sum === 93) || `${q.length} questions, ${sum} points`;
    });
    await step('T-301', 'activate', 'last-changer-refused', w.page, async () => {
      const b = w.page.getByRole('button', { name: 'Activate', exact: true });
      if (await b.count()) { await b.click(); await w.page.locator('.modal-dialog .btn-primary').last().click(); await L.settle(w.page, 1500); }
      const r = (await versions(w.page)).find(x => x[0] === '3');
      return (r && r[1] === 'Draft' && drafts() === 1) || 'wanda activated her own change: ' + JSON.stringify(r);
    });
    await step('T-301', 'activate', 'zeno-activates', z.page, async () => {
      await activate(z.page); const v = await versions(z.page);
      const got = v.map(r => r[0] + ' ' + r[1]).join(', ');
      if (got !== '3 Active, 2 Retired, 1 Retired') return got + ' ' + await msg(z.page);
      return (v[0][2] === show(today()) && v[0][3] === 'Zeno Falk') || 'activated on/by: ' + JSON.stringify(v[0]);
    });
    await L.logout(z); await L.logout(w);
    await step('T-301', 'audit', 'activated', null, async () => {
      const l = (await auditLines()).filter(x => x[4] === 'Activated');
      return (l.length === 1 && l[0][1] === 'admin.zeno' && l[0][3] === '3') || 'audit: ' + JSON.stringify(l);
    });
  };

  T['T-302'] = async () => {
    await fresh();
    const z = await signIn('admin.zeno', 'checklists'); const p = z.page;
    const points = async code => (await questions(p)).find(r => r[1] === code)?.[4];
    await step('T-302', 'draft', 'v4-with-9-copies', p, async () => {
      await activate(p); await L.goto(p, 'checklists'); await clickBtn(p, 'Start a draft');
      const v = (await versions(p))[0]; if (!(v[0] === '4' && v[1] === 'Draft')) return 'no draft 4: ' + JSON.stringify(v) + await msg(p);
      await openVersion(p, '4'); const q = await questions(p); const sum = q.reduce((s, r) => s + Number(r[4]), 0);
      return (q.length === 9 && sum === 93 && q.map(r => r[1]).join() === 'Q1,Q2,Q3,Q4,Q5,Q6,Q7,Q8,Q9') || JSON.stringify(q);
    });
    await step('T-302', 'draft', 'no-second-start-while-a-draft-exists', p, async () => {
      await L.goto(p, 'checklists'); await L.settle(p, 1200); const n = await p.locator('.mx-name-startDraft').count(); const hint = await text(p, '.mx-name-draftHint');
      return (n === 0 && drafts() === 1 && /Version 4 is the draft/.test(hint)) || `buttons ${n}, drafts ${drafts()}, hint "${hint}"`;
    });
    await step('T-302', 'edit', 'q9-25-points-and-add-q10', p, async () => {
      await openVersion(p, '4'); await rowButton(p, 'Q9', 'Edit'); await fillField(p, 'Points', '25'); await save(p);
      await openVersion(p, '4'); if (await points('Q9') !== '25') return 'Q9 points ' + await points('Q9') + await msg(p);
      await clickBtn(p, 'Add question'); await fillField(p, 'Code', 'Q10'); await fillField(p, 'QuestionText', 'Knives are stored safely');
      await dlg(p).locator('label', { hasText: /^Minor$/ }).click(); await fillField(p, 'Points', '5');
      await save(p); await openVersion(p, '4'); const q = await questions(p); const last = q[q.length - 1];
      return (q.length === 10 && last[1] === 'Q10' && last[0] === '10') || 'last question ' + JSON.stringify(last) + await msg(p);
    });
    for (const bad of ['0', '26']) {
      await step('T-302', 'refusal', 'points-' + bad, p, async () => {
        await openVersion(p, '4'); await rowButton(p, 'Q10', 'Edit'); await fillField(p, 'Points', bad); await save(p);
        const m = await msg(p); const kept = await field(p, 'Points').inputValue().catch(() => ''); await closeAll(p);
        await openVersion(p, '4'); const now = await points('Q10');
        return (now === '5' && /1 to 25/.test(m) && kept === bad) || `Q10 now ${now}, message "${m}", kept "${kept}"`;
      });
    }
    await step('T-302', 'refusal', 'duplicate-code-Q1', p, async () => {
      await openVersion(p, '4'); await clickBtn(p, 'Add question'); await fillField(p, 'Code', 'Q1'); await fillField(p, 'QuestionText', 'Twice');
      await dlg(p).locator('label', { hasText: /^Minor$/ }).click(); await fillField(p, 'Points', '5'); await save(p);
      const m = await msg(p); await closeAll(p); await openVersion(p, '4'); const q = await questions(p);
      return (q.length === 10 && q.filter(r => r[1] === 'Q1').length === 1 && /already/i.test(m)) || `${q.length} questions, message "${m}"`;
    });
    await step('T-302', 'edit', 'remove-q10', p, async () => {
      await openVersion(p, '4'); await rowButton(p, 'Q10', 'Remove'); await p.locator('.modal-dialog .btn-primary').last().click(); await L.settle(p, 1500);
      await openVersion(p, '4'); const q = await questions(p);
      return (q.length === 9 && !q.some(r => r[1] === 'Q10')) || JSON.stringify(q.map(r => r[1]));
    });
    await step('T-302', 'readonly', 'v3', p, async () => {
      await openVersion(p, '3'); const q = await questions(p);
      let offered = 0; for (const name of ['Add question', 'Edit', 'Remove']) offered += await p.locator('.region-content').getByRole('button', { name, exact: true }).count();
      return (q.length === 9 && q[8][4] === '10' && offered === 0) || `${q.length} questions, Q9 ${q[8]?.[4]} points, ${offered} edit buttons`;
    });
    await L.logout(z);
  };

  T['T-303'] = async () => {
    await fresh();
    const r = await signIn('inspector.ravi', 'inspections');
    await step('T-303', 'version', 'ravi-starts-v2-8-answers', r.page, async () => {
      await startInspection(r.page, 'I-0006'); const shown = await shownQuestions(r.page, 'I-0006');
      return (answers('I-0006') === 8 && shown === 8) || `answers ${answers('I-0006')}, shown ${shown}: ${await msg(r.page)}`;
    });
    const z = await signIn('admin.zeno', 'checklists');
    await step('T-303', 'version', 'still-8-after-v3', r.page, async () => {
      await activate(z.page); const v = (await versions(z.page))[0];
      if (!(v[0] === '3' && v[1] === 'Active')) return 'v3 not activated: ' + JSON.stringify(v);
      const shown = await shownQuestions(r.page, 'I-0006');
      return (shown === 8 && answers('I-0006') === 8) || `I-0006 shows ${shown} questions, ${answers('I-0006')} answers`;
    });
    await L.logout(z);
    const a = await signIn('lead.amara', 'inspections'); const e = await signIn('inspector.elke', 'inspections');
    await step('T-303', 'version', 'new-start-shows-9', e.page, async () => {
      const open = async () => { await L.goto(a.page, 'inspections'); await openRow(a.page, 'inspectionGrid', 'I-0005'); };
      await open(); await clickBtn(a.page, 'Assign inspector'); await L.pickCombo(a.page, 'pickInspector', 'Elke'); await save(a.page);
      await open(); await clickBtn(a.page, 'Change date'); await fillField(a.page, 'PlannedDate', show(today())); await save(a.page);
      await startInspection(e.page, 'I-0005'); const shown = await shownQuestions(e.page, 'I-0005');
      return (shown === 9 && answers('I-0005') === 9) || `I-0005 shows ${shown}, ${answers('I-0005')} answers: ${await msg(e.page)} ${await msg(a.page)}`;
    });
    await L.logout(a); await L.logout(e); await L.logout(r);
  };

  T['T-304'] = async () => {
    const runs = [];
    for (let run = 1; run <= 3; run++) {
      await fresh();
      const z = await signIn('admin.zeno', 'checklists'); const w = await signIn('admin.wanda', 'checklists');
      await step('T-304', 'race', 'run-' + run, z.page, async () => {
        await activate(z.page); await L.goto(z.page, 'checklists'); await L.goto(w.page, 'checklists');
        await Promise.all([z, w].map(s => s.page.getByRole('button', { name: 'Start a draft', exact: true }).click()));
        await Promise.all([z, w].map(s => L.settle(s.page, 3000)));
        const m = [await msg(z.page), await msg(w.page)]; const refused = m.filter(x => /already a draft/i.test(x)).length;
        const d = drafts(), v4 = n('//Checklists.ChecklistVersion[VersionNumber=4]'), all = n('//Checklists.ChecklistVersion'), q = n('//Checklists.Question[Checklists.Question_ChecklistVersion/Checklists.ChecklistVersion/VersionNumber=4]');
        runs.push({ run, d, v4, refused });
        return (d === 1 && v4 === 1 && all === 4 && q === 9 && refused === 1) || `drafts ${d}, version 4 rows ${v4}, versions ${all}, questions of 4: ${q}, refusals ${refused}: ${m.join(' / ')}`;
      });
      await L.logout(z); await L.logout(w);
    }
    console.log('race runs', JSON.stringify(runs));
  };
};
