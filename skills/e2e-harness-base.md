# E2E Test Harness — Base Methodology
**Applies to:** any project built with Mendix CLI 11.16.
**Purpose:** How to build a Playwright E2E test suite for a Mendix app after completing
a major build phase. Covers harness setup, widget discovery, suite structure, data
assertions through the UI, and bug reporting.
**Source:** reference sample — 5 test suites built 2026-05; helpers are now `tests/lib.js`.
**Status:** Base methodology only — full skill to be written separately.

---

## When to build E2E tests

Build after completing a module build phase:
- Domain model + all microflows done
- Pages implemented and reachable via navigation
- Seed data loaded via an `ACT_SeedData_Run` after-startup microflow (idempotent, see "Seed-data
  bootstrap" below).
- App running locally: `(start-app! 'keep-data)` through MCP `apply` (the lead's client), or `bin/app-run.sh`;
  `(app-status)` confirms it.

---

## Prerequisites

- Node.js available
- Playwright installed: `npm init -y && npm i -D playwright`
- `npx playwright install chromium`
- App running at the URL the start printed (the port comes from the Default configuration) — or,
  when this session cannot reach that host (a cloud container, a devcontainer, a phone), at the
  public URL the project's run route prints (`bin/app-run.sh`). Set the `BASE` environment
  variable (lib.js reads it) to whichever one actually answers; never assume a port.
- A working data-assertion instrument. No Mendix CLI equivalent of a database query:
  on the built-in database, assert on what the UI shows before and after the action (row count of an
  unfiltered list page as Administrator, a detail page of the created object). Say so in the run report: a harness
  with only a UI assertion has a weaker data rung, and must not call it more. Load server skill `mendix-project`
  for any data route it offers.
- Test users known (lib.js `U`); the password comes from `$DEMO_PW` only, never a file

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
  await page.goto(process.env.BASE + '/login.html');
  await page.fill('#usernameInput', 'employee@example.com');
  await page.fill('#passwordInput', process.env.DEMO_PW);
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

## Step 2 — the helpers are `tests/lib.js`

`bin/init-project.sh` installs `tests/lib.js` (toolkit `project-bin/journeys-lib.js`). Do not
write a second `helpers.js` beside it: that is an unaudited path to the same UI. It exports:

| Export | Use |
|---|---|
| `BASE`, `U`, `SHOTS` | base URL (`$BASE`), the user map, the screenshot folder |
| `start()`, `stop()` | launch and close the browser |
| `login(user, pw)` → `{ context, page }` | signs in with `$DEMO_PW`; **throws while another session is open** |
| `logout(s)` | signs out and proves the server accepted it (a stranded session takes a licence seat) |
| `step(row, scenario, name, page, fn)` | runs `fn` with a timeout, screenshots pass/fail, records the result. `row` is the TEST-PLAN id (`T-<n>`): each step lands in `tests/results.jsonl`, which `bin/gate-check.sh <root> 6` reads. `fn` returning `false` or a string is a FAIL |
| `shot(page, name)`, `errors(page)`, `closeDialogs(page)`, `settle(page)`, `record(r)` | screenshot, visible error text, dismiss an OK dialog, wait for the client, a note line |
| `pickCombo(page, widgetName, text)` | choose a Combo box option by visible text |
| `goto(page, route)` | opens a `/p/` URL: for a page check, **not** for journey steps (rule below) |
| `loadState()`, `saveState(s)` | values carried between scenarios |

**Navigation rule:** never navigate to a `/p/` deep link inside a journey. A journey opens from
the tap a user makes: click through the navigation menu from the home page.

**Data assertions:** there is no `dbQuery()` and no data helper in lib.js. Assert through the UI
before and after the action (see Prerequisites). A harness with no data instrument has no data
rung at all: say so in the run report, don't silently ship UI-only and call it "e2e".

---

## Step 3 — Suite structure

Build suites in this order. Each is a separate `.js` file.

| Suite | File | What it tests |
|-------|------|--------------|
| Seed smoke | `e2e-seed-smoke.js` | Through the UI, as Administrator — seed data present in the seed-bearing lists. Self-heals: on a missing/short list it restarts the app once so the seed bootstrap runs and re-checks, rather than just failing (see "Seed-data bootstrap" below). |
| Empty submit | `e2e-01-empty-submit.js` | All mandatory validation guards fire on empty form submit |
| Partial fill | `e2e-02-partial-fill.js` | Partial fill (30-50%) — correct errors, no crash |
| Happy path | `e2e-03-happy-path.js` | Full golden path — fill all fields, save, read the record back in the UI as a second role |
| Robustness | `e2e-04-robustness.js` | Double-click, back button, stale data, edge cases |
| Demo | `e2e-demo.js` | Full walkthrough with screenshots — used for stakeholder demos |

**Rule: Never run two suites simultaneously.** Mendix has a session limit (trial licence: 6
seats), and lib.js `login` refuses a second open session. Run suites one after another.

---

## Seed-data bootstrap (before the seed smoke check is a hard gate)

**Added 2026-08-21**, after a project with several modules' worth of hand-written demo data
(a QA-sampling approval project) found its seed smoke check only ever *detected* absent seed data and failed the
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
   No Mendix CLI equivalent of an SQL seed runner.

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
const L = require('./lib');

(async () => {
  await L.start();
  let s, failed = 0;
  const run = async (name, fn) => { if (!(await L.step('T-01', 'empty-submit', name, s.page, fn))) failed++; };
  try {
    s = await L.login('employee');
    const { page } = s;
    const rows = () => page.locator('.mx-name-gridRegistrations [role="row"]').count();

    // Baseline for the data assertion: rows in the list before the action
    await page.click('.mx-name-navItemRegistrations');   // through the menu, never /p/
    await L.settle(page);
    const before = await rows();

    await page.click('.mx-name-btnNewRegistration');
    await L.settle(page);

    // Click Save without filling anything
    await run('validation-visible', async () => {
      await page.click('.mx-name-btnSave2');
      return (await page.locator('.mx-validation-message').first().isVisible()) || 'no validation message';
    });
    // Still on the same page (not navigated away)
    await run('stayed-on-form', async () =>
      (await page.locator('.mx-name-btnSave2').isVisible()) || 'Save button gone: navigated away');
    // Data assertion through the UI: no new record created
    await run('no-new-row', async () => {
      await page.click('.mx-name-btnCancel');
      await L.settle(page);
      const after = await rows();
      return after === before || `rows ${before} -> ${after}`;
    });
  } finally {
    await L.logout(s).catch(() => { failed++; });
    await L.stop();
    process.exit(failed > 0 ? 1 : 0);
  }
})();
```

The widget names are examples: take the real ones from your widget map (Step 1).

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
3. **Everything between the clicks is the test author's.** Field fills, data assertions and error
   cases are not in the route path and are written as in the pattern above. The path fixes the
   order of screens, not what happens on them.

```js
// UC001 Open an order: #/order-list -> #/order-detail -> #/order-edit   (F001.brd.json)
// One checkpoint per route. The selector is the page's own widget, from PAGE-MAP.tsv's page.
const onPage = (name, selector) => L.step('UC001', 'open-order', name, page, async () =>
  (await page.locator(selector).first().isVisible({ timeout: 5000 }).catch(() => false)) || selector + ' not visible');
await page.click('.mx-name-navItemOrder');                                    // through the menu
if (await onPage('1 #/order-list', '.mx-name-gridOrders')) {                  // Order_Overview
  await page.click('text=Open');                                              // the #/order-detail link
  if (await onPage('2 #/order-detail', '.mx-name-panelOrder')) {              // Order_View
    await page.click('text=Edit');                                            // the #/order-edit link
    await onPage('3 #/order-edit', '.mx-name-btnSave');                       // Order_NewEdit
  }
}
```

Name the steps after the use case's routes (`2 #/order-detail` is the second route of UC001), so a failure in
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
- Screenshot: the `evidence` path of the failed step
- Test assertion: `[T-03 save] FAIL — expected X, got Y`
- Data read-back in the UI: `status shown empty as second role`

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
- **Post-login modal** — an app may show a "Welcome" or consent modal after login; dismiss it (`closeDialogs`)
- **Never use `/p/` deep-links in a journey** — navigate via clicks
- **Session limit** — one browser session at a time; always `logout(s)`, never just close the context
- **Data assertions** — see Prerequisites: UI before and after; no query route here
