// The journey: happy path, one refusal per rule, cross-user refusals. One script, three lanes with their own data.
//   DEMO_PW=... node tests/journey.js            all lanes
//   LANE=items|reports|categories|empty          one lane
//   BREAK=1                                      control run: one expected message is changed, the run must fail there
const { BASE, errors, launch, login, logout, settle, track, n, menu, pick } = require('./app.js');
const day = d => { const t = new Date(Date.now() - d * 864e5); return t.toLocaleDateString('en-GB', { day: '2-digit', timeZone: 'UTC' }) + ' ' + ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][t.getUTCMonth()] + ' ' + t.getUTCFullYear(); };
const tag = Date.now().toString(36).slice(-5);
const results = [];
const only = process.env.LANE;
async function step(id, name, fn) {
  try { await fn(); results.push({ id, ok: true }); console.log(`PASS ${id} ${name}`); }
  catch (e) { results.push({ id, ok: false }); console.log(`FAIL ${id} ${name}: ${e.message.split('\n').slice(0, 2).join(' ').slice(0, 260)}`); }
}
const eq = (a, b, what) => { if (a !== b) throw new Error(`${what}: expected "${b}", got "${a}"`); };
async function sees(p, text) { await p.getByText(text, { exact: false }).filter({ visible: true }).first().waitFor({ timeout: 6000 }).catch(() => { throw new Error(`text not on the page: "${text}"`); }); }
async function hidden(p, name) { const c = await n(p, name).filter({ visible: true }).count(); if (c) throw new Error(`${name} is offered but should not be`); }
async function shown(p, name) { await n(p, name).filter({ visible: true }).first().waitFor({ timeout: 6000 }).catch(() => { throw new Error(`${name} is not offered`); }); }
const text = async (p, name) => (await n(p, name).first().innerText()).trim();
const field = (p, name) => n(p, name).locator('input,textarea').first();
async function click(p, name) { await n(p, name).filter({ visible: true }).last().click(); await settle(p); }
async function cells(p) { return p.locator('.widget-datagrid .tr[role="row"], .widget-datagrid [role="row"]').filter({ has: p.locator('[role="gridcell"]') }).allInnerTexts(); }
async function search(p, value) { await field(p, 'searchInput').fill(value); await p.waitForTimeout(700); await settle(p); }
async function options(p, name) { await n(p, name).locator('input').first().click(); await p.waitForTimeout(300); const o = await p.locator('.widget-combobox-item:visible').allInnerTexts(); await n(p, name).locator('input').first().press('Tab'); await p.waitForTimeout(150); return o.map(s => s.trim()); }
async function fillItem(p, o) {
  if (o.title !== undefined) await field(p, 'titleInput').fill(o.title);
  if (o.category) await pick(p, 'categoryInput', o.category);
  if (o.found !== undefined) { await field(p, 'foundDateInput').fill(typeof o.found === 'number' ? day(o.found) : o.found); await field(p, 'foundDateInput').press('Tab'); }
  if (o.place !== undefined) await field(p, 'foundPlaceInput').fill(o.place);
  if (o.desk) await pick(p, 'deskInput', o.desk);
  if (o.description !== undefined) await field(p, 'descriptionInput').fill(o.description);
}
async function register(p, o) { await menu(p, 'Found items'); await click(p, 'registerButton'); await fillItem(p, { place: 'Tram 1', ...o }); await click(p, 'saveButton'); await shown(p, 'keepValue'); return { number: await text(p, 'number'), url: p.url() }; }
async function report(p, o) {
  await menu(p, 'Loss reports'); await click(p, 'registerButton');
  await field(p, 'passengerInput').fill(o.name); await field(p, 'contactInput').fill(o.contact || '555 0199'); await pick(p, 'categoryInput', o.category);
  await field(p, 'lostDateInput').fill(day(o.lost)); await field(p, 'lostDateInput').press('Tab'); await field(p, 'descriptionInput').fill(o.description || 'Journey ' + tag);
  await click(p, 'saveButton'); await shown(p, 'contactValue'); return { number: await text(p, 'number'), url: p.url() };
}
async function open(p, url) { await p.goto(url); await settle(p); await p.waitForTimeout(300); }
const history = async p => (await p.locator('.mx-name-historyEvent').allInnerTexts()).map(s => s.trim());
const details = async p => (await p.locator('.mx-name-historyDetail').allInnerTexts()).map(s => s.trim());
const serial = s => Number(s.split('-').pop());

