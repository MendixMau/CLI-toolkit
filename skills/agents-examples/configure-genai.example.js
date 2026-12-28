'use strict';
// ============================================================================
// GenAI configuration driver — MxCloud keys, collections, knowledge base
// ----------------------------------------------------------------------------
// Do not write the rows yourself. MxGenAIConnector stores the key
// through ACT_ConfigurationStringImport_Save, which calls the Mendix GenAI
// backend to enumerate models before it writes MxCloudDeployedModel rows. Insert
// a configuration row by hand and you get a key with no models behind it, which
// the UI renders as configured and the agents then fail on at chat time. So a person's
// environment is configured through the UI, and this script drives it. A container with
// no person uses Configuration_RegisterByString (mendix-agent-setup.md).
//
// A key whose keyName is already in the Models/Knowledge bases grid is skipped. That is the name the
// PORTAL gave the key, not the variable's name: after the first import, put the name the page shows in ALL_KEYS
// below, or a second run imports the key again and stacks a configuration. A knowledge base key brings its own
// embeddings part, and its import can rename the embeddings row to its own name.
// FORCE_REIMPORT=1 bypasses that guard — needed after an egress fix, because the
// backend model fetch only happens during import.
//
// Copy to the project's tests/ (next to lib.js, which signs in and out) and run
// against the running app:
//
//   export GenAIText="$(grep '^GenAIText=' <your .env> | cut -d= -f2-)"   # never echo it
//   GENAI_KEYS=GenAIText GENAI_CONFIG_MENU='GenAI Resources' TEST_USER=admin node tests/configure-genai.js [outDir]
//
// GENAI_KEYS is required and names the variables to import, comma-separated. Not "whatever is set": a
// container often carries keys meant for another app, and a run meant for one key then stores them all.
//
// Keys are read from the environment ONLY — never pass one on the command line
// (argv is world-readable in /proc), never commit one, never screenshot the filled
// textarea. Name only the keys the app needs; one that is named but not set stops the run.
//
// Reaching the page. MxGenAIConnector.Configuration_Overview ("GenAI Resources") has no
// URL out of the box, so tell the script how the app reaches it:
//   GENAI_CONFIG_URL      a page URL: either the overview itself (if you gave it a Url) or a
//                         page holding a button that opens it
//   GENAI_CONFIG_MENU     or: the caption of the menu item that opens the overview. A Marketplace
//                         page is read-only, so a menu item is the usual way:
//                         (add-menu-item! 'Responsive "GenAI Resources" 'MxGenAIConnector.Configuration_Overview)
//   GENAI_CONFIG_BUTTON   optional: the .mx-name-<button> on that page (e.g. .mx-name-btnGenAIKeys)
// The login user (TEST_USER: a key of tests/users.json or a login name) needs MxGenAIConnector.Administrator.
//
// Field run 2026-10-06 (a Mendix 11.15 app, GenAI Connector 7.2.1): one text key imported,
// 1 Configuration and 9 DeployedModel rows read back by OQL.
// On the Mendix CLI route, 2026-12-28 (Mendix 11.18, GenAI Connector 7.4.1): text, embeddings and knowledge base keys
// that work, an invalid key and a damaged one, with a copy of this script that also took "closed, no message" as
// success and kept the key out of errors and pictures. This exact text ran against a mocked page only. "no models", and the "Index knowledge base" button: NOT RUN.
// ============================================================================
delete process.env.DEBUG;                        // Playwright's debug log prints what it types, so also the key
delete process.env.INTEGRITY_CAPTURE;            // lib.js would then write every request body to a file, so also the key
const path = require('path');
const fs = require('fs');
const H = require('./lib.js');                   // the journey helpers: start, login, stop; password from $DEMO_PW

const BASE = H.BASE;
const CONFIG_URL = process.env.GENAI_CONFIG_URL || null;
const CONFIG_MENU = process.env.GENAI_CONFIG_MENU || null;
const CONFIG_BUTTON = process.env.GENAI_CONFIG_BUTTON || null;
const OUT = process.argv[2] || path.join(__dirname, 'artifacts', 'screenshots', 'genai-config');
fs.mkdirSync(OUT, { recursive: true });

