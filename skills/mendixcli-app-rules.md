---
name: mendixcli-app-rules
description: Build rules plus proofs for the defects agents ship on Mendix CLI apps, from the pilot project runs (6 Nov 2026) - state changes without a re-check, actions shown to the wrong party, offline that never worked, calendars tested in one month, a backend outage shown as glyphs, Java where the platform has a form, an actor taken from a client-writable object. Read at Stage 5 start next to mendixcli-build-loop; each rule has a Stage 6 proof row.
---

# App rules on Mendix CLI: build it right, then prove it

**Source:** the pilot project, 3 arms on Mendix CLI 11.16, 6 Nov 2026. Hidden grader, UX sweep, a 4-scenario race
script and a code review found the same defects in all arms. The kit-built arm had the most of them: it gave one
shift to two people, let a receiver withdraw a proposal, broke offline on reload, and showed no day numbers in December.
Each defect traced to a rule the kit did not have (toolkit-audit/AUDIT.md §3). They are below.

Rules 1 to 11. Every rule has a **BUILD** line (what the row script must contain) and a **PROOF** line (a Stage 6 test that fails
without it). A rule that does not apply to the app is marked N/A with one reason in `docs/progress/TEST-PLAN.md`.

## 1. State-change guard
**BUILD** Every action that moves a shared object to a new state (accept, approve, withdraw, choose, cancel) is
one microflow that, in order: retrieves the object fresh from the database, checks its status is still the
expected one, checks conflicts with open siblings (other requests on the same shift, slot, item), then commits.
A wrong status ends with a Dutch (app language) message saying what happened, not an error. When two sessions can
act at the same moment, serialise on one lock object per shared thing (a `Slot` entity committed first), never a
JVM lock in Java (it does not hold over two runtime nodes). The route that held (race 3 of 3, mutant control red):
`mendixcli-idioms.md`, "one writer at a time". The blank template has
`enableDataStorageOptimisticLocking` off; on, a commit over a newer one fails with no retry (HAM `mendix-app`
references/settings-and-configurations.md:27-28), so the committing microflow must handle that.
**PROOF** Two browser contexts click the conflicting actions in one `Promise.all` (withdraw vs accept, two
accepts, double choose, double click); the end state is the same in both users' views and the shared thing has
one owner. Three runs each.
**GATE ROW (kit round 2)** `docs/progress/STAGE6-CLOSE.md` carries `app-rule 1: PASS <test id, result>` (or `N/A <reason>`).
`partial` fails `bin/gate-check.sh <root> 6` unless DECISIONS.md has a dated `ACCEPTED-RISK:` line for rule 1. Not a review note.

## 2. One open request per thing, refused at creation
**BUILD** Creating a request checks there is no open request for the same shift or item and refuses with a message.
Cheaper than resolving the conflict at accept time, and it removes most of rule 1's races.
**PROOF** Send two proposals for one shift: the second is refused.

## 3. Action matrix per actor
**BUILD** Before the pages of a flow, write the matrix: actor (sender, receiver, approver, bystander) × status ×
action, each cell allowed or hidden. Buttons use it for visibility AND the microflow checks it again (a hidden
button is not security).
**PROOF** Journeys from every party, not only the initiator: the receiver never sees Intrekken; a bystander
never sees the request.

## 4. Offline means a reload of the real start URL
**BUILD** The service worker's scope covers the start URL (`/p/...` pages included), precaches the shell, and serves
a localised fallback with the last fetched data. Clear the offline copy at sign-out AND at the sign-in page. The
blank app's own service worker removes itself; do not count it as offline support.
**PROOF** Load the start page online, go offline in the browser, reload the same URL: the app (or its localised
offline page with data) shows, not a browser error. A test of a separate `/offline` page alone does not count.

## 5. Calendar fixtures across months, and every time-based feed
**BUILD** Calendar rendering does not depend on the current month's data; empty months still show day numbers.
Every time-based feed (day changes, a polled backend, a schedule import) is keyed on the full date, never on the
day of the month or on "this month" alone, so a change dated next month or next year is stored and shown.
**PROOF** Fixtures and screenshots for the previous, current and next month and a year boundary (December to
January), plus one month with no shifts. For every time-based feed the fixture fires one change in this month,
one in next month and one across a year boundary (31 December to 1 January), and the test checks that each one
lands in the UI of the person it concerns (roster, calendar cell, list row). One date in the current month is a
failed proof: round 2 tested 26-11 only and changes for next month were dropped.

## 6. Backend down is a sentence
**BUILD** Every page fed by a REST call shows a localised sentence and a retry when the call fails; never raw JSON,
an HTTP body or an empty glyph grid. Errors from a Java REST action come back typed (code + message), and the page
maps them.
**PROOF** Stage 6 stops the mock on purpose for one pass over every list page.

## 7. Platform first, Java last
**BUILD** Logic in microflows, rules in microflows or a decision table, approvals in a workflow, polling in a
scheduled event (HAM `(skill 'mendix)` SKILL.md:26-30 states the same rule). Java only where Mendix CLI has no form.
JSON structures, import/export mappings and Send REST have model forms on 11.16.1 (`(skill 'mendix-integrations)`;
ran clean in `run-lisp`, runtime UNVERIFIED, mendixcli-gotchas "FIXED on 11.16.1"): build them with those forms and
prove the call at Stage 6; the Java pair is the fallback when the runtime fails. A recurring job is a scheduled event
created with `'enabled` (HAM mendix-resources scheduled-events-and-queues.md:18); it runs locally, two enabled
events too (V 11.16.1, probeC 61-64), so no Java timer: prove the event fires at Stage 6 with `(app-trace 100)`
(`Call queued task M.SCE_…`) and record the result. Each Java action has a
one-line reason in `docs/progress/DECISIONS.md`. Two schedulers for one job is a defect: pick the event or the timer.
**PROOF** `module-review` lists every Java action with its reason; one without a reason fails the review.