async function items(b) {
  const marit = await login(b, 'clerk.marit'), adaeze = await login(b, 'super.adaeze', 1440), sanne = await login(b, 'clerk.sanne');
  let first, a, r;
  await step('J01', 'UC-01 name, role and desk in the top bar, Start active on first landing', async () => { eq(await text(marit, 'staffLabel'), 'Marit Dekens · Clerk, Millgate', 'top bar'); });
  await step('J02', 'UC-01 every count opens a list with exactly that many rows (clerk, supervisor)', async () => {
    for (const p of [marit, adaeze]) for (const [tile, list] of [['storedTile'], ['reservedTile'], ['transitTile'], ['overdueTile'], ['reportTile']]) {
      await menu(p, 'Start'); const c = Number(await text(p, tile + 'Count')); await n(p, tile).click(); await settle(p);
      const pager = c > 0 ? (await p.locator('.widget-datagrid .paging-status, .widget-datagrid [class*=paging]').first().innerText()).match(/of (\d+)/) : null;
      eq(c > 0 ? Number(pager && pager[1]) : (await cells(p)).filter(x => /\d{4}/.test(x)).length, c, p.user + ' ' + tile);
    } });
  await step('J03', 'BR-02 refusals: blank title, no category, future date, no place; typed values stay', async () => {
    await menu(marit, 'Found items'); await click(marit, 'registerButton'); await hidden(marit, 'deskInput');
    await fillItem(marit, { title: '   ', found: -1, place: '', description: 'kept text' }); await click(marit, 'saveButton');
    await sees(marit, 'Enter a title, 200 characters at most.'); await sees(marit, 'Choose a category.'); await sees(marit, process.env.BREAK ? 'The found date must be a Tuesday.' : 'The found date cannot be in the future.');
    await sees(marit, 'Enter the place where the item was found'); await sees(marit, 'The item is not saved yet. Check the marked fields.'); eq(await field(marit, 'descriptionInput').inputValue(), 'kept text', 'description');
  });
  await step('J04', 'BR-02 31 days back refused, 30 accepted; inactive category not offered', async () => {
    const o = await options(marit, 'categoryInput'); if (o.some(x => x.includes('Ski'))) throw new Error('Ski equipment is offered');
    await fillItem(marit, { title: `Old hat ${tag}`, category: 'Clothing', found: 31, place: 'Tram 3' }); await click(marit, 'saveButton'); await sees(marit, `not before ${day(30)}`);
    await fillItem(marit, { found: 30 }); await click(marit, 'saveButton'); await shown(marit, 'keepValue'); first = await text(marit, 'number');
    eq(await text(marit, 'keepValue'), day(0), 'keep until'); eq((await history(marit)).join(), 'Registered', 'history');
  });
  await step('J05', 'BR-01 numbers count up by one; the refused tries used none; BR-15 a double click makes one item', async () => {
    await menu(marit, 'Found items'); await click(marit, 'registerButton'); await fillItem(marit, { title: `Twice ${tag}`, category: 'Clothing', found: 8, place: 'Tram 2' });
    await n(marit, 'saveButton').dblclick(); await settle(marit); await shown(marit, 'keepValue'); a = { number: await text(marit, 'number'), url: marit.url() };
    if (!/^MIL-\d{4}-\d{4,}$/.test(a.number)) throw new Error('number ' + a.number); eq(serial(a.number), serial(first) + 1, 'serial');
    await menu(marit, 'Found items'); await search(marit, `twice ${tag}`); eq((await cells(marit)).length, 1, 'items after a double click');
  });
  await step('J06', 'BR-05 edit: new category sets a new keep-until date and one Edited line; date 31 days before registration refused', async () => {
    await open(marit, a.url); await click(marit, 'editButton'); await fillItem(marit, { found: 31 }); await click(marit, 'saveButton'); await sees(marit, 'at most 30 days before the registration');
    await fillItem(marit, { found: 8, category: 'Bags', title: `Twice ${tag} edited` }); await click(marit, 'saveButton'); await shown(marit, 'keepValue');
    eq(await text(marit, 'keepValue'), day(8 - 60), 'keep until'); eq((await history(marit)).join(), 'Edited,Registered', 'history'); eq(await text(marit, 'number'), a.number, 'number');
    await click(marit, 'editButton'); await fillItem(marit, { category: 'Clothing' }); await click(marit, 'saveButton'); await shown(marit, 'keepValue');
  });
  await step('J07', 'BR-06 only fitting reports are offered (category, lost date)', async () => {
    r = await report(marit, { name: `Fit ${tag}`, category: 'Clothing', lost: 8 }); await report(marit, { name: `Late ${tag}`, category: 'Clothing', lost: 7 }); await report(marit, { name: `Other ${tag}`, category: 'Bags', lost: 9 });
    await open(marit, a.url); await click(marit, 'reserveButton'); await sees(marit, `Fit ${tag}`); const t = await marit.locator('.modal-dialog, .mx-window').innerText();
    if (t.includes(`Late ${tag}`) || t.includes(`Other ${tag}`)) throw new Error('a report that does not fit is offered');
  });
  await step('J08', 'UC-06 reserve, then cancel: both go back, history names the report', async () => {
    await marit.locator('.modal-dialog [role="row"], .mx-window [role="row"]').filter({ hasText: `Fit ${tag}` }).locator('.mx-name-reserveButton').click(); await settle(marit);
    eq(await text(marit, 'state'), 'Reserved', 'state'); eq((await history(marit))[0] + ' ' + (await details(marit))[0], 'Reserved ' + r.number, 'history'); await hidden(marit, 'editButton'); await hidden(marit, 'sendButton');
    await click(marit, 'openReportButton'); eq(await text(marit, 'state'), 'Matched', 'report'); await hidden(marit, 'editButton'); await hidden(marit, 'withdrawButton'); await sees(marit, a.number);
    await open(marit, a.url); await click(marit, 'cancelButton'); await click(marit, 'confirmButton'); eq(await text(marit, 'state'), 'Stored', 'state');
    eq((await history(marit))[0] + ' ' + (await details(marit))[0], 'Reservation cancelled ' + r.number, 'history'); await open(marit, r.url); eq(await text(marit, 'state'), 'Open', 'report');
  });
  await step('J09', 'BR-08 hand over: receiver and document mandatory, no waiver for a clerk, fee EUR 3.00 at 8 days', async () => {
    await open(marit, a.url); await click(marit, 'reserveButton'); await marit.locator('[role="row"]').filter({ hasText: `Fit ${tag}` }).locator('.mx-name-reserveButton').click(); await settle(marit);
    await click(marit, 'handOverButton'); eq(await text(marit, 'daysValue'), '8', 'days'); eq(await text(marit, 'amountValue'), 'EUR 3.00', 'fee'); eq(await field(marit, 'receiverInput').inputValue(), `Fit ${tag}`, 'receiver'); await hidden(marit, 'waiveInput');
    await field(marit, 'receiverInput').fill('  '); await click(marit, 'confirmButton'); await sees(marit, 'Enter the name of the receiver'); await sees(marit, 'Choose the identity document you have seen.');
  });
  await step('J10', 'BR-15 a hand-over whose reservation was cancelled meanwhile is refused, nothing is written', async () => {
    await open(adaeze, a.url); await click(adaeze, 'cancelButton'); await click(adaeze, 'confirmButton');
    await field(marit, 'receiverInput').fill('Aunt Fit'); await marit.getByText('Passport').click(); await click(marit, 'confirmButton'); await sees(marit, 'This item has changed since you opened this page. It is now Stored');
    eq(await field(marit, 'receiverInput').inputValue(), 'Aunt Fit', 'typed name'); await click(marit, 'closeButton'); await open(marit, a.url); eq(await text(marit, 'state'), 'Stored', 'state');
  });
  await step('J11', 'UC-07 hand over with a double click: one handover, fee kept, report Returned, history tells no receiver', async () => {
    await click(marit, 'reserveButton'); await marit.locator('[role="row"]').filter({ hasText: `Fit ${tag}` }).locator('.mx-name-reserveButton').click(); await settle(marit); await click(marit, 'handOverButton');
    await field(marit, 'receiverInput').fill('Aunt Fit'); await marit.getByText('Driving licence').click(); await n(marit, 'confirmButton').dblclick(); await settle(marit);
    eq(await text(marit, 'state'), 'Returned', 'state'); eq(await n(marit, 'receiverValue').count(), 1, 'handovers'); eq(await text(marit, 'receiverValue'), 'Aunt Fit', 'receiver'); eq(await text(marit, 'feeChargedValue'), 'EUR 3.00', 'charged');
    eq((await history(marit))[0], 'Returned', 'history'); if ((await n(marit, 'historyList').innerText()).includes('Aunt')) throw new Error('receiver in the history'); for (const x of ['handOverButton', 'reserveButton', 'editButton', 'sendButton']) await hidden(marit, x);
    await open(marit, r.url); eq(await text(marit, 'state'), 'Returned', 'report');
  });
  await step('J12', 'BR-08 a valuable item is handed over only with a reservation', async () => {
    const v = await register(marit, { title: `Phone ${tag}`, category: 'Electronics', found: 9 }); await hidden(marit, 'handOverButton'); await sees(marit, 'Valuable item: reserve it for a loss report first.');
    const vr = await report(marit, { name: `Valuable ${tag}`, category: 'Electronics', lost: 9 }); await open(marit, v.url); await click(marit, 'reserveButton'); await marit.locator('[role="row"]').filter({ hasText: vr.number }).locator('.mx-name-reserveButton').click(); await settle(marit); await shown(marit, 'handOverButton');
  });
  await step('J13', 'BR-08 waiver: supervisor only, reason mandatory, calculated fee kept, EUR 0.00 charged; no waiver at 7 days', async () => {
    const x = await register(adaeze, { title: `Coat ${tag}`, category: 'Clothing', found: 15, desk: 'Millgate' }); await click(adaeze, 'handOverButton'); eq(await text(adaeze, 'amountValue'), 'EUR 3.50', 'fee at 15 days');
    await field(adaeze, 'receiverInput').fill('Coat owner'); await adaeze.getByText('Identity card').click(); await n(adaeze, 'waiveInput').locator('input').click(); await settle(adaeze); await click(adaeze, 'confirmButton'); await sees(adaeze, 'Enter the reason for waiving the fee');
    await field(adaeze, 'reasonInput').fill('Tram delay'); await click(adaeze, 'confirmButton'); eq(await text(adaeze, 'feeCalculatedValue'), 'EUR 3.50', 'calculated'); eq(await text(adaeze, 'feeChargedValue'), 'EUR 0.00', 'charged'); eq(await text(adaeze, 'waiverValue'), 'Tram delay', 'reason');
    await register(adaeze, { title: `Fresh ${tag}`, category: 'Clothing', found: 7, desk: 'Millgate' }); await click(adaeze, 'handOverButton'); eq(await text(adaeze, 'amountValue'), 'EUR 0.00', 'fee at 7 days'); await hidden(adaeze, 'waiveInput'); await click(adaeze, 'closeButton');
  });
  await step('J14', 'BR-02 a supervisor must choose the desk', async () => { await menu(adaeze, 'Found items'); await click(adaeze, 'registerButton'); await fillItem(adaeze, { title: 'No desk', category: 'Clothing', place: 'x' }); await click(adaeze, 'saveButton'); await sees(adaeze, 'Choose the desk where the item is.'); await click(adaeze, 'closeButton'); });
  await step('J15', 'UC-08 send: own desk not offered, a desk is mandatory; in transit nobody at the sending desk can act', async () => {
    a = await register(marit, { title: `Travel ${tag}`, category: 'Clothing', found: 3 }); await click(marit, 'sendButton'); await click(marit, 'confirmButton'); await sees(marit, 'Choose the desk to send the item to.');
    const o = await options(marit, 'deskInput'); if (o.some(x => x.includes('Millgate'))) throw new Error('own desk offered'); await pick(marit, 'deskInput', 'Harbour Row'); await click(marit, 'confirmButton');
    eq(await text(marit, 'state'), 'In transit', 'state'); eq((await details(marit))[0], 'Harbour Row', 'history'); for (const x of ['handOverButton', 'reserveButton', 'editButton', 'sendButton', 'receiveButton']) await hidden(marit, x);
  });
  await step('J16', 'UC-08 the target desk sees it, confirms receipt twice (stale tab refused); the number stays; the old desk no longer sees it', async () => {
    await open(sanne, a.url); await shown(sanne, 'receiveButton'); await open(adaeze, a.url); await click(adaeze, 'receiveButton'); await click(sanne, 'receiveButton'); await click(sanne, 'confirmButton'); eq(await text(sanne, 'state'), 'Stored', 'state'); eq(await text(sanne, 'number'), a.number, 'number');
    eq((await history(sanne)).join(), 'Received,Sent,Registered', 'history'); await click(adaeze, 'confirmButton'); await sees(adaeze, 'This item has changed since you opened it. It is now Stored'); await click(adaeze, 'closeButton');
    await open(marit, a.url); if ((await marit.locator('body').innerText()).includes(`Travel ${tag}`)) throw new Error('the old desk still reads the item by its address'); await marit.goto(BASE); await settle(marit); await menu(marit, 'Found items'); await search(marit, `Travel ${tag}`); eq((await cells(marit)).filter(x => x.includes(tag)).length, 0, 'rows for the old desk');
  });
  await step('J17', 'BR-09 disposal: not on the keep-until date, not for a clerk, outcome mandatory; list oldest first', async () => {
    await register(sanne, { title: `Lunch today ${tag}`, category: 'Food and drink', found: 2 }); const u = sanne.url(); const x = await register(sanne, { title: `Lunch old ${tag}`, category: 'Food and drink', found: 3 }); await hidden(sanne, 'disposeButton'); await sees(sanne, 'A supervisor decides on disposal.');
    await open(adaeze, u); await hidden(adaeze, 'disposeButton'); await menu(adaeze, 'Due for disposal'); const rows = (await cells(adaeze)).join('\n'); if (rows.includes(`Lunch today ${tag}`)) throw new Error('due on its last day');
    const keep = await adaeze.locator('.widget-datagrid .lf-late').allInnerTexts(); const t = keep.map(s => Date.parse(s + ' UTC')); if (t.some((v, i) => i && v < t[i - 1])) throw new Error('not oldest first');
    await adaeze.locator('[role="row"]').filter({ hasText: `Lunch old ${tag}` }).locator('.mx-name-disposeButton').click(); await settle(adaeze); await click(adaeze, 'confirmButton'); await sees(adaeze, 'Choose what happened to the item.'); await adaeze.getByText('Destroyed').click(); await click(adaeze, 'confirmButton');
    await adaeze.waitForTimeout(400); if ((await cells(adaeze)).join().includes(`Lunch old ${tag}`)) throw new Error('still listed after disposal'); await open(sanne, x.url); eq(await text(sanne, 'state'), 'Disposed', 'state'); eq((await details(sanne))[0], 'Destroyed', 'history');
  });
  await step('J18', 'BR-09 a valuable item cannot be destroyed (Gold ring)', async () => { await menu(adaeze, 'Due for disposal'); await adaeze.locator('[role="row"]').filter({ hasText: 'Gold ring' }).locator('.mx-name-disposeButton').click(); await settle(adaeze); await sees(adaeze, 'a valuable item cannot be destroyed'); if (await adaeze.getByText('Destroyed', { exact: true }).filter({ visible: true }).count()) throw new Error('Destroyed is offered'); await click(adaeze, 'closeButton'); });
  await step('J19', 'UC-03 search: case-insensitive in number, title, description, place; % and _ are plain characters; filters work together', async () => {
    const x = await register(marit, { title: `Odd ${tag}`, category: 'Bags', found: 1, place: `Kiosk ${tag}`, description: `50% wool_mix ${tag}` }); await menu(marit, 'Found items');
    for (const [q, c] of [[`KIOSK ${tag}`, 1], [`50% WOOL_MIX ${tag}`, 1], [x.number.toLowerCase(), 1], [`5_% wool ${tag}`, 0], [`o%d ${tag}`, 0], [`wool-mix ${tag}`, 0]]) { await search(marit, q); eq((await cells(marit)).filter(t => /MIL-/.test(t)).length, c, `search "${q}"`); }
    await search(marit, tag); const all = (await cells(marit)).filter(t => /MIL-/.test(t)).length; await pick(marit, 'categoryFilter', 'Bags'); await marit.waitForTimeout(400); const bags = (await cells(marit)).filter(t => /MIL-/.test(t)).length; if (!(bags >= 1 && bags < all)) throw new Error(`category filter: ${bags} of ${all}`);
    await pick(marit, 'stateFilter', 'Returned'); await marit.waitForTimeout(400); await sees(marit, 'No found items match.'); await click(marit, 'clearButton'); eq(await field(marit, 'searchInput').inputValue(), '', 'search after Clear');
  });
  await step('J20', 'BR-11 a clerk gets no desk filter, no categories page, no other desk by address', async () => {
    await hidden(marit, 'deskFilter'); if (await marit.locator('.region-sidebar a').filter({ hasText: 'Categories' }).count()) throw new Error('Categories in the menu');
    await menu(sanne, 'Found items'); await search(sanne, 'Red backpack'); await sanne.getByText('Red backpack').first().click(); await settle(sanne); const u = sanne.url(); await open(marit, u); if ((await marit.locator('body').innerText()).includes('Red backpack')) throw new Error('reads an item of another desk');
    marit.quiet = true; /* the browser logs the 403 we provoke here */ await open(marit, BASE + '/p/categories'); if ((await marit.locator('body').innerText()).includes('Retention')) throw new Error('reads the categories page'); });
  for (const p of [marit, adaeze, sanne]) await logout(p);
}

