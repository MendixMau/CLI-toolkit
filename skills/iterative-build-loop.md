# Iterative Build Loop: BRD to Running Mendix App
**Applies to:** any project built with Mendix CLI 11.16 (migration and greenfield alike). The mechanics are in `mendixcli-build-loop.md`; this file keeps the method.
**Requires:** the Mendix CLI MCP server (`bin/mendix-serve.sh`), `bin/mendix-gate.sh`, `bin/row.sh`. Run `bin/doctor.sh` once on a new machine.
**Purpose:** Per-module build discipline: one verified gate per row, drafted just in time, with "done" meaning the feature works for a real role. Replaces bulk generation of a module in one go.
**Companion skills:** `brd-to-build-plan.md` (upstream, produces the plan this loop executes), `conversion-runbook.md` (Stage 5, where the coverage checklist below is confirmed with the user, not just self-extracted), `mendixcli-build-loop.md` (the commands), `mendixcli-idioms.md` and `mendixcli-gotchas.md` (forms and traps), `ROUTING-MENDIXCLI.md` (translation table).

---

## When to Use This Skill

- You have a build plan from `brd-to-build-plan.md` (module order, resolved architecture questions, row sequence) and are ready to execute it.
- You want to avoid "pages built but wrong", where a clean check is not the same as functionally correct.
- Read it at Stage 5 start together with `mendixcli-build-loop.md`. Where the two differ on a command, the build loop wins.

---

## Core Principle

A row is done only when all four hold:

1. The check and the build are clean (`bin/mendix-gate.sh check <row>` = 0 errors; `build` at the points the build loop names).
2. The happy path works as a non-admin demo user.
3. Every visible source field has a real widget binding.
4. The module's **business-rule coverage checklist** passes. It is not just extracted: the user confirmed it at Stage 5 kickoff (`conversion-runbook.md`) as the definition of "done", and `gate-agent` verifies it next to the build gate. It is not a step someone may skip under time pressure.

A page with a stub banner and no data below it is a missing feature, not a stub. **A clean check is not done; the coverage checklist is what done means.**

**Corollary: scripts are drafted just in time, never stockpiled.** The script for row N is written after row N-1 passed its gate. A backlog of pre-written, never-applied scripts is a defect: each one encodes assumptions about a model state that the intervening rows may have changed (`brd-to-build-plan.md`, "The build plan contains no script").

### Marking a row DONE

`bin/row-close.sh <row> <paths>` marks the plan row `built`, logs it and commits it, in one step and only after its gate is PASS. `built` is not done: done is the **full** gate above. It is not a file rename.

- A script that only passed the dry run, or was only applied, without the happy-path and coverage check, is not done. `done` means the *feature* works, not that the write ran.
- If a later row invalidates a done row, reopen it: State back to `partial`, fix by a new script, same gate, close it again.
- When every row of a phase is closed, that phase flips to done.

The reopen-the-editor step of the original loop (an external write never reaching a running editor) has no Mendix CLI equivalent: the apply works on the model the server holds and `(save!)` writes it, so there is nothing to reopen. Never end a turn with "restart the editor" as a note for the user.

---

## Requirements Drift-Sync Rule: BRDs stay live, not just historical

