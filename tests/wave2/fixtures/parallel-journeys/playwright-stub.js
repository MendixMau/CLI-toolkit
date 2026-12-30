// playwright-stub.js — a stand-in for Playwright with a Mendix runtime's sign-in and sign-out behind it, for
// tests/wave2/test-parallel-journeys.sh (PLAYWRIGHT_PATH points here). A test double, not golden input: the answers it
// gives are the ones captured on the field run (CAPTURE.md, cap7.jsonl): sign-in 200 while fewer than STUB_CAP (6)
// sessions are open, else HTTP 560 and "Sign in failed." in #loginMessage with the oldest session kept; the logout POST
// answers 200 and frees the seat at once. Every sign-in, sign-out and context close goes to STUB_LOG as one JSON line.
// Test hooks (not Playwright): context._appSignOut(anon) is the app's own Sign out (anon: anonymous access on, so the
// client lands on an anonymous session that holds a seat; else on login.html); STUB_LOGIN_MS slows every sign-in,
// STUB_LOGOUT_MS every sign-out (STUB_LOGOUT_MS_<user>: that user's).
// Contexts opened from a storageState share that user's session (look-capture.js): STUB_GOTO_MS slows their page loads, and a
// sign-out sent while another of them has a page load running answers 200 and keeps the seat (ghost), as on 11.18.
// STUB_KILL=<signal>:<n> sends this process that signal at the n-th such page load.
// STUB_NO_CLIENT=1: the page has no Mendix client when the sign-out runs (an error page of a proxy). A context that closes
// rejects the waitForResponse calls of its pages, as Playwright does.
// mx.session has what the 11.18 client has, read in a browser on 2026-12-29: isGuest, getUserId and getUserObject, no
// getUserName; an anonymous session's Name is Anonymous_<uuid>; login.html has no session.
'use strict';
const fs = require('fs');
const LOG = process.env.STUB_LOG;
const CAP = Number(process.env.STUB_CAP || 6);
let open = 0;
const shared = new Set(); let loads = 0;   // the open contexts that came from a storageState
const log = o => { if (LOG) fs.appendFileSync(LOG, JSON.stringify(o) + '\n'); };
const origin = u => { const m = String(u).match(/^https?:\/\/[^/]+/); return m ? m[0] : 'http://stub'; };
class Resp {
  constructor(url, post, status) { this._u = url; this._p = post; this._s = status; }
  url() { return this._u; } status() { return this._s; } request() { return { postData: () => this._p }; }
}
class Page {
  constructor(ctx) { this.ctx = ctx; ctx.tabs.push(this); this._url = 'about:blank'; this.waiters = []; this.fields = {}; this.msg = ''; }
  setDefaultTimeout() {} on() {}
  async goto(u) {
    if (this.ctx.aborted) throw new Error('net::ERR_FAILED');
    if (this.ctx.shared) {
      const [sig, n] = (process.env.STUB_KILL || ':0').split(':'); if (++loads === Number(n)) process.kill(process.pid, sig);
      this.ctx.loading++; await new Promise(r => setTimeout(r, Number(process.env.STUB_GOTO_MS || 0))); this.ctx.loading--;
      if (this.ctx.closed) throw new Error('Target page, context or browser has been closed');
    }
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
    return new Promise((res, rej) => { this.waiters.push({ pred, res, rej }); const t = setTimeout(() => rej(new Error('stub: waitForResponse timed out')), (opts && opts.timeout) || 30000); t.unref(); });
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
    if (/document\.readyState/.test(String(fn))) return true;   // look-capture.js's ready signal
    if (!/mx\.logout/.test(String(fn))) return null;
    if (process.env.STUB_NO_CLIENT) throw new TypeError("Cannot read properties of undefined (reading 'logout')");
    const slow = Number(process.env['STUB_LOGOUT_MS_' + this.ctx.session] || process.env.STUB_LOGOUT_MS || 0);
    if (slow) { await new Promise(r => setTimeout(r, slow)); if (dead) throw new Error('Target page, context or browser has been closed'); }
    const user = this.ctx.session;
    const ghost = !!user && [...shared].some(c => c !== this.ctx && c.session === user && c.loading > 0);
    if (user) { if (!ghost) open--; this.ctx.session = null; this.ctx.anon = false; }
    log({ ev: 'logout', user: user || null, open, ...(ghost ? { ghost } : {}) });
    this._emit(new Resp(origin(this._url) + '/xas/', '{"action":"logout","params":{}}', 200));
    return null;
  }
  async screenshot() {} async close() {} async setViewportSize() {} async reload() {}
}
const all = new Set();
class Context {
  constructor(state) {
    this.session = state ? JSON.parse(fs.readFileSync(state, 'utf8')).user : null; this.aborted = false; this.anon = false;
    this.closed = false; this.loading = 0; this.tabs = []; this.shared = !!state; all.add(this); if (state) shared.add(this);
  }
  async storageState({ path }) { fs.writeFileSync(path, JSON.stringify({ user: this.session })); }
  _appSignOut(anon) {
    if (this.session && !this.anon) open--;
    this.session = anon ? '(anonymous)' : null; this.anon = !!anon; if (anon) open++;
    log({ ev: 'app-signout', anon: !!anon, open });
  }
  async newPage() { return new Page(this); }
  async route() { this.aborted = true; }
  async close() { this.closed = true; for (const p of this.tabs) for (const w of p.waiters.splice(0)) w.rej(new Error('Target page, context or browser has been closed')); all.delete(this); shared.delete(this); log({ ev: 'context-close', stranded: this.session }); }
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
  return { newContext: async (o = {}) => new Context(o.storageState), contexts: () => [...all], close: async () => log({ ev: 'browser-close', open }) };
}
module.exports = { chromium: { launch } };