async function reports(b) {
  const ines = await login(b, 'agent.ines', 1440), tobias = await login(b, 'agent.tobias', 1440); let r;
  await step('J30', 'BR-12 refusals: spaces, no category, future lost date; typed values stay', async () => {
    await menu(ines, 'Loss reports'); await click(ines, 'registerButton'); await field(ines, 'passengerInput').fill('   '); await field(ines, 'contactInput').fill('555 0100'); await field(ines, 'lostDateInput').fill(day(-1)); await field(ines, 'lostDateInput').press('Tab'); await click(ines, 'saveButton');
    for (const t of ['Enter the name of the passenger', 'Choose a category.', 'The lost date cannot be in the future.', 'Describe what was lost', 'The loss report is not saved yet.']) await sees(ines, t); eq(await field(ines, 'contactInput').inputValue(), '555 0100', 'contact'); const o = await options(ines, 'categoryInput'); if (o.some(x => x.includes('Ski'))) throw new Error('inactive category offered'); });
  await step('J31', 'UC-05 register with a double click: one report, serial of four digits, newest first', async () => {
    await field(ines, 'passengerInput').fill(`Passenger ${tag}`); await pick(ines, 'categoryInput', 'Umbrellas'); await field(ines, 'lostDateInput').fill(day(2)); await field(ines, 'lostDateInput').press('Tab'); await field(ines, 'descriptionInput').fill(`Umbrella ${tag}`); await n(ines, 'saveButton').dblclick(); await settle(ines); await shown(ines, 'contactValue');
    r = { number: await text(ines, 'number'), url: ines.url() }; if (!/^R-\d{4,}$/.test(r.number)) throw new Error(r.number); await menu(ines, 'Loss reports'); const c = await cells(ines); if (!c[0].includes(r.number)) throw new Error('not first in the list'); await search(ines, `UMBRELLA ${tag}`); eq((await cells(ines)).length, 1, 'reports'); });
  await step('J32', 'BR-11 an agent sees only own reports, in the list, by search and by address', async () => { await menu(tobias, 'Loss reports'); const c = (await cells(tobias)).join(); if (c.includes('Ines Okafor') || !c.includes('Tobias Lind')) throw new Error('list of Tobias: ' + c.slice(0, 80)); await search(tobias, tag); eq((await cells(tobias)).filter(x => x.includes(tag)).length, 0, 'found by search'); await open(tobias, r.url); if ((await tobias.locator('body').innerText()).includes(`Passenger ${tag}`)) throw new Error('reads the report of a colleague by its address'); await tobias.goto(BASE); await settle(tobias); });
  await step('J33', 'UC-05 correct a report', async () => { await open(ines, r.url); await click(ines, 'editButton'); await field(ines, 'contactInput').fill('555 0111'); await click(ines, 'saveButton'); eq(await text(ines, 'contactValue'), '555 0111', 'contact'); });
  await step('J34', 'BR-12 withdraw asks first; a stale tab is refused; a withdrawn report is closed', async () => {
    const second = track(await ines.context().newPage()); await second.goto(r.url); await settle(second); await click(second, 'editButton'); await click(ines, 'withdrawButton'); await sees(ines, 'A withdrawn report cannot be opened again.'); await click(ines, 'confirmButton'); eq(await text(ines, 'state'), 'Withdrawn', 'state'); await hidden(ines, 'editButton'); await hidden(ines, 'withdrawButton');
    await field(second, 'contactInput').fill('555 0122'); await click(second, 'saveButton'); await sees(second, 'This loss report has changed since you opened it. It is now Withdrawn'); eq(await field(second, 'contactInput').inputValue(), '555 0122', 'typed value'); await second.close(); });
  await step('J35', 'BR-11 an agent reads items of every desk without actions or handover, and opens only own reports', async () => {
    await menu(ines, 'Found items'); await shown(ines, 'deskFilter'); await hidden(ines, 'registerButton'); await search(ines, 'Brown leather wallet'); await ines.getByText('Brown leather wallet').first().click(); await settle(ines); await sees(ines, 'R-0006'); await sees(ines, 'Returned'); const t = await ines.locator('.region-content, .mx-scrollcontainer-center').first().innerText(); if (/Gavin|Identity|EUR/.test(t)) throw new Error('handover data visible'); await hidden(ines, 'openReportButton'); await hidden(ines, 'handOverButton');
    await menu(ines, 'Found items'); await search(ines, 'Tablet'); await ines.getByText('Tablet in green sleeve').first().click(); await settle(ines); if (await n(ines, 'openReportButton').filter({ visible: true }).count()) { await click(ines, 'openReportButton'); await sees(ines, 'Omar Teal'); } else throw new Error('own report R-0002 cannot be opened from the item'); });
  for (const p of [ines, tobias]) await logout(p);
}