BRDs (`analysis/knowledge-base/brd/*.brd.json` or the project's equivalent) are the source of truth every downstream stage reads: `build-agent` builds from them, `gate-agent` checks coverage against them, a later `ba-agent` module-brief pass inherits whatever they say. The `PROJECT.md` Decisions table is an append-only log of what was decided, not the current definition of behaviour. If a later decision changes what a BRD asserts and the BRD is not updated, the two diverge silently and a future agent inherits the stale claim.

**Trigger, sync immediately in the same session, when a confirmed decision does any of:**
- Resolves or contradicts an `openQuestions` entry in a BRD.
- Changes the `purpose`, `returns`, `notes` or `validations` of a microflow or page a BRD already specs.
- Adds or changes a business rule a BRD behaviour section already encodes.

**Do not trigger** for decisions a BRD never made a claim about (internal naming, layout choice, an enumeration's internal values).

- Wireframes: `conversion-runbook.md` §3b "Wireframes" (same trigger, visible changes only).
- User feedback mid-build ("also add X", a remark on a screenshot) starts one step earlier, in `change-intake.md`: a `## Change log` row before any edit, the BRD or wireframe is edited before the script, and the row script carries the CR id in its header comment and in the commit message (`row-close.sh -m CR-NN`). This rule is that loop's BRD-sync step. The header comment and commit message are the trace.
- Mechanism: the lead names which BRD or wireframe files the decision touches when it logs the decision to `PROJECT.md`; if none, it says so ("no BRD touched, internal only"). A helper that reaches a decision reports it to the lead and never writes `PROJECT.md` itself.
- Marker: tag the decision's Notes cell `[sync: <files> UNSYNCED]` while pending; `ba-agent` flips it to `[sync: <files> synced <YYYY-MM-DD>]`. `bin/gate-check.sh` blocks every stage gate while an `UNSYNCED` marker exists. `[sync: none]` records a conscious "nothing to sync".
- Do not batch by a fixed count. The cost is the drift window, not the frequency; the sync is usually one purpose string or one status flip.

---

## Pre-Module Checklist (before writing any script)

> **Live visibility rule:** the moment this checklist is confirmed, post it with the build sequence in the chat with status marks and keep it current (`conversion-runbook.md` §1b, Live Checklist Protocol). The user never has to ask what is happening right now.

- [ ] **Module brief exists and passes its ready-check.** `architecture/modules/<Module>/module-brief.md` (authored by `ba-agent`, per `module-brief.md`) with every ready-check box ticked: its pointers resolve (the plan's access table covers every element, every screen has an interaction-model row, TEST-PLAN.md names the module), validation and data-effect rows exist, no open business question blocks this phase. **No brief, or an unchecked item touching this phase: STOP.** Produce the brief first; do not let `build-agent` build a module from raw BRDs. Every phase opens with a `BRIEF` row (`brd-to-build-plan.md` Step 5), a check-then-create. Satisfied by the module-brief file or a `## Module brief: <M>` heading in the build plan (single-module form). Nothing refuses the apply; a missing brief is a signal that a planned row was skipped.
- [ ] **Each dispatch gets the row and its views.** Before handing a row to `build-agent`: paste the views the row reads into the helper prompt. A name the row reads that is not in the model yet: merge that row first. A *build step* is one dispatch, one script; a build-plan `BUILD` row is one use case and may list several steps (`brd-to-build-plan.md` Step 3).
- [ ] Read the source screenshots for this module top to bottom.
- [ ] Read the feature doc (F-doc or BRD) for this module.
- [ ] Extract the build checklist from the feature doc:
  - **Mandatory fields** to widget `Required` settings.
  - **System-derived or read-only fields** to not editable.
  - **Conditional visibility** to container `Visible` expressions.
  - **Validation rules** to validation microflows **and a visible validation message on the page**. The rule firing server-side is not enough; the user must see why a save failed (a silent 4xx/5xx is a P1 in the UI review loop).
  - **Every field, button and link** to the control and name the spec, test contract or wireframe gives it (drop-down = `combo-box`; radio buttons = `radio-buttons`), set from the start, not patched later. It names none: ask the design's owner, do not pick.
  - **Rules the business states as always true** ("one group per app", "never two bookings of a room"): one line each, marked ENFORCED (the model refuses the other case: name the association, validation or lock), CONVENTION (only the way we build it holds it: needs a `CONFIRMED` line in PROJECT.md (`ASSUMED` in auto mode), asked the way `interview-protocol.md` rule 2 says) or MISSING. End on `N rules: E enforced, C convention, M missing`. Seen 2026-09-27: "one guest group per app" became one-to-many plus a habit, because the tool could not set it, and nobody had asked the owner.
- [ ] **Confirm this checklist with the user before scripting, not after.** It is the per-module business-rule coverage checklist that `conversion-runbook.md` Stage 5 asks the user to confirm. `ba-agent` owns getting the confirmation; `gate-agent` owns verifying it was met, next to the build gate, before the module is marked done. A checklist nobody signed off on is a private To-Do and does not count as the definition of done.
- [ ] **If this module contains a workflow: read `workflow-structure-rules.md` and `learned-workflow-runtime.md` before writing it.** Both whole, in this session, not a citation. Build from the example in the second and close with its "Prove it" list. Carry its §12 counts and the build plan's construct row into the module checklist: every construct the Stage 3 diagram asks for is either written in the row script, or is a numbered **manual-step row** (see "Planned manual steps" below) that must be ticked before the module is marked done. A dropped manual-step row is invisible to the check, the build and the module's own tests: the model is green and the construct is absent. Copy those rows verbatim from `brd-to-build-plan.md` ("A module carrying a workflow gets a construct row"); do not re-derive them.
- [ ] Identify every page and microflow this module references that does not exist yet and create stubs first (see "Forward references").

---

## Safety nets (all replaced by the transaction model)

- Snapshot and restore of the project files, and recovery from model-file corruption: No Mendix CLI equivalent. An `apply` is one transaction (all or nothing) and git is the history. Commit at the checkpoint the plan names; a failed row is fixed by a new script, never by restoring a copy. Do not make ad-hoc `.mpr` backup copies.
- Pre-write guards (uncommitted-model, editor-lock, concurrent-writer): No Mendix CLI equivalent. One MCP server per project; on 0.9 several clients work, each on its own branch (`mendixcli-gotchas.md`, "Server and sessions").
- The project shows errors that were there before your row: stop and report them. No retry, and no repair inside your row.
- A write that was saved is not applied again. Read the model back; if it is wrong, write a new script that corrects it.
- A lock held by another process (`<App>.mpr.lock`, "is already open in another process"): wait, or report who holds it. Never delete the lock file.
- A gate that cannot run (missing JDK, MxBuild failure to start): stop and report, run `bin/doctor.sh`. Never mark a row done on an unverified gate.
- Committing after a row: `bin/row-close.sh`, with the paths named, never `git add -A` (Claude Code refuses it: `bin/stage-guard.sh`). Read `git status --short` first, then name the project files the row wrote (`scripts/<row>.scm`, the project directory the save wrote, `javasource/`, `javascriptsource/`, `theme/` when they exist). A commit that carries the script but not everything the save wrote is an inconsistent checkout. Seen 2026-09-16: a commit named the `.mpr` and the script and left the unit file with the navigation behind, so a fresh checkout had no menu item. So name `mprcontents/` whole, and `git status --short` prints nothing of the model afterwards.

---

## The Build Loop

**Before the first module, once per app: the walking skeleton** (`walking-skeleton.md`). One thin slice through every layer below, proven in the running app with a journey that can fail and a screenshot that was looked at. Do not start step 1 of the first module until its register line exists. A loop whose gate cannot execute passes every step and proves nothing.

Repeat for each module. This is a list, not a code block. Gates are named, not numbered, so a gate inserted in the middle cannot leave wrong ordinals behind it.

1.  Read source screenshots top to bottom (not the data model outward).
2.  Read the feature doc section for this module.
3.  Extract the build checklist (mandatory, read-only, conditional, validation).
4.  Sketch the page data-view nesting and derive the microflow signatures.
5.  Create stub pages and microflows for forward references (own row, merged first).
6.  **Gate: SYNTAX/MODEL, dry run (mandatory, never skip):** write `scripts/<row>.scm` and run it through MCP `read` (`bin/row.sh body <row>`) on the row's branch until it reports 0 errors and no new error diagnostics. It is the only gate that rejects a script before it changes anything, so a reference error costs seconds instead of a repair row. It does not prove the saved model builds; Gate: BUILD does.
7.  Write and apply the microflows (MCP `apply`, same body, same branch).
8.  Write and apply the pages (following the screenshots top to bottom).
    - **First module only: after its first 3 to 5 screens**, the independent check, moment 1 (`independent-check.md`). Until its findings are fixed or a person decided otherwise, build no screens that copy them; other work goes on.
9.  **Gate: BUILD (mandatory, never skip):** merge the branch (`(merge-branch! 'h-<row> 'check)`, then `(merge-branch! 'h-<row>)`), `(save!)` alone or as the last form, then `bin/mendix-gate.sh check <row>` = `(build ok)` with 0 errors. Run `bin/mendix-gate.sh build <row>` (MxBuild) at the points `mendixcli-build-loop.md` "When MxBuild runs" names. The gate checks the saved model: **save, then check**, never the in-memory state. Read the verdict in `docs/progress/GATE-LOG.tsv`, not just an exit code.
    - A stale access-rule diagnostic after a merge (the analogue of the old security-hash error): fix it with `update-access-rules!` per `mendixcli-gotchas.md`, then gate again. It is not a conditional pass.
10. **Access completeness check (mandatory before the happy path):** for every page and microflow built in this phase, verify that the module roles composed by each user role that needs it have access. Read `(security-view)`, `(role-matrix 'Module)` and `(access-view 'Module)`; grant with `(allow! 'M.Page 'M.Role)` (pages and microflows alike) (`mendixcli-idioms.md`). An element with no grants is a gap to fix before proceeding. The demo user is only the login vehicle; the check is on module roles. The build will not catch a missing grant; only the running app reveals it otherwise.
11. Close the row (`bin/row-close.sh`) right after Gate: BUILD passes, before the testing steps. A build that passed its gate is progress worth recording even if testing has not run; do not let it wait on a separate testing pass. Module done waits for step 15.
12. Walk the happy path as a non-admin demo user:
    - The data-keeping start (`mendixcli-gotchas.md`) through apply (lead only), then `curl` one `dist/pages/<Module.Page>.js` for 200. The browser shows the old bundle until the app is rebuilt; a screenshot taken before this check shows stale state.
    - Log in as the demo user, not the administrator.
    - **Navigate by clicking the nav item or button, not a direct URL** (`module-review.md` §4c).
    - Fill the minimum required fields, click save or next.
    - Confirm the record was created or navigation succeeded **and that the demo user actually reached the page**. A blank screen or an unclickable nav is a failure, not a pass.
13. **Gate: UI, one `module-review.md` pass scoped to this module (mandatory, per module).** Not "take a screenshot": the functional and visual verification that a clean build and "record created" cannot do. `module-review.md` is the one pass for closing a module; five stages, one report:

    > **Do not wait until here to look at a page for the first time.** This gate fires per module, so on a single-module app it is once, at the end. Run `skills/ui-loop.md` (one page, one screenshot, four questions) after **each page row**, throughout steps 8 to 12. It does not discharge this gate and produces no report; it stops a visual defect from living four rows deep. Measured: a detail page shipped stacked instead of two-column because its layout class was never in the real theme, introduced early, build clean and every journey green.

    ```
    1. BUILD    already done (steps 1-9)
    2. GATE     already done (Gate: BUILD, 0 errors)
    3. PROVE    the mechanical rungs: journeys (UI, and the data rung read back as a second role),
                positive control. On demand: wiring-sweep.md (every clickable element clicked and
                checked for an effect). Deep form when an instrument is green and you cannot say what
                would have made it red: journey-proof.md
    4. LOOK     THE INTELLIGENCE CHECK: every page this module added, not just the ones the
                happy-path walk visited. Is it logical? Does it look right? Does it match our
                design? Stages 1-3 cannot answer those. This stage gets skipped, and the
                escaped defects come from it.
    5. CONFIRM  one report, explicit denominator (N of N pages reviewed), a human look, next module
    ```

    At minimum, stages 3 and 4 confirm for each page this module added:
    - **Every displayed field shows its value** (`module-review.md` §4c; a persistent blank is P1).
    - **Every grid or gallery** shows rows or a proper empty-state message, never nothing.
    - **Every action or View button** points at the *current* page, not a superseded one (`(page-view 'M.P)`, `(usages ...)`).
    - **Every nav item, breadcrumb and button reaches working logic.** A wired affordance with no microflow behind it, or one that dead-ends, is P1, not cosmetic.
    - **Required-field validation surfaces a visible message.** A silent 4xx/5xx save is P1.
    - **Built StyleGallery components are used** on the page (badges, steppers, empty states), not reimplemented as plain text.
    - **Wireframe versus live** where a wireframe exists; degrade loudly (log it) where none does (`module-review.md` degradation table). A wireframe may be a per-screen file or a route into the clickable prototype (`design/prototype.html#/<route>`, `design-artifacts.md` Step 3).

    Findings go to the punch-list; fixes are a separate approved pass.
14. **Gate: COVERAGE, business-rule coverage checklist (mandatory, never skip):** `gate-agent` walks the confirmed checklist from the Pre-Module Checklist, every mandatory, read-only, conditional and validation item, against the built module, item by item. A module with 0 errors and a working happy path but an unchecked validation rule is **not done**. Document any gap as an explicit sub-task; do not mark the module done with open items.
15. Mark the module done only if Gate: UI produced no open P1: close its `HARNESS` verify row (`bin/row-close.sh <row> --note "<N of N pages, journeys>"`). `architecture/progress-report.html` refreshes when `bin/row-close.sh` closes a row and after a full `gate-check.sh` run (mechanical, decides nothing). Per PROJECT.md `Progress report:` (`brd-to-build-plan.md` Step 10), `ask` offers it once here.
16. **On demand: `process-coherence-pass.md`**, when the modules pass and the process across them does not chain, or a person asks whether it does. It leads with the model views (`(module-edges '(M ...))`, `(unused-documents 'M)`, `(review-view 'M)`), not hand-rolled reference queries.

Everything from Gate: SYNTAX/MODEL onward is the phase gate; the writing steps without it mean a page may be built and still wrong. **The access check (step 10) and Gate: UI are the two checks the build is blind to**: a missing grant and a blank-rendering field both pass the build silently. Gate: COVERAGE runs in the same pass as Gate: BUILD, owned by `gate-agent`, not as a separate optional step.

**Verification is scoped: once per gate, not once per script.** Gate: SYNTAX/MODEL and the per-row `check` are the only per-row checks; what else runs per row is the project's **Pipeline mode** (below). Journeys and the 390 + 1280 LOOK run **once at module close** (`module-review.md` stage 4), and `bin/gate-check.sh` runs once per gate round, not after every apply. What re-runs after a change, by whom, and when the full suite runs (per PROJECT.md `## Test strategy`, never batch close) is `testing-shape.md` §3; the module-close command and its denominator, the smoke set after a fix, and the guard a never/only/once rule owes: `mendixcli-build-loop.md`, "Test cadence". Repeating a pass the artifacts already prove is the over-testing the toolkit measured: UI-only changes re-proven 5 to 10 times.

**Pipeline mode:** PROJECT.md `Pipeline mode:`, asked at intake (Q15); no line = `balanced`. The short table the lead works from is in `mendixcli-build-loop.md` ("Pipeline mode"); this one explains it. The LOOK is written, not a fidelity percentage: page scoring needs the old page text.

| | high-speed | balanced (default) | high-quality |
|---|---|---|---|
| Per row, visual | none (the check gate only) | one LOOK at 1280 of the changed page + one run of the journeys that reach it (about 1 min) | journeys of reached pages + LOOK at 390 and 1280 |
| A module's first page row | as above | + a LOOK at 390 | as above (390 included) |
| Module close | journeys + one written LOOK, its P1s fixed | same | same |
| Module-close build | `bin/mendix-gate.sh build <Module>` once per module | same | same, and before every push to a shared remote |

`UI polish: <N>% / <R> rounds` in PROJECT.md asks for polish rounds in any mode; without it there are none. A `## Test strategy` row `Every change` that names a journeys scope still runs that column per row. Why balanced is the default (toolkit measurement): rows averaged 19 min (up to 41) under per-row journeys and dual-viewport LOOKs, and per-row LOOKs had 0 unique catches over 42 findings; of about 10 browser-only defects, about 7 are also caught by one journey plus a LOOK at module close. Only journeys found the functional defects (a save error, a blocking modal), hence one journey run per page row in balanced; the 390 LOOK on a module's first page row catches a phone-layout defect at that row instead of at close; and in every arm one polish round went to undoing a regression, hence none by default. Unit tests per row: `bin/warm-app.sh test <Module>` runs the module's testflows (about 3 s) on a row that changes a flow they cover; which flows get one is `testing-shape.md`.

### Trivial-change fast path (do not run the full loop on a mechanical row)

The full loop is for a row that adds or alters a **rendered or user-facing surface**: a page, a widget, or a microflow a user triggers. A mechanical row has no such surface and skips the UI passes:

| Change | Skip | Still required |
|---|---|---|
| Forward-reference stub, added enumeration value, rename, constant, a pure domain-attribute add with no page | The happy-path walk and Gate: UI, since nothing renders to verify | `mendixcli-gotchas.md` check for the form used, **Gate: SYNTAX/MODEL** and **Gate: BUILD** (never skip either), access completeness if it added a grantable element |

**The line:** anything that adds or changes a page, a widget or a microflow a user can invoke is **not** trivial; run the full loop. When unsure, treat it as full discipline. The fast path stops the review machinery from taxing invisible changes; it does not let UI work skip verification. `build-agent` applies the same rule.

---

## Granularity and ordering of row scripts

### One verified gate per row

Row scripts are `scripts/<row>.scm`, line 1 `(import (scheme base) (mendix))`, no `(save!)`, committed with the row. The next row starts only after this row's gate passed.

| Granularity | Pros | Cons |
|---|---|---|
| One script per domain (entities, associations, microflows, pages) | Fewer files | Hard to recover partly; large error surface |
| One script per layer (domain, microflows, pages) | Cleaner rollback | 3x the scripts |
| One script per page or page cluster | Smallest blast radius | More forward-reference stubs |

**Recommended:** layer granularity (domain, then microflows, then pages) for most modules; per page for complex multi-section pages where partial recovery is likely.

**Row groups.** Low-risk rows of one module that depend only on each other (enumerations, entities and associations, CRUD pages over them, simple sub-microflows; pages built to a wireframe are the exception, one at a time) may go in one script with one gate. Rows that touch security (roles, access rules), workflows, AI agents, REST, or a flow the next row depends on stay one row per script: that is where a failed apply must roll back the least. The lead groups rows by this rule and names them in the script header.

**One writer per model, parallel for everything else.** Work that never touches the model goes out as one batch, not one after another: wireframes (one agent per screen, once the design system exists), BRD drafts, journey drafts, follow-up docs, read-only page review and defect diagnosis against the running app, and row scripts drafted as text. Exactly one agent per `.mpr` applies and saves (the lead, through the one MCP server; helpers use their own branch and never `(save!)`, `mendixcli-build-loop.md`); parallel authors hand over scripts or branches, never a model. Shared parts (access grants, navigation, theme, seed data) get one named owner before the batch starts; authors list what they need in a notes file instead of writing "someone else adds it". Pages built to a wireframe or design are drafted and applied one at a time: the author must run and look at its own page before handing over, and parallel authors cannot (measured: 4 wireframe-built pages from parallel authors who could not run their page took 40 min against 16 serial, first journey run 10 of 31). Never merge model branches with a plain `git merge` of the `.mpr` or its contents: use `(merge-branch! 'h-<row> 'check)` then `(merge-branch! 'h-<row>)`, one at a time, and after each merge confirm the module count (`(review-modules)`), then `(save!)` and the gate. There is no Mendix CLI equivalent of the orphan check (`fix hashes`), so a module that vanished after a merge is caught by that module count, not by a green `mendix app check`. The default stays one server with a branch per helper. When two git worktrees or clones did change one app, merge them with `bin/mendix-merge.sh <base.mpr> <mine.mpr> <theirs.mpr>` (`mendixcli-existing-app.md`, "Diff and merge two copies"): measured, it merges and names what was lost, while plain git loses one side's work without a word and the check stays at 0 errors.

**Draft the ready set in parallel, apply serially.** The ready set is every `BUILD` row whose "Depends on" rows are all merged, minus overlapping writers. Two rows that replace, alter or drop the same document (listed in the row's Produces, `brd-to-build-plan.md`) are never in one ready set, whatever "Depends on" says. Independent side rows go to `build-agent` helpers on their own branches (at most two at once per app, never on the same module document); critical-path rows the lead writes itself (`mendixcli-build-loop.md`, "Who does what"). Merges and saves are serial. After each merge, recompute the ready set. The risk this adds: a queued draft can restate a document as it was before a sibling merge. Before merging a branch whose draft shares a target with a row merged since it was drafted, or that replaces an existing flow, compare old and new step counts of each replaced flow and re-draft from a fresh `microflow-view` if anything dropped; never patch from memory (`mendixcli-gotchas.md`, "replace-microflow! drops every step"). Report `ready set N, drafted N, merged k`.

### Numbering and versioning

- Scripts are numbered or named by row id. Once a script has been applied and merged it is **frozen**: never edit it.
- A fix is a new script that edits the current view of the element (`mendixcli-idioms.md`), never a rewrite from an old script or from memory.
- The model is the source of truth; the scripts are the historical audit trail.

### Ordering of dependent writes

A script must not reference an element that a later statement or later row creates. The dry run reports it; fix it by moving the creation above its first reference (or into an earlier row), never by suppressing the check. Order inside a module: enumerations and domain model, then security elements the pages need, then microflows, then pages, then navigation and seed data.

### Forward references

A referenced page or microflow that does not exist makes the dry run fail. Pattern: row `<N>a` creates the stub targets and is merged and saved first; row `<N>` carries the real script with the forward references. Confirm a target exists before referencing it with `(find-name "X" 'Page)` or `(documents 'Page 'M)`.

**Stub pages are promises.** A stub page gets no LOOK of its own; the real page row does. At module close, any page that is still a stub is an unfinished page wearing a stub label, the same finding as a page nobody looked at (`module-review.md`). Calling a page "just a stub" after a bad first LOOK does not reclassify it.

**Mark the stub in the model, not only in the script name.** Give the stub page one text widget whose caption starts `Stub:` (for example `Stub: built in row 20`). The LOOK then shows it on screen, so a stub that was never replaced cannot pass as the build. The real page row drops the caption with the rest of the stub.

### Stub architecture

External integrations that are not built yet get a boolean constant gate, `CONST_STUB_<Integration> = true`. The stub branch holds hardcoded or DTO-bound values that make the UI look complete. A stub banner with nothing below it is invisible in demos: always render at least one data field beneath it. Mark each stub with the row that replaces it (`[STUB: row 44 replaces this section]`). After a constant change, `(save!)` alone; on 11.16 and 11.17 only, `bin/mendix-constants.sh body` through apply first.

### Superseding a page (repoint every caller, then retire the old one)

When a new, wireframe-aligned page replaces an earlier rough one, it is not done until **every caller is repointed and the old page is retired.** A page is reached from overview-grid row buttons, other pages' action buttons, microflow show-page activities and navigation items. Repointing only the one you looked at leaves the rest opening the dead page (a real P1: a grid's "View" still opened the superseded detail page while the dashboard button opened the new one).

1. Find every caller: `(usages 'M.OldPage)`, `(page-view ...)` on caller pages, `(microflow-view ...)` for show-page activities, `(navigation-view)`.
2. Repoint each to the new page.
3. Delete the old page, or if kept temporarily mark it dead and confirm nothing references it.
4. The Stage 6 `ba-agent` cross-check flags any page with no callers as a suspected dead page; do not ship those.

---

## Error Triage

When a check or build error appears, triage in this order. **Never add model elements to silence an error without tracing it to requirements first.**

1. **Stale access rules** (after a merge, a cross-module association with a shared owner): fix with `update-access-rules!` per `mendixcli-gotchas.md`, then gate again. No manual editor step.
2. **Is the referenced element missing?** Create the missing stub; do not patch the error around it.
3. **Is it a binding mismatch?** Check whether the *page is wrong* (bound to the wrong attribute or entity) rather than the model being incomplete. The page may be the bug.
4. **Requirements justification:** before adding any attribute, entity or association to resolve an error, trace it to the feature doc. If it is not in the spec, the page binding is wrong: fix the page.
5. **Annotate the fix.** Once resolved, add an annotation on the fixed activity recording what was tried and why it changed (for example "was retrieving via association, failed; now passed as parameter"). This is the one case annotations are always worth adding, even in an otherwise unannotated microflow, because the next reviewer has no other way to see that this shape was tried and rejected.

The Mendix CLI does not write anything back into the model on an error; step 5 is an agent discipline.

Two different fixes for one diagnostic failed: stop, write it in `docs/progress/FINDINGS.md`, route around it (ASSUMED in PROJECT.md) and go on (`mendixcli-build-loop.md`).

---

## Planned manual steps (what the CLI cannot do)

Some constructs cannot be written through the Mendix CLI. Plan them as numbered rows in the module's schedule, tick them before the module is marked done, and never drop them silently:

| When | Action |
|---|---|
| A workflow construct the Stage 3 diagram asks for that the script forms cannot express | A numbered manual-step row copied from the build plan's construct row; ticked before done |
| Anything `mendixcli-gotchas.md` lists as "not possible through apply" | A manual-step row naming the gotchas line; the user (or a later release of the CLI) does it |
| An editor-only action the original loop listed (update-security banner, dropping an attribute that has access rules, a binary patch after XPath retrieves) | No Mendix CLI equivalent: these were workarounds for the old engine. Use the access views and `update-access-rules!` above; if a drop fails, write the diagnostic in `FINDINGS.md` and stop on that row |

---

## Language reference

The MDL Syntax Quick Reference of the original is deleted. For the forms, load the server skills on the MCP server with `(skill 'mendix)` first, then the domain skill the row needs (`mendix-domain-model`, `mendix-microflows`, `mendix-pages`, `mendix-security`, `mendix-workflows`; full list in `mendixcli-build-loop.md`). Forms agents guess wrong are in `mendixcli-idioms.md`. Do not copy their text into project files.

---

## Architecture Decisions to Resolve Before Scripting

Answer these at the *architecture* phase, not mid-build:

1. **Iteration granularity:** one script per layer or per page cluster?
2. **Cross-module association ownership:** which module's domain model holds the association, and which row writes it?
3. **Stub versus real for each integration:** what is in scope for this sprint and what is stubbed?
4. **Demo user and role mapping:** which user roles map to the source system's roles? Needed before any security row.
