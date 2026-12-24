// Small helpers for the journey and the looks. Password from DEMO_PW only.
const { chromium } = require('playwright');
const BASE = process.env.BASE || 'http://localhost:8080';
const errors = [];
async function launch() { return chromium.launch(); }
async function login(browser, user, width = 1366, opts = {}) {
  const context = await browser.newContext({ viewport: { width, height: 900 }, ...opts });
  const page = track(await context.newPage()); page.user = user;
  page.on('pageerror', e => errors.push(user + ': ' + e.message.slice(0, 200)));
  page.on('console', m => { if (m.type() === 'error' && !page.quiet) errors.push(user + ': ' + m.text().slice(0, 200)); });
  await page.goto(BASE + '/login.html');
  await page.fill('#usernameInput', user); await page.fill('#passwordInput', process.env.DEMO_PW);
  await page.click('#loginButton');
  await page.waitForSelector('.mx-name-tiles', { timeout: 30000 }); await settle(page);
  return page;
}
// quiet = no request to the app under way for 150 ms
async function settle(page) {
  await page.waitForTimeout(60); let since = Date.now(); const end = Date.now() + 8000;
  while (Date.now() < end) { if ((page.busy || 0) > 0) since = Date.now(); if (Date.now() - since >= 150) return; await page.waitForTimeout(30); }
}
function track(page) {
  page.busy = 0; const up = () => { page.busy++; }, down = () => { page.busy = Math.max(0, page.busy - 1); };
  page.on('request', up); page.on('requestfinished', down); page.on('requestfailed', down); page.setDefaultTimeout(7000); return page;
}
// the app's own Sign out button: a closed browser keeps its seat, and the trial licence has six
async function logout(page) {
  page.quiet = true;
  await page.goto(BASE + '/p/start').catch(() => {}); await page.locator('.mx-name-signOutButton').waitFor(); await settle(page); await page.locator('.mx-name-signOutButton').click();
  await page.waitForURL(/login/, { timeout: 8000 });
  await page.context().close();
}
const n = (page, name) => page.locator('.mx-name-' + name);
async function menu(page, caption) { await page.locator('.region-sidebar a, .mx-navigationtree a').filter({ hasText: caption }).first().click(); await settle(page); }
async function pick(page, name, option) { // combo box
  await n(page, name).locator('input').first().click(); await page.locator('.widget-combobox-item:visible').first().waitFor();
  await page.locator('.widget-combobox-item:visible').filter({ hasText: option }).first().click(); await settle(page);
}
module.exports = { BASE, errors, launch, login, logout, settle, track, n, menu, pick };
