# Skill: unhappy-path-testing — one light pass at the end, every case cites a requirement or a house rule

**Applies to:** the last Stage 6 step of any project built with Mendix CLI 11.16: one whole-app pass on the release
package, before the judge. Not per module, never per row.
**Purpose:** e2e beyond the happy journeys — wrong input, double submit, wrong role, a stale tab, a forbidden URL,
phone width, a package left in dev mode — with every case tied to a cite so its result can be *judged*, not just
recorded. Also for the moment an agent must decide whether odd behaviour is a defect.
**Source:** a warehouse-management demo project, 2026-09-24/25 — 45 cases, 5 modules, 5 overnight runs,
then one fix loop. Promoted 2026-10-08. Cut to one light final pass 2026-12-15 (owner's decision: unhappy testing
must not be heavy).
**Companion skills:** `journey-proof.md` (runs first), `monkey-test.md` (one case of the final pass),
`e2e-harness-base.md`, `testing-shape.md`.

---

## Why it is not fuzzing

`monkey-test.md` measured random input at **0 defects against 9 for scripted journeys**. Unhappy
paths find defects only when each case asks a *specific* question that a requirement answers.
Without a requirement, a result cannot be judged. The case then records behaviour and the
defect hides in plain sight.

## The final pass: THE unhappy test (whole app, release package, last step of Stage 6 but the pre-judge gate)

Once, after the module proofs and the release build and before the judge (`build-judge.md`), run one pass over
**all modules together on the release package**, started fresh (empty database, no env file beyond the documented
one), as each real role. There is no per-module unhappy matrix and no per-module monkey run: this pass is the
whole of unhappy testing. One case per failure class across the whole app, not per module and not per form, except
cases 5, 12 and 14, which name their own denominator. Time box about 30 minutes for cases 1 to 11; 12 to 14 are
unmeasured. Small-app mode (`poc-build.md` step 8) runs cases 3, 4, 5, 12, 13 and 14 from this same list.
Failure it prevents (7 builds, Dec 2026, every module run green): a fresh clone that could not start on committed
placeholder passwords; an Inbox unusable at phone width; a delete that removed the whole request, not the line;
double approvals under concurrency; demo seed and an admin password still on in the package. The judge or the video
found them, not the tests.

Cases, each a matrix row (`F-<n>`) that cites a requirement or house rule, each on the main path that shows it best:

1. Blank, spaces-only, wrong-format and one-past-the-column input on a form of a role's main path.
2. Double submit on a create, submit or approve; count rows.
3. Wrong role and wrong owner, sent straight to `/xas/`, next to the positive control as the right user: actions and
   commits (`mx.data.action`, `mx.data.commit`), and **reads**: collect the record ids the right user's screens receive,
   ask for them as the other user (`retrieve_by_ids`, `/file?guid=<id>`; recipe: `unhappy-path-reference.md`).
   *Failure: the screens were closed to a Limited member, who still read settings, templates and files by id.*
4. Stale second tab: one record in two tabs, change it in tab 2, then save or act in tab 1. Refused with a message, never
   overwritten. *Failure: the old tab's action silently replaced the newer state.*
5. Browser Back on each main flow (`N of N flows`): halfway, and after the submit, then submit again. No error pop-up, no
   second record. *Failure: Back opened the default error pop-up.*
6. Direct URL to a page the role may not open.
7. 390 px wide: each role's home and main-path page; primary action reachable, no sideways scroll.
8. Delete on a child row removes that row only.
9. The package's `Default.conf` has demo users, seed and dev passwords off.
10. `monkey-test.md`, seeded, about 50 random actions per role (one case per role).
11. Two or more approval steps: one user who holds both roles (create one) decides step 1, then tries step 2 from the
    inbox and through the client API; both refused. Positive control: a second person decides step 2. With one user
    per role this passes blind (29 journeys and 14 unhappy cases missed one person approving twice).
12. Two users at the same moment on one record, for each action that moves a state or creates a record (`N of N actions`);
    then the same user in two tabs. Count the rows and the state steps: one winner, one message. The integrity pack's races
    count for the actions they cover. *Failure: one record moved two states, and one request became two records.*
13. Start on an empty database without demo data; as each role open every page its menu reaches. Every page opens with an
    empty state and no error. *Failure: list pages opened with an empty error pop-up.*
14. For every rule that says "ignore", "skip" or "continue" on bad input (import row, event, message, file), send one bad
    item between two good ones (`N of N rules`): both good ones are processed, the bad one is logged. *Failure: one
    malformed event blocked every result behind it.*

Cases 12 to 14 and the sharper 3 to 5 (2026-12-25): in three rebuilt apps the builders' own tests were green (809 journeys)
while independent reviews found serious faults in exactly these classes.

A P1 found here is fixed, the package rebuilt, and the whole pass run again before the judge. The result is one line
in `docs/progress/STAGE6-CLOSE.md`; gate-check 6 is PENDING without it and FAILs it without a denominator:
`final-unhappy: 14 of 15 cases, 1 defects, package app.zip`
A multi-app project (`apps/<App>/`) writes one such line per app, each naming its own package; the gate checks every line.
An older `unhappy-path-testing: ...` line in the same file is accepted and ignored.

## The matrix comes first, the code second

Write the final pass's rows in `docs/handoffs/unhappy-path-matrix.md` before any spec. One row per case:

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

## Running and reporting

- One spec for the final pass (`tests/final-unhappy.js`), one runner that writes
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

## Reference (on demand)

`unhappy-path-reference.md`: the case classes to word a case from; "Timed windows" (read it before any case that
proves an absence: the rules there keep a shortened window honest); and the source run behind this skill.
Related: `e2e-locators-that-lie.md`, `measured-claims.md`, `tool-output-is-not-ground-truth.md`,
`degrade-to-judgement.md`, `testing-shape.md` §4a (why a green UI report can still be lying).
