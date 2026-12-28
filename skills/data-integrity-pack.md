# Data-integrity pack — the second request the journeys never send
**Applies to:** any Mendix CLI project at Stage 2 (business invariants); at Stage 6 the pack is on demand (2026-12-25): an app
with a shared balance (stock, money, seats), or `Required obligation integrity: <reason>` in `PROJECT.md`. Mendix 10/11.
**Purpose:** catch, by default, the P1 class that in two builds only the independent judge found: every journey,
unhappy pass and visual review was green, and the data was wrong.

## The failure, five times (judge P1s, December 2026)

| What the judge did | What happened | Class |
|---|---|---|
| Two users scheduled two distributions of 60 against 100 on hand, at the same moment | both scheduled, 40 left: stock over-shipped AND one movement lost (should read -20, or one refused) | race on a shared balance |
| Pressed Back after Complete transfer / Save donation, then pressed again | the form came back editable and the stock moved a second time | second press, stale tab |
| Reopened a completed court report | a blank report replaced it | write after the final state |
| As a supervisor, set another volunteer's contact owner through the page object, then Save | the contact moved to Tom; the S-check had read role × entity and never who owns the row | ownership |
| Counted 100, shipped 60 while the audit was open, finalized | stock back to 100: "set stock to counted" (the BRD's own words) erased the shipment | absolute set vs concurrent movement |
| Opened New kit and left by the menu | an inactive kit item was committed and showed up in every item picker | viewing changes data |

Every one is a request the journey did not send: the same request again, the same request from someone else, two
requests at once, or a page opened and left. The pack sends them.

## Stage 2: write the invariants into the BRD

Add `businessInvariants` to the BRD that owns the entity (`brd-generation.md` § BRD JSON structure). One rule per
thing the business relies on; each names the write actions that can break it:

```json
"businessInvariants": [
  {"id": "INV-1", "rule": "Stock on hand never goes below zero", "kind": "bound",
   "entity": "Inventory.StockLevel", "attribute": "Quantity", "min": 0,
   "writeActions": [{"action": "Fulfilment.ACT_Distribution_Schedule", "effect": "delta"},
                    {"action": "Inventory.ACT_Audit_Finalize", "effect": "set"}],
   "decision": "PROJECT.md: finalize applies counted − system-at-count to current stock"},
  {"id": "INV-5", "rule": "A partner sees and changes only its own requests", "kind": "ownership",
   "entity": "Partners.Request", "ownerAttribute": "Partners.Request_Partner", "ownerRoles": ["Partner"],
   "writeActions": ["Partners.ACT_Request_Submit"]}
]
```

Kinds: `bound` (attribute, min/max), `unique` (`where` + `per`: one open audit per location), `conservation`
(balance = before − out + in), `ownership` (`ownerAttribute`, `ownerRoles`), `final-state` (`finalStates`),
`custom`. Then run `bin/integrity-plan.sh <project> --brd-only` (brd-validation.md check 9). Completion: exit 0;
every `BRD:` and `DECISION NEEDED:` line fixed.

**The conflicting-rule prompt.** A rule that SETS a value absolutely while other actions MOVE it is a decision,
not a sentence: `DECISION NEEDED: INV-1: Inventory.ACT_Audit_Finalize SETS Quantity absolutely while
...Schedule, ...Transfer_Complete ... move it`. Ask the user (interview-protocol.md), record the answer in
PROJECT.md, cite it as `decision`. Without invariants the script still flags BRD text like "set stock to the
counted quantity" next to "add a signed quantity to the stock level" (`CONFLICTING RULE?`). On EssentialsBank's own
BRD it printed exactly the line the judge's round-2 P1 came from.

## Stage 6: run the pack

On the final build, after the journeys. Once in full; after a later fix again only when it
changed a write action, an invariant or its access (`build-judge.md` § "The release chain runs once"):

1. `bin/mendix-gate.sh build release --keep` (or the local build) → `bin/integrity-plan.sh <project> --package
   <app.zip>`. It reads the package's `model/operations.json` and page bundles: every microflow a button can call,
   its parameter entity, its roles. That is the denominator: write actions found.
2. Capture: run the journeys with `INTEGRITY_CAPTURE=1`. The hook is in `login()` of the toolkit's
   `project-bin/journeys-lib.js`, which init installs ONCE as `tests/lib.js` and sync never refreshes: a project
   whose `tests/lib.js` predates it gets a `bin/sync-project.sh` warning; copy the two-line hook into your copy.
   Every request a page sends lands in `docs/integrity/capture.jsonl` (gitignored; password-like members are
   redacted, and such a request is not replayed). An empty capture is said out loud as `owed: capture`. An action
   no journey pressed stays `owed:` — add a journey, never a waiver.
3. Races: `tests/integrity.js` (exports `async (I, {sessions, snapUser}) => {}`), one per `race` case the plan owes:
   `I.race({action, invariant, a, b, prepare, submit, measure, expect})` for two documents on one balance;
   `I.interleave({action, invariant, begin, move, finish, measure, expect})` for a setter against a mover.
4. `node bin/integrity-lib.js run` (tests/users.json needs `admin` plus two users of every owner role). An app that runs from a
   package has no database rows to read: put `INTEGRITY_DB=off` before it, or the result stays INCOMPLETE. A run that
   breaks off (an error in `tests/integrity.js`) writes `stopped:` with the reason and is INCOMPLETE too. It runs, per write action, the cases the plan owes:
   - **replay** (Back + submit, stale tab, reopen after the final state): the captured request sent again after the
     scenario ended. PASS = refused or no data changed.
   - **open**: each parameterless entry action (New, Open, Start) called and left unsaved. PASS = no data changed.
   - **page**: every page of the app opened once per role and left, nothing pressed. PASS = no data changed. It compares
     the stored rows (through the CLI, when the MCP server runs the app at `BASE`; the report names the modules read: those
     with a page or a BRD, no others), what the page's own
     requests committed, and the admin's lists. *Failure (two apps):* a data source microflow committed the row it was
     only asked to show, so looking at a record marked it seen; a read-only role could do it too. Fix: take the commit
     out of the data source and put it behind the button. A page that needs an object gets a way in, in
     `tests/integrity.js`: `I.openPage('M.Order_View', async s => { /* click to it */ })`; without it the report says
     `owed page:`, as it does for a page not opened at all or one whose rows could not be read back; an `owed page:` makes line 1
     INCOMPLETE and the obligation with it (*Failure:* `pages: 0 of 2 opened` once stood under `RESULT: PASS`). A page this
     release cannot reach: `I.exemptAction('M.Page', reason)`, printed `not opened:` and counted in the gate line; with none
     opened at all the gate does not pass, and a name the plan does not know is refused. Data that must change on opening, a "read" mark, is `I.allowRepeat('M.Page', reason)`: printed `decided:`.
   - **owner**: the owner's requests replayed by another user of the owner role (reads return nothing, writes change
     nothing), and every captured write that carries the record replayed with the owner field rewritten.
   - **race**: your step 3.
   - **invariants**: bound and unique read from the snapshot; the rest from the cases that assert them.
   "Data changed" = a diff of every list the admin can read: row counts, status tallies, sums, and each visible
   object's values; a column named like a password or token is named, its value hidden (a transfer posted twice keeps every total and still shows).
