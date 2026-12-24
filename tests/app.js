// Small helpers for the journey and the looks. Password from DEMO_PW only.
const { chromium } = require('playwright');
const BASE = process.env.BASE || 'http://localhost:8080';
const errors = [];
async function launch() { return chromium.launch(); }
async function login(browser, user, width = 1366, opts = {}) {
  const context = await browser.newContext({ viewport: { width, height: 900 }, ...opts });
  const page = await context.newPage(); page.setDefaultTimeout(7000); page.user = user;
  page.on('pageerror', e => errors.push(user + ': ' + e.message.slice(0, 200)));
  page.on('console', m => { if (m.type() === 'error') errors.push(user + ': ' + m.text().slice(0, 200)); });
  await page.goto(BASE + '/login.html');
  await page.fill('#usernameInput', user); await page.fill('#passwordInput', process.env.DEMO_PW);
  await page.click('#loginButton');
  await page.waitForSelector('.mx-name-tiles', { timeout: 30000 }); await settle(page);
  return page;
}
async function settle(page) { await page.waitForLoadState('networkidle').catch(() => {}); await page.waitForTimeout(250); }
async function logout(page) {
  await page.keyboard.press('Escape').catch(() => {});
  await page.evaluate(() => window.mx && mx.session.logout ? mx.session.logout() : null).catch(() => {});
  await page.waitForURL(/login/, { timeout: 8000 }).catch(() => {});
  await page.context().close();
}
const n = (page, name) => page.locator('.mx-name-' + name);
async function menu(page, caption) { await page.locator('.region-sidebar a, .mx-navigationtree a').filter({ hasText: caption }).first().click(); await settle(page); }
async function pick(page, name, option) { // combo box
  await n(page, name).locator('input').first().click(); await page.waitForTimeout(200);
  await page.locator('.widget-combobox-item:visible').filter({ hasText: option }).first().click(); await settle(page);
}
module.exports = { BASE, errors, launch, login, logout, settle, n, menu, pick };
