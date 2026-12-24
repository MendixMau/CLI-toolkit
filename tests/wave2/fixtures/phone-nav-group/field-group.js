// Taps on the running app's menu: BASE, DEMO_PW, one JSON line per tap. Touch context, so the taps are real touch events.
const { chromium } = require('playwright'), BASE = process.env.BASE || 'http://localhost:8096';
(async () => {
  const b = await chromium.launch();
  const run = async (w, steps) => { const p = await (await b.newContext({ viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true })).newPage();   // a new session per width: the client keeps the sidebar's state per page
  p.setDefaultTimeout(8000);
  await p.goto(BASE + '/login.html', { waitUntil: 'networkidle' });
  await p.fill('#usernameInput', 'demo_anna'); await p.fill('#passwordInput', process.env.DEMO_PW); await p.click('#loginButton');
  await p.waitForSelector('.region-sidebar', { state: 'attached' });
  const item = t => p.locator(`.region-sidebar a[title="${t}"]`), toggle = p.locator('.toggle-btn').first();
  const load = async w => { await p.setViewportSize({ width: w, height: 844 }); await p.goto(BASE + '/', { waitUntil: 'networkidle' }); await p.waitForTimeout(1500); };
  const say = async (name, w) => { await p.waitForTimeout(900);   // the kit closes the sidebar 300 ms after a tap
    console.log(JSON.stringify({ case: name, width: w, ...await p.evaluate(() => { const s = t => document.querySelector(`.region-sidebar a[title="${t}"]`), r = s('Supplier list').getBoundingClientRect(), at = document.elementFromPoint(r.x + r.width / 2, r.y + r.height / 2);
      return { open: !!document.querySelector('.mx-scrollcontainer-open'), px: Math.round(document.querySelector('.region-sidebar').getBoundingClientRect().width),
        group: s('Administration').getAttribute('aria-expanded'), childTappable: !!at && s('Supplier list').contains(at), title: document.title }; }) })); };
  await steps({ p, item, toggle, load, say, w });
  };
  const phone = async ({ p, item, toggle, load, say, w }) => {
    await load(w); await say('load', w);
    await toggle.tap(); await say('sidebar opened', w);
    await item('Administration').tap(); await say('group tapped', w);
    if (!await p.evaluate(() => !!document.querySelector('.mx-scrollcontainer-open'))) { await toggle.tap(); await say('sidebar opened again', w); }
    await item('Supplier list').tap(); await say('child item tapped', w);
    await toggle.tap(); await p.waitForTimeout(600); await item('Administration').locator('.caret').tap(); await say('group tapped on its caret', w);
    if (!await p.evaluate(() => !!document.querySelector('.mx-scrollcontainer-open'))) await toggle.tap(), await p.waitForTimeout(600);
    await item('Administration').tap(); await say('open group tapped again', w);
    if (!await p.evaluate(() => !!document.querySelector('.mx-scrollcontainer-open'))) await toggle.tap(), await p.waitForTimeout(600);
    await item('Approvals').tap(); await say('top-level item tapped', w);
  };
  const desktop = async ({ item, load, say, w }) => { await load(w); await say('load', w); await item('Administration').tap(); await say('group tapped', w); await item('Supplier list').tap(); await say('child item tapped', w); };
  await run(390, phone); await run(767, phone); await run(1440, desktop);
  await b.close();
})().catch(e => { console.error(e); process.exit(1); });
