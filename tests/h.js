// Page helpers for the journeys: rows, fields, dates, messages. Dates are UTC, as in the app.
const L = require('./lib.js');
const MON = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
const day = (n = 0, from = new Date()) => { const d = new Date(Date.UTC(from.getUTCFullYear(), from.getUTCMonth(), from.getUTCDate())); d.setUTCDate(d.getUTCDate() + n); return d; };
const show = d => `${d.getUTCDate()} ${MON[d.getUTCMonth()]} ${d.getUTCFullYear()}`;
const isWork = d => ![0, 6].includes(d.getUTCDay()) && !(d.getUTCMonth() === 6 && d.getUTCDate() === 15);
const toWork = d => { while (!isWork(d)) d = day(1, d); return d; };
const addWork = (d, n) => { const s = Math.sign(n); for (let k = Math.abs(n); k > 0;) { d = day(s, d); if (isWork(d)) k--; } return d; };
const W0 = () => addWork(day(1), -1);
const w = (p, n) => p.locator('.modal-dialog:visible').last().locator('.mx-name-' + n).or(p.locator('body:not(:has(.modal-dialog:visible)) .mx-name-' + n)).first();
async function click(p, n) { const b = w(p, n); await b.click({ timeout: 10000 }); await L.settle(p, 600); }
const has = async (p, n) => await p.locator('.mx-name-' + n + ':visible').count() > 0;
async function fill(p, n, v) { const i = w(p, n).locator('input:not([type=hidden]), textarea').first(); await i.fill(String(v)); await i.press('Tab'); await p.waitForTimeout(250); }
const rows = (p, g) => p.locator(`.mx-name-${g} .widget-datagrid-grid-body .tr`);
const row = (p, g, text) => rows(p, g).filter({ hasText: text });
async function open(p, g, text) { await row(p, g, text).first().locator('.td').first().click({ timeout: 10000 }); await L.settle(p, 900); }
async function text(p, n) { return (await w(p, n).innerText({ timeout: 8000 })).trim(); }
async function message(p) { const m = p.locator('.modal-dialog .mx-dialog-body, .mx-dialog .modal-body, .mx-dialog, .modal-body').last(); return (await m.innerText({ timeout: 8000 }).catch(() => '')).trim(); }
async function ok(p) { const b = p.locator('.modal-dialog button, .mx-dialog button').filter({ hasText: /^\s*(OK|Close)\s*$/ }).last(); await b.click({ timeout: 6000 }); await p.waitForTimeout(500); }
async function yes(p, cap) { const b = p.locator('.mx-dialog button, .modal-dialog button').filter({ hasText: new RegExp('^\\s*' + cap + '\\s*$') }).last(); await b.click({ timeout: 6000 }); await L.settle(p, 900); }
async function field(p) { return (await p.locator('.mx-validation-message:visible').allInnerTexts()).join(' | '); }
async function reason(p, kind, t) { await fill(p, 'fldReasonText', t); await click(p, 'btnSubmit' + kind); }
module.exports = { ...L, day, show, isWork, toWork, addWork, W0, w, click, has, fill, rows, row, open, text, message, ok, yes, field, reason };
