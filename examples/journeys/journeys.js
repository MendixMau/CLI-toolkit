// Five worked journeys, the smallest one first, over the invented booking app (booking-app.example.scm beside this file).
// In a project this file is tests/journeys.js; tests/lib.js and bin/journeys-run.js are installed by bin/init-project.sh.
// Field by field: skills/journey-examples.md. The rules it obeys: skills/journey-proof.md.
//
// Each journey is a function (step, act) => ... so that controls.js can walk the same journey with ONE thing wrong and
// show that the claim it names goes red. `act` is what the hands do; what is expected stays fixed in the claims.
// Two exceptions, `link` and `find`: they ask for a wrong answer, because no wrong tap reaches those two checks.
const L = require('./lib.js');
const mcp = (kind, forms) => require('../bin/journeys-run.js').mcp(kind, forms);   // loaded late: that file loads this one
const { login, logout, settle, menu, uniq } = L;

const w = (page, name) => page.locator('.mx-name-' + name);
const text = async loc => (await loc.innerText()).replace(/\s+/g, ' ').trim();
const rowWith = (page, list, words) => w(page, list).locator('li').filter({ hasText: words });
// The landing guard: the page heading, before anything else is read. A wrong page never answers a later question.
const landed = async (page, widget, heading) => {
  const h = w(page, widget); if (await h.count() !== 1) return `not on ${heading}, but on: ${await page.title()}`;
  return (await text(h)) === heading || 'heading: ' + await text(h);
};
const signedInAs = async (page, name) => (await page.evaluate(() => window.mx.session.getUserObject().get('Name'))) === name;
const rowTexts = async (page, list) => (await w(page, list).locator('li').allInnerTexts()).map(t => t.replace(/\s+/g, ' ').trim());
// Stored rows, read from the database and not from the screen: SELECT ... AS Total, one number.
function stored(oql) {
  const r = mcp('read', `(app-query "${oql}")`), hit = /"?Total"?\s+"?(\d+)"?/.exec(r.out);
  if (!r.ok || !hit) throw new Error('BLIND: the database gave no answer: ' + r.out.trim().slice(0, 160));
  return Number(hit[1]);
}
const requests = () => stored('SELECT COUNT(*) AS Total FROM Booking.BookingRequest');
const equipment = () => stored('SELECT COUNT(*) AS Total FROM Booking.Equipment');

// One request from the menu to the list. For a journey that needs a request but is not about making one.
async function book(p, title) {
  await menu(p, 'Equipment'); await rowWith(p, 'equipmentList', 'EQ-01').locator('.mx-name-bookButton').click(); await settle(p);
  await w(p, 'titleTextBox').locator('input').fill(title); await w(p, 'submitButton').click({ delay: 100 }); await settle(p);
}

const J = {};

// ---- The smallest journey worth having: who is signed in, where they land, one text from the right place.
J['T-01'] = async (step, act = { as: 'requester' }) => {
  const s = await login(act.as), p = s.page;
  await step('T-01', 'home', 'a requester lands on Equipment and sees what can be booked', p, async () => {
    const at = await landed(p, 'equipmentTitle', 'Equipment'); if (at !== true) return at;
    if (!await signedInAs(p, 'requester')) return 'signed in as somebody else';
    const rows = await rowTexts(p, 'equipmentList');
    return rows.filter(r => r.startsWith('EQ-01 Laser level')).length === 1 || 'rows: ' + rows.join(' | ');
  });
  await logout(s);
};

// ---- The full journey: one user goal (book the item I tapped), from the menu to the other person's screen.
J['T-02'] = async (step, act = {}) => {
  const { tap = 'EQ-02', typed = '', submit = true, again = false, link = 'EQ-02', find = '' } = act;   // the right walk; a control changes one
  const title = uniq('Site survey ');   // unique per run: "it exists" cannot be true because of an earlier run
  let before = 0;
  const s = await login('requester'), p = s.page;
  await step('T-02', 'open', 'the form names the item that was tapped, not another one', p, async () => {
    if (!await signedInAs(p, 'requester')) return 'signed in as somebody else';
    await menu(p, 'Equipment'); const at = await landed(p, 'equipmentTitle', 'Equipment'); if (at !== true) return at;
    before = requests();
    await rowWith(p, 'equipmentList', tap).locator('.mx-name-bookButton').click(); await settle(p);
    const t = await text(w(p, 'equipmentText'));
    return t === 'EQ-02 Pressure tester' || 'the form says: ' + t;
  });
  await step('T-02', 'refuse', 'without a reason the form says what is missing and stores nothing', p, async () => {
    if (typed) await w(p, 'titleTextBox').locator('input').fill(typed);
    await w(p, 'submitButton').click(); await settle(p);
    const field = w(p, 'titleTextBox'), t = await field.count() ? await text(field) : 'the form closed';
    return (t.includes('Say what you need it for.') && requests() === before) || `field: ${t}, stored: ${requests() - before}`;
  });
  // Straight from the field to the button: no Tab, no blur, no retry. The message under the field closes when the field
  // is left, the button moves up, and a real finger can miss it. delay = the finger's press.
  await step('T-02', 'submit', 'the first tap after typing submits: the request is the first row of the list, Submitted', p, async () => {
    await w(p, 'titleTextBox').locator('input').fill(title);
    if (submit) await w(p, 'submitButton').click({ delay: 100 }); await settle(p);
    const at = await landed(p, 'requestTitle', 'Requests'); if (at !== true) return at;
    const first = (await rowTexts(p, 'requestList'))[0]; return first === `${title}, Submitted` || 'first row: ' + first;
  });
  if (again) await book(p, uniq('Second '));
  await step('T-02', 'stored', 'exactly one row was added, linked to the tapped item', p, async () => {
    const linked = stored(`SELECT COUNT(*) AS Total FROM Booking.BookingRequest WHERE Title = '${title}' AND Booking.BookingRequest/Booking.BookingRequest_Equipment/Booking.Equipment/EquipmentCode = '${link}'`);
    return (requests() === before + 1 && linked === 1) || `added ${requests() - before}, linked to ${link}: ${linked}`;
  });
  await logout(s);
  // The other person, on a session of their own: what the requester's page still holds in memory proves nothing.
  const a = await login('approver'), q = a.page;
  await step('T-02', 'read back', 'the approver sees the request', q, async () => {
    if (!await signedInAs(q, 'approver')) return 'signed in as somebody else';
    await menu(q, 'Requests'); const at = await landed(q, 'requestTitle', 'Requests'); if (at !== true) return at;
    const want = `${find || title}, Submitted`, rows = await rowTexts(q, 'requestList');
    return rows.filter(r => r === want).length === 1 || `no row "${want}" in: ${rows.slice(0, 5).join(' | ')}`;
  });
  await logout(a);
};

