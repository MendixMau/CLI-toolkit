# BRD to Build Plan — Plan Definition Before Scripting
**Applies to:** Mendix CLI 11.16. Migration or requirements-driven build (works from documents/SME input — no legacy source needed).
**Purpose:** Turn validated BRDs + Mendix architecture into a concrete, dependency-ordered build plan — the step between architecture and the first script.
**Upstream:** `migration-pipeline.md` (phases 1–6: extraction → BRD → Mendix rearchitecture)
**Downstream:** `iterative-build-loop.md` (per-module execution against the plan produced here)

---

## When to Use This Skill

- You have `.mx-brd.json` files (Mendix-rearchitected BRDs) from `migration-pipeline.md` Phase 6
- You are about to start writing build scripts and need the build order, not just the module list
- You keep discovering architecture questions *mid-build* that should have been settled up front

If you're still deciding module boundaries or naming conventions, that's `migration-pipeline.md` Phase 6 — use `modularize-domain.md` for the boundary decision (candidates from the business capabilities, criteria, over- and under-split signals, one module plus folders as fallback, user sign-off). This skill assumes those are already decided and turns them into an executable plan.

---

## Why This Step Exists

A rearchitected BRD tells you *what* modules exist and *what* they contain. It does not tell you:
- What order to build them in (dependency graph)
- What granularity to script at (per-layer vs per-page)
- What's stubbed vs real for this phase
- What questions would derail a build if left unanswered until you hit them

Skipping this step means these decisions get made ad hoc, mid-script, by whoever's typing — which produces rework when module B's script assumes something about module A that turns out to be wrong.

---

## Output of This Skill

A single **build plan document** per project (or per phase, for large projects), containing:

0. Confirmed marketplace ("Buy") modules imported into the `.mpr`, before any domain-model script
1. Module dependency order
2. Resolved architecture questions (with the questions that were asked, not just the answers)
3. Iteration granularity decision
4. Stub/real scope boundary for this phase
5. The numbered script sequence, per module, respecting dependency order (with grants co-located per script — never a deferred end-of-module security script). **Every row authored from now on carries a `claims` field naming the BRD leaves it discharges — see Step 5b. Rows written before that step existed are not retrofitted.**
5c. **A test shape per module** — UI + Data always, plus Unit and/or Trace where Step 1's table calls for them, with the reason. Its journeys and test ids live in `docs/progress/TEST-PLAN.md` (Stage 5 start, `journey-proof.md`).
6. The role-to-access table for every element (Step 6) — the one copy; module briefs point to it
7. Demo user / role mapping (Step 7)
8. Navigation wire point for every page (Step 8), and the prototype route it is built against when a prototype exists
9. **A CONFIRMED-decision reconciliation** — every decision marked `CONFIRMED` in `PROJECT.md` from Stages 0–3 mapped to a specific build-plan script, or an explicit `descoped` note with the reason. A confirmed decision with no build disposition is how scoped work silently vanishes (e.g. a CONFIRMED extra navigation profile, wireframe and all, that never got built). The Stage-6 `ba-agent` conformance cross-check re-verifies this against the actual build — but it belongs in the plan first.

10. **A rendered `progress-report.html`** (`architecture/`) — self-contained progress report derived from the markdown: phases, rows, `done-` versus written scripts, built versus proven, stages P to 6, a Project pages folder tree linking every HTML page found on disk (scanned folders: `PAGE_DIRS` in `progress-report.py`), and, only in a run by hand that finds a session log, time, tokens and tips (do not commit that page). A row whose State disagrees with its scripts is flagged. The markdown stays the source of truth; never edit the page. Write it the first time with `python3 bin/progress-report.py <project>`; after that a full `gate-check.sh` run and `bin/row-close.sh` refresh it. PROJECT.md `Progress report: off | ask | auto` (default `ask`): at a stage gate or module close, `ask` offers once to open it, `auto` opens it, `off` writes nothing. Its Tips column shows only actionable patterns, collapsed, calm severity; costs inherent to the toolkit or Mendix CLI (builds, required gates, waiting) are never shown. An older `build-plan.html` is left alone.

Per-module detail that lives nowhere else (field validation, golden-path data effects, open questions, folder plan, build steps) goes into a **module brief** — one per module, written when that module's build starts — see `module-brief.md`. The build plan is the project-wide order and scope; the brief is the module-level input the `build-agent` reads. This becomes the checklist `iterative-build-loop.md` executes against.

> **⛔ The build plan contains no scripts.** It names every script (`scripts/<row>.scm`), its scope, and
> its order, it never contains the scripts themselves. The scripts for phase N are drafted only after
> phase N−1 has passed its full gate (`bin/mendix-gate.sh check` at 0 errors, the app started, happy-path
> verification). Scripts written upfront are written against a model state that may never exist: one
> failed `apply`, or a widget redesign in an earlier phase invalidates every downstream script silently. **Plan fully, generate
> incrementally.**

---

## Step 0: Import Confirmed Marketplace Dependencies

**This step consumes a decision — it does not make one.** The confirming happens upstream, at `conversion-runbook.md`'s Stage 3 `✋` gate (`architecture-blueprint.md` Step 4 fit-gap, owned by `architect-agent`). If you arrive here and `architecture/fit-gap.md` has "maybe, decide if needed" rows instead of a resolved **Buy**/**Build**/**Native**/**Config** verdict, that gate wasn't actually closed — go back and close it; don't quietly decide it here to keep moving.

If `architecture/fit-gap.md` has any confirmed **Buy** verdicts, resolve them now — before Step 1, before any domain-model script, before the skeleton build begins:

No Mendix CLI equivalent for the `marketplace search` / `install` commands as a single step: find and import the module the way the server skill describes (load server skill `mendix-project`), then `(save!)`. Do not guess a form. If the server skill has no import path, the module import is a step for the person at the keyboard, written as its own `RUN` row.

