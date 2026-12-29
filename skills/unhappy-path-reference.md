# Skill: unhappy-path-reference — case classes, timed windows and the source run behind unhappy-path-testing.md

**Applies to:** writing the text of a fault-class case (`unhappy-path-testing.md` § "The fault classes"), a requirement
that asks for one specific unhappy case, a case that must prove something did NOT happen inside a time window, or a test that would wait for a deadline.
**Purpose:** the reference half of `unhappy-path-testing.md`, moved out of the always-loaded file 2026-12-15 when
unhappy testing became one light final pass. Nothing here is a Stage 6 requirement on its own.

---

## Reference: case classes

Not a requirement and not a per-module checklist. Use these classes to word a final-pass case, or when a
requirement asks for a specific case (a REST backend that must survive being down, a record two people edit):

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

## Reads by id: the recipe for case 3

Closed screens do not prove closed data. `mx.data.get` is refused in strict mode (`mendixcli-gotchas.md`), so post to `/xas/`
from the signed-in page. Field-proven on Mendix 11.18 (migration build of 2026-12-24), where it found the leak and then
proved the fix:

```js
const send = (page, body) => page.evaluate(async b => {
  const token = mx.session.sessionData.csrftoken;
  if (!token) throw new Error('no CSRF token: refusing to probe');   // else every refusal is the token's, not the access rules'
  const r = await fetch('/xas/', { method: 'POST', body: JSON.stringify(b),
    headers: { 'Content-Type': 'application/json', 'X-Csrf-Token': token } });
  return { status: r.status, text: await r.text() };
}, body);
const byIds = (page, ids) => send(page, { action: 'retrieve_by_ids', params: { ids, schema: {} }, changes: {}, objects: [] });
// as the right user: page.on('response') on /xas/, walk the screens, collect every "(\d{12,20})" from the answers
```

1. As the right user, walk every screen the other user may not open; collect the ids. Say how many, and of which entities.
   **M is every stored entity the other user's role can read**: `python3 bin/model-impact.py access <app-dir>` prints the list per
   role, Marketplace entities included (`Administration.Account` holds names and mail addresses); add the System entities a role
   reads by hand (`System.User`, files) (read from the saved model, no Mendix CLI; `<app-dir>` holds the `.mpr`). For each one take a record this user must not
   see, one per reason: another owner, and **each state that hides the parent**. No such record: make one. Report
   `N of M entities`, the missing ones by name. *Failure: a contact could not read an unapproved inspection or its answers, but
   did read the checklist question behind each non-compliant answer. The test asked for the inspection only, and all 57 checks
   were green.*
2. Positive control: the right user gets the records back by id, and `/file?guid=<id>` answers 200 for a file.
3. As the other role, and as another user of the same role: the same ids, the same file addresses, and the right user's
   recorded `/xas/` requests sent again. Anything beyond what this user's own screens show is a P1.
4. No id reaches the browser (all data in view objects): write `NOT APPLICABLE: no record ids`, with the control's empty
   answer as proof, and still send the recorded requests again.

## Attack cases (case 15): money, personal data, credentials

Plan a row for each that applies, build what stops it in the row that builds the feature, and write `fault class 15: not applicable, <why>` for the rest.
Each passes only next to its positive control.

| Attack | What stops it (build) | The test |
|---|---|---|
| **An old sign-in decides about money.** A session opened hours ago, or on an unlocked laptop, approves a payment | The deciding microflow reads when this user last proved who they are, on the server, and asks again past the limit the requirements name (none named: ask) | Sign in, make the proof older than the limit (a constant, "Timed windows" below), decide: refused, nothing changed. Prove it again: it works |
| **A full card or account number is kept.** | Mask on receipt, keep the last 4 digits and the provider's token; the full number in no attribute, log line, error text or history row | Send a test number through every way in (form, import, REST), then look for it in the stored rows, the log, exports and the error pages: 0 hits; the last 4 digits are there |
| **Credentials go to an address a user can set.** A user edits a webhook or service address, and the app sends its own key there | The address comes from a constant or an allow-list of hosts that only an administrator can change; no redirects followed to another host; a key belongs to one host | As that user, set the address to your own listener and trigger the call: refused, and the listener received no `Authorization` header. The allowed host still gets it |
| **Idle time is counted per tab.** An open second tab keeps a session alive, or a busy tab is signed out by a quiet one | One last-activity time per session, on the server; real user actions count, polling and refresh do not | Two tabs: work in one past the limit, and the other must not sign you out. Then leave both quiet, polling on: signed out in both, and the old tab's next action is refused |
| **One slow receiver blocks the others.** | One message, one receiver, one transaction, with a timeout; a queue or job per receiver, retries with a limit | Three receivers, the middle one answers after 60 s or never: the other two receive within their normal time, the slow one is logged and retried |

