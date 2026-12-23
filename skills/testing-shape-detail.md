# Testing a module — incident record and worked examples behind testing-shape.md

**Applies to:** any Mendix CLI 11.16 project with a runnable app. On demand only.
**Purpose:** The full incident narratives, worked examples and measured numbers that
`testing-shape.md` cites in one line. Moved here on 2026-12-15 (lean-baseline trim) so the
baseline file carries the rules, guards and denominators and this file carries the evidence.
Nothing here is a rule that `testing-shape.md` does not also state; open it when you need to
argue with an incident, or want the worked example behind a rule.

Each section is named by the `testing-shape.md` section it came from; the text is verbatim.

## TS-1 (header) — Promotion note, closed 2026-08-18

> **Promotion note, closed 2026-08-18.** All three rows above now have a shared-toolkit copy,
> so §4 — the load-bearing section — no longer cites anything a fresh project cannot open.
> `e2e-ui-test-honesty.md` was merged into §4a and deliberately has **no** shared copy: if you
> find one anywhere, this file is canonical and that copy is stale.

## TS-2 (§1) — Why there are no tiers

An earlier draft used a
numbered four-tier ladder; it was dropped on 2026-08-05 because the numbers collided with a
different numbered scheme already in use in build-plan rows, and because the numbering carried no
meaning anyone could keep straight.

## TS-3 (§1) — The non-persistent module, 2026-08-06

> Confirmed 2026-08-06 on a live build: one module was entirely the second shape — every entity it
> owns is non-persistent, the screens are read-only over REST, and its spec already compared the
> rendered row count against the upstream `pagination.totalItems`. Forcing an OQL count onto it would
> have added a check that could only ever pass.

## TS-4 (§2) — Why Trace mattered

> **Why Trace mattered.** In the 2026-08-05 per-module fan-out, 3 real model bugs were found and **2 of
> the 3 were found by Trace alone**. Mendix CLI has no OTel equivalent, so the swallowed-failure class
> falls back to `(app-log 'error)` plus the UI and Data rungs. Re-open if an OTel path appears.

## TS-5 (§4 register, Design system row 1) — Full failure column

**`mendix app check: 0 errors` proves the *model* is valid. CSS is not in the model.** It says nothing about what the browser renders, nothing about whether a class named in a `DynamicClasses` expression exists, and nothing about whether a rule's selector can match the HTML Mendix emits. `(diagnostics 'M 'error)` treats a class name as an opaque string, and no model-side check reads a stylesheet (lint rules: no Mendix CLI equivalent). On a 2026-08-26 field run, five real design-system defects were green in every one of these at the moment each was found — every one was found with a screenshot.

## TS-6 (§4 register, UI reload-and-re-query row) — Full failure column

A journey step that verifies a write by **reloading and re-querying** (rather than asserting on the same screen, no reload) is a legitimate check of persistence and a total blind spot for the button's own response. It cannot distinguish "committed and navigated" from "committed and the screen sat there" — both pass the same reload-then-find assertion (2026-09-01: a create-dashboard button committed and returned with no navigation, no message, and a gallery that does not re-scan on a sibling's commit; J2 passed throughout because it always reloaded before asserting)

## TS-7 (§4 register, UI logout row) — Full failure column

**A logout helper that reports success without ending the session** turns a licence cap into a phantom product failure. Closing the browser or clearing cookies does not end a Mendix session; nor, measured 2026-09-12 on Mendix 11.14, does `POST /xas/ {action:'logout'}` — it answers **HTTP 200 and the session survives**. A helper returning `status === 200` therefore reported a clean logout it had never once performed. Sessions accumulated across runs until the trial cap refused the next login, and the runtime says so (`Maximum number of sessions exceeded! (You are currently using a trial license)` in `(app-log 'error)`) while the browser shows only a generic "Sign in failed" — so the suite blamed the credentials, then the feature. The same suite leaked a second session per run at every **persona switch**, because switching identity called the login helper again and orphaned the session already on the server.

## TS-8 (§4 register, UI 403 row) — Full failure column