## 8. Demo users and secrets behind a flag
**BUILD** Demo accounts only when a `DemoMode` constant is on; no default API key; no shared admin password; the
MxAdmin password is not `1`. Keep secret values out of the committed model when the project allows it, and document
how the start script puts them in.
**ROUTE (V 11.16.1, probeC 08, 80, 81)** The local secret channel: the model keeps `DemoMode` and `DemoPassword` at an
empty or off default; a local start reads `app/.mendix-cache/cli/constants.json` (keys `"<Module>.<Constant>"`) at each
start, no model edit, no value in the model files. `MX_<Module>_<Constant>` in the server's environment
is UNVERIFIED. The platform demo users keep plain
passwords in the model; the blank template has two, on. `init-project.sh --blank` replaces the template's
`adminPassword "1"` with a generated one: in the committed model (plain text in `mprcontents/*.mxunit`, like every
app's), copied to `~/.mendix-mcp/<project>.admin-password` (mode 600), never printed. Change it before any shared deployment. The route builds 1 and 2 passed: `fixture-seeding.md`, "Demo accounts by a DemoMode constant".
**PROOF** Start with demo mode off: no demo account signs in. Start with it on: every DEMO-USERS row signs in.
**GATE ROW (kit round 2)** Also read the committed Default configuration (the `.mpr` / `settings` as committed, not the
running app): `DemoMode` is off, and no constant holds an API key, password or token. Round 2 shipped demo mode on in
the committed config. `STAGE6-CLOSE.md` line: `app-rule 8: PASS <how checked, hits found>`. `partial` fails the gate
unless DECISIONS.md has a dated `ACCEPTED-RISK:` line for rule 8.

## 9. Indexes and delete behaviour
**BUILD** An index on every attribute used in an XPath filter or sort on a list page, and on dates used in ranges.
Every association has a chosen delete behaviour.
**PROOF** `module-review` D3/P2 rows. **GATE ROW (kit round 2)**: list every list page's XPath filter and sort
attributes next to the indexes of their entity (read from the domain model); every attribute has
one. Round 2 had 2 indexes for 47 entities. `STAGE6-CLOSE.md` line: `app-rule 9: PASS <n indexes for n filter attributes>`.
`partial` fails the gate unless DECISIONS.md has a dated `ACCEPTED-RISK:` line for rule 9.

## 10. The acting user comes from the session
**BUILD** A flow that records or checks who is acting (offer, propose, accept, approve, withdraw) takes that user
from `$currentUser`. Never from an association or attribute on an input or non-persistent object the client can
write (a `ProposalInput` or `OfferInput` carrying `Employee`): the client can set it to anyone. If the flow needs
the other party, take that from the persistent object it retrieves fresh (rule 1), then check it against
`$currentUser` and the action matrix of rule 3.
**PROOF** Two checks. (a) Review row S2 (`module-review` stage 4, and the security pre-flight in
`security-is-not-a-later-script.md`): grep every microflow with an input/non-persistent parameter for an actor
association and list each hit; none may feed a decision about who acts. (b) A test as user A that sets the actor
on the input object to user B (through the page or a crafted request) and shows the result is recorded as A, or
refused. Round 2 review finding S2 (high): `SwapProposal` and `OfferInput` carried `Employee`.

## 11. A number a decision compares is never empty
**BUILD** A Decimal, Integer or Long attribute that a decision compares with `<`, `>`, `<=`, `>=` gets a default
(`(change-attribute! 'Customers.Customer.CreditLimit '(CreditLimit Decimal (default "0")))`), and the decision guards
it, `$Customer/CreditLimit != empty and $Total <= $Customer/CreditLimit`, with a sentence on the empty branch.
*Failure (build3 F4-3):* no default, so every customer a user made had an empty limit; Submit answered "An error
occurred" (log: `Left and right hand side of binary expression should not be empty`); check, lint and MxBuild passed it.
**PROOF** `bin/empty-compare.py` at module close: `0 of N decision(s) compare a number that can be empty`, or each
finding fixed or written down; and a journey that creates the record through the UI and then runs the decision.

## Where the proofs live
Rules 1-6 are rows in `docs/progress/TEST-PLAN.md` and gate rows at Stage 6 close next to `unhappy-path-testing.md`
and `journey-proof.md`. The race proof (rule 1) is one Playwright script with a shared scenario list and a small
adapter per flow; keep it in `tests/race/`.

**Gate rows (kit round 2).** `bin/gate-check.sh <root> 6` reads `docs/progress/STAGE6-CLOSE.md`:
- Rules 1, 8 and 9 each need a line `app-rule N: PASS <test id and result>` or `app-rule N: N/A <reason>`.
  A missing row holds the gate (PENDING). A row that is not PASS or N/A fails it.
- A row `app-rule N: partial ...` (any rule, here or in TEST-PLAN.md) fails the gate unless
  `docs/progress/DECISIONS.md` has a dated line `YYYY-MM-DD ACCEPTED-RISK: app rule N <gap and why acceptable>`.
  The project owner accepts the risk; an agent does not write that line on its own.
- Every test id (`T-<n>`, written out one by one) named in STAGE6-CLOSE.md must have a newest run in
  `tests/results.jsonl` that is all PASS and newer than the last row of `docs/progress/GATE-LOG.tsv`. The proof is a
  run of the final build: build, restart, run the tests, then the gate. `tests/lib.js` `record()` writes the file.
