// The canary's journeys. Every journey makes its own parcel (L.uniq), so each can run in any lane.
'use strict';
const L = require('./lib.js');
const T = {}, TAGS = {};
const check = (row, scenario, step, ok, seen) => L.record({ row, scenario, step, result: ok ? 'PASS' : 'FAIL', ...(ok ? {} : { defect: String(seen).slice(0, 200) }) });
const line = (page, code) => page.locator('.mx-name-parcelLine', { hasText: code });

// Create a parcel as the clerk through the menu's page and the form; read it back as the viewer (the data rung).
async function parcel(id, weight, fee) {
  const code = L.uniq('P');
  const s = await L.login('clerk');
  try {
    await s.page.click('.mx-name-newButton');
    await s.page.fill('.mx-name-codeBox input', code);
    await s.page.fill('.mx-name-weightBox input', weight);
    await s.page.click('.mx-name-saveButton');
    await line(s.page, code).waitFor().catch(() => {});
    const seen = await line(s.page, code).allTextContents();
    check(id, 'register', `clerk sees ${weight} kg at fee ${fee}`, seen.length === 1 && Number(seen[0].split('|')[1]) === fee, seen.join() || await L.errors(s.page));
  } finally { await L.logout(s); }
  const v = await L.login('viewer');
  try {
    await line(v.page, code).waitFor().catch(() => {});
    check(id, 'register', 'viewer reads the parcel back', await line(v.page, code).count() === 1, 'not listed');
  } finally { await L.logout(v); }
}
T['T-01'] = () => parcel('T-01', '10', 5);
T['T-02'] = () => parcel('T-02', '10.01', 12.5);
T['T-03'] = async () => {                       // refusal: no code
  const s = await L.login('clerk');
  try {
    await s.page.click('.mx-name-newButton');
    await s.page.fill('.mx-name-weightBox input', '3');
    await s.page.click('.mx-name-saveButton');
    await s.page.locator('.modal-dialog', { hasText: 'Enter a code.' }).first().waitFor().catch(() => {});
    const said = await L.errors(s.page);
    check('T-03', 'refusal', 'an empty code is refused with a message', /Enter a code/.test(said), said || 'no message');
  } finally { await L.logout(s); }
};
for (let i = 4; i <= 10; i++) { const id = 'T-' + String(i).padStart(2, '0'); T[id] = () => parcel(id, i % 2 ? '25' : '2', i % 2 ? 12.5 : 5); }
for (const id of Object.keys(T)) TAGS[id] = { touches: [] };
module.exports = { T, TAGS };
if (require.main === module) (async () => { await L.start(); try { for (const id of Object.keys(T)) await T[id](); } finally { await L.stop(); } })();
