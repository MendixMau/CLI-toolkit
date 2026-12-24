// tests/integrity-run.js : the data-integrity pack (skills/data-integrity-pack.md) with 17 demo users and 6 seats. First the races (ONLY=race, on the demo data) and the
// invariants the tool cannot assert, then (ONLY=replay, after the journeys) every captured write sent again by the user who sent it, five users at a time next to the auditor.
// Before it: bin/integrity-plan.sh with the release package, and the journeys with INTEGRITY_CAPTURE=1 on the same data (no restore in between).
const I = require('../bin/integrity-lib.js'); const H = require('./h.js'); const { click, fill, pick, menu, row, rows, canSee, idle, badge, eq, iso, day, T, toWork } = H;
const N = process.env.ONLY || ''; const go = x => !N || N.split(',').includes(x);
const closeAll = async ss => { for (const s of ss) await s.close(); };
const shut = async p => { await H.L.closeDialogs(p); if (await p.locator('.modal-dialog:visible').count() && await canSee(p, 'Cancel')) await click(p, 'Cancel'); };
const press = (s, name) => H.btn(s.page, name).then(b => b.click()).then(() => idle(s.page, 900)).then(() => 'sent');
// the development runtime ends a session after 60 idle seconds: every open session says it is alive, as the client does in the background
const open_ = new Set(); const S0 = I.session; const session = async (...a) => { let s; try { s = await S0(...a); } catch (e) { if (!/login failed/.test(e.message)) throw e; await new Promise(r => setTimeout(r, 190000)); s = await S0(...a); }   // a seat left behind ends by itself after 3 minutes
  open_.add(s); const c = s.close; s.close = async () => { open_.delete(s); await c(); }; return s; };
