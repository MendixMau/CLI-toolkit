// field-shots.js — X3 field proof: the UI kit on a blank 11.17 app (field-app.scm on top), shots at 1440, 900, 390 and
// the measurements behind them. Run from the project root with tests/lib.js installed:
//   DEMO_PW=... BASE=http://localhost:8096 OUT=<dir> node field-shots.js
const path = require('path');
const fs = require('fs');
const L = require(path.resolve('tests/lib.js'));
const OUT = process.env.OUT || 'docs/progress/snapshots/ui-kit';
fs.mkdirSync(OUT, { recursive: true });
const probe = (page) => page.evaluate(() => {
  const vis = e => !!(e && e.offsetParent);
  const sb = document.querySelector('.region-sidebar'); const r = sb ? sb.getBoundingClientRect() : null;
  const cells = [...document.querySelectorAll('.widget-datagrid .td .td-text')];
  const heads = [...document.querySelectorAll('.widget-datagrid .th .column-header > span')];
  const badges = [...document.querySelectorAll('.widget-datagrid .td.ham-badge-cell .td-text')];
  const content = document.querySelector('.widget-datagrid-content');
  const user = document.querySelector('.region-topbar .mx-name-currentUserName');
  const brand = document.querySelector('.region-topbar .mx-name-brandText');
  return { width: innerWidth, sidebarPx: r ? Math.round(r.width) : null,
    cells: cells.length, cellsEllipsed: cells.filter(c => c.scrollWidth > c.clientWidth + 1).length,
    headers: heads.length, headersEllipsed: heads.filter(h => h.scrollWidth > h.clientWidth + 1).length,
    badges: badges.length, badgeColours: [...new Set(badges.map(b => getComputedStyle(b).backgroundColor))].length,
    userName: vis(user) ? user.innerText : (user ? '(hidden at this width)' : null), userColour: user ? getComputedStyle(user).color : null,
    brand: brand ? brand.innerText : null, brandColour: brand ? getComputedStyle(brand).color : null,
    signOutVisible: vis(document.querySelector('.region-topbar .mx-name-signOutButton')),
    gridScrollsInside: content ? content.scrollWidth > content.clientWidth : null, pageScrollsSideways: document.documentElement.scrollWidth > innerWidth,
    tabTitle: document.title, menuIcons: document.querySelectorAll('.region-sidebar .mx-navigationtree [class*="mx-icon"], .region-sidebar .mx-navigationtree .glyphicon').length };
});
(async () => {
  await L.start(); const res = {};
  const s = await L.login('demo_anna'); const p = s.page;
  await L.menu(p, 'All requests');
  await p.screenshot({ path: `${OUT}/01-requests-1440.png` }); res['01-requests-1440'] = await probe(p);
  await L.atWidth(p, 900); await L.menu(p, 'All requests');
  await p.screenshot({ path: `${OUT}/02-requests-900.png` }); res['02-requests-900'] = await probe(p);
  await L.atWidth(p, 390);
  await p.screenshot({ path: `${OUT}/03-home-390-at-load.png` }); res['03-home-390-at-load'] = await probe(p);
  await L.menu(p, 'All requests');      // at 390 menu() opens the closed sidebar itself; the kit closes it after the tap
  await p.screenshot({ path: `${OUT}/04-requests-390.png` }); res['04-requests-390'] = await probe(p);
  await p.evaluate(() => { const c = document.querySelector('.widget-datagrid-content'); if (c) c.scrollLeft = c.scrollWidth; });
  await p.waitForTimeout(300);
  await p.screenshot({ path: `${OUT}/05-requests-390-scrolled.png` }); res['05-requests-390-scrolled'] = await probe(p);
  await p.locator('.mx-name-sidebarToggle3').first().click(); await p.waitForTimeout(700);
  await p.screenshot({ path: `${OUT}/06-sidebar-opened-390.png` }); res['06-sidebar-opened-390'] = await probe(p);
  await L.menu(p, 'Approvals');
  await p.screenshot({ path: `${OUT}/07-after-menu-tap-390.png` }); res['07-after-menu-tap-390'] = await probe(p);
  await L.logout(s); await L.stop();
  fs.writeFileSync(`${OUT}/measure.json`, JSON.stringify(res, null, 2) + '\n');
  console.log(JSON.stringify(res, null, 1));
})().catch(async e => { console.error(e); await L.stop(); process.exit(1); });
