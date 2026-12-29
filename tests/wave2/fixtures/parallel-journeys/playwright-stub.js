// playwright-stub.js — a stand-in for Playwright with a Mendix runtime's sign-in and sign-out behind it, for
// tests/wave2/test-parallel-journeys.sh (PLAYWRIGHT_PATH points here). A test double, not golden input: the answers it
// gives are the ones captured on the field run (CAPTURE.md, cap7.jsonl): sign-in 200 while fewer than STUB_CAP (6)
// sessions are open, else HTTP 560 and "Sign in failed." in #loginMessage with the oldest session kept; the logout POST
// answers 200 and frees the seat at once. Every sign-in, sign-out and context close goes to STUB_LOG as one JSON line.
// Test hooks (not Playwright): context._appSignOut(anon) is the app's own Sign out (anon: anonymous access on, so the
// client lands on an anonymous session that holds a seat; else on login.html); STUB_LOGIN_MS slows every sign-in,
// STUB_LOGOUT_MS every sign-out (STUB_LOGOUT_MS_<user>: that user's).
// mx.session has what the 11.18 client has, read in a browser on 2026-12-29: isGuest, getUserId and getUserObject, no
// getUserName; an anonymous session's Name is Anonymous_<uuid>; login.html has no session.
'use strict';
const fs = require('fs');
const LOG = process.env.STUB_LOG;
const CAP = Number(process.env.STUB_CAP || 6);
let open = 0;
const log = o => { if (LOG) fs.appendFileSync(LOG, JSON.stringify(o) + '\n'); };
const origin = u => { const m = String(u).match(/^https?:\/\/[^/]+/); return m ? m[0] : 'http://stub'; };
class Resp {
  constructor(url, post, status) { this._u = url; this._p = post; this._s = status; }
  url() { return this._u; } status() { return this._s; } request() { return { postData: () => this._p }; }
}
class Page {
  constructor(ctx) { this.ctx = ctx; this._url = 'about:blank'; this.waiters = []; this.fields = {}; this.msg = ''; }
  setDefaultTimeout() {} on() {}
  async goto(u) {
    if (this.ctx.aborted) throw new Error('net::ERR_FAILED');
    this._url = /login\.html/.test(u) || !this.ctx.session ? origin(u) + '/login.html' : (/\/$/.test(u) ? origin(u) + '/p/home' : u);
  }
  url() { return this._url; }
  async fill(sel, v) { this.fields[sel] = v; }
  async click(sel) {
    if (sel !== '#loginButton') return;
    log({ ev: 'login-sent', user: this.fields['#usernameInput'] });   // from here the runtime may give the seat, whatever the client does
    if (process.env.STUB_LOGIN_MS) await new Promise(r => setTimeout(r, Number(process.env.STUB_LOGIN_MS)));
    if (this.ctx.anon) { open--; this.ctx.anon = false; this.ctx.session = null; }   // the sign-in replaces the anonymous session
    const user = this.fields['#usernameInput'], ok = open < CAP, status = ok ? 200 : 560;
    if (ok) { open++; this.ctx.session = user; this._url = origin(this._url) + '/p/home'; this.msg = ''; } else this.msg = 'Sign in failed.';
    log({ ev: 'login', user, status, open });
    this._emit(new Resp(origin(this._url) + '/xas/', '{"action":"login","params":{"username":"' + user + '"}}', status));
  }
  _emit(r) { const keep = []; for (const w of this.waiters) { if (w.pred(r)) w.res(r); else keep.push(w); } this.waiters = keep; }
  waitForResponse(pred, opts) {
    return new Promise((res, rej) => { this.waiters.push({ pred, res }); const t = setTimeout(() => rej(new Error('stub: waitForResponse timed out')), (opts && opts.timeout) || 30000); t.unref(); });
  }
  async waitForURL(pred) { if (!pred(this._url)) throw new Error('stub: waitForURL timed out'); }
  async waitForLoadState() {} async waitForFunction() {}
  async waitForTimeout(ms) { await new Promise(r => setTimeout(r, Math.min(ms, 5))); }
  async textContent(sel) { return sel === '#loginMessage' ? this.msg : (this.msg || 'EssentialsBank'); }
  async evaluate(fn) {
    if (/mx\.session/.test(String(fn))) {
      const c = this.ctx, name = c.anon ? 'Anonymous_9b53316a-4d8e-4073-8cf5-2af99d8dc6f2' : c.session;
      globalThis.window = { mx: c.session ? { session: { isGuest: () => c.anon, getUserId: () => '8444249301320075', getUserObject: () => ({ get: k => k === 'Name' ? name : null }) } } : undefined };
      try { return fn(); } finally { delete globalThis.window; }
    }
    if (!/mx\.logout/.test(String(fn))) return null;
    const slow = Number(process.env['STUB_LOGOUT_MS_' + this.ctx.session] || process.env.STUB_LOGOUT_MS || 0);
    if (slow) { await new Promise(r => setTimeout(r, slow)); if (dead) throw new Error('Target page, context or browser has been closed'); }
    const user = this.ctx.session;
    if (user) { open--; this.ctx.session = null; this.ctx.anon = false; }
    log({ ev: 'logout', user: user || null, open });
    this._emit(new Resp(origin(this._url) + '/xas/', '{"action":"logout","params":{}}', 200));
    return null;
  }
  async screenshot() {} async close() {} async setViewportSize() {} async reload() {}
}
class Context {
  constructor() { this.session = null; this.aborted = false; this.anon = false; }
  _appSignOut(anon) {
    if (this.session && !this.anon) open--;
    this.session = anon ? '(anonymous)' : null; this.anon = !!anon; if (anon) open++;
    log({ ev: 'app-signout', anon: !!anon, open });
  }
  async newPage() { return new Page(this); }
  async route() { this.aborted = true; }
  async close() { log({ ev: 'context-close', stranded: this.session }); }
}
// launch(): like Playwright, closes the browser on SIGINT/SIGTERM unless handleSIGINT/handleSIGTERM is false; a closed
// browser's pages cannot sign out any more (the documented default, seen on the field run: exit in 0.17 s, 0 sign-outs).
let dead = false;
const origEval = Page.prototype.evaluate, origGoto = Page.prototype.goto;
Page.prototype.evaluate = function (fn) { if (dead) return Promise.reject(new Error('Target page, context or browser has been closed')); return origEval.call(this, fn); };
Page.prototype.goto = function (u) { if (dead) return Promise.reject(new Error('Target page, context or browser has been closed')); return origGoto.call(this, u); };
async function launch(opts = {}) {
  for (const [sig, key] of [['SIGINT', 'handleSIGINT'], ['SIGTERM', 'handleSIGTERM']]) {
    if (opts[key] !== false) process.on(sig, () => { dead = true; log({ ev: 'browser-killed-by-' + sig }); });
  }
  return { newContext: async () => new Context(), close: async () => log({ ev: 'browser-close', open }) };
}
module.exports = { chromium: { launch } };