// The MxCloud resource keys, one env var each. Order matters: the knowledge base key
// carries an embeddings resource, so importing embeddings first keeps the Models grid
// readable. A single-call agent needs only GenAIText.
const ALL_KEYS = [
  // keyName: the key's name as the page shows it (see the top)
  { env: 'GenAIText',  label: 'text-generation', keyName: 'GenAIText'   },
  { env: 'GenAIEmbed', label: 'embeddings',      keyName: 'GenAIEmbed'  },
  { env: 'GenAIKB',    label: 'knowledge-base',  keyName: 'GenAIKB'     },
];
const WANTED = (process.env.GENAI_KEYS || '').split(',').map((s) => s.trim()).filter(Boolean);
const KEYS = ALL_KEYS.filter((k) => WANTED.includes(k.env));

let shotN = 0;
// No screenshot while a key field holds text. Every shot goes through here: close the dialog, else clear the
// field, else stop. A picture with a key in it ends up in a report or in git.
const KEY_FIELD = '.modal-dialog textarea';
const keyFieldFilled = (page) => page.evaluate((s) => [...document.querySelectorAll(s)].some((t) => t.value !== ''), KEY_FIELD);
async function clearKeyField(page) {
  if (!(await keyFieldFilled(page))) return;
  await jsClickByText(page, '.modal-dialog', /^\s*cancel\s*$/);
  await page.waitForSelector(KEY_FIELD, { state: 'detached', timeout: 5000 }).catch(() => {});
  if (!(await keyFieldFilled(page))) return;
  await page.fill(KEY_FIELD, '').catch(() => {});
  if (await keyFieldFilled(page)) throw new Error('the key field still holds text and cannot be cleared; no screenshot was made');
}
async function shot(page, name) {
  await clearKeyField(page);
  shotN += 1;
  const f = path.join(OUT, `${String(shotN).padStart(2, '0')}-${name}.png`);
  await page.screenshot({ path: f });
  console.log('  shot:', path.basename(f));
  return f;
}

// ── Mendix click quirks ──────────────────────────────────────────────────────
// Two separate interception problems, both fatal to page.click():
//   1. the nav flyout is overlapped by the page grid
//   2. every Mendix modal lays a .mx-underlay over the whole document
// Both are solved the same way: fire the DOM click directly on the real element,
// so Mendix's own handler runs without a physical pointer ever being involved.
function jsClickByText(page, scopeSel, re) {
  return page.evaluate(({ scopeSel, reSrc }) => {
    const scope = scopeSel ? document.querySelector(scopeSel) : document;
    if (!scope) return 'no-scope';
    const rx = new RegExp(reSrc, 'i');
    const b = [...scope.querySelectorAll('button')].find((x) => rx.test(x.innerText || ''));
    if (!b) return 'no-button';
    b.click();
    return 'clicked';
  }, { scopeSel, reSrc: re.source });
}

// A Mendix "show message" dialog stacks ON TOP of the popup that triggered it and
// blocks every later click until dismissed. The import raises one for a refusal or a
// warning, none for success. Read it, then clear it — and return the text, because
// "imported successfully, but no models could be retrieved" is the single most
// important signal this whole script produces and must never be swallowed.
async function drainDialogs(page, { max = 4 } = {}) {
  const seen = [];
  for (let i = 0; i < max; i += 1) {
    const dlg = page.locator('.mx-dialog, .modal-dialog').filter({ has: page.locator('button:text-is("OK")') }).first();
    if (!(await dlg.waitFor({ state: 'visible', timeout: 1200 }).then(() => true).catch(() => false))) break;  // isVisible() does not wait
    seen.push((await dlg.innerText().catch(() => '')).replace(/\s+/g, ' ').trim());
    await jsClickByText(page, null, /^OK$/);
    await page.waitForTimeout(600);
  }
  return seen;
}

