# Skill: unhappy-path-testing — every case cites a requirement, or a house rule, before it runs

**Applies to:** any built module with a form, a role-gated action, or a REST backend; any project built with Mendix CLI 11.16.
**Purpose:** e2e beyond the happy journeys — missing fields, invalid values, wrong state, wrong role,
a down or slow backend, stale data, double clicks — with every case tied to a cite so its result can
be *judged*, not just recorded. Also for the moment an agent must decide whether odd behaviour is a defect.
**Source:** a warehouse-management demo project, 2026-09-24/25 — 45 cases, 5 modules, 5 overnight runs,
then one fix loop. Promoted 2026-10-08.
**Companion skills:** `journey-proof.md` (runs first), `monkey-test.md` (runs after),
`e2e-harness-base.md`, `testing-shape.md`.

---

## Why it is not fuzzing

`monkey-test.md` measured random input at **0 defects against 9 for scripted journeys**. Unhappy
paths find defects only when each case asks a *specific* question that a requirement answers.
Without a requirement, a result cannot be judged. The case then records behaviour and the
defect hides in plain sight.

## The matrix comes first, the code second

Write `docs/handoffs/unhappy-path-matrix.md` before any spec. One row per case:

| ID | Requirement cite | Scenario | Expected per requirement | Assertion (UI **and** data read back) | Status |

- **Cite** is a quote with its source, e.g. a BRD business rule, the entity's own doc comment, a
  a required-field rule in the domain model, a page's visibility expression, or a grant line read
  with `(entity-view 'M.E)`, `(page-view 'M.P)` or `(access-view 'M)`. Read the **live model**, not a
  committed script: a script in the repo is not an executed one (`tool-output-is-not-ground-truth.md`).
- **Status** is filled by the run, never by hand:
  - **PASS**: the app does what the cite says.
  - **GAP**: the app does what the cite forbids, or does not do what it demands. A real finding.
  - **UNSPECIFIED**: the cite is silent; the behaviour is recorded, not judged.
- **Reject a source that is about something else.** Check every BRD you cite against the entity
  it is meant to cover. In the source project a BRD titled "equipment management" turned out to
  describe a different domain's module that happened to share the word; it was read, rejected in
  writing at the top of the matrix, and the module's cases were grounded in the live entity's own
  doc-comment rules instead. Citing it would have produced confident nonsense.

## The categories to cover, per module

For each entity or screen, write at least one case per applicable row:

1. **Required fields**: blank, and a single space (does the required rule stop whitespace?).
2. **Length and format**: one past the column width, a bad format against a stated pattern.
3. **Duplicates**: a second record with the same business key.
4. **Cancel**: fill the form, cancel, check that no row exists.
5. **Double submit**: two clicks under 300 ms; count the rows.
6. **Wrong state**: act on a record whose state forbids it (released, closed, retired).
7. **Wrong role**: log in as a read-only role, then assert the button is absent **and** that the
   microflow refuses (hiding is not access control).
8. **Backend errors** (REST modules): down (connection refused), 4xx with problem details,
   5xx, empty body, slow. Assert the user sees a sentence, not a stack trace or a blank list.
9. **Concurrency**: two sessions, one stale write; the app should say so, not overwrite.
10. **Empty results**: a search that matches nothing; is there an empty-state message?
11. **Security posture**: grants read from the model with `(access-view 'M)` (anonymous CRUD, over-broad module roles).
    Report as findings; do not drive them through Playwright.

## The house-rules fallback: UNSPECIFIED must not be a hiding place

In the source project, 13 of 45 cases came back UNSPECIFIED. Reviewing those rows afterwards, at
least 6 were defects a user would report: whitespace passing "required", silent truncation at the
20- and 200-character column widths, no empty-state text. Nothing flagged them, because no
requirement spoke. This is `degrade-to-judgement.md` applied to a test matrix: a missing
requirement changes what you assess *against*, never *whether* you assess.

So every UNSPECIFIED result is scored a second time against these **house rules**, and a failure
is reported as **GAP-HOUSE**, a separate count from GAP:

| House rule | Fails when |
|---|---|
| H1 Required means non-blank | A value of only spaces passes a required field |
| H2 Never truncate silently | Stored value is shorter than typed, and no message said so |
| H3 Empty is explained | A list that matches nothing shows a blank area, with no text |
| H4 Errors are sentences | The user sees a code, a stack trace, JSON, or nothing |
| H5 One click, one record | A double submit creates two rows |
| H6 Cancel leaves nothing | A row exists after Cancel |
| H7 Hidden is also refused | A role that cannot see a button can still run its microflow |

The house rules are not requirements. Put GAP-HOUSE rows in front of the product owner as
Decisions ("fix, or accept as designed?"); do not fix them unasked.

## Assertions that cannot pass vacuously

- **UI and data, both.** "Error text visible" alone passes when the form never saved anyway. Count
  rows before and after, with the same filter the case is about. No Mendix CLI equivalent for the
  OQL/SQL channel: read the count back in the UI (a grid with its total, or an overview page), as a second role if needed.
- **Guard the precondition.** Assert that the record under test exists and is in the state the
  case needs, before acting. A case on a released route passes trivially if the seed has none.
- **Log in as a real non-admin role, and assert the username on screen.** A harness that falls
  back to an admin account on a failed login makes every role case pass.
- **Assert the nav landed** (page title or a page-unique element) before reading anything —
  see `e2e-locators-that-lie.md` for the locator side of this.
- **Never count visible rows** as a total; they stop at the page size.
- For REST modules, **stop or break the backend on purpose** in the down cases, and check that it
  really was down (a health probe fails) before asserting the message.

## Timed windows: prove absence without paying real time

An "it did NOT happen" case needs an observation window. A field project (offline PWA, an edge hub per
site, a central app, an ERP stand-in) paid a 31 s retry backoff, a 120 s "no retry loop" window, a
60 s "no delivery" window and a 15 min status schedule: about 6 min for one case, 20 to 40 min for
eight. The waits are the behaviour, so cut them at the source, not with shorter sleeps.

| Lever | How | Cuts | Limit |
|---|---|---|---|
| Timing constants | Put every backoff, window and interval in a Mendix constant. For the test run set the short value in the Default configuration (`mendixcli-idioms.md`: `set-configuration-value!`), re-sync with `bin/mendix-constants.sh body`, restart with `(start-app! 'keep-data)`. Window = N x the knob, not a number. | 31 s to 2 s, 120 s to 8 s | Only timers the model reads from a constant. A hard-coded schedule interval stays. No per-run override flag is known on Mendix CLI, so the test value is a saved change: put the production value back and re-sync before close. |
| Fast tick, due check | A scheduled event cannot read a constant for its interval. Run it on a short fixed tick and let the microflow decide "due" from a constant (`DueAfterMinutes`). Test sets 0 or 1, production keeps 15. | 15 min to one tick | One more constant and a small flow change; review it like any production path. Scheduled events do not run locally by default (`mendixcli-gotchas.md` B-11). |
| Event-driven wait | Poll a count shown in the UI, a log line or a counter and stop at the first hit. For presence ("retry happened") this ends at the event, not at the deadline. | Presence waits to the real latency | Absence still needs the full window. |
| Window as a multiple | Absence ("no loop") = observe K ticks of the knob, K at least 3, and assert the count at start, middle and end. | Bounded by knob x K | K x knob must exceed the longest legitimate gap, or the case passes vacuously. |
| Parallel cases | Run cases in parallel only when each owns its own rows (its own idempotency id or site key) and no case restarts a shared app. | Up to cases / workers | Shared runtimes and restarts force serial. Partition first, or do not parallelise. |
| One real-timings run | Keep one case per timer on production values, run at module close, never per row. | Keeps honesty | Costs the full wait once. |

Rules that keep the fast mode honest:

- **Same code path.** The knob changes a number, never a branch. An `if testMode` that skips the wait
  proves nothing.
- **Guard the knob.** Assert in the test setup that the constant has the test value, and that the
  production export carries the production value. Read constants by name only; never print the
  Configuration node of a project that holds a secret.
- **Prove the window can see a failure.** Run each absence case once against a deliberately broken
  build or stub (a retry loop on purpose); it must go red inside the shortened window.
