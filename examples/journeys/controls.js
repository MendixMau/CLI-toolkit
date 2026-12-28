// The positive controls of journeys.js: the same walks with one thing wrong each, and the claim that must notice it.
// In a project: tests/controls.js. Run `node tests/controls.js` after a green run and again when a journey changes.
// Its results go to docs/progress/controls.jsonl, never to tests/results.jsonl: a red made on purpose is no result.
const fs = require('fs'), path = require('path');
const L = require('./lib.js'), { J } = require('./journeys.js');
const OUT = path.join(__dirname, '..', 'docs', 'progress', 'controls.jsonl');

// [journey, what is wrong, how it is walked, the step that must go red]. Every step before that one must stay green.
// Every step of journeys.js has one, except T-05 `server`: the control for it is the app without the rule (examples/README.md).
// A step stops at its first red, so a later part of the same step is not shown apart: in T-01 the name and the row text, in
// T-05 `list` that their own request is there, in T-03 that the form closed.
const CONTROLS = [
  ['T-01', 'an approver walks the requester\'s journey', { as: 'approver' }, 'home'],
  ['T-02', 'another row is tapped', { tap: 'EQ-03' }, 'open'],
  ['T-02', 'the reason is filled in where it should be empty', { typed: 'Already there' }, 'refuse'],
  ['T-02', 'the submit button is not tapped', { submit: false }, 'submit'],
  ['T-02', 'the link to another item is asked for', { link: 'EQ-03' }, 'stored'],
  ['T-02', 'a second request is made in between', { again: true }, 'stored'],
  ['T-02', 'a request nobody submitted is looked for', { find: 'Never submitted' }, 'read back'],
  ['T-03', 'Submit is tapped where Cancel was meant', { button: 'submitButton' }, 'cancel'],
  ['T-04', 'another page is opened', { open: 'Requests' }, 'read'],
  ['T-04', 'Refresh is not tapped', { refresh: false }, 'refresh'],
  ['T-05', 'the second person is the first one', { other: 'requester' }, 'list'],
];

(async () => {
  let bad = 0; fs.mkdirSync(path.dirname(OUT), { recursive: true });
  await L.start();
  try {
    for (const [id, wrong, act, claim] of CONTROLS) {
      const seen = []; let crash = '';
      const step = async (row, scenario, name, page, fn) => {
        if (seen.some(x => !x.ok)) return false;   // after the first red the walk proves nothing more
        let r; try { r = await fn(); } catch (e) { r = 'crash: ' + String(e.message).split('\n')[0]; }
        const x = { scenario, ok: r === true, why: r === true ? '' : String(r) }; seen.push(x); return x.ok;
      };
      await J[id](step, act).catch(e => { crash = String(e.message).split('\n')[0]; });
      const last = seen[seen.length - 1] || {};
      // The named claim, by an answer it gave. A crash or a blind query is red for another reason and proves nothing.
      const caught = !crash && !last.ok && last.scenario === claim && !/^crash: |BLIND/.test(last.why);
      if (!caught) bad++;
      const line = { t: new Date().toISOString(), id, wrong, claim, control: caught ? 'CAUGHT' : 'MISSED', red: last.ok === false ? last.scenario : '', why: crash || last.why || '' };
      fs.appendFileSync(OUT, JSON.stringify(line) + '\n'); console.log(`${line.control} ${id} ${claim}: ${wrong} -> ${line.why || 'no red'}`);
    }
  } finally { await L.stop(); }
  console.log(`controls: ${CONTROLS.length - bad} of ${CONTROLS.length} caught`); process.exitCode = bad ? 1 : 0;
})();