// GENAI_CONFIG_URL, then GENAI_CONFIG_BUTTON if set. Proven only when the page's own
// "Import key" button is there: a wrong URL otherwise reads as "nothing to import".
async function openConfigPage(page) {
  if (!CONFIG_URL && !CONFIG_MENU) throw new Error('Set GENAI_CONFIG_MENU or GENAI_CONFIG_URL (and GENAI_CONFIG_BUTTON if a button opens the page): Configuration_Overview has no URL by default');
  if (CONFIG_MENU) await page.getByText(CONFIG_MENU, { exact: true }).first().click();
  else await page.goto(BASE + CONFIG_URL);
  if (CONFIG_BUTTON) {
    await page.waitForSelector(CONFIG_BUTTON, { timeout: 60000 });
    await page.evaluate((s) => document.querySelector(s).click(), CONFIG_BUTTON);
  }
  const ok = await page.waitForFunction(() => [...document.querySelectorAll('button')].some((b) => /import key/i.test(b.innerText || '')), null, { timeout: 30000 }).then(() => true).catch(() => false);
  if (!ok) throw new Error('GenAI Resources page not reached (no "Import key" button) — check GENAI_CONFIG_MENU / GENAI_CONFIG_URL / GENAI_CONFIG_BUTTON and that TEST_USER has MxGenAIConnector.Administrator');
}

// Switch tabs on the GenAI Resources page. Returns true if a tab matching the
// pattern was found and clicked.
function clickTab(page, re) {
  return page.evaluate((reSrc) => {
    const rx = new RegExp(reSrc, 'i');
    const t = [...document.querySelectorAll('a, li, .mx-tabcontainer-tab')]
      .find((x) => rx.test(x.innerText || ''));
    if (!t) return false;
    t.click();
    return true;
  }, re.source);
}

// What the app did with the key. ACT_ConfigurationStringImport_Save (GenAI Connector 7.4.1) says success by CLOSING the
// import dialog, with no message. A message is a warning ("imported successfully, but no models could be retrieved")
// or an error; a value it cannot use leaves the dialog open with a validation text. So only these two count as
// imported: the dialog closed and stayed closed without a message while the page's own "Import key" button is there, or a
// message that says so without the models part. No such button: the page is gone (session lost, sign-in form), not a success.
// Everything else, and nothing within the limit, is not imported.
// Seen for a key it cannot read: "Something went wrong while importing the configuration. Make sure you have copied the
// correct key from the Mendix Portal." Nothing was stored for it. In the module, not seen: "The key was imported successfully,
// but no models could be retrieved. Check the logs for more details.", "For the key import to work, the Encryption module
// must be configured correctly. ...", and "Key is required."
const RESULT_LIMIT = Number(process.env.GENAI_RESULT_TIMEOUT_MS || 90000);
async function importResult(page) {
  const end = Date.now() + RESULT_LIMIT;
  let closedAt = 0;
  let goneAt = 0;
  while (Date.now() < end) {
    const now = await page.evaluate((s) => {
      const vis = (e) => !!e && e.getClientRects().length > 0;
      const ok = [...document.querySelectorAll('.mx-dialog button, .modal-dialog button')].some((b) => vis(b) && /^\s*OK\s*$/i.test(b.innerText || ''));
      const v = [...document.querySelectorAll('.modal-dialog .mx-validation-message')].find(vis);
      const busy = [...document.querySelectorAll('.mx-progress')].some(vis);
      const pageButton = [...document.querySelectorAll('button')].some((b) => vis(b) && !b.closest('.modal-dialog, .mx-dialog') && /import key/i.test(b.innerText || ''));
      return { ok, pageButton, field: !!document.querySelector(s), validation: v ? v.innerText.trim() : '', busy };
    }, KEY_FIELD);
    if (now.ok) {
      const msgs = await drainDialogs(page);
      const text = msgs.join(' / ');
      if (/no models could be retrieved/i.test(text)) return { state: 'noModels', msgs };
      if (/imported successfully/i.test(text) && !/error|wrong|not /i.test(text)) return { state: 'imported', msgs };
      return { state: 'rejected', msgs };
    }
    if (now.validation) return { state: 'rejected', msgs: [now.validation] };
    if (!now.field && !now.busy && !now.pageButton) {
      closedAt = 0;
      goneAt = goneAt || Date.now();
      if (Date.now() - goneAt > 15000) return { state: 'rejected', msgs: ['the GenAI Resources page is gone (session lost?), so the result is unknown'] };
    } else if (!now.field && !now.busy) {
      goneAt = 0;
      closedAt = closedAt || Date.now();
      if (Date.now() - closedAt > 3000) return { state: 'imported', msgs: [] };
    } else { closedAt = 0; goneAt = 0; }
    await page.waitForTimeout(250);
  }
  return { state: 'rejected', msgs: [`no result within ${Math.round(RESULT_LIMIT / 1000)} s`] };
}

