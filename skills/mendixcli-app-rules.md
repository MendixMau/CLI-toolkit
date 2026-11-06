---
name: mendixcli-app-rules
description: Build rules plus proofs for the defects agents ship on Mendix CLI apps, from the Roostercommissie runs (6 Nov 2026) - state changes without a re-check, actions shown to the wrong party, offline that never worked, calendars tested in one month, a backend outage shown as glyphs, Java where the platform has a form. Read at Stage 5 start next to mendixcli-build-loop; each rule has a Stage 6 proof row.
---

# App rules on Mendix CLI: build it right, then prove it

**Source:** Roostercommissie, 3 arms on Mendix CLI 11.16, 6 Nov 2026. Hidden grader, UX sweep, a 4-scenario race
script and a code review found the same defects in all arms. The kit-built arm had the most of them: it gave one
shift to two people, let a receiver withdraw a proposal, broke offline on reload, and showed no day numbers in December.
Each defect traced to a rule the kit did not have (toolkit-audit/AUDIT.md §3). They are below.

Every rule has a **BUILD** line (what the row script must contain) and a **PROOF** line (a Stage 6 test that fails
without it). A rule that does not apply to the app is marked N/A with one reason in `docs/progress/TEST-PLAN.md`.

## 1. State-change guard
**BUILD** Every action that moves a shared object to a new state (accept, approve, withdraw, choose, cancel) is
one microflow that, in order: retrieves the object fresh from the database, checks its status is still the
expected one, checks conflicts with open siblings (other requests on the same shift, slot, item), then commits.
A wrong status ends with a Dutch (app language) message saying what happened, not an error. When two sessions can
act at the same moment, serialise on one lock object per shared thing (a `Slot` entity committed first), never a
JVM lock in Java (it does not hold over two runtime nodes).
**PROOF** Two browser contexts click the conflicting actions in one `Promise.all` (withdraw vs accept, two
accepts, double choose, double click); the end state is the same in both users' views and the shared thing has
one owner. Three runs each.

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

## 5. Calendar fixtures across months
**BUILD** Calendar rendering does not depend on the current month's data; empty months still show day numbers.
**PROOF** Fixtures and screenshots for the previous, current and next month and a year boundary (December to
January), plus one month with no shifts.

## 6. Backend down is a sentence
**BUILD** Every page fed by a REST call shows a localised sentence and a retry when the call fails; never raw JSON,
an HTTP body or an empty glyph grid. Errors from a Java REST action come back typed (code + message), and the page
maps them.
**PROOF** Stage 6 stops the mock on purpose for one pass over every list page.

## 7. Platform first, Java last
**BUILD** Logic in microflows, rules in microflows or a decision table, approvals in a workflow, polling in a
scheduled event. Java only where Mendix CLI has no form (today: JSON structures, import mappings, Send REST;
see mendixcli-gotchas B-11/B-12 for scheduled events), each Java action with a one-line reason in
`docs/progress/DECISIONS.md`. Two schedulers for one job is a defect: pick the event or the timer.
**PROOF** `module-review` lists every Java action with its reason; one without a reason fails the review.

## 8. Demo users and secrets behind a flag
**BUILD** Demo accounts only when a `DemoMode` constant is on; no default API key; no shared admin password; the
MxAdmin password is not `1`. Keep secret values out of the committed model when the project allows it, and document
how the start script puts them in.
**PROOF** Start with demo mode off: no demo account signs in. Start with it on: every DEMO-USERS row signs in.

## 9. Indexes and delete behaviour
**BUILD** An index on every attribute used in an XPath filter or sort on a list page, and on dates used in ranges.
Every association has a chosen delete behaviour.
**PROOF** `module-review` D3/P2 rows.

## Where the proofs live
Rules 1-6 are rows in `docs/progress/TEST-PLAN.md` and gate rows at Stage 6 close next to `unhappy-path-testing.md`
and `journey-proof.md`. The race proof (rule 1) is one Playwright script with a shared scenario list and a small
adapter per flow; keep it in `tests/race/`.