5. Read `docs/progress/integrity.txt`. Line 1 is the `integrity` obligation's denominator:
   `INTEGRITY: 31 of 31 write actions covered; 5 of 5 invariants asserted; 0 FAIL — RESULT: PASS`. The `pages:` line
   gives the pages opened, the page-role opens and what they were measured by. Done: N of N pages, `database rows` in it.

**Exemptions.** One invariant: `Waived obligation integrity/INV-5: <reason>` in PROJECT.md (exact key, like
`look/<Module.Page>`); it counts only for an invariant the report lists as `owed:`. Greenfield with no BRDs has no
invariants, so the obligation reads INCOMPLETE until it is waived whole: `bin/gate-check.sh <project> --waive
integrity --reason "..."` (or write the invariants into a hand-made BRD, `brd-generation.md`).

Completion: `N of N` write actions, `K of K` invariants, 0 `fail:` lines. Each `fail:` is a P1 until fixed
(state guard + lock + re-read in the microflow; owner association read-only for every role; a setter applies the
difference captured at read time). A repeat that is right by design (AddLine on a draft, a new audit once the last
one closed) is `I.allowRepeat(action, reason)`: printed as `decided:` and reviewable. An action no case can reach
is `I.exemptAction(action, reason)` → `NOT DONE: <action> — <reason>`, counted against the denominator.

## What it does not prove

- Only what the admin's lists show is measured, and only their first 500 rows: an entity no parameterless list
  shows is invisible to the diff (show it in a grid, or assert it in `tests/integrity.js` with `I.invariant`).
- The page case without the database rows (an app that runs from a package) sees only what the page itself holds. In the
  field run it then missed a data source that wrote a visit log: 3 faults with the rows, 2 without. Run it on the warm app.
  When the rows cannot be read (tried twice) the result is INCOMPLETE, `owed measurement:` with the reason. With
  `INTEGRITY_DB=off` (step 4) it can pass, and the gate line names the weaker measurement.
  It opens a page with whatever data is there: an empty list opens no row. Not measured: a change of only an association,
  rows past the first 5000 of an entity, and an effect outside the database (an e-mail, a call).
- A race whose barrier never fired (the submits did not send the action's operation together) is not a pass:
  `owed: <action> race — barrier did not fire`.
- Replay reaches only actions a journey pressed; the denominator says how many that was.
- A race is luck per round: the barrier sends both requests within 10 ms, six rounds, stop at the first loss. On
  EssentialsBank 565ff12 (no stock lock) a sweep lost the update at +0 and +10 ms and not at +5 or +15..+40 ms, so a
  green race lowers the risk, it does not prove the lock. Read the microflow for the lock and re-read as well.
- One run on the built-in database; a race that needs real parallel DB load is not proven here (`load-test.md`).