**Verify each install by what it is.** A module package resolves with `(ref 'Module)` through `read`. A **widget-only package** (Charts, for example) installs as `widgets/<Name>.mpk` and **never** appears as a module, so a plan row verified that way never passes. Verify it by the file instead: `ls widgets/Charts.mpk` (or the widget's own `.mpk` name), and say which check applies in the row's acceptance line.

**Why this has to happen before scripting, not during it:**
- The dry run of a script through MCP `read` and `bin/mendix-gate.sh check` validate that referenced entities, microflows and associations exist, and they cannot validate a reference into a marketplace module that isn't imported yet.
- Whoever (or whichever `build-agent`) drafts a script against the marketplace module needs to read its real entity, microflow and association names first (`(entity-view 'Module.Entity)`, `(documents 'Microflow 'Module)`) — guessing them produces scripts that look right and fail at the dry run.
- A module imported mid-build, after other modules already reference stubs for what it should have provided, means re-wiring those stubs — the exact rework this whole skill exists to prevent (see "Why This Step Exists" above).

If fit-gap.md has no confirmed "Buy" verdicts yet — only "maybe, decide if needed" — resolve that decision first (back in `architecture-blueprint.md` Step 4) rather than deferring it into the build.

---

## Step 1: Build the Module Dependency Graph

From the rearchitected BRDs' cross-reference sections, build a directed graph: module A → module B means "A's microflows/pages call into B."

```
Common modules (no dependencies)
  → Domain+Logic modules (depend on Common)
    → UI-heavy feature modules (depend on Domain+Logic + Common)
      → Integration modules (depended on by feature modules, but built stub-first)
```

**Rule:** Build order follows the dependency graph, not the BRD list order. A module that nothing else depends on can be built last even if its BRD number is F001.

**The canonical plan shape (confirmed WOW, 2026-07-14 — deviate only with the user's explicit sign-off):**
**Phase 1 = full scaffolding and domain models across ALL in-scope modules** (entities, enumerations, associations — the complete data skeleton, so every later script has real names to reference). **Phase 2 = the StyleGallery/UI module** (theme CSS tokens, example stylesheets and classes, live in the Mendix app — Step 4b). Only then per-module microflows → pages → security/demo users. Feature pages before Phase 2 is a named anti-pattern (see below).

**Concretely, in dependency order:**
1. Master data / enumerations (zero dependencies)
2. Common/shared modules (depend only on master data)
3. Business feature modules (depend on Common + master data)
4. Integration modules (stubbed first, real implementation can slot in later without reordering)

This mirrors the BRD generation order in `migration-pipeline.md` Phase 5 — if you generated BRDs in dependency order, the build plan inherits that order for free.

**Every module row carries its test shape.** One column, filled in when the row is written — not
deferred to the brief, because by brief time the module is being built and "what does testing mean
here" is being answered by whatever the harness happens to run. UI and Data are always present;
the column exists to record the two *choices* (Unit, Trace) and the one *fact* (does this module
call out?). Vocabulary and rules: `testing-shape.md` §1–2. The base set is named here too
(`testing-shape.md` §3); `TEST-PLAN.md` holds the journeys; the brief only points to both.

| Module | Dep. order | Test shape | Calls out? |
|--------|-----------|-----------|-----------|
| e.g. `Common` | 1 | UI + Data | no |
| e.g. `Orders` | 3 | UI + Data + Unit | no — but pricing logic warrants unit |
| e.g. `ErpSync` | 4 | UI + Data + Trace | yes — REST + import mapping |

**Rule:** a module that calls out to REST, an import mapping or external data gets **Trace**,
whatever the project default said at intake. That is where failures get swallowed silently, and a
module-level override is cheaper here than a post-mortem later.

---

## Step 2: Resolve Architecture Questions Before Scripting

Every project has open questions that block scripting until answered. The project-specific ones arrive as `architecture-blueprint.md` Step 5's register rows in `PROJECT.md` — the blueprint's dependency and open-issues register writes there, the single decision register, not to a separate `open-issues.md` file. Common ones (answer these explicitly, in writing, before script 01):

| # | Question | Why it blocks scripting |
|---|----------|------------------------|
| 1 | **Iteration granularity** — row size (default: one use case per `BUILD` row, Step 3) and script split inside a row (per layer or per page cluster)? | Row size sets the plan's per-row overhead; the script split sets the numbering scheme and rollback unit |
| 2 | **Cross-module association ownership** — which module's domain model holds each cross-module association? | Determines which module's script creates it — an association is created from one side by the owning module's script, so ownership must be clear before scripting |
| 3 | **Stub vs. real scope for this phase** — which integrations are stubbed, which are live? | Determines whether `STUB_` microflows or real `IVK_` microflows get scripted first |
| 4 | **Demo user / role mapping** — which target roles map to which source system roles? | Needed before any `GRANT` script; changing role mapping after grants means rewriting security scripts |
| 5 | **Acceptance criteria per module** — what does "done" mean beyond CE-error-free? | This is the business-rule coverage checklist `iterative-build-loop.md`'s Gate 3 verifies against — without it agreed up front, "done" silently degenerates to "compiles" |
| 6 | **Environment / DTAP / deployment target** — which environments does this plan need to reach, and in what order? | Determines whether the build plan needs environment-specific config/constant scripts, and when a deploy package first needs to be produced |

Add project-specific questions as they surface (e.g. "which module owns the shared application header entity?"). The rule is: **if answering it wrong would require rewriting an already-executed script, it belongs on this list and must be answered before scripting starts** — not discovered as a CE error three scripts later. Questions 5 and 6 are `conversion-runbook.md` Stage 4's `✋` gate — this step is where their answers get consumed into the plan, not where they first get asked.

Document both the question and the resolution — future sessions (and future you) need the *why*, not just the decision.

---

## Step 3: Choose Iteration Granularity

### A row is a use case; a script is a rollback unit

Two sizes, decided separately. **The row** is what the build loop walks, briefs, gates, logs and
commits. **The script** is what one `apply` runs and what one rollback undoes. One row holds as many scripts as
its use case needs.

**Default row: one BRD use case** (a vertical slice: its entities, microflows, pages and grants,
ending in a check that can fail), plus the shared rows every plan has — roles, scaffold, a
foundation domain row per module, `BRIEF` rows and the closing rows (Step 5). A dev does not have
to choose this; apply it, and ask only when the bound below trips.

**Bound — count before you write the plan out:**

```
BUILD rows ÷ BRD use cases   →   0.5 – 1.5 is in range
```

Outside that range, stop and ask the user (`interview-protocol.md` §3) with the two numbers and the
reason; never record it `ASSUMED` on your own. Below 0.5, rows bundle unrelated use cases and a
failure no longer points at one. Above 1.5, every row's fixed cost (brief read, orientation,
gate, register line, commit) is paid for a fraction of a use case.

**The failure this prevents (field build, 2026-10-02).** The same 70-use-case app was planned twice.
A plan with grouped rows (137 rows) was built at **11 model calls per row**. An unattended Stage 4
re-run recorded "one script per entity and per page" as an `ASSUMED` granularity and wrote **246
rows (174 `BUILD`) — 2.5 per use case**; its build took **25 calls per original-scope row** for
build and UI alone, and ~40 h against ~11 h. Wrong:

```
| 60 | BUILD | 060-crm-page-customer_overview.scm  | Customer_Overview page   | 59 |
| 61 | BUILD | 061-crm-page-customer_newedit.scm   | Customer_NewEdit page    | 60 |
| 62 | BUILD | 062-crm-mf-customer-save.scm        | ACT_Customer_Save        | 61 |
```

Right — rows follow the use cases; use cases that share one page and its save logic are one row:

```
| 21 | BUILD | UC-F002-01 Browse customers, activate or deactivate: 060-…-customer_overview.scm, 063-…-mf-customer-status.scm | Customer list + status actions, grants | 20 |
| 22 | BUILD | UC-F002-02 + 03 Add / edit a customer: 061-…-customer_newedit.scm, 062-…-mf-customer-save.scm | Customer form + save, grants | 21 |
```

Script order inside a row is the order listed. A script that fails rolls back alone; the row stays
`partial` until every script in it is `done-`.

### Splitting scripts inside a row

Pick one script split for the whole project (or per-module, if complexity varies):

| Granularity | Script unit | Best for |
|------------|------------|----------|
| **Per layer** | `01-{module}-domain.scm`, `02-{module}-microflows.scm`, `03-{module}-pages.scm` | Most modules — clean rollback, manageable file count |
| **Per page cluster** | One script per page + its supporting microflows | Complex multi-section pages where partial recovery during a build session is likely |
| **Per domain (whole module in one script)** | `01-{module}-full.scm` | Small modules only (<5 entities, <3 pages) — avoid for anything bigger |

**Default recommendation:** per-layer. Drop to per-page-cluster only for modules you already know are complex (many sections, many validation rules, heavy conditional visibility).

### A layer is a naming scheme, not a size limit

Per-layer says what a script is *called*. It does not say a layer is one script, and reading it
that way produces scripts that are too big to diagnose. Observed on PROJECT-F: a per-layer plan
put **13 microflows in one exec** — the toolkit working exactly as documented, and still wrong.

Why big `apply` runs fail badly, specifically:

- An `apply` changes the open project in memory. A failure at unit 9 leaves earlier forms done unless
  `(save!)` is the last form, and nothing reports which units landed.
- CE errors cascade. Thirteen microflows produce a wall in which causes and consequences are
  indistinguishable, so you re-read the whole script to find one bad activity.
- Retry cost is the whole script, and re-running is not free when the forms create rather than change.
- If the failed run is rolled back, the units that were fine are discarded with the one that
  was not.
- RULE 1 is hollowed out: one approval covering thirteen units of risk is not something the
  user can inspect at the moment they are asked.

**The size rule — a script is the largest unit whose failure you could diagnose from the error
output alone.** Apply it when numbering, in this order:

1. **Isolate the load-bearing.** Anything the other units depend on gets its own script. Not
   because it is large — because if it is wrong, everything after it is wrong, and you want
   that answer before writing them. On PROJECT-F that was the `SUB_CallMockApi` retry chokepoint.
2. **Group the rest by "would one failure explain the others?"** Three decision tables of the
   same shape share a pattern: one bad pattern breaks all three and you fix it once, so they
   belong together. Units that fail for unrelated reasons do not.
3. **Never mix layers.** Pages and domain-model changes stay out of a microflow script.

**Do not over-split.** Every extra script is another approval prompt, another gate run, and
another ordering dependency to track — and approval fatigue hollows out RULE 1 from the other
side just as effectively as an opaque mega-script does. Roughly **five units is a tripwire, not
a law**: above it, state in the plan why the group is still one diagnosable unit, and proceed.

This is deliberately left as judgement rather than a counted gate. A hard numeric limit would
enforce the proxy instead of the principle, and would fire on the legitimate five-decision-table
script while passing five genuinely unrelated microflows. Revisit if plans are seen ignoring it.

---

## Step 4: Set the Scope Boundary

For this build phase, explicitly list:
- **In scope, real:** integrations/features built for real this phase
- **In scope, stubbed:** integrations gated behind `CONST_STUB_*`, to be swapped later
- **Out of scope:** modules/features deferred to a later phase entirely

This becomes the reference for "is this a design gap or an intentional deferral?" during CE triage (see `iterative-build-loop.md`'s CE Error Triage section) — without it, every missing feature looks like a bug.

---

## Step 4b: Decide on a StyleGallery UI Module ✋

Before producing the script sequence, answer this question explicitly — it determines whether
Phase 1 (scaffold) or Phase 2 (UI module) appears in the plan:

**"Does this app warrant a dedicated StyleGallery UI module?"**

| Signal | Verdict |
|--------|---------|
| 3+ feature modules, all sharing the same visual language | Yes — the ROI is clear from the first module |
| Real client brand (palette, type, logo) that diverges from Atlas defaults | Yes — brand tokens need to be established once, not hand-applied per page |
| POC or demo with 1–2 modules and Atlas defaults are fine | No — skip it, use bare Atlas + the design-system.html reference directly |
| App will grow over time (new modules likely) | Yes — invest once, pay dividends on every new module |

Record the decision in the build plan as `CONFIRMED` or `ASSUMED`. If Yes, add **Phase 2 — UI Scaffold** to the script sequence (see below). If No, note it so a future session doesn't re-ask.

**The two-phase scaffolding pattern:**

```
Phase 1 — App Scaffold
  Module structure, security roles, domain skeleton, navigation shell, demo users.
  Gets you a runnable empty app with the right bones.

Phase 2 — UI Scaffold  (only if StyleGallery decision = Yes)
  brand.md + target-ui.md research
  ds.css + design-system.html
  themesource/<StyleGallery>/web/main.scss (SCSS port)
  scripts/gallery/  (StyleGallery module scripts, 00 → 05 → 11-19 → 90)
  Gets you a reusable component kit before any feature page is built.
  Every subsequent module cross-references this gallery via ui-preflight-pages.md Step 3.
```

Phase 2 is a one-time investment. Without it, the first modules get built bare-Atlas and the
design system is retrofitted later — the expensive cleanup `ui-preflight-pages.md` exists to prevent.
See `design-artifacts.md` and `learned-stylegallery.md` for full process.

---

## Step 5: Produce the Numbered Script Sequence

### Script 00 — the project scaffold row

The sequence opens with one `BUILD` row that sets the project frame **before any module
script runs**, because each item below was previously either an end-of-build manual chore or
silently deferred until it bit:

- **Layout.** Decide the shell here (project-owned layout, top-bar or sidebar). Deciding it here is
  what makes the wireframes' choice binding instead of a script-20 repair (`ui-preflight-pages.md`).
  The form that moves pages onto a layout: load server skill `mendix-pages`; do not guess it.
- **Theme.** No Mendix CLI equivalent for `theme apply` / `theme create --from`: once
  `design-artifacts.md` has produced the `--mxt-*` token block, load server skill `mendix-pages` for
  how theme files are written, or write the token block into the theme files directly.
- **Project security.** Set the security level to production on day one with the form in
  `skills/mendixcli-idioms.md` (`transform!` on `ProjectSecurity`, then `(save!)` last). Demo users on
  or off and guest access: load server skill `mendix` and follow its security section. Setting
  production on day one means every module build runs against real access-rule pressure, so a grant
  the plan forgot fails a PROVE row now, not user acceptance later.
- **Navigation profiles.** Where the wireframes demand device-specific pages: read the current state
  with `(navigation-view)`, and for creating a profile load server skill `mendix-pages`.

One script, applied once, read back with `(security-view)` and `(navigation-view)`, then the module
sequence starts from row 01 against a frame that no longer moves.

### Row schema — five kinds, one number sequence

Every row is one of five kinds, sharing one numbering and one dependency graph. **A row may say
`not built`; it may never be absent.** No caption stands in for several items.

| Col | Meaning |
|---|---|
| # | step number, dependency-ordered, never reused |
| Kind | `BRIEF` / `BUILD` / `PROVE` / `RUN` / `HARNESS` |
| Step | the `scripts/<row>.scm` script, the command, or the harness to invoke |
| Produces / Proves | the model artifact, or what a pass demonstrates |
| Depends on | prior row number(s) |
| **Skills** | required reading before authoring this row, from `bin/lib/skill-routing.tsv`. Fill it by row type (below). **`none` needs its reason: `none: <why no guide applies>`**; bare `none` or blank is a WARN of `bin/plan-render.sh`. The module brief points here; it keeps no skills list of its own. |
| State | `built` / `partial` / `not built` / `blocked` |

**Skills by row type.** Write what applies, at most 3, the first listed first; `bin/plan-render.sh` prints this same list for a
row that names none and copies the cell into the helper's brief (its rules are the `#@row` lines of `bin/lib/skill-routing.tsv`):
outside service → `rest-integration-first-time-right`; scheduled, batch or loop → `microflow-preflight`; workflow →
`learned-workflow-runtime` (how to build it) and `workflow-structure-rules` (its shape); PDF, Excel, SSO, e-mail → `marketplace-catalogue`; second language → `learned-multilingual-app`;
entities → `security-is-not-a-later-script`; page → `ui-preflight-pages`; button that saves or starts something →
`learned-popup-feedback-pattern`; flow that commits, imports or runs without a user → `learned-microflow-patterns`; page with
a list or inputs → `learned-page-patterns`. *Failure this prevents (field build, 2026-12):* 8 of 17 BUILD rows said `none`; the
nightly-job row was one, its script committed inside a loop, and that was the judge's one open P2.

- **`BRIEF`** — writes no model. *Check the brief for this phase's module exists and covers this
  phase's rows; create it if absent, extend it if thin.* Exactly one per phase, always first.
- **`BUILD`** — writes model. One use case (or one shared foundation: roles, a module's core domain,
  scaffold) — Step 3. The Step cell lists the row's scripts; each script is one entity, one
  microflow group (≤6), or one page section.
  Produces names every document the row writes, shared ones included (pages, navigation,
  after-startup, shared microflows): the parallel ready set excludes overlapping writers.
- **`PROVE`** — headless and mechanical, mid-phase. A unit-test run, a `curl`, a view read-back (`(entity-view 'M.E)`, `(page-view 'M.P)`).
  A unit-test suite is the cheapest PROVE instrument when the assertion is data-shaped, and it beats a
  journey for that reason. How a suite is written: `unit-test.md`; the lanes:
  `testing-shape.md` §2. No Mendix CLI equivalent for the old `--watch` loop: re-run the suite after each
  `apply`. A suite that suddenly fails after a tool change is surfacing findings its assertions never
  made before: treat those as bugs found, not regressions introduced.
- **`RUN`** — start the app (data-keeping start, `mendixcli-gotchas.md`), walk the happy path as a demo user.
- **`HARNESS`** — invoke a named harness or skill (`bin/journeys-run.js`, `bin/fast-look.sh`, …).

**There is no `LOOK` kind, on purpose.** A look at a page is a `HARNESS` row whose Step names the
LOOK pass (`module-review.md` stage 4, as in the module-close row below). Whether the look
happened is never read from this plan: it is recorded by the files a look leaves behind, and
`gate-check.sh` counts those — the `look` obligation (a `ui-review-*.html` naming the module, with
a denominator, `VALID AT` and a `PROOF-OF-LOOK` screenshot per page), and the `fidelity` obligation (a
`docs/PAGE-FIDELITY.tsv` row per page). A `LOOK` row with its own State cell would be a second
record of the same fact that a person can set by hand, so the plan could say "looked at" while the
gate says nobody did. Write the row; read the answer from `gate-check.sh <project> 5`. (Decided
for #68 / #188 item 6.)

`PROVE`/`RUN`/`HARNESS` rows carry **no test content** — only what to run, what counts as a pass,
and what they depend on. Content lives in `testing-shape.md`, `docs/progress/TEST-PLAN.md`, and the
harness. This is the *moment*; the shape is Step 1's column and the detail is TEST-PLAN.md.

> **RULE: every phase ends in at least one verification row. A phase of only `BUILD` rows is
> malformed — reject it and add the row.**

> **RULE: a mid-phase PROVE row does not close a module. The plan also carries two kinds of closing row,
> and a plan without them is not finished:**
>
> | Row | Kind | Step | Pass = |
> |---|---|---|---|
> | after each module's last phase | `HARNESS` | `bin/mendix-gate.sh build <Module>`, then LOOK + CONFIRM per `module-review.md` | the module's summary has no FAULT, and the review states `N of N pages reviewed` |
> | the plan's **last** row | `RUN` | `gate-check.sh <project> 5` | every Stage 5 obligation is discharged or waived with a reason: 0 PENDING |
>
> Denominator: N modules → N close rows and exactly one final gate row. A `process-coherence-pass.md` row is on demand.
>
> `gate-check.sh <project> 4` counts them. N is the modules under `architecture/modules/<Module>/`
> plus any `## Module brief — <Module>` section; a close row is a step row naming
> `bin/mendix-gate.sh build <Module>`; the last step row
> must be `gate-check.sh … 5`. A plan approved before this rule FAILs Stage 4 until the rows are
> added — re-run the gate after any change to this skill, because an approved plan is not
> reopened by anything else.

> **RULE: the first complete version gets one `behaviour-review` row**: a `HARNESS` row after the last module's `BUILD` rows and before
> any polish, `--module all`, final LOOK or `pre-judge` row. Step: `behaviour-review by a fresh agent` (several apps or a large
> module set: one per app or area plus one across apps, still one row and one file), with the page look started at the same moment; Skills: `skills/build-judge.md` § "The behaviour
> review"; Pass = `docs/progress/behaviour-review.md` exists and its P1s are fixed, each with a test. A change to an existing app has
> `change-review.md` instead. `gate-check.sh <project> 4` warns when the row is missing.
> Failure (2026-12): it ran last, after polish, and only then were 3 serious faults found.

> **RULE: every module with a page gets one `controls` row in `docs/progress/TEST-PLAN.md`** (Kind `controls`): each field, button, link and
> dialog the spec, test contract or prototype names, by role and exact name (`wiring-sweep.md`, "Named controls"). Its rows are written
> from those documents before the pages are built. As a planned proof it counts in `module-close <M>: N of N`.
> Failure (2026-12): the builder's own journeys were green 9 of 9 on the wrong controls; an outside check failed most of its rows.
> **RULE: the first screens get one `independent-check` row**: a `HARNESS` row right after the `BUILD` rows of the first module's first 3 to 5
> screens and **before** any row that builds more screens. Step: `independent-check moment 1 by a fresh test-agent`; Skills: `skills/independent-check.md`;
> Pass = `docs/progress/independent-check.md` has its line and no finding is open. The `behaviour-review` row above is moment 2 (one app: 2 and 3).
> Several apps: moment 1 only in the first app's plan, and one moment 3 row in the system plan, before "ready". A later app, or an app with no
> screens left after the first 3 to 5, names `independent-check` in its `behaviour-review` row instead. `gate-check.sh <project> 4` warns when no row names it.
> Failure (2026-12): every app had the same wrong controls, and the outside check came when all were done.

> **RULE: a row that builds a deadline, retry, window or age limit names the constant that holds its length** (or the stored date it
> compares) and the required value, so its test moves time instead of waiting: `unhappy-path-reference.md`, "Timed windows".
> Failure (2026-12): about half of a full test run was tests waiting for real deadlines.

> **RULE: a demo video, demo polish or judge row comes after a `pre-judge` row**, a `HARNESS` row whose Step names
> `build-judge.md` § "The pre-judge gate" and whose Pass is its line in `STAGE6-CLOSE.md`, N of N each. No such rows in the
> plan: no `pre-judge` row needed here, Stage 6 still asks for it. `gate-check.sh <project> 4` fails a plan with the order
> wrong (a warning once the build has started). While writing the row, compare that rubric with the BRDs (same section): each conflict is a decision row, and
> `PROJECT.md` gets `Rubric vs spec: 6 of 6 aspects compared, <k> conflicts`.
> Failure (2026-12-23): the judge's questions stood in the last row, after the video; 3 P1 surfaced when the build was "done".

**Why the closing rows are rows, not a step in the build loop (an unattended field build,
2026-09-27).** A 137-row plan was built unattended to DONE. The full e2e suite showed 62 pass and
0 fail, and a time-and-outage run proved the escalation and ERP paths. The project looked finished.
Asked for a "% done", the Stage 5 gate ran for the first time and showed `upstream/project-bin/verify-module.sh` 0 of 7
modules, look / sweep / journeys each 0 of 7, the coherence pass, walking skeleton and
design-reaches-app checks never run, 8 owed artifacts missing, and `PROJECT.md` still at Stage 4.
`iterative-build-loop.md` requires all of it (steps 3–5 and 17). But the build prompt walked the
plan's rows, and the plan's only verification rows were each row's own DONE check. Nothing that
walks a plan does a step the plan does not list. Give the close a row and it gets numbered,
depended on and run.

**Why this is a schema and not advice (a customer training round, 2026-08-25).** That plan had 35 build
rows and one coverage ledger at the end — zero verification rows. Nobody omitted them: the row
schema in use was `# / script / produces / depends on / write mode / state`, every column of which
describes a build. There was nowhere to write "prove the mapping returns 202" or "run the journey",
so no one did, and a day's work went unverified on machines where the build gate was also
silently skipping. Give verification a row and it can be numbered, depended on, counted, and
rendered in `progress-report.html` like anything else.

### A module carrying a workflow gets a construct row

**Read `workflow-structure-rules.md` §11 and §12 before writing the phase.** Any module whose
build includes a workflow gets one extra `BRIEF`-adjacent line listing **every construct
the Stage-3 workflow diagram asks for**, each marked from the probed table in §11. Whoever builds it starts from the example in `learned-workflow-runtime.md`:

| Construct (from the diagram) | §11 status | Where it gets built |
|---|---|---|
| single user task + outcomes + role XPath targeting | ran | script NN |
| parallel split, 7 paths | ran | script NN |
| annotation on the canvas | **not probed**: try it first; no form → hand-add | checklist row NN-h |

A construct marked *hand-add* becomes its **own numbered row** — `Kind: RUN`, Step
"add <construct> on <activity> by hand, save", with the same `Depends on` and `State`
cells as any other row. It is never a footnote, never a sentence in the brief, and never left out
because no form expressed it. Before you mark one hand-add: §11, then `(apropos "workflow")` and server skill `mendix-workflows`.

The failure this prevents, in full: No form writes the construct → the build script omits it →
`mendix app check` passes, the module reports **done** → and the escalation the
requirements asked for does not exist in the product. Every gate in the chain is green, because
every gate checks what was written, and nothing checks what was *supposed* to be written. The
construct row is the only place that comparison happens.

Row 10 of `workflow-structure-rules.md` §12 is the denominator: N constructs in the diagram, N
rows in the plan. If those two numbers differ, the plan is not finished.

### The first row of every phase is a `BRIEF` row

Every phase opens with a numbered `BRIEF` row, and it is written as a **check-then-create**, not as
an unconditional authoring task:

> *Check `architecture/modules/<Module>/module-brief.md` exists and covers this phase's rows.
> Create it if absent; extend it if it does not.*

Phase 1 row 1, phase 2 row 1, phase 3 row 1 — every phase, including phases of a module already
briefed. Nothing else in the phase may depend on anything earlier than it.

**Make it a row, not a rule.** A rule stated in a skill file is followed by whoever loaded the skill;
a numbered row is followed by whoever works the plan, which is everyone, on every build, in every
entry mode — *the plan is what the agent is being steered by.* The row also carries a `State` cell,
so the progress report shows it unwritten and the phase cannot report complete around it.

**And it is a step, not a gate.** The distinction matters: a gate is something you fail, and the
project stops; a step is something you do, and the project continues. Nothing refuses a write to a module with no brief, because
the toolkit is usable à la carte and a project that never opted into the pipeline should not have
its writes blocked by a pipeline artifact. Ordering belongs to the document that orders things.

### How big is a brief for a short phase?

**A brief is per module and grows across that module's phases — it is not rewritten per phase.** The
first `BRIEF` row that hits a module creates it, when that module's build starts; every later one
appends what its own rows need. Target ≤ ~800 words per module: the brief holds only what no other
document has (`module-brief.md` → "Point, never copy").

What a `BRIEF` row must add is fixed by *what this phase's rows touch*, not by a word count:

| This phase's rows include… | The brief must gain… |
|---|---|
| an entity, attribute or user action | its field-level validation rules and error paths |
| an action that creates or changes data | its golden-path data effect, with the associations it must set |
| an integration call | its error paths — 401 / 404 / 500 / empty |
| any document at all | its folder-plan row and its Build steps row |

Access rows go in this plan's Step 6 table, screens in `interaction-model.md`, journeys in
`TEST-PLAN.md` — the brief's Ready-check only confirms those pointers resolve for this phase.

If a phase's rows touch none of those, the row is satisfied by confirming the existing brief already
covers them, and its `State` becomes `built` with a one-line note. **That is a real outcome, not a
skipped step** — the value is in having looked. What is *not* acceptable is a brief that is one
sentence because writing it felt like overhead: if the phase builds an entity with no validation
rows and an action with no data effect, the phase is underspecified and the brief is telling you so.

**Single-module projects and `Size tier: small`: merge it.** The brief's sections become a
`## Module brief — <Module>` section of this plan, and its Build steps are this plan's rows. Two
documents at ~70% overlap is how one of them ends up unwritten — which is exactly what happened to
the workshop project above. `gate-check.sh`, the `brief` obligation and the artifact check all read
the section.

---

Combine Steps 1–4 into a concrete, ordered list. If Phase 2 UI Scaffold is confirmed, it appears
as a block between Phase 1 and the first feature module:

**Folder layout — one subfolder per build-plan phase: `scripts/<phase>/`** (e.g. `scripts/1-domain/`, `scripts/1.5-stylegallery/`, `scripts/3b-core-microflows/`). Within a folder, numeric prefix = apply order; a `done-` filename prefix = passed its gate (see `iterative-build-loop.md` Gate step 5). The plain-named scripts in each phase folder are always "what's left in this phase."

```
### Phase 1 — App Scaffold
  01-app-scaffold.scm            ← module structure, navigation shell, demo users

### Phase 2 — UI Scaffold  (if StyleGallery = Yes)
  design/brand.md                ← brand research (not a script, written before any CSS)
  design/target-ui.md            ← UX pattern inventory
  design/ds.css                  ← token + component CSS
  design/design-system.html      ← annotated showcase
  themesource/stylegallery/web/main.scss   ← SCSS port
  scripts/gallery/00-module.scm
  scripts/gallery/05-demo-data.scm
  scripts/gallery/11-19-*.scm  ← one snippet per component
  scripts/gallery/90-home.scm  ← apply last

### Phase 3 — Feature Modules  (granularity: per-layer | per-page-cluster | per-domain)
  Module: <CommonModuleA>          (dependency order: 1 — no dependencies)
    0N-<module>-roles.scm          ← module role + user role CREATION only (no grants yet)
    0N-<module>-domain.scm         ← entities/enums/assocs + entity access grants at the end
    0N-<module>-demo-users.scm     ← demo users (after user roles exist)

  Module: <FeatureModule>          (dependency order: 2+ — depends on Common)
    0N-<module>-roles.scm          ← module role creation for this module
    0N-<module>-domain.scm         ← entities + entity access grants at the end
    0N-<module>-stub-pages.scm     ← forward-reference stubs, always before...
    0N-<module>-microflows.scm     ← microflows + grant execute at the end
    0N-<module>-pages.scm          ← pages + grant view at the end
    0N-<module>-seed-data.scm      ← idempotent (retrieve-before-create)

  Module: <IntegrationModule>      (dependency order: last — stubbed first)
    0N-<module>-stub-microflows.scm

  ⛔ Anti-pattern: a single 0N-<module>-security.scm at the end containing ALL grants.
     This is how access rights get missed — elements built without grants are silently
     inaccessible and `mendix app check` reports no error. Grants belong in the same script as
     the element they protect.
```

Number sequentially across the whole plan, not per-module — this preserves a single audit trail matching `iterative-build-loop.md`'s "scripts are frozen once executed" rule.

---

## Step 5b: Every new row names the BRD leaves it claims

**Write the `claims` field in the same keystrokes as the row.** You have the BRD open, you just
decided what this script is for, and naming the leaves costs one line. Any later — at gate time,
at ledger time, at review time — and it costs re-reading the BRD to reconstruct a decision you
already made and did not write down.

**The incident (2026-07-29, Order_List / F001).** The row read:

```
4 · f001-04-page-orderlist.scm | page skeleton | filter bar · grid · footer | CLI, SP closed
```

Six BRD requirements vanished behind it — the action bar, row-click navigation, footer
pagination, a mandatory AI panel (BR-07), `ACT_Order_OpenDetail`, and two alternate flows.
`mendix app check` was clean, the page existed, and nobody noticed for days. `coverage-ledger.md` names the
root cause: *"No traceability back to source — no row said which BRD fields it discharged. Loss was
undetectable because there was nothing to check against."*

**The second measurement (2026-08-20).** `claims` was designed as the fix, and `coverage-ledger.md`
consumes it — but nothing ever required an author to write it. A real 12-BRD migration plan
(PROJECT-A, authored 2026-08-06) contains **zero** occurrences of `claims`. There is now no way to know
what that plan dropped without reading twelve BRDs against a built app. A field that is only needed
by a downstream check gets written by nobody; that is why this step sits here, in Step 5, and not in
the ledger skill.

### Format

Directly under each row, a `claims:` block, one pointer per line:

```
5 · 05-orders-pages.scm | Order_List page + supporting microflows
claims:
  /pages/0/buildComposition/gridColumns/* (7)
  /pages/0/buildComposition/filterBar/* (3)
  /pages/0/buildComposition/actionBar/* (2)
  /pages/0/buildComposition/rowClick
  /pages/0/buildComposition/footer
  /pages/0/buildComposition/rightPanel
```

Five rules, the first four from `coverage-ledger.md` §"Expansion rules" — that skill is the authority
on the format and on how the pointers are checked; this step only makes writing them part of
authoring a row:

- A bare pointer claims exactly that leaf.
- A wildcard **must carry a count**: `/a/b/* (N)`. An uncounted wildcard silently absorbs every
  requirement added to the BRD after the plan was written, which is the same failure again.
- Claiming a container is not a claim. Leaves and counted wildcards only.
- Each acceptance criterion gets its own line (`/useCases/0/acceptanceCriteria/2`, `/useCases/0/postconditions/0`), also under
  a wildcard, and a test that names it; a wildcard alone FAILs Stage 5 once the module is built.
- A criterion that says never, only, once, final or per user names its guard on that line: what stops the breach on the
  server, built in this same row, and the one test that tries the breach and is refused.
  `F002/useCases/3/acceptanceCriteria/1 (guard: Orders.ACT_Order_Submit refuses a second submit; refused by: T-14)`. The test makes the first
  attempt (it works), then the second (refused with a message, the data read back unchanged): that proves the guard exists, is called and holds.
  The word is only wording ("a field of only spaces")? `(guard: none, wording)`. Wrong: the page hides the button, and no guard is
  named. Wrong: `(guard: Orders.SUB_Order_CheckOnce)` alone: a flow nobody calls reads just the same. The `acceptance` obligation lists the lines without a guard, and
  those without a planned refusal test; a note, never a verdict.

### Accepted forms

The `claims:` header and the pointer lines under it may be written any of these ways —
`project-bin/_claims.sh` (the single reader, wired into `coverage-preflight.sh`) accepts all five.
Prefer plain; the others exist because real plans use them, most often because an agent copied this
skill's own worked example above, which is itself inside a fence:

- **plain** — `claims:` on its own line, pointers indented underneath, no fence. The form shown
  above and the one to write for a new row.
- **fenced** — a bare ``` ``` ``` fence wraps the whole block and `claims:` is the first line
  inside it. This is what copy-pasting the worked example above produces.
- **fenced-under** — `claims:` on its own line, then a ``` ``` ``` fence opens on the next line
  around the pointers. Older convention, still read.
- **fenced with a language tag** — ```` ```claims ```` opens the fence directly, with no separate
  `claims:` line at all.
- **note** — `claims: (some prose)` — the header line itself carries a parenthetical note;
  pointers still follow indented underneath, same as plain.

Whichever form is used, one pointer per line, and a pointer is either:

- **leading-slash**: `/pages/0/buildComposition/rowClick` (the form used above), or
- **BRD-prefixed, no leading slash**: `F001/domainEntities/Dashboard/attributes/Name` — useful
  when a row claims leaves from more than one BRD and the pointer needs to say which.

A pointer may carry one trailing annotation, always in parentheses:

- a count, digits only — `/a/b/* (7)` — this is the wildcard-count contract above; `expand_claims`
  in `bin/coverage-check.sh` is the sole authority on what a count expands to, unchanged by this.
- or a free-text note — `F005/domainEntities/Account (Administration, not created here)` — kept
  off the pointer and discarded, not treated as a count.

A range, `F001/businessRules/BR001..BR004`, counts as **one** literal pointer — it is not expanded
into four here; `expand_claims` stays the one place that expansion happens.

**Run `bin/plan-render.sh <project>` after editing the row table or a `claims:` block** — it writes ledger Table 1,
a TEST-PLAN stub per use case no test names, and `docs/briefs/<row>.md`. Do not write your own generator.

A leaf that is real but deliberately not built by any row — deferred to a later slice, descoped,
blocked on an open question — is not omitted. It goes in the coverage ledger with a category and a
reason (`coverage-ledger.md` §"Ledger Categories"). Omission is the thing this step exists to stop;
a written "not now, because X" is fine.

### This applies to new rows only

**A row authored from this point forward carries `claims`. A row that already exists does not have
to, and a build plan written before this section existed is not defective, not incomplete, and not
a finding.** Projects whose plans predate the convention — PROJECT-A among them — are in a known,
accepted state. Do not flag them at the operator, do not report their plans as broken, do not open
an improvement-register entry for them, and do not start a backfill unless the user explicitly asks
for one. Retrofitting claims onto a plan whose build is already underway means re-reading every BRD
against a built app, which is expensive, and the value is in the rows still to be written.

If you edit an existing plan to **add** a row, that new row carries `claims`. The rows around it
stay as they are; a plan may legitimately be half-claimed for the rest of its life.

### Nothing blocks on this, except the acceptance criteria

Acceptance criteria not claimed one by one FAIL Stage 5 (`coverage-ledger.md`; `Acceptance claims:` and `Postcondition claims:` in PROJECT.md say who
owes it, an `advisory` needs its reason; `sync-project.sh` writes `advisory` for a plan with no `claims:`). Beyond that, this step adds no gate, no exit code, and no script that refuses. It changes no existing check —
`coverage-ledger.md`'s Stage 4 verdicts are exactly as they were. It is authoring guidance, and at
most an advisory note in chat ("rows 7–9 are new and carry no claims — want me to add them?"). A
surprising new blocker in a shared toolkit gets switched off, and then the guidance is gone too.

---

## Step 6: Role-to-Access Coverage (authored here, one table per module; the brief points to it)

The role-to-access table for each module is authored **in this plan** (its `## Role-to-access table`
section, `ba-agent` supplying the business rules) — the only copy. The module brief points to it and never restates it: x4-lean2 held the same table three times
(plan, row cells, brief), and a drifted copy is a wrong grant. This step is also the
**cross-module completeness roll-up**: every user role's composed module roles have grants on every
element that role needs to reach. Cross-module composition is only visible at the project level.

**Why this matters:** `mendix app check` does not catch missing grants — no error fires for
an ungranted page or microflow. The only runtime signal is a blank screen or an unreachable menu
item. Discovering this at happy-path time means rewriting security scripts. Deciding it here costs
minutes.

**Per-module access table format:**

| Element | Type | Module role(s) | Access level |
|---------|------|----------------|--------------|
| `ModuleB.Overview` | page | `ModuleB.User`, `ModuleB.Admin` | view |
| `ModuleB.ACT_Save` | microflow | `ModuleB.User`, `ModuleB.Admin` | execute |
| `ModuleB.Widget` | entity | `ModuleB.User` | read `*`, write `(Status)` |
| `ModuleB.Widget` | entity | `ModuleB.Admin` | create, delete, read `*`, write `*` |

**A child carries its parent's conditions.** Where a role reads an entity only in some states or only its own records, write that
condition in the Access level cell, and write it again on every entity that shows something of it: its lines, its files, and the
record a line points to. A child without it needs the reason in its cell. *Failure: a contact read inspections "when Approved or
Closed", and `ChecklistQuestion` "of visible answers"; the built rule on the question left the state out, so a contact saw
findings before the approval.* **The condition goes inside the same path**: `[M.A_C/M.A[State = 'Approved']/M.A_User = '[%CurrentUser%]']`.
In a bracket of its own, `[M.A_C/M.A/State = 'Approved'][M.A_C/M.A/M.A_User = …]`, each bracket may be met by a different record: one
approved record of anybody opens it. Once built, `python3 bin/model-impact.py access <app-dir>` lists the rules that lack a condition of the
entity they lead to: a report, it blocks nothing; answer each line with a fix or a reason.

**Roll-up check (here in the build plan):** for each user role, trace its composed module roles
(`(role-matrix 'Module)`, `(security-view)`) and confirm every element that role must reach has a grant in some module's
table. A gap in the roll-up = a silently inaccessible element.

**Source:** BRDs → business roles → which screens/actions each role can reach. If the BRD doesn't
specify, `ba-agent` asks now — not at script time.

**Script placement rule:** grants travel with the element they protect, not to a deferred
end-of-module security script. The `0N-<module>-microflows.scm` script ends with the execute grants for
every microflow it creates. The `0N-<module>-pages.scm` script ends with the view grants (`(allow! 'M.Page 'M.Role)`) for every page
it creates. The `0N-<module>-domain.scm` script ends with entity access grants. A `roles.scm` is used
only for module role and user role *creation* (which must precede all grants) — never for the grants
themselves.

## Step 7: Demo User and Role Mapping

Before any grant script, decide and document:

| Target role | Maps to source role(s) | Notes |
|-------------|------------------------|-------|
| e.g. `HQUser` | e.g. source "Domestic HQ User" | Primary demo/test user |
| e.g. `Admin` | e.g. source "System Administrator" | Used for setup only, never for happy-path testing |

**Rule:** happy-path testing in `iterative-build-loop.md` step 10 always uses the non-admin demo user — decide who that is now, not when you hit the first login screen.

**⛔ Demo user password rules — read before writing any security script:**

- **Never touch MxAdmin.** Every project ships with MxAdmin and password `1` as a standard. Do not wipe it, reset it, or re-create it. Any script that modifies MxAdmin is wrong.
- **Give every demo user one throwaway password.** Pick one value per project that meets the project's password policy (a demo user also needs security above Off, and a 12-character minimum is common — `walking-skeleton.md`). Reuse it for every demo user and never use a real credential. **The plan names the variable `DEMO_PW`, never the value** (`mendixcli-build-loop.md` "Demo passwords"). Wrong: `Demo password: Hq7!Lm2xPz90` (it reached git in three of four unattended builds, upstream #893); `gate-check.sh` Stage 4 notes a literal. Signing in as MxAdmin and switching demo user from inside the app still needs no password.
- **The form that creates a demo user:** load server skill `mendix` (security section). No Mendix CLI form is quoted here on purpose; do not guess it.

## Step 7: Navigation Wiring

Every page generated in the build plan must be wired to a navigation item before the module is considered done. Leaving pages unwired is a silent incompleteness — they exist in the MPR but are unreachable in a running app.

Read the wire points from `design/interaction-model.md` (`interaction-model.md`): each role's home page, each page's nav entry and page parameter. A page that takes a parameter is opened from its callers, never from the menu.

**Required for every module:**

| Page type | Where to wire |
|-----------|---------------|
| Feature/operational pages | Main nav, under the relevant functional group |
| Config/admin pages | `Config` toolbar item |
| StyleGallery home page | `Config` toolbar item (or a dedicated `Style` item if the gallery is a primary dev tool) |
| Utility/support pages | `Config` toolbar item |

**Rule:** `01-app-scaffold.scm` must include the full navigation shell with all expected top-level items and at least a placeholder `Config` item. Later phase scripts add their pages under the correct item — they never leave a page unwired.

**Anti-pattern:** generating pages and deferring navigation wiring to "a later cleanup pass." That pass never happens consistently. Wire at creation time.

### Every page names its prototype route

When the project has a clickable prototype (`design-artifacts.md` Step 3), the page list in the plan carries one more column: the route of the screen the page is built against, copied from the BRD's `pages[].route` (`brd-generation.md`).

| Page | Module | Wire point | Prototype route |
|------|--------|------------|-----------------|
| `Order_Overview` | OrderRegistration | Main nav > Orders | `#/order-list` |
| `Order_NewEdit` | OrderRegistration | opened from `Order_Overview` | `#/order-edit` |

WHY. The build checks find a page's wireframe by name, and page names and wireframe names drift apart as soon as the target model is renamed (in one project every page missed). `PAGE-MAP.tsv` is the fix, and this column is its content: each row becomes one map line, written once here instead of reconstructed page by page during the build.

```
# design/wireframes/PAGE-MAP.tsv, generated from the table above
Order_Overview	../prototype.html#/order-list
Order_NewEdit	../prototype.html#/order-edit
```

A page with no route is either a page no use case reaches (check it against `brd-validation.md` check 8 before planning a script for it) or a page with no prototype screen, which `ui-preflight-pages.md` Step 1 stops on. Decide which now; an empty cell is not a decision.

---

## Handoff to the Build Loop

Once Steps 0–8 are done, the plan is ready for `iterative-build-loop.md` to execute module-by-module. The build loop's Pre-Module Checklist assumes:
- Confirmed marketplace modules are already imported into the `.mpr` (Step 0) — no domain-model script should be the first thing to discover one is missing
- The module's position in the dependency graph is already known (Step 1)
- The 4 standing architecture questions are already answered (Step 2) — no re-litigating mid-build
- The granularity for this module's scripts is already chosen (Step 3)
- Whether each integration is stub or real is already decided (Step 4)
- Script numbers are pre-allocated per the sequence (Step 5), and every newly authored row names the BRD leaves it claims (Step 5b) — pre-existing rows without `claims` are accepted as-is and block nothing
- The role-to-access table is produced for every element in the plan (Step 6) — build-agent reads this table when writing grants; never invents access rights from training data
- The demo user for happy-path testing is already named (Step 7)
- Every page in the plan has a designated navigation wire point (Step 8)

If a build session discovers a gap in the plan (a dependency missed, a question not anticipated), fix the plan document first, then resume the build loop — don't patch it ad hoc in a script comment.

**Any prompt that drives a build from this plan, especially an unattended one, ends on the plan's
final `gate-check.sh <project> 5` row.** It does not end on "all rows built". Reporting DONE while
that row shows PENDING means reporting DONE on Stage 4.

---

## Anti-Patterns This Skill Prevents

- **Bulk script generation from BRDs with no build plan.** Produces a mountain of scripts with no dependency order, no granularity decision, and no way to tell "was this stubbed on purpose or missed."
- **Generating all scripts upfront, even WITH a build plan.** The plan is the checklist; the scripts are drafted per phase, after the previous phase's gate is paste-proven. A phase-3 script written before phase 1 has executed assumes entity names, associations, and widget choices that a single mid-build constraint (a failed form, a redesign) can invalidate — and every stale script then has to be re-audited, which costs more than writing it fresh.
- **Writing a script that references a marketplace module before it's imported.** The dry run can't validate against something that isn't in the project yet, and whoever drafts the script ends up guessing entity/microflow names instead of reading them.
- **Discovering cross-module association ownership mid-script.** Decide which module's script creates each cross-module association upfront — if ownership is unclear mid-script it causes a surprise rewrite.
- **Writing a row now and its `claims` later.** "Later" is a gate, a ledger pass, or a review — by then the BRD has to be re-read to reconstruct what the author already knew. Measured: a 12-BRD plan with zero claims (Step 5b). This applies to rows being written now; an older plan without claims is accepted, not a defect.
- **Deciding role mapping after security scripts are already applied.** Forces a rewrite of every grant.
- **A plan whose only verification rows are mid-phase PROVE checks.** Every row goes green, and
  no module is ever closed: `upstream/project-bin/verify-module.sh`, the LOOK and the Stage 5 gate
  run only when a row names them. Measured: 137 rows DONE and e2e at 62 pass, 0 fail, with the Stage 5 gate
  at 0 of 7 modules (Step 5, closing rows).
- **Treating every CE error as equally investigatable.** Without a scope boundary, "is this stubbed on purpose" and "is this a design gap" look identical.
- **Skipping the StyleGallery decision and building pages bare-Atlas.** First modules look fine; by module 3 the design is inconsistent and a retrofit is needed. The `✋` gate in Step 4b is cheap — the retrofit is not.
- **Building feature pages before Phase 2 UI scaffold.** `ui-preflight-pages.md` Step 3 has nothing to cross-reference; build-agent invents class names or falls back to bare Atlas. Phase 2 must exist before the first real page is built.