setInterval(() => { for (const s of open_) s.call({ action: 'keepalive', params: {} }).catch(() => {}); }, 20000).unref();
(async () => {
  I.plan(); await I.start(); const A = 'Inspections.', X = 'Enforcement.';
  // decisions: a repeat that is right by design
  I.allowRepeat(X + 'ACT_Export', 'an export changes no record; each one writes its audit line (BR-48)');
  I.allowRepeat(X + 'ACT_Daily_Run', 'each run writes its audit line; a second run on a day changes no record (T-33 "again changes nothing")');
  I.allowRepeat(X + 'ACT_Penalty_Create', 'the button of the inspection may be pressed again once the earlier penalty is cancelled; one live penalty per inspection is asserted by INV-5');
  I.allowRepeat(A + 'ACT_Checklist_StartDraft', 'the button starts the draft at once, there is no form to leave; one draft at a time is asserted by INV-3');
  I.allowRepeat(A + 'ACT_Sync', 'the button synchronises at once; a synchronisation may be repeated at any time (BR-32)');
  I.allowRepeat(A + 'ACT_Answer_Compliant', 'answering again while the inspection is in progress is the purpose of the button');
  I.allowRepeat(A + 'ACT_Answer_NonCompliant', 'as above'); I.allowRepeat(A + 'ACT_Answer_NotApplicable', 'as above'); I.allowRepeat(A + 'ACT_Answer_SaveRemark', 'as above');
  if (go('race')) {
    let [a, b] = [await session('celia'), await session('dario')]; let y = await session('yuna'), v = await session('selma'); let code, no;
    await I.race({ action: A + 'ACT_Plan_Save', invariant: 'INV-1', name: 'two team leads plan one establishment', a, b, setup: async () => { await shut(a.page); await shut(b.page); code = await H.newEstablishment(a.page, H.L.uniq('Plan Race ')); },
      prepare: async s => { await shut(s.page); await menu(s.page, 'Inspections'); await click(s.page, 'Plan inspection'); await pick(s.page, 'establishmentBox', code); await fill(s.page, 'plannedBox', iso(toWork(day(9)))); }, submit: s => press(s, 'Save'),
      measure: async () => { await menu(v.page, 'Inspections'); return code ? (await H.openEst(v.page, code), rows(v.page, /I-\d{4}/).count()) : 0; }, expect: ({ m1 }) => m1 === 1 || `${m1} inspections` });
    const submitted = async () => { await shut(a.page); await shut(b.page); code = await H.newEstablishment(a.page, H.L.uniq('Approve Race ')); await H.plan(a.page, code, T, 'Yuna Hale'); no = await H.numberOf(a.page); await H.openInsp(y.page, no); await click(y.page, 'Start inspection'); await H.answer(y.page, { Q3: 'Non-compliant' }); await click(y.page, 'Submit'); };
    await I.race({ action: A + 'ACT_Inspection_Approve', name: 'two team leads approve one inspection', a, b, offsets: [0, 10], setup: submitted, prepare: s => H.openInsp(s.page, no), submit: s => press(s, 'Approve'),
      measure: async () => { await H.openInsp(v.page, no); return rows(v.page, /A-\d{4}/).count(); }, expect: ({ m1 }) => m1 === 1 || `${m1} corrective actions` });
    await closeAll([a, b, y]);
    [a, b] = [await session('fenna'), await session('hugo')];
    await I.race({ action: X + 'ACT_Penalty_Create', invariant: 'INV-5', name: 'two legal officers create a penalty', a, b, offsets: [0, 5, 10], setup: async () => { const p = a.page; await menu(p, 'Penalties'); const d = rows(p, 'Draft').filter({ hasText: 'Harbour' }); if (await d.count()) { const n = (await d.first().innerText()).match(/P-\d{4}/)[0]; for (const s of [a, b]) { await H.openPenalty(s.page, n); if (await canSee(s.page, 'Cancel penalty')) { await click(s.page, 'Cancel penalty'); if (await s.page.locator('.modal-dialog:visible').count()) { await fill(s.page, 'reasonBox', 'Next round').catch(() => {}); await click(s.page, 'Confirm'); } break; } } } },
      prepare: s => H.openInsp(s.page, 'I-0004'), submit: s => press(s, 'Create penalty'), measure: async () => { await menu(v.page, 'Penalties'); const t = await rows(v.page, /P-\d{4}/).allInnerTexts(); return t.filter(x => x.includes('Harbour') && !/Cancelled|Settled/.test(x)).length; }, expect: ({ m1 }) => m1 === 1 || `${m1} live penalties` });
    await closeAll([a, b]);
    [a, b] = [await session('zeno'), await session('zeno')]; const w = await session('wanda'); const list = async p => { await menu(p, 'Checklists'); return (await rows(p, /Draft|Active|Retired/).allInnerTexts()).join(' '); };
    const openDraft = async p => { await menu(p, 'Checklists'); await row(p, 'Draft'); };
    const activate = () => I.race({ action: A + 'ACT_Checklist_Activate', invariant: 'INV-2', name: 'two sessions activate one draft', a, b, offsets: [0], prepare: s => openDraft(s.page), submit: s => press(s, 'Activate'), measure: async () => ((await list(v.page)).match(/Active/g) || []).length, expect: ({ m1 }) => m1 === 1 || `${m1} active versions` });
    if (!(await list(v.page)).includes('Draft')) { await menu(w.page, 'Checklists'); await click(w.page, 'Start a draft'); await openDraft(w.page); await click(w.page, 'Add question'); await fill(w.page, 'codeBox', 'QR'); await fill(w.page, 'textBox', 'Race'); await H.radio(w.page, 'severityBox', 'Minor'); await fill(w.page, 'pointsBox', '3'); await click(w.page, 'Save'); }
    await activate();
    await I.race({ action: A + 'ACT_Checklist_StartDraft', invariant: 'INV-3', name: 'two sessions start a draft', a, b, offsets: [0], prepare: async s => { await menu(s.page, 'Checklists'); }, submit: s => press(s, 'Start a draft'), measure: async () => ((await list(v.page)).match(/Draft/g) || []).length, expect: ({ m1 }) => m1 === 1 || `${m1} drafts` });
    let n = 0; const planned = async () => { await menu(v.page, 'Audit trail'); await H.search(v.page, 'auditGridSearch', 'I-'); return 0; };
    await I.race({ action: X + 'ACT_Daily_Run', name: 'two runs of the daily processing at once', a, b: w, offsets: [0, 10], prepare: async s => { await menu(s.page, 'Daily processing'); await fill(s.page, 'processingBox', iso(day(12 + 9 * n))); }, submit: async s => { await press(s, 'Run daily processing'); n += 0.5; return Object.fromEntries(await Promise.all(['Actions became overdue', 'Penalties became late', 'Inspections planned'].map(async k => [k, +await H.tile(s.page, k)]))); }, measure: planned,
      expect: ({ outs }) => { const [p, q] = outs; for (const k in p) if (p[k] > 0 && q[k] > 0) return `both runs report "${k}": ${p[k]} and ${q[k]}`; return true; } });
    // custom invariants on everything the auditor sees
    const est = {}; await menu(v.page, 'Inspections'); const snap = await I.snapshot(v); const live = Object.values(snap.idx).filter(e => e.type === 'Inspections.Penalty' && e.a.State !== 'Cancelled'); const per = {}; for (const e of live) per[e.a['Inspections.Penalty_Inspection']] = (per[e.a['Inspections.Penalty_Inspection']] || 0) + 1;
    I.invariant('INV-5', !Object.entries(per).some(([k, x]) => k !== 'undefined' && x > 1), `${live.length} live penalties on ${Object.keys(per).length} inspections`);
    const open = Object.values(snap.idx).filter(e => e.type === 'Inspections.Inspection' && ['Planned', 'InProgress', 'Submitted'].includes(e.a.State)); for (const e of open) est[e.a['Inspections.Inspection_Establishment']] = (est[e.a['Inspections.Inspection_Establishment']] || 0) + 1;
    I.invariant('INV-1', !Object.entries(est).some(([k, x]) => k !== 'undefined' && x > 1), `${open.length} open inspections on ${Object.keys(est).length} establishments`);
    const smp = Object.values(snap.idx).filter(e => e.type === 'Inspections.Sample'); const reqs = await (await fetch((process.env.MOCK || 'http://localhost:9090') + '/control/requests')).json().catch(() => ({ requests: [] })); const by = {}; for (const r of reqs.requests || []) if (r.body && r.body.sampleNumber) (by[r.body.requestId] = by[r.body.requestId] || new Set()).add(r.body.sampleNumber);
    I.invariant('INV-4', !Object.values(by).some(s => s.size > 1), `${Object.keys(by).length} request ids at the laboratory, each for one sample; the double press is T-38 (${smp.length} samples in lists)`);
    await closeAll([a, b, w, v]);
  }
  if (!go('race')) for (const l of require('fs').readFileSync('docs/integrity/results.jsonl', 'utf8').split('\n').filter(Boolean)) I.results.push(JSON.parse(l));   // the races of the run before, on the same build
  if (go('replay')) {
    const cap = I.loadCapture().filter(c => c.action !== '?'); const whos = [...new Set(cap.filter(c => c.write).map(c => c.who))].filter(w => w !== 'selma'); let mine = ['selma'];
    for (let i = 0; i < whos.length; i += 4) { const v = await session('selma', { capture: false }); const ss = []; for (const w of whos.slice(i, i + 4)) ss.push(await session(w, { capture: false })); await I.replay([...ss, v], v, cap.filter(c => [...mine, ...whos.slice(i, i + 4)].includes(c.who))); mine = []; await closeAll([...ss, v]); }
    const v = await session('selma', { capture: false }); const ss = [await session('celia', { capture: false }), await session('ravi', { capture: false }), await session('zeno', { capture: false })]; await I.openSweep(ss, v); I.assertInvariants(await I.snapshot(v)); await closeAll([...ss, v]);
  }
  const f = I.finish(); await I.stop(); process.exit(f.fails ? 1 : 0);
})().catch(e => { console.error('integrity: ' + e.stack); process.exit(2); });