**False red: a correct access block reads as a sign-out.** A signed-in user opening a page their role may not open is redirected to `login.html?messageCode=403`, and the stock login page shows **no message**. The session is kept (same `XASSESSIONID`; a full `page.goto('<base>/')` then loads the user's home with no login). A crawler or wrong-role spec that treats "landed on login.html" as "session lost" reports a security failure over a correct block, and a human calls it "the app signs me out" (2026-10-14, Mendix 11.15, [#338](https://github.com/MendixMau/mxcli-project-toolkit/issues/338))

## TS-9 (§4 register, UI redesign row) — Full failure column

**False red: an instrument pinned to one widget name or a typed menu list fails after a redesign.** A probe waiting for one named home grid reported **6/7 "SESSION DID NOT SURVIVE"** after a redesign moved that grid; widened, 7/7 PASS. A nav-crawl against a hardcoded EXPECTED menu list went **7/34**, all 27 FAILs expectation rows (2026-10-14, [#339](https://github.com/MendixMau/mxcli-project-toolkit/issues/339))

## TS-10 (§4 register, UI chat-panel row) — Full failure column

**A chat/transcript panel whose message pane is clipped to zero height reads as a full, correct answer to every DOM-level check.** The marketplace `ConversationalUI` snippet is a flex column that expects the *host* to supply a height; with none, the composer takes every pixel and the message pane resolves to `0px`, scrolled out of view: `textContent` returns the answer in full, `count()` is non-zero, and a human sees an empty box (2026-08-31: an e2e walk read 776 characters off such a panel, graded PASS).

## TS-11 (§4a) — The warehouse incident, 2026-07-30

Found 2026-07-30 in a warehouse-management project: twelve "Route List" failures, an entire theory
about a missing module and a dead mock service — all one nav click that never happened. Caught by a
human looking at the screenshot, not by the suite.

## TS-12 (§4a rule 1) — Worked example: a landing guard

   ```js
   const onPage = await page.locator(READY_WIDGET).first()
     .isVisible({ timeout: 8000 }).catch(() => false);
   step(meta, onPage, 'page loaded',
        onPage ? 'rendered'
               : 'nav item not reachable — did NOT navigate; skipping assertions '
                 + 'rather than testing the previous page');
   if (!onPage) { await shot(page, meta, `${name}-NOT-REACHED`); }
   else { /* assertions live here, and only here */ }
   ```

## TS-13 (§4a platform notes, session cap) — The 2026-08-31 session-pool measurement

Every downstream step then reports as a feature failure. Measured 2026-08-31 on a Mendix 11.13 app: a
  narrated tour of 16 steps scored 0, with each step labelled `(as (not signed in))`, and the only honest
  evidence was one line in `(app-log 'error)` —
  `ERROR - Connector: ... Maximum number of sessions exceeded! (You are currently using a trial
  license)`. Sixteen "defects" that were one leaked session pool.

## TS-14 (§5) — The Docker localhost box, 2026-08-06

> **Confirmed the hard way, 2026-08-06.** Inside a container, `localhost` is **the container**, not your
> machine: `http://localhost:3001/...` (the mock API) was unreachable (000) while
> `http://host.docker.internal:3001/...` returned 200. A microflow with the URL hardcoded to `localhost` never
> makes the REST call, and the same applies to an OTel endpoint (`localhost:4318`).
>
> **How it presents, and why it is dangerous:** an empty grid *and* an empty span set. Every trace assertion
> would pass **vacuously** on zero spans, leaving only a row-count failure, which sends you debugging the page.
> The correct verdict is ***the run is invalid***, not *the feature failed*.

## TS-15 (§2, §4 register, §5, §6) — Unit, Trace and container text for a project that has one

Moved 2026-12-16 (lean baseline trim, second pass). Mendix CLI has no OTel and no container route; since
0.9.0-beta and Mendix 11.18 it has a unit runner (native testflows, `bin/mendix-gate.sh test`), so the Unit text
below applies again (its guards were rewritten for testflows, #10).

**From §2 (who chooses the optional parts):**

**Then two rules on top, and only two:**

- **Unit flips to yes per module** only when the module has calculation, mapping, or date/money
  logic; calls a Java action or a REST service; or a bug was fixed in that flow (the unit test pins
  the fix). Otherwise Unit stays **no**. With no default set, agents read "optional" as "yes"
  (what that cost: §3, "Why scoped").
- **Trace may be added** by a module that **calls out** to something external, even when the
  project default is off. That is where swallowed failures live, and it is the only place Trace
  reliably earns its setup cost.

**From the §4 register:**

| Part | How it goes green while broken | Guard — required, not advisory |
|---|---|---|
| **Unit** | **A unit runner can silently drop the first test** when the file opens with a header comment. The count looks plausible and nothing warns (2026-08-05, old engine). | Testflows are model documents, not lines in a file, so the header-comment case is gone. The count check stays: compare the names the run prints with the module's `TEST_` testflows. No testflows is PENDING, never green. |
| **Unit** | **Expectation forms other than plain equality can be dropped silently** — `length(...)`, `!= empty`, `> 0` parsed to no visible assertion, 8 of 14 tests in the only file in existence (2026-08-05, old engine). | A testflow's `assert` holds its own expression, so nothing is parsed away. Still run the control under §6 below once per new testflow: a wrong expected value must fail. |
| **Trace** | A caught error leaves the microflow span `OK` while its activities are `ERROR`: the handler swallowed a real failure, and a page renders fine over a dead integration while both a UI check and a microflow-status check lie | Assert at **activity** granularity, not microflow granularity |

**From §5 (the stack is up):**

> ### Docker or any container is NOT a safe default if the app calls host services by `localhost`
>
> Inside a container, `localhost` is **the container**: a microflow URL hardcoded to `localhost` never makes
> the REST call (same for an OTel endpoint). It presents as an empty grid *and* an empty span set; the verdict
> is ***the run is invalid***, not *the feature failed* (2026-08-06; TS-14).
>
> **Before running in a container, check whether the app calls anything on the host** (a mock, a collector, a
> database, any integration). If the URLs are hardcoded to `localhost`, run natively with `(start-app!)` or
> parameterise those URLs to `host.docker.internal` (**a model write**, ask first). Do not "fix" the resulting
> emptiness in the test.

**Two more gotchas that will otherwise be diagnosed as feature bugs:**

- **A container has its own database.** Data assertions and demo data must target the database of the app
  actually under test. Assert against the wrong database and the result is meaningless in whichever direction
  it lands.

**From §6 (prove the assertion can fail):**

| Part | Cheap positive control |
|---|---|
| Unit | Change an expected value to a wrong one: it must fail. Run it with `bin/warm-app.sh test <Module.TEST_x>`, then put the value back. |
| Trace | Assert on a microflow that did not run: it must fail, *not* pass vacuously on an empty span set. No Mendix CLI equivalent for OTel; applies only where a trace exists. |
