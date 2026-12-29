# Existing app assurance — audit and regression-test a Mendix app you already have

**Applies to:** an existing Mendix app with nothing to migrate or build. **No stages, no gates:** take the track you need. With a
`PROJECT.md`, record `Entry mode: a-la-carte`.
**Purpose:** analyse the app, find what is weak, and put a regression net under it.

**When:** "Can you audit this app?" "Build a regression suite for our app." Before a version upgrade or a large refactor. You
inherited an app and must understand it. **Not for a change:** `existing-app-change.md` starts where this ends, and Track B is its
precondition. A different app: `conversion-runbook.md`.

## Ground rules

- **Read-only by default.** Queries, checks and tests; nothing is saved to the `.mpr`. Work through `mcp__mendix__read`, never `apply`. A
  testflow you add is a write: agree it first.
- A finding worth fixing is a separate, agreed step (`existing-app-change.md`), never a side effect of the audit.
- Tests write data. Run them on a local database, never on the one people use.

## Track A: audit the model

Start with the map of `existing-app-change.md` (Stage 0a), written into `architecture/app-dossier.md` in the layout of `app-analysis.md`;
an audit that turns into a change then has it already. Add to it:

| Question | Tool |
|---|---|
| Is it well structured? | `bin/app-map.sh`, read with `module-dependencies.md`; `(architecture-view)`; `modularize-domain.md` as the standard, to check a boundary, not to redraw it |
| Does it break best practices? | `bin/mendix-gate.sh lint <Module>...`: count per code, every finding in `docs/progress/lint-<Module>.txt` |
| Loops that commit or retrieve, missing indexes? | `bin/mendix-gate.sh model-checks`; `microflow-loop-antipatterns.md` for what to do with one |
| Is it secure? | `(security-view)`, `(access-view 'M)`, `(posture-view)`, read against section S of `review-checklists.md` and `security-is-not-a-later-script.md` |
| May an outsider change or delete what they should not? Which buttons delete without a question? | `bin/mendix-gate.sh risk-checks`; how to read it: below |
| Were Marketplace modules edited locally? | No CLI answer known. By hand: import the same version into a blank app and `mendix legacy diff` the two. Not done: say "unknown", never "unchanged" |

**Done when** each finding has its evidence (the form or command and its output) and the user gave it a disposition: fix now, log, accept.

### Reading `risk-checks`

It reports and never blocks; `lint` and `build release` run it too. The full meaning of each line is at the top of `bin/risk-checks.scm`.

- **Say who is outside first.** Only the anonymous role is certain, because the model names it. Every other role is a guess, printed as one.
  Ask which user roles belong to people outside the organisation, and write `Outside roles: <names>` or `Outside roles: none` in `PROJECT.md`.
- **`NOT JUDGED` and `BLIND` are not clean.** `NOT JUDGED`: no outside role found, so nothing was compared. `BLIND`: the run failed.
- **`OUTSIDE WRITE`:** the right is there for anyone who calls the client API, also when no page shows the field. Put an XPath on the rule, or make
  the member read-only and let a microflow set it. Field case: a partner with write on its own record could approve itself.
- **`NO QUESTION`:** the button deletes and nothing asks. `by the page itself` is a guess (any question
  on a small page counts), so open those pages; `lint` and the build name the first five.
- **`LOOK AT`** is weaker, and mostly in order: a Save that replaces lines. Read the list once: a flow that looks up the row itself, deletes it
  and also changes something stands there too (seen: leaving a team without a question).
- **It does not see** a delete in Java, in a called service, a workflow or an entity event handler, a menu item, a state kept as Boolean or String, what a flow changes for an outsider, or whether an XPath is a good one.
- **Accepting one:** a person decides, and the line `YYYY-MM-DD ACCEPTED-RISK: SEC014 <role> on <entity> <why>` (or `UX001 <Page.button> <why>`)
  goes in `docs/progress/DECISIONS.md`. No tool reads it: the finding stays in the list, and the next reader finds the reason.

## Track A2: audit the design system (an afternoon, not a redesign)

CSS is not in the model, so nothing in Track A sees it. In this order, most findings per hour first:

1. **Measure the root font size.** `getComputedStyle(document.documentElement).fontSize`. Atlas can set 10px; a stylesheet
   in `rem` then renders at 62.5% of its intent, everywhere. Fix it once in the stylesheet, not on pages.
2. **Prove the stylesheet is compiled at all:** look for one selector of yours in the CSS the running app serves. Absent and overridden CSS look the same.
3. **Build or wire up the StyleGallery** (`learned-stylegallery.md`): every component once, in the real cascade, on one page. It is a write: agree it.
4. **Use the widget the real pages use** for each component. A gallery with another widget hides the defect.
5. **Open it, take a screenshot, and probe:** intended font size, rule applied fully or partly, class on the element you expect.
6. **List selectors tied to elements** (`b`, `i`, `table`, `th`, `td`, `ul`, `li`): dead, or matching by accident. `bin/check-design-portability.sh` does this.
7. **List every dynamic class expression** and its full output set; each value needs a rule. Mendix `div` is float division.
8. **Read the shared starters** (after-startup flow, seed flow, navigation): is every call there that should be? An uncalled microflow is legal, so no check
   reports it. Then check the effect in the running app's data, not in the model: `(app-query "SELECT COUNT(*) AS N FROM M.Entity")`.
9. **Record a fix in the design source too**, not only in the compiled theme. Leave wireframes alone: they are a picture to compare with, not a source.

## Track B: the regression net

1. Harness: `e2e-harness-base.md`. A demo user per role; never MxAdmin.
2. **List the actions per module from the model before writing a journey:** `(names (documents 'Page 'M))`, `(page-view 'M.Page)`, `(names (documents
   'Microflow 'M))`. Every button that calls something: New, Edit, Delete, status changes, comment, approve, cancel. `page-view` omits
   custom-content columns, so check the list against the running page. State it: `<N> actions found, <N> journeys written`.
   "Covered the golden paths" is not a claim.
3. One row per action in `docs/progress/TEST-PLAN.md` with its `Module`, and one journey per row (`journey-proof.md`), each with a positive control.
4. Check the write, not the message: read the record back in the UI as another user, or with `(app-query "…")`.
5. `wiring-sweep.md` per module: a dead button never shows up in a journey, because nobody writes one through it.
6. LOOK, stage 4 of `module-review.md`: nothing else here asks whether the UI looks right. Without wireframes on file, skip only the wireframe comparison.
7. **Commit the suite and the baseline**: which start, which data, which journeys green, which red. Reds that were there are recorded, not
   repaired. Take (after `mkdir -p docs/baseline`) `mendix app check <mpr> --best-practice --info -w --write-baseline docs/baseline/check.txt` with it: a later run with `--baseline` shows only what is new.
   **Exit 1 = findings: read the `N errors` in its summary line and write each error in the register first; the baseline hides them, and the next
   `--baseline` run says "No errors" (seen with 2).** Exit 3, 4 or 9 (no folder) is a real failure.

**Coverage never comes back clean here, and that is right.** It measures a module against a BRD and a ledger this app never had. `bin/coverage-preflight.sh
--assess --module <M>` answers **Level 4, NOT APPLICABLE** (`coverage-ledger.md`). Level 3 instead means there are BRDs on disk: a real gap, worth naming.

**Done when** the suite is committed with its result (`test-result-audit.md`), LOOK and sweep findings are in `docs/improvement-register.md`, and
`finding-disposition.md` was applied: every module, role and action the run did not reach is named with the reason.