// Which keyNames are already registered.
//
// Do NOT select on td / [role="gridcell"] — this page renders a DataGrid2 whose
// cells match neither (a run on 2026-08-28 re-imported all three keys while the
// grid visibly listed them). Scrape the rendered text of the content area
// instead and substring-match the keyName; the key names are distinctive enough
// that a false positive is not a realistic failure mode, and the cost of a false
// NEGATIVE — a duplicate configuration row that has to be deleted in SQL — is
// much higher than the cost of a false positive.
//
// Both tabs must be read: the knowledge-base key lands on Knowledge bases, which
// is not in the DOM until its tab has been clicked.
async function registeredKeyNames(page) {
  const readText = () => page.evaluate(() => {
    const el = document.querySelector('.mx-page, .mx-name-mainGrid') || document.body;
    return el.innerText || '';
  });

  let text = await readText();
  if (await clickTab(page, /knowledge bases/)) {
    await page.waitForTimeout(2000);
    text += '\n' + (await readText());
    // Leave the page on Models — importing a key starts from there.
    if (await clickTab(page, /^\s*models\s*$/)) await page.waitForTimeout(1500);
  }
  return KEYS.filter((k) => text.includes(k.keyName)).map((k) => k.keyName);
}

(async () => {
  const unknown = WANTED.filter((w) => !ALL_KEYS.some((k) => k.env === w));
  if (!KEYS.length || unknown.length) {
    console.error('GENAI_KEYS must name the keys to import, from: ' + ALL_KEYS.map((k) => k.env).join(', ')
      + (unknown.length ? '. Unknown: ' + unknown.join(', ') : '') + '. Nothing was done.');
    process.exit(2);
  }
  const missing = KEYS.filter((k) => !process.env[k.env]).map((k) => k.env);
  if (missing.length) {
    console.error('Named in GENAI_KEYS but not set: ' + missing.join(', ') + '. Nothing was done.');
    process.exit(2);
  }

  await H.start();
  const summary = { imported: [], noModels: [], rejected: [], skipped: [], warnings: [], collections: null, indexed: null };

  try {
    const { page } = await H.login(process.env.TEST_USER || 'admin');
    page.setDefaultTimeout(25000);
    await openConfigPage(page);
    await shot(page, 'genai-resources-before');

    // FORCE_REIMPORT re-imports keys that are already registered. The model
    // list is only fetched during import, so after an egress/allowlist fix a
    // plain re-run would skip every key and never retry the backend call that
    // was failing. It DOES add another Configuration row per key — the page has
    // no delete affordance, so only reach for this when the models are actually
    // missing, and clean up afterwards.
    const already = process.env.FORCE_REIMPORT ? [] : await registeredKeyNames(page);
    if (process.env.FORCE_REIMPORT) console.log('FORCE_REIMPORT: idempotency guard bypassed');

    for (const k of KEYS) {
      const val = process.env[k.env];
      if (already.includes(k.keyName)) {
        console.log(`${k.env}: already registered as "${k.keyName}" — skipping`);
        summary.skipped.push(k.env);
        continue;
      }
      console.log(`${k.env}: importing…`);
      if ((await jsClickByText(page, '.mx-page, .mx-name-mainGrid', /import key/)) !== 'clicked') {
        throw new Error('Import key button not found on GenAI Resources');
      }
      await page.waitForSelector('.modal-dialog textarea', { timeout: 20000 });
      if (k === KEYS[0]) await shot(page, 'import-key-popup');

      // The key is a secret. A failed fill() names the value it was typing in its error, so that error is dropped here.
      let filled = false;
      try { await page.fill(KEY_FIELD, val); filled = true; } catch { /* its text holds the key */ }
      if (!filled) throw new Error(`${k.env}: the key could not be typed into the import dialog (details withheld: they hold the key)`);
      if ((await jsClickByText(page, '.modal-dialog', /import key/)) !== 'clicked') throw new Error('Import key button not found in the dialog');

      const { state, msgs } = await importResult(page);
      msgs.map((m) => m.split(val).join('<key>')).forEach((m) => { console.log('   dialog:', m); summary.warnings.push(`${k.env}: ${m}`); });
      console.log(`   ${state === 'imported' ? 'imported' : state === 'noModels' ? 'stored, but WITHOUT models' : 'NOT imported'}`);
      summary[state].push(k.env);

      // The import dialog does not close itself after a refusal.
      await jsClickByText(page, '.modal-dialog', /^\s*cancel\s*$/);
      await page.waitForSelector('.mx-underlay', { state: 'detached', timeout: 15000 }).catch(() => {});
      await page.waitForTimeout(1200);
      await shot(page, `after-import-${k.label}`);
    }

    // ── Knowledge bases tab → Update collections ──
    // The button shows only once a row is selected, so "no-button" is normal here and no fault: the import of a
    // knowledge base key already fetched its collections.
    await page.evaluate(() => {
      const t = [...document.querySelectorAll('a, li, .mx-tabcontainer-tab')]
        .find((x) => /knowledge bases/i.test(x.innerText || ''));
      if (t) t.click();
    });
    await page.waitForTimeout(2000);
    await shot(page, 'knowledge-bases-tab');

    summary.collections = await jsClickByText(page, null, /update collections/);
    console.log('Update collections:', summary.collections);
    if (summary.collections === 'clicked') {
      await page.waitForSelector('.mx-underlay', { state: 'detached', timeout: 90000 }).catch(() => {});
      (await drainDialogs(page)).forEach((m) => { console.log('   dialog:', m); summary.warnings.push('collections: ' + m); });
      await shot(page, 'after-update-collections');
    }

    // ── Optional project glue: an "Index knowledge base" button, if your app put one on this
    // page to embed its KB after the keys land. A no-op when there is none.
    summary.indexed = await jsClickByText(page, null, /index knowledge base/);
    console.log('Index knowledge base:', summary.indexed);
    if (summary.indexed === 'clicked') {
      await page.waitForSelector('.mx-underlay', { state: 'detached', timeout: 180000 }).catch(() => {});
      (await drainDialogs(page)).forEach((m) => { console.log('   dialog:', m); summary.warnings.push('index-kb: ' + m); });
      await shot(page, 'after-index-knowledge-base');
    }

    await shot(page, 'genai-resources-after');
  } finally {
    // An unlicensed runtime caps concurrent sessions; a run that never signs out holds
    // a seat and the next run's valid password reads as "Sign in failed". stop() signs out.
    await H.stop();
  }

  console.log('\n── summary ──');
  console.log(JSON.stringify(summary, null, 2));
  fs.writeFileSync(path.join(OUT, 'summary.json'), JSON.stringify(summary, null, 2));

  if (summary.rejected.length) {
    console.error('\nFAIL: not imported, or no known success seen: ' + summary.rejected.join(', ') + '. Read the dialog text above and');
    console.error('the "MxGenAI Connector" lines in the runtime log: a truncated key, a stray character in it and Encryption.EncryptionKey are the usual causes.');
    process.exit(1);
  }

  // A key that imported without models is NOT a configured app: the agents will
  // render a chat panel and answer nothing. Exit non-zero so a caller notices.
  if (summary.noModels.length) {
    console.error('\nFAIL: keys stored but no models retrieved — the runtime could not reach the');
    console.error('Mendix GenAI backend. Check runtime.log for "Host not in allowlist".');
    process.exit(1);
  }
})().catch((e) => { console.error('configure-genai FAILED:', e.message); process.exit(1); });