*Why (two large builds, 2026-12): each of these is a fault class met in the field that the ordinary cases did not ask about.*

## Where cases 3 to 5 and 12 to 14 come from

Added or sharpened 2026-12-25: in three rebuilt apps the builders' own tests were green (809 journeys) while independent
reviews found serious faults in exactly these classes.

## Timed windows: no test sits out a deadline

**The rule.** Every deadline, retry, window and age limit the app decides about reads its length from a constant (or compares a stored
date), so a test moves time instead of waiting. Its TEST-PLAN row says how, in one of three forms:

| In the row | Use it when | How |
|---|---|---|
| `time: record moved` (first choice) | the flow compares a stored date: due date, expiry, last sign-in proof, retention | A test hook moves that date back on this test's own record; then the flow that decides runs: a sweep without parameters by `(run-microflow! 'Mod.Flow)`, any other by the user's own step on the page. Where the hook runs: below. The length stays as shipped, and no other test notices. |
| `time: <Mod.Const>=<short>` | a real timer runs: retry backoff, polling, an answer window | "Timing constants" below. It holds for the whole runtime: give these rows their own start, or other tests' records expire too. |
| `time: real, <who owns the timer>` | the platform owns the timer and neither form reaches it | One such proof per timer, beside the other tests, once in the release's full run. |

Test both sides of the limit: just inside it nothing happens, just past it the flow fires.
*Failure (a four-app build, 2026-12): about half of a full, green test run was tests waiting for real answer windows, retries,
escalations and a sign-in age.*

**What ships is proven too**, or a test passes on a value nobody ships:
- **The value.** For every row with a short value, read the constant's default in the release commit (`defaultValue`) and the
  production value where one is set (`MXTK_PKG_ENV`), and compare with the requirement: `N of N lengths as required`.
- **The hook.** A microflow no role may run and nothing calls (`(usages 'Mod.Flow)` is empty), that does nothing unless a constant such
  as `TestHooks` is on; its default is off. `run-microflow!` takes no parameters and runs as the system user, so the hook takes none and
  finds its record by a fixed marker the test wrote in a text field (`T31-DUE`; one marker per test).
- **Where these rows run.** `run-microflow!` works only on an app started by `start-app!`, not on the package (`mendixcli-gotchas.md`,
  "Seed data and run a microflow"). So: a `start-app!` runtime of the same commit, started from stopped, with `MX_<Module>_TestHooks=true`
  in the environment of the MCP server that starts it; give the rows their own `Run` command in TEST-PLAN.md. Control there: on, the call
  moves the date; started without the variable, the same call leaves it.
- **On the release package only two proofs run**: the hook called through `/xas/` as the highest role is refused, next to a flow that role
  may run, which answers; and `TestHooks` is off, by its default in that commit and by its absence from `MXTK_PKG_ENV`.
- Value and hook both go on the `app-rule 8` line of `STAGE6-CLOSE.md`, next to demo mode.

### Prove absence without paying real time

An "it did NOT happen" case needs an observation window. A field project (offline PWA, an edge hub per
site, a central app, an ERP stand-in) paid a 31 s retry backoff, a 120 s "no retry loop" window, a
60 s "no delivery" window and a 15 min status schedule: about 6 min for one case, 20 to 40 min for
eight. The waits are the behaviour, so cut them at the source, not with shorter sleeps.

| Lever | How | Cuts | Limit |
|---|---|---|---|
| Timing constants | Put every backoff, window and interval in a Mendix constant. For the test run set the short value outside the model: `MX_<Module>_<Constant>` where the app is started from the model, `CONSTANTS_<MODULE>_<NAME>` for a package (`learned-constants-and-secrets.md` Step 2), read at a start from stopped. Window = N x the knob, not a number. | 31 s to 2 s, 120 s to 8 s | Only timers the model reads from a constant. A hard-coded schedule interval stays. Where the variable does not reach the app: the Default configuration (`mendixcli-idioms.md`: `set-configuration-value!`; on 11.16 and 11.17 re-sync with `bin/mendix-constants.sh body`). That is a saved change: put the production value back (and re-sync there) before close. |
| Fast tick, due check | A scheduled event cannot read a constant for its interval. Run it on a short fixed tick and let the microflow decide "due" from a constant (`DueAfterMinutes`). Test sets 0 or 1, production keeps 15. | 15 min to one tick | One more constant and a small flow change; review it like any production path. Scheduled events do not run locally by default (`mendixcli-gotchas.md` B-11). |
| Event-driven wait | Poll a count shown in the UI, a log line or a counter and stop at the first hit. For presence ("retry happened") this ends at the event, not at the deadline. | Presence waits to the real latency | Absence still needs the full window. |
| Window as a multiple | Absence ("no loop") = observe K ticks of the knob, K at least 3, and assert the count at start, middle and end. | Bounded by knob x K | K x knob must exceed the longest legitimate gap, or the case passes vacuously. |
| Parallel cases | Run cases in parallel only when each owns its own rows (its own idempotency id or site key) and no case restarts a shared app. | Up to cases / workers | Shared runtimes and restarts force serial. Partition first, or do not parallelise. |
| One real-timings run | Only for a timer the platform owns and nothing above can move (`time: real`): one case, in the final pass, never per row. For the rest the shipped length is asserted, not waited for. | Keeps honesty | Costs the full wait once. |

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
  is available, call the event's microflow directly in the case and still show once that the schedule itself
  runs: the `Scheduling <Module.Event>` line in the log (`testing-shape.md` §5).

A window longer than the journey timeout (`journey-proof.md`, default 120 s) is killed by it, so a run that
waits out a real 120 s absence window must raise the timeout for that run.

## Where this came from

A warehouse-management demo project, 2026-09-24 and 25: matrix `docs/handoffs/unhappy-path-matrix.md`,
specs under `tests/e2e/unhappy/`, run log in the overnight handoff. Five runs went
16 → 19 → 22 → 21 → 25 of 45 PASS as harness faults and app fixes landed; the next day's fix loop
took it to **27/45 PASS, 5 GAP, 13 UNSPECIFIED**, with every GAP an open Decision. The house-rules
fallback is the lesson from reviewing the 13 UNSPECIFIED rows afterwards; it had not yet been run
as a second scoring pass in that project, so GAP-HOUSE counts in `unhappy-path-testing.md` are the shape, not a measurement.

Moved here from `unhappy-path-testing.md`, 2026-12-28:

- **History.** 45 cases, 5 modules, 5 overnight runs, then one fix loop. Promoted 2026-10-08. Cut to one light final pass
  2026-12-15 (owner's decision: unhappy testing must not be heavy); folded into the journeys 2026-12-25, as small-app mode does.
- **GAPs and Decisions.** In the source project all 5 remaining GAPs mapped one-to-one to open product Decisions.
- **A source about something else.** In the source project a BRD titled "equipment management" turned out to
  describe a different domain's module that happened to share the word; it was read, rejected in
  writing at the top of the matrix, and the module's cases were grounded in the live entity's own
  doc-comment rules instead. Citing it would have produced confident nonsense.
- **What hid under UNSPECIFIED.** 13 of 45 cases came back UNSPECIFIED. Reviewing those rows afterwards, at
  least 6 were defects a user would report: whitespace passing "required", silent truncation at the
  20- and 200-character column widths, no empty-state text. Nothing flagged them, because no
  requirement spoke.
- **Instrument faults first.** Run 2 reported 17 GAPs, 10 of which were one module's spec using a deep link the
  runtime answered with HTTP 404.

Related: `unhappy-path-testing.md`, `e2e-locators-that-lie.md`, `measured-claims.md`, `tool-output-is-not-ground-truth.md`,
`degrade-to-judgement.md`, `testing-shape.md` §4a (why a green UI report can still be lying).
