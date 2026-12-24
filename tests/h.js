// Test helpers. Password from DEMO_PW only. Every session signs out before its context closes (the trial runtime allows ~6).
const { chromium } = require(process.env.PLAYWRIGHT_PATH || 'playwright');
const fs = require('fs'), path = require('path');
const BASE = process.env.BASE || 'http://localhost:8080';
const PW = process.env.DEMO_PW; if (!PW) { console.error('DEMO_PW is not set'); process.exit(2); }
const RUN = process.env.RUN_TAG || Date.now().toString(36).slice(-6);
let browser; const open = new Map(); const results = [];
const sleep = ms => new Promise(r => setTimeout(r, ms));
const re = t => t instanceof RegExp ? t : new RegExp(t.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'));
class S {
  constructor(name, page, ctx) { this.name = name; this.p = page; this.ctx = ctx; this.fly = 0; this.errors = [];
    const x = r => /\/xas\/|\/file/.test(r.url());
    page.on('request', r => { if (x(r)) { this.fly++; this.seen = Date.now(); } });
    const d = r => { if (x(r)) { this.fly = Math.max(0, this.fly - 1); this.seen = Date.now(); } }; page.on('requestfinished', d); page.on('requestfailed', d);
    page.on('console', m => { if (m.type() === 'error' && !/favicon|deno/.test(m.text())) this.errors.push(m.text().slice(0, 200)); }); }
  async idle(q = 200, max = 15000) { const t0 = Date.now(); await sleep(60); while (Date.now() - t0 < max) { if (this.fly === 0 && Date.now() - (this.seen || 0) > q) return; await sleep(30); } }
  async go(url) { S.last = `${this.name} opens ${url}`; await this.p.goto(BASE + url); await this.p.waitForSelector('.fw-shell .mx-text, .fw-shell .btn, .fw-login', { timeout: 20000 }); await this.idle(300); return this; }
  get s() { return this.modal ? this.p.locator('.modal-dialog').last() : this.p.locator('body'); }
  async scope() { const info = this.p.locator('.modal-dialog', { hasText: 'Information' }); if (await info.count()) { await info.locator('.btn', { hasText: 'OK' }).click(); await sleep(250); } this.modal = await this.p.locator('.modal-dialog').count() > 0; return this.s; }
  async group(label) { const s = await this.scope(); return s.locator('.form-group').filter({ has: this.p.locator('label', { hasText: new RegExp('^\\s*' + label.replace(/[()?.]/g, '\\$&') + '\\s*$') }) }).first(); }
  async fill(label, v) { const g = await this.group(label); const i = g.locator('input,textarea').first(); await i.fill(v == null ? '' : String(v)); await i.blur(); }
  async fills(o) { for (const k in o) await this.fill(k, o[k]); }
  async val(label) { return (await this.group(label)).locator('input,textarea').first().inputValue(); }
  async tick(label, on = true) { const g = await this.group(label); const i = g.locator('input[type=checkbox]'); if (await i.isChecked() !== on) await i.click(); }
  async ticked(label) { return (await this.group(label)).locator('input[type=checkbox]').isChecked(); }
  async radio(label, opt) { const g = await this.group(label); await g.getByLabel(opt, { exact: true }).check(); }
  async pick(label, opt) { const g = await this.group(label); await g.locator('.widget-combobox-input-container, .widget-combobox-toggle-button, input').first().click(); const o = this.p.locator('[role=option]').filter({ hasText: opt instanceof RegExp ? opt : new RegExp('^\\s*' + opt.replace(/[()?.[\]+]/g, '\\$&') + '\\s*$') }).first(); await o.click({ timeout: 5000 }); await this.idle(100); }
  async options(label) { const g = await this.group(label); await g.locator('.widget-combobox-input-container').first().click(); await this.p.waitForSelector('[role=option]'); const t = (await this.p.locator('[role=option]').allInnerTexts()).map(x => x.trim()); await this.p.keyboard.press('Escape'); return t; }
  async date(label, v) { const g = await this.group(label); const i = g.locator('input').first(); await i.fill(v || ''); await i.press('Tab'); await this.idle(100); }
  btn(name, within) { return (within || this.s).locator('button.btn, a.btn').filter({ hasText: name instanceof RegExp ? name : new RegExp('^\\s*' + name.replace(/[()?.+]/g, '\\$&') + '\\s*$') }).first(); }
  async click(name, within) { S.last = `${this.name} clicks ${name}`; await this.scope(); await this.btn(name, within).click({ timeout: 6000 }); await this.idle(); }
  async yes(name) { S.last = `${this.name} confirms ${name}`; await this.p.locator('.modal-dialog .btn', { hasText: new RegExp('^\\s*' + name + '\\s*$') }).last().click({ timeout: 5000 }); await this.idle(); }
  row(text) { return this.p.locator('.fw-tr:not(.fw-head), .fw-card .fw-listbox li, li').filter({ hasText: re(text) }).last(); }
  async text() { return this.p.locator('body').innerText(); }
  async sees(t, ms = 5000) { const r = re(t), t0 = Date.now(); let x; do { x = await this.text(); if (r.test(x)) return x; await sleep(80); } while (Date.now() - t0 < ms); throw new Error(`does not show ${t}; message: ${await this.msg()}`); }
  async not(t) { await this.idle(); const x = await this.text(); if (re(t).test(x)) throw new Error(`shows ${t}`); }
  async msg() { return (await this.p.locator('.fw-msg').allInnerTexts()).join(' | ').slice(0, 300) || '(none)'; }
  async has(name, on = true) { await this.scope(); const n = await this.btn(name).count(); if ((n > 0) !== on) throw new Error(`button ${name} ${on ? 'missing' : 'offered'}`); }
}
async function enter(user, o = {}) { // user null = anonymous
  browser = browser || await chromium.launch(); const key = user || 'anonymous'; if (open.has(key) && !o.fresh) return open.get(key);
  const ctx = await browser.newContext({ viewport: { width: 1280, height: 900 }, timezoneId: o.zone || 'UTC', acceptDownloads: true }); const p = await ctx.newPage(); const s = new S(user, p, ctx);
  p.setDefaultTimeout(8000);
  if (user) { await p.goto(BASE + '/login.html'); await p.fill('#usernameInput', user); await p.fill('#passwordInput', o.pw || PW); await p.click('#loginButton');
    try { await p.waitForSelector('.fw-top', { timeout: 12000 }); } catch (e) { const m = await p.locator('#loginMessage').innerText().catch(() => ''); await ctx.close(); throw new Error('sign-in failed: ' + m); } await s.idle(300); }
  open.set(key, s); return s;
}
async function leave(user) { const key = user || 'anonymous', s = open.get(key); if (!s) return; open.delete(key);
  // The client loads index.html after a sign-out, and that opens a new anonymous session, which holds a seat for a minute.
  // So only the sign-out call may still leave the browser.
  try { const isOut = r => r.url().includes('/xas/') && (r.postData() || '').includes('"action":"logout"'); await s.ctx.route('**/*', r => isOut(r.request()) ? r.continue() : r.abort());
    const done = s.p.waitForResponse(r => isOut(r.request()), { timeout: 8000 }); done.catch(() => {}); await s.p.evaluate(() => { window.mx.logout(); }); if ((await done).status() !== 200) throw new Error('refused'); } catch (e) { console.log('# sign-out of ' + key + ' not confirmed: ' + String(e.message).split('\n')[0]); }
  await s.ctx.close(); }
async function step(id, what, fn) { const t0 = Date.now(); let r = 'PASS', why = '';
  let timer; try { await Promise.race([fn(), new Promise((_, no) => { timer = setTimeout(() => no(new Error('no answer within 60 s; last action: ' + S.last)), 60000); })]); } catch (e) { r = 'FAIL'; why = String(e.message).split('\n')[0].slice(0, 260); for (const [k, s] of open) { try { fs.mkdirSync('/tmp/fail', { recursive: true }); await s.p.screenshot({ path: `/tmp/fail/${id}-${k}.png` }); while (await s.p.locator('.modal-dialog').count()) { await s.p.locator('.modal-dialog .close, .modal-dialog .btn:has-text("Cancel"), .modal-dialog .btn').last().click({ timeout: 1000 }); await sleep(300); } } catch (x) {} } }
  clearTimeout(timer); results.push(r); console.log(`${r}\t${id}\t${what}${why ? '\n\t      ' + why : ''}`); return r === 'PASS'; }
async function finish() { for (const k of [...open.keys()]) await leave(k === 'anonymous' ? null : k); if (browser) await browser.close(); const f = results.filter(x => x === 'FAIL').length; console.log(`# ${results.length - f} of ${results.length} steps pass`); return f; }
const eq = (a, b, w = '') => { if (JSON.stringify(a) !== JSON.stringify(b)) throw new Error(`${w} is ${JSON.stringify(a)}, expected ${JSON.stringify(b)}`); };
const ok = (c, w) => { if (!c) throw new Error(w); };
const day = n => { const d = new Date(Date.now() + n * 864e5); return d; };
const us = d => `${d.getUTCMonth() + 1}/${d.getUTCDate()}/${d.getUTCFullYear()}`;
const hms = d => d.toISOString().slice(11, 19);
async function refuse(user, h, pages) { const s = await enter(user); for (const x of pages) { await s.go(`/p/weblog/${h}/${x}`); const t = await s.text(); if (!/No access|Not found/.test(t)) throw new Error(`${user} opens ${h}/${x}`); } }
module.exports = { enter, leave, step, finish, eq, ok, sleep, day, us, hms, refuse, RUN, BASE, PW, re };