- **Count ticks from the start log**, do not assume them. Whether scheduled events are synchronised
  has to be read from the "Synchronizing scheduled events" line.
- **No on-demand trigger is assumed.** Do not rely on an admin call to fire a scheduled event. If one
  is available, call the event's microflow directly in the case and still keep the real schedule in
  the real-timings run.

A window longer than the journey timeout (`journey-proof.md`, default 120 s) is killed by it, so a run that
waits out a real 120 s absence window must raise the timeout for that run.

## Running and reporting

- One spec per module (`tests/e2e/unhappy/unhappy-<module>.js`), one runner that writes
  `results.json` with an ID, status, the cite, the observed behaviour, and a screenshot path per
  case.
- The report headline is counts **with the denominator**: `27/45 PASS, 5 GAP, 6 GAP-HOUSE,
  7 UNSPECIFIED, 0 ERROR`. An ERROR (the test itself broke) is never folded into PASS or GAP.
  A missing `results.json` is reported as missing, never as `0/45` (`measured-claims.md`).
- Every GAP gets a line: the fix, or the Decision it maps to. In the source project all 5
  remaining GAPs mapped one-to-one to open product Decisions; that mapping is the useful output.
- Look at the screenshots of every GAP and GAP-HOUSE before reporting. A GAP whose screenshot
  shows the previous page is a test defect, not an app defect.
- Expect the early runs to be dominated by **instrument faults, not app faults**: in the source
  project run 2 reported 17 GAPs, 10 of which were one module's spec using a deep link the
  runtime answered with HTTP 404. Triage every GAP cluster that lands on a single module as a
  harness suspect first.

## The final pass: whole app, release package, last step of Stage 6

The per-module runs above do not end the testing. Once, after the module proofs and the release build and before
the judge (`build-judge.md`), run one pass over **all modules together on the release package**, started fresh
(empty database, no env file beyond the documented one), as each real role.
Failure it prevents (7 builds, Dec 2026, every module run green): a fresh clone that could not start on committed
placeholder passwords; an Inbox unusable at phone width; a delete that removed the whole request, not the line;
double approvals under concurrency; demo seed and an admin password still on in the package. The judge or the video
found them, not the tests.

Cases, each a matrix row (`F-<n>`) that cites a requirement or house rule:

1. Blank, spaces-only and one-past-the-column input on every form of each role's main path.
2. Double submit on every create, submit and approve; count rows.
3. Wrong role through the client API (`mx.data.action`, `mx.data.commit`), each next to its positive control as the right role.
4. Stale second tab: one record in two tabs, act in both.
5. Back button after submit, then submit again.
6. Direct URL to a page the role may not open.
7. 390 px wide: each role's home and main-path pages; primary action reachable, no sideways scroll.
8. Delete on a child row removes that row only; the package's `Default.conf` has demo users, seed and dev passwords off.
9. `monkey-test.md`, seeded, about 150 random actions per role (one case per role).

A P1 found here is fixed, the package rebuilt, and the whole pass run again before the judge. The result is one line
in `docs/progress/STAGE6-CLOSE.md`; gate-check 6 is PENDING without it and FAILs it without a denominator:
`final-unhappy: 41 of 44 cases, 3 defects, package app.zip`
A multi-app project (`apps/<App>/`) writes one such line per app, each naming its own package; the gate checks every line.

## Where this came from

A warehouse-management demo project, 2026-09-24 and 25: matrix `docs/handoffs/unhappy-path-matrix.md`,
specs under `tests/e2e/unhappy/`, run log in the overnight handoff. Five runs went
16 → 19 → 22 → 21 → 25 of 45 PASS as harness faults and app fixes landed; the next day's fix loop
took it to **27/45 PASS, 5 GAP, 13 UNSPECIFIED**, with every GAP an open Decision. The house-rules
fallback is the lesson from reviewing the 13 UNSPECIFIED rows afterwards; it had not yet been run
as a second scoring pass in that project, so GAP-HOUSE counts above are the shape, not a measurement.

Related: `e2e-locators-that-lie.md`, `measured-claims.md`, `tool-output-is-not-ground-truth.md`,
`degrade-to-judgement.md`, `testing-shape.md` §4a (why a green UI report can still be lying).