// ---- "Nothing happened" needs proof that something could have: the same count sees the equipment rows.
J['T-03'] = async (step, act = { button: 'cancelButton' }) => {
  const title = uniq('Changed my mind ');
  const s = await login('requester'), p = s.page;
  await step('T-03', 'cancel', 'Cancel closes the form and stores nothing', p, async () => {
    await menu(p, 'Equipment'); const at = await landed(p, 'equipmentTitle', 'Equipment'); if (at !== true) return at;
    const before = requests();
    await rowWith(p, 'equipmentList', 'EQ-01').locator('.mx-name-bookButton').click(); await settle(p);
    await w(p, 'titleTextBox').locator('input').fill(title);
    await w(p, act.button).click({ delay: 100 }); await settle(p);
    const closed = await w(p, 'titleTextBox').count() === 0, added = requests() - before, live = equipment() >= 3;
    return (closed && added === 0 && live) || `closed ${closed}, added ${added}, the count sees other rows ${live}`;
  });
  await logout(s);
};

// ---- No stored rows: the supplier's service owns the data. No data claim here, and that is said, not left out.
J['T-04'] = async (step, act = {}) => {
  const { open = 'Supplier catalogue', refresh = true } = act;
  const s = await login('approver'), p = s.page;
  await step('T-04', 'read', 'the catalogue shows the supplier\'s items', p, async () => {
    await menu(p, open); const at = await landed(p, 'catalogueTitle', 'Supplier catalogue'); if (at !== true) return at;
    const rows = await w(p, 'catalogueList').locator('li').allInnerTexts();
    return rows.map(r => r.trim()).join('|') === 'SUP-100 Moisture meter|SUP-200 Sound meter' || 'rows: ' + rows.join('|');
  });
  await step('T-04', 'refresh', 'Refresh asks the supplier again and keeps the list', p, async () => {
    const first = await text(w(p, 'loadText'));
    if (refresh) await w(p, 'refreshButton').click(); await settle(p);
    const t = await text(w(p, 'loadText')), n = await w(p, 'catalogueList').locator('li').count();
    return (first === 'Loaded 1 times' && t === 'Loaded 2 times' && n === 2) || `${first} -> ${t}, ${n} rows`;
  });
  await logout(s);
};

// ---- Who may see what: two people with the same role. One role signed in once can never show this rule is missing.
J['T-05'] = async (step, act = {}) => {
  const { other = 'requester2' } = act, name = L.U[other] || other;
  const theirs = uniq('First person '), own = uniq('Second person ');
  const a = await login('requester'); await book(a.page, theirs); await logout(a);
  const s = await login(other), p = s.page;
  await step('T-05', 'list', 'a requester sees their own request and not the one of another requester', p, async () => {
    if (!await signedInAs(p, name)) return 'signed in as somebody else';
    await book(p, own); const at = await landed(p, 'requestTitle', 'Requests'); if (at !== true) return at;
    const made = stored(`SELECT COUNT(*) AS Total FROM Booking.BookingRequest WHERE Title = '${theirs}'`);   // it must be there to be hidden
    const rows = await rowTexts(p, 'requestList'), sees = t => rows.includes(`${t}, Submitted`);
    return (made === 1 && sees(own) && !sees(theirs)) || `stored ${made}, sees own ${sees(own)}, sees the other's ${sees(theirs)}`;
  });
  // The list could hide it on the page only. The same question to the server, answered with this person's rights.
  await step('T-05', 'server', 'the server does not give it to them either', p, async () => {
    const got = title => { const r = mcp('read', `(length (app-query "//Booking.BookingRequest[Title = '${title}']" 'xpath '(user "${name}")))`);
      const n = /\(value (\d+)\)/.exec(r.out); if (!r.ok || !n) throw new Error('BLIND: no answer: ' + r.out.trim().slice(0, 160)); return Number(n[1]); };
    return (got(own) === 1 && got(theirs) === 0) || `own ${got(own)}, the other's ${got(theirs)}`;
  });
  await logout(s);
};

const T = Object.fromEntries(Object.entries(J).map(([id, walk]) => [id, () => walk(L.step)]));
// touches: T-02 and T-03 count the stored requests and T-05 adds some, so they never run side by side (skills/parallel-journeys.md).
const TAGS = { 'T-01': {}, 'T-02': { touches: ['requests'] }, 'T-03': { touches: ['requests'] }, 'T-04': {}, 'T-05': { touches: ['requests'] } };
const SEED = async () => ({ equipment: equipment() });

module.exports = { T, TAGS, SEED, J };
if (require.main === module) (async () => {
  await L.start();
  try { for (const id of process.argv.slice(2).length ? process.argv.slice(2) : Object.keys(T)) await T[id](); } finally { await L.stop(); }
})();
