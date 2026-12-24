// T-134: every list of the app is opened once with nothing in it, as a new user on a new weblog, and says so instead of showing a blank area.
const w = require('./w.js'); const { go, fill, click, has, body, row, rows, box, all, makeUser, makeWeblog, step, login, logout, guest, wait } = w;
const id = s => w.uniq(s).toLowerCase().replace(/[^a-z0-9]/g, ''); const SAYS = /but no weblog|No items|There are no|has no |No (entries|comments|files|weblogs|links|results|users|media|pings|mail|template)|no .{0,40}(yet|found)|Nothing|0 (entries|comments|files|users|results)/i;
(async () => { await w.start(); const a = await login('admin'), p = a.page; const u = id('eu'), h = id('ew');
  try {
    await makeUser(p, u); const s = await login(u, w.PW), q = s.page; const bad = []; const look = async (page, name, url, prep) => { await go(page, url); if (prep) await prep(); const t = (await page.locator('.region-content, .mx-page').first().innerText()).replace(/\s+/g, ' '); const shown = await page.locator('.mx-listview-empty:visible').count(); if (!shown && !SAYS.test(t)) bad.push(name + ': ' + t.slice(-160)); };
    const run = (page, scenario, text, f) => step('T-134', scenario, text, page, async () => { bad.length = 0; await f(); return all({ ['blank: ' + bad.join(' || ')]: !bad.length }); });
    await run(q, 'new user', 'the main menu of a new user says there is no weblog (F003.0.0)', () => look(q, 'menu', 'menu'));
    await go(q, 'create-weblog'); for (const [x, y] of [['nameInput', h], ['handleInput', h], ['emailInput', u + '@example.org']]) await fill(q, x, y); await click(q, 'createButton'); await box(q);
    const m = x => 'manage/' + h + '/' + x;
    await run(q, 'new weblog', 'entries, comments, media, blogroll and own templates of a new weblog say they are empty (F004.5.0, F006.2.0, F008.0.0, F009.1.0)', async () => { for (const x of ['entries', 'comments', 'media', 'templates']) await look(q, x, m(x)); await look(q, 'new blogroll', m('blogroll'), async () => { await click(q, 'newFolderButton'); await fill(q, 'nameInput', 'Empty one'); await click(q, 'saveButton'); await box(q); }); });
    const g = await guest(), v = g.page;
    await run(v, 'reader', 'a weblog without entries and a search without a hit say so (F007.1.0, F007.3.0)', async () => { await look(v, 'weblog', 'weblog/' + h); await look(v, 'search', 'search/-/zzqqzz'); await look(v, 'search in weblog', `search/${h}/zzqqzz`); await look(v, 'category', `weblog/${h}/category/General`); await look(v, 'tag', `weblog/${h}/tag/none`); });
    await g.close();
    await run(p, 'filters', 'a filter without a hit says so for users, comments of the site and entries (F001.3.0, F004.5.0, F006.3.0)', async () => { for (const [n, x] of [['users', 'admin/users'], ['site comments', 'admin/comments'], ['entries', 'manage/harbourlight/entries']]) await look(p, n, x, async () => { await fill(p, 'searchInput', 'zzqqzz'); await click(p, 'filterButton'); await wait(p, 500); }); });
    await run(p, 'planet', 'a new planet group has no subscription and says so (F012.0.0)', async () => { await go(p, 'admin/planet-groups'); await click(p, 'newGroupButton'); await fill(p, 'titleInput', h); await fill(p, 'handleInput', h); await click(p, 'saveButton'); await box(p); await go(p, 'admin/planet-groups'); await click(p, 'editButton', row(p, 'groupList', h)); const t = (await body(p)).replace(/\s+/g, ' '); if (!await p.locator('.mx-listview-empty:visible').count() && !SAYS.test(t)) bad.push('group: ' + t.slice(-160)); });
    await logout(s);
  } finally { await logout(a); await w.stop(); }
  const f = require('fs').readFileSync(require('path').join(__dirname, 'results.jsonl'), 'utf8').trim().split('\n').map(JSON.parse).filter(x => x.run === w.RUN_ID && x.status === 'FAIL'); process.exit(f.length ? 1 : 0);
})().catch(async e => { console.error(e); await w.stop(); process.exit(1); });