async function categories(b) {
  const p = await login(b, 'super.piotr', 1440); const name = `Test hats ${tag}`;
  const row = t => p.locator('[role="row"]').filter({ hasText: t });
  await step('J40', 'UC-10 refusals: name unique (case), days 1 to 365, fee 0.00 to 15.00 with two decimals', async () => {
    await menu(p, 'Categories'); await click(p, 'addButton'); await field(p, 'nameInput').fill(' bAGS '); await field(p, 'retentionInput').fill('366'); await field(p, 'baseFeeInput').fill('15.01'); await click(p, 'saveButton');
    for (const t of ['A category with this name already exists.', 'Enter a whole number of days from 1 to 365.', 'Enter an amount from 0.00 to 15.00']) await sees(p, t); for (const [d, m] of [['0', '2.005'], ['1.5', '-1'], ['abc', 'abc']]) { await field(p, 'retentionInput').fill(d); await field(p, 'baseFeeInput').fill(m); await click(p, 'saveButton'); await sees(p, 'Enter a whole number of days from 1 to 365.'); await sees(p, 'Enter an amount from 0.00 to 15.00'); } eq(await field(p, 'baseFeeInput').inputValue(), 'abc', 'typed fee'); });
  await step('J41', 'UC-10 add a category, shown with two decimals', async () => { await field(p, 'nameInput').fill(name); await field(p, 'retentionInput').fill('20'); await field(p, 'baseFeeInput').fill('2.5'); await click(p, 'saveButton'); await row(name).waitFor(); const t = await row(name).innerText(); if (!t.includes('2.50') || !t.includes('20')) throw new Error(t); });
  let item;
  await step('J42', 'BR-03 a new retention period leaves the keep-until date of existing items', async () => { item = await register(p, { title: `Hat ${tag}`, category: name, found: 8, desk: 'Quarry Lane' }); eq(await text(p, 'keepValue'), day(8 - 20), 'keep until'); await menu(p, 'Categories'); await row(name).locator('.mx-name-editButton').click(); await settle(p); await field(p, 'retentionInput').fill('40'); await click(p, 'saveButton'); await open(p, item.url); eq(await text(p, 'keepValue'), day(8 - 20), 'keep until after the change'); await click(p, 'editButton'); await fillItem(p, { place: 'Tram 2' }); await click(p, 'saveButton'); await shown(p, 'keepValue'); eq(await text(p, 'keepValue'), day(8 - 20), 'keep until after an edit of the place'); });
  await step('J43', 'BR-08 a fee that changed meanwhile is shown again before anything is written', async () => { await click(p, 'handOverButton'); eq(await text(p, 'amountValue'), 'EUR 3.00', 'fee'); const q = track(await p.context().newPage()); await q.goto(BASE + '/p/categories'); await settle(q); await q.locator('[role="row"]').filter({ hasText: name }).locator('.mx-name-editButton').click(); await settle(q); await field(q, 'baseFeeInput').fill('4.00'); await click(q, 'saveButton'); await q.close();
    await field(p, 'receiverInput').fill('Hat owner'); await p.getByText('Passport').click(); await click(p, 'confirmButton'); await sees(p, 'The fee has changed: it is now EUR 4.50 instead of EUR 3.00.'); eq(await text(p, 'amountValue'), 'EUR 4.50', 'new fee'); eq(await field(p, 'receiverInput').inputValue(), 'Hat owner', 'typed name'); await click(p, 'confirmButton'); eq(await text(p, 'feeChargedValue'), 'EUR 4.50', 'charged'); });
  await step('J44', 'BR-05 an item may keep a category that became inactive; a new item cannot choose it', async () => { const x = await register(p, { title: `Cap ${tag}`, category: name, found: 1, desk: 'Quarry Lane' }); await menu(p, 'Categories'); await row(name).locator('.mx-name-deactivateButton').click(); await settle(p); await row(name).locator('.mx-name-activateButton').waitFor(); await open(p, x.url); await click(p, 'editButton'); await fillItem(p, { title: `Cap ${tag} kept` }); await click(p, 'saveButton'); await shown(p, 'keepValue'); await sees(p, name); await menu(p, 'Found items'); await click(p, 'registerButton'); if ((await options(p, 'categoryInput')).some(o => o.includes(name))) throw new Error('inactive category offered'); await click(p, 'closeButton'); await menu(p, 'Found items'); if (!(await options(p, 'categoryFilter')).some(o => o.includes('Ski'))) throw new Error('the filter lacks inactive categories'); });
  await step('J45', 'BR-04 the maximum fee is EUR 15.00 (wallet, 20 days)', async () => { const x = await register(p, { title: `Purse ${tag}`, category: 'Wallets and jewellery', found: 20, desk: 'Quarry Lane' }); const q = await report(p, { name: `Purse ${tag}`, category: 'Wallets and jewellery', lost: 20 }); await open(p, x.url); await click(p, 'reserveButton'); await p.locator('[role="row"]').filter({ hasText: q.number }).locator('.mx-name-reserveButton').click(); await settle(p); await click(p, 'handOverButton'); eq(await text(p, 'amountValue'), 'EUR 15.00', 'fee'); await sees(p, 'never more than EUR 15.00'); await field(p, 'receiverInput').fill('Purse owner'); await p.getByText('Passport').click(); await click(p, 'confirmButton'); eq(await text(p, 'state'), 'Returned', 'state'); });
  await logout(p);
}

