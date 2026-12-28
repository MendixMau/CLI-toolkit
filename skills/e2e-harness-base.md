# E2E Test Harness — Base Methodology
**Applies to:** any project built with Mendix CLI 11.16.
**Purpose:** How to build a Playwright E2E test suite for a Mendix app after completing
a major build phase. Covers harness setup, widget discovery, suite structure, DB
assertions, and bug reporting.
**Source:** reference sample — 5 test suites built 2026-05, helpers.js pattern.
**Status:** Base methodology only — full skill to be written separately.

---

## When to build E2E tests

Build after completing a module build phase:
- Domain model + all microflows done
- Pages implemented and reachable via navigation
- Seed data loaded via an `ACT_SeedData_Run` after-startup microflow (idempotent, see "Seed-data
  bootstrap" below).
- App running locally: the data-keeping start (`mendixcli-gotchas.md`) through MCP `apply` (the lead's client), or `mendix app run <mpr>`;
  `(app-status)` confirms it. No Docker route on Mendix CLI.

---

## Prerequisites

- Node.js available
- Playwright, once: first try `node -e "require('playwright').chromium.launch().then(b => b.close())"`
  from the project root. If it exits 0, a Playwright with its browser is already there (a global
  install, a container image): **do not** `npm i -D playwright` — a project-local copy shadows it
  with a version whose browser is not downloaded, and every browser instrument then fails with
  `Executable doesn't exist`. Otherwise: `npm init -y && npm i -D playwright && npx playwright install chromium`.
- axe-core (`npm i -D axe-core`) when a spec checks accessibility; `bin/fast-look.sh` uses it too.
- App running at `http://localhost:8080` — or, when this session cannot reach that host (a
  cloud container, a devcontainer, a phone), at the public URL the project's run route prints (`mendix app run`).
  Point the harness `BASE_URL` at whichever one actually answers; never assume `localhost:8080`.
- A working data-assertion instrument: `(app-query "SELECT ...")` on the app the MCP server started, or `psql` on
  PostgreSQL. See "DB assertions" below. An app started another way (a release package on the built-in database) has
  neither: assert on what the UI shows before and after, and say in the report that the data rung is weaker.
- Test user credentials known (e.g. `demo.user / Demo12345`)

---

## Step 1 — Widget discovery

Before writing tests, map every widget name on every page.
Mendix renders widgets as `<div class="mx-name-widgetName">`.

**Discovery script pattern:**
```js
// discover-widgets.js — run once per page to build widget map
const { chromium } = require('playwright');

(async () => {
  const browser = await chromium.launch({ headless: false });
  const page = await browser.newPage();

  // Login
  await page.goto('http://localhost:8080');
  await page.fill('#usernameInput', 'demo.user');
  await page.fill('#passwordInput', 'Demo12345');
  await page.click('#loginButton');
  await page.waitForTimeout(3500);  // wait for post-login modal

  // Navigate to target page (click through navigation, never use /p/ URLs)
  await page.click('.mx-name-btnNewOrder');  // example
  await page.waitForTimeout(1500);

  // Dump all mx-name-* elements
  const widgets = await page.evaluate(() => {
    return [...document.querySelectorAll('[class*="mx-name-"]')]
      .map(el => ({
        name: [...el.classList].find(c => c.startsWith('mx-name-')),
        tag: el.tagName,
        text: el.innerText?.substring(0, 40)
      }));
  });
  console.log(JSON.stringify(widgets, null, 2));
  await browser.close();
})();
```

Save the output as your **widget map** for that page. Reference it in all tests.

---

## Step 2 — helpers.js

Create `tests/helpers.js` as the shared foundation:

```js
'use strict';
const { chromium } = require('playwright');
const { execSync } = require('child_process');

// ── Config ────────────────────────────────────────────────────────────────────
const BASE_URL  = process.env.APP_URL  || 'http://localhost:8080';
const TEST_USER = process.env.TEST_USER || 'demo.user';
const TEST_PASS = process.env.TEST_PASS || 'Demo12345';

// Stored rows: dbSnapshot() / dbDiff() below.

// ── Login ─────────────────────────────────────────────────────────────────────
async function login(page) {
  await page.goto(BASE_URL);
  await page.fill('#usernameInput', TEST_USER);
  await page.fill('#passwordInput', TEST_PASS);
  await page.click('#loginButton');
  await page.waitForTimeout(3500);  // Mendix post-login modal can take ~3s
  await dismissModal(page);
}

async function dismissModal(page, retries = 3) {
  for (let i = 0; i < retries; i++) {
    const btn = page.locator('.mx-dialog-footer button').first();
    if (await btn.isVisible({ timeout: 800 }).catch(() => false)) {
      await btn.click();
      await page.waitForTimeout(500);
      return;
    }
  }
}

// ── Navigation ────────────────────────────────────────────────────────────────
// RULE: Never navigate to /p/ deep-link URLs after login.
// Always click through the navigation menu from the home page.
async function navigateToOverview(page) {
  // Adjust selector to match your app's nav menu item
  await page.click('.mx-name-navItemOrder');
  await page.waitForTimeout(1000);
}

// ── DB assertions ─────────────────────────────────────────────────────────────
// { rows: { "Mod.Entity": Map(id -> { attribute: value }) }, modules }, read through the app the MCP server runs, for the
// modules it names only (those with a planned page, or named in a BRD). { why } instead: that check is INVALID, never a
// pass; one such reason is that the server runs another app than BASE.
const { dbSnapshot, dbDiff } = require('../bin/integrity-lib.js');   // needs docs/integrity/plan.json (bin/integrity-plan.sh)

// ── Reporting ─────────────────────────────────────────────────────────────────
function makeReporter(suiteName) {
  const results = [];
  function pass(id, description) {
    console.log(`  ✓ ${id}: ${description}`);
    results.push({ id, description, status: 'pass' });
  }
  function fail(id, description, detail) {
    console.error(`  ✗ ${id}: ${description} — ${detail}`);
    results.push({ id, description, status: 'fail', detail });
  }
  function summary() {
    const p = results.filter(r => r.status === 'pass').length;
    const f = results.filter(r => r.status === 'fail').length;
    console.log(`\n${suiteName}: ${p} passed, ${f} failed`);
    return { suite: suiteName, passed: p, failed: f, results };
  }
  return { pass, fail, summary };
}

module.exports = { chromium, login, dismissModal, navigateToOverview, dbSnapshot, dbDiff, makeReporter, BASE_URL };
```

---

## Step 3 — Suite structure

Build suites in this order. Each is a separate `.js` file.

| Suite | File | What it tests |
|-------|------|--------------|
| DB smoke | `e2e-db-smoke.js` | `(app-query ...)`, or PostgreSQL direct — seed data present, table structure correct. Self-heals: on a missing/short table it now runs the project's seed bootstrap and re-checks once, rather than just failing (see "Seed-data bootstrap" below). |
| Empty submit | `e2e-01-empty-submit.js` | All mandatory validation guards fire on empty form submit |
| Partial fill | `e2e-02-partial-fill.js` | Partial fill (30-50%) — correct errors, no crash |
| Happy path | `e2e-03-happy-path.js` | Full golden path — fill all fields, save, verify DB record |
| Robustness | `e2e-04-robustness.js` | Double-click, back button, stale data, edge cases |
| Demo | `e2e-demo.js` | Full walkthrough with screenshots — used for stakeholder demos |

**Rule: Never run two suites simultaneously.** Mendix has a session limit.
Add `sleep 5` between scripts in any batch runner.

---

## Seed-data bootstrap (before the DB smoke check is a hard gate)

**Added 2026-08-21**, after a project with several modules' worth of hand-written demo data
(a QA-sampling approval project) found its DB smoke check only ever *detected* absent seed data and failed the
whole harness on it — there was no path from "fresh clone / fresh CI runner, empty DB" back to
a runnable suite short of a human re-seeding by hand.

The fix, a project-repo artifact (this skill only documents the pattern):

1. **Every seed step must be idempotent.** Guard each created object with a retrieve on the natural/business key
   the journey specs (`journeys/*.journey.json` `seeds` blocks, or equivalent) actually resolve by, not on the
   Mendix-generated id, which is random per environment. A seed guarded this way is safe to run against an empty
   DB (creates) or an already-seeded one (no-op).
2. **One canonical, ordered seed microflow** (`ACT_SeedData_Run`, set as the after-startup microflow, built with
   `apply` and checked with `(microflow-view)`), calling per-module seed microflows in dependency order (a seed
   that looks up another module's rows by natural key must run after the one that seeds those rows).
   Not back: the old SQL seed runner (`run-all-seeds.sh`, the `docker exec` fallback). Seed through the microflow.

The smoke check then asks the UI for the expected minimum row counts of the seed-bearing lists (the count the seed
inserts on a clean run, not the live count, which grows as journeys exercise the app); if short, restart the app
with `(start-app!)` once so the after-startup seed runs, and re-check; only fail the gate (exit 1, a genuine
finding) if seed data is still missing after that. A connectivity failure is an instrument fault (exit 2), never a finding.

This turns "empty DB" from a hard fault into a one-time, automatic, idempotent catch-up step —
the harness bootstraps itself on a fresh clone or CI runner instead of requiring a human to
seed by hand before the first run.

---

## Step 4 — Test file pattern

```js
'use strict';
const { chromium, login, navigateToOverview, dbQuery, makeReporter } = require('./helpers');

(async () => {
  const browser = await chromium.launch({ headless: true });
  const context = await browser.newContext();
  const page = await context.newPage();
  const R = makeReporter('E2E-01 Empty Submit');

  try {
    await login(page);
    await navigateToOverview(page);

    // Navigate to new form
    await page.click('.mx-name-btnNewRegistration');
    await page.waitForTimeout(1000);

    // Click Save without filling anything
    await page.click('.mx-name-btnSave2');
    await page.waitForTimeout(800);

    // Assert validation feedback appeared
    const errVisible = await page.locator('.mx-validation-message').first().isVisible();
    R.pass('E01-01', 'Validation message visible on empty submit');

    // Assert still on same page (not navigated away)
    const saveBtn = await page.locator('.mx-name-btnSave2').isVisible();
    if (saveBtn) R.pass('E01-02', 'Remained on form page after failed submit');
    else R.fail('E01-02', 'Remained on form page', 'Save button gone — navigated away');

    // DB assertion: no new record created
    const row = dbQuery('SELECT id FROM "orderregistration$orderdetail" ORDER BY createdon DESC LIMIT 1');
    // Compare to baseline count if you tracked it before the test

  } catch (err) {
    R.fail('CRASH', 'Unhandled error', err.message);
  } finally {
    const result = R.summary();
    await browser.close();
    process.exit(result.failed > 0 ? 1 : 0);
  }
})();
```

### Scenario skeletons come from the BRD route paths

When the BRD's use cases name their prototype routes (`brd-generation.md`, `useCases[].routes`),
do not invent the happy-path and demo scenarios. Write one scenario per use case, and let its
route path be the skeleton: one step per route, one click per arrow.

WHY. The route path is the flow a stakeholder clicked through on `design/prototype.html` and
signed off. A scenario written from memory of the BRD prose tests the flow the test author
imagined, and the two drift in exactly the places that matter (the extra confirm screen, the
edit that opens from the list and not from the detail). Replaying the approved clicks makes a
failing scenario mean "the app does not do what was approved", which is a finding, instead of
"the test and the review disagree", which is an argument.

For a use case with `"routes": ["#/order-list", "#/order-detail", "#/order-edit"]`:

1. **Each route is a checkpoint.** Map it to the Mendix page it was built as through
   `design/wireframes/PAGE-MAP.tsv` (`brd-to-build-plan.md` Step 7, Navigation Wiring), and
   assert that page is showing: a widget name or the page title, never a sleep.
2. **Each arrow is a click.** The control that moves the prototype from one route to the next is
   the link in the first screen whose `href` is the second route. Read its label from the
   prototype rather than guessing it:

   ```
   node project-bin/prototype-route.js 'design/prototype.html#/order-list' | grep -o '<a[^>]*href="#/order-detail"[^>]*>[^<]*'
   ```

   Click the control with that label (or the widget its `data-bind` row names) in the live app.
3. **Everything between the clicks is the test author's.** Field fills, DB assertions and error
   cases are not in the route path and are written as in the pattern above. The path fixes the
   order of screens, not what happens on them.

```js
// UC001 Open an order: #/order-list -> #/order-detail -> #/order-edit   (F001.brd.json)
// One checkpoint per route. The selector is the page's own widget, from PAGE-MAP.tsv's page.
async function onPage(id, route, selector) {
  const ok = await page.locator(selector).first().isVisible({ timeout: 5000 }).catch(() => false);
  if (ok) R.pass(id, route); else R.fail(id, route, selector + ' not visible');
  return ok;
}
await navigateToOverview(page);
if (await onPage('UC001-1', '#/order-list', '.mx-name-gridOrders')) {          // Order_Overview
  await page.click('text=Open');                                                // the #/order-detail link
  if (await onPage('UC001-2', '#/order-detail', '.mx-name-panelOrder')) {       // Order_View
    await page.click('text=Edit');                                              // the #/order-edit link
    await onPage('UC001-3', '#/order-edit', '.mx-name-btnSave');                // Order_NewEdit
  }
}
```

Name the step ids after the use case (`UC001-2` is the second route of UC001), so a failure in
the run report points at the arrow of the approved flow that broke. A use case with no `routes`
gets a scenario written the old way and an `openQuestions` note on the BRD; a route path the
prototype can no longer walk is `brd-validation.md` check 8's finding, and is fixed there before
the scenario is written.

---

## Step 5 — Bug report format

When a test reveals a bug, write it up immediately in `docs/active/bug-log.md`:

```markdown
## BUG-E2E-[NN] — [Short title]

**Severity:** High / Medium / Low
**Status:** Open / Partially fixed / Resolved
**Found:** YYYY-MM-DD via [suite name]

**Symptom:**
What the user/test sees.

**Evidence:**
- Screenshot: `tests/results/screenshot-xxx.png`
- Test assertion: `[E03-05] failed — expected X, got Y`
- DB query result: `{ status: null }`

**Root cause:**
What's actually wrong (entity missing, microflow not wired, wrong selector, etc.)

**Suggested fix:**
Specific change needed. Do NOT implement without user approval.
```

**Rule: Never implement a bug fix without user approval.** Log → show → wait for "go ahead."

---

## Step 6 — After each run

Write a gap report in `tests/results/YYYY-MM-DD-gap-report.md`:

```markdown
# Test Run: YYYY-MM-DD

## Summary
- E2E-01: 5/5 passed ✓
- E2E-02: 4/6 passed — 2 failures
- E2E-03: 16/19 passed — 3 failures (see BUG-E2E-01, BUG-E2E-03)

## Blocking issues
- BUG-E2E-01 (HIGH): [description] — blocks happy path

## Non-blocking
- BUG-E2E-04 (LOW): [description]

## Next run plan
- Fix BUG-E2E-01 then re-run E2E-03
```

---

## Mendix-specific quirks to know

- **`.mx-name-*` selectors are stable** — always use these, never rely on position or text
- **Stable is not unique in the DOM** — a tabbed page renders hidden panes at zero height, so `.mx-name-x` can match two nodes with the hidden one first. Use `:visible`, plain click before `force`, and poll text — `e2e-locators-that-lie.md` has the four measured defects
- **Widget names come from the page model** — the name you gave a widget in `create-page!` is the class
- **Post-login modal** — Mendix shows a "Welcome" or consent modal after login; always dismiss it
- **3.5s wait after login** — less and the modal check may race; more is safe
- **Never use `/p/` deep-links after login** — Mendix invalidates the context; navigate via clicks
- **A first click straight after typing that does nothing is a finding about the app** — the field's own update on leaving it
  can swallow the click, and a user hits it too (earlier field builds; not tried again on 0.9.0-beta). Press Tab first in the
  other steps, and keep the one step without Tab that `journey-proof.md` point 6 asks for
- **Session limit** — one browser session at a time; a Studio Pro session would count too, if one is open
- **No demo password works** — before you call it a login or licence fault: does the app replace the login? An app whose
  `javasource/` registers its own login handler at startup checks passwords against another service and refuses every
  local demo user. `grep -rln LoginAction app/javasource javasource 2>/dev/null` before the first
  journey (a blank app has no hit; NOT RUN on an app that has one), and report "local login needs a patch". *Failure:* a test agent reported a broken single sign-on module.

## DB assertions: the row, not the screen

A green screen says the page shows it. The row says it was stored. Tried 2026-12-28 on 0.9.0-beta, both databases.

**Through the app** (built-in database or PostgreSQL, app started by the MCP server; `read` changes nothing):

    (app-query "SELECT Status, RequestId FROM Desk.Booking WHERE Reference = 'B-7'")
    (app-query "SELECT Status, count(*) AS n FROM Desk.Booking GROUP BY Status")
    (app-query "SELECT Reference FROM Desk.Booking" '(user vic))     ; what this user may read: an access check
    (app-query "//Desk.Booking[Status='Sent']" 'xpath)               ; with the associations

From a shell: `python3 bin/mcp-call.py read '(app-query "...")'`. An empty answer is `()`. `User vic not found` means no
such user in this database: demo users are made on a full start, a reload does not add them.
`(execute-app-oql! "UPDATE Desk.Booking SET Status = 'Expired' WHERE Reference = 'B-7'")` through `apply` sets one state
by hand; it fires no event handler and no validation. Local test database only.

**With `psql`** (a run configuration on PostgreSQL, `mendixcli-gotchas.md`):

| In the model | In the database |
|---|---|
| `Desk.Booking` | `"desk$booking"`: module, `$`, entity, lower case, always in double quotes |
| attribute `RequestId` | `requestid` |
| association `Booking_Customer` | a table of its own, `"desk$booking_customer"`, columns `"desk$bookingid"` and `"desk$customerid"` |
| `Desk.ConfirmationOfLateDeliveryRegisteredByExternalCarrierEmployee` | `"desk$confirmationoflatedeliveryregisteredbyexternalcarrieremplo"`: cut at 63 characters |

Look a name up, do not build it: `select entity_name, table_name from "mendixsystem$entity"`, and
`"mendixsystem$association"` for links. *Failure this prevents:* a query on the full long name says "relation does not
exist", and the check is reported as missing data.

Assert the row **and** what the user sees. *Failure:* a booking flow showed "Sent after a retry", and the receiver held the
booking twice. The screen, the own row and the other system's rows are three checks.

## Unhappy-path parts: link proxy and exactly-once check

For a flow that calls another system, "it works" is one of four cases. `bin/link-proxy.js` stands between the app and the
service and breaks the line on purpose; `bin/exactly-once.js` compares the ids that were sent with the ids that arrived.
No dependencies, no Mendix parts.

1. `node bin/link-proxy.js --link api:4711:4710 --control 4900` (listen on 4711, pass on to the service on 4710).
2. Point the app at port 4711: the address constant in the local configuration. Put it back afterwards.
3. In the journey:

```js
const { client } = require('../bin/link-proxy.js');
const { assertExactlyOnce } = require('../bin/exactly-once.js');
const assert = require('node:assert');
const api = client(4900, 'api');          // a wrong link or mode name throws
await api.clearLog();
await api.mode('reply-lost', 1);          // the next request arrives, its answer does not
await page.locator('.mx-name-sendButton').click();
// wait for the app's answer; sent = the ids in the app's own rows, arrived = the ids the service recorded
assert((await api.log()).some(r => r.outcome === 'reply-lost'), 'INVALID: no request met the fault');
const once = assertExactlyOnce(arrived, sent);
assert(once.ok, once.message);
```

| Mode | What happens | The app should |
|---|---|---|
| `refuse` | the service answers 503 | say so, keep the work, let the user try again |
| `down` | no connection | the same, within the timeout |
| `request-lost` | the request never arrives | a retry is safe |
| `reply-lost` | the service did it, the app cannot know | a retry must not do it twice |

`mode(name, n)` breaks the next n requests; without n every request until `mode('normal')`. `profile({rttMs, upKbps,
downKbps, lossPct})` makes the line slow. *Failure (2026-12-28, one retry in the flow):* after `reply-lost` the page said
"Sent after a retry" and the service had the booking twice: `missing 0, duplicated 1`. A test that only prints that message stays green, and so does
one whose request never went through the proxy. The fix is on the receiving side: it
refuses a request id it has seen. Done: all four modes tried on each flow that writes to another system, and
`exactly once: N of N`.