async function empty(b) {
  const p = await login(b, 'clerk.noor');
  await step('J50', 'a user with little or no data gets empty states, not blank areas', async () => { await menu(p, 'Found items'); await search(p, 'nothing like this'); await sees(p, 'No found items match. Change the search or clear the filters.'); await menu(p, 'Loss reports'); await search(p, 'nothing like this'); await sees(p, 'No loss reports match. Change the search or clear the filters.'); });
  await step('J51', 'BR-11 a clerk sees Open reports of others but cannot change them', async () => { await click(p, 'clearButton'); await p.getByText('R-0001').first().click(); await settle(p); await sees(p, 'Only Ines Okafor or a supervisor can change this report.'); await hidden(p, 'editButton'); await hidden(p, 'withdrawButton'); });
  await step('J52', 'Sign out ends the session: an address without a session shows the sign-in page', async () => { await n(p, 'signOutButton').click(); p.quiet = true; await p.waitForURL(/login/, { timeout: 8000 }); await p.goto(BASE + '/p/found-items'); await p.waitForTimeout(1200); await p.locator('#usernameInput').waitFor(); });
  await p.context().close();
}
(async () => {
  const t0 = Date.now(); const b = await launch(); const lanes = { items, reports, categories };
  const crash = name => e => { results.push({ id: name, ok: false }); console.log(`FAIL ${name} lane stopped: ${e.message.slice(0, 300)}`); };
  await Promise.all(Object.entries(lanes).filter(([k]) => !only || only === k).map(([k, f]) => f(b).catch(crash(k))));
  if (!only || only === 'empty') await empty(b).catch(crash('empty'));
  await b.close();
  await step('J60', 'no errors in the browser console', async () => { if (errors.length) throw new Error([...new Set(errors)].slice(0, 3).join(' | ')); });
  const bad = results.filter(r => !r.ok).length;
  console.log(`journey: ${results.length - bad} of ${results.length} steps passed in ${Math.round((Date.now() - t0) / 1000)} s`);
  process.exit(bad ? 1 : 0);
})();
