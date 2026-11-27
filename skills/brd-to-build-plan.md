# BRD to Build Plan — Plan Definition Before Scripting
**Applies to:** Mendix CLI 11.16. Migration or requirements-driven build (works from documents/SME input — no legacy source needed).
**Purpose:** Turn validated BRDs + Mendix architecture into a concrete, dependency-ordered build plan — the step between architecture and the first script.
**Upstream:** `conversion-runbook.md` Stages 1–3 (BRD → Mendix rearchitecture)
**Downstream:** `iterative-build-loop.md` (per-module execution against the plan produced here)
**One module, no BRD:** what you need is Step 5 (Script 00, the row schema, the closing rows) and Steps 1-4, 6-7. Step 0, Step 5b, the workflow construct row and the prototype route fire only on their trigger and live in `brd-to-build-plan-detail.md`.

---

## When to Use This Skill

- You have `.mx-brd.json` files (Mendix-rearchitected BRDs) from Stage 3
- You are about to start writing build scripts and need the build order, not just the module list
- You keep discovering architecture questions *mid-build* that should have been settled up front

If you're still deciding module boundaries or naming conventions, that's `conversion-runbook.md` Stage 3 (the boundary decision: one module plus folders by default, user sign-off; `modularize-domain.md` is cut from this fork). This skill assumes those are already decided and turns them into an executable plan.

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
5c. **A test shape per module** — UI + Data always, plus Unit and/or Trace where Step 1's table calls for them, with the reason. Expanded per module in `module-brief.md` → Test plan.
6. The role-to-access table for every element (Step 6) — feeds the per-module brief
7. Demo user / role mapping (Step 7)
8. Navigation wire point for every page (Step 8), and the prototype route it is built against when a prototype exists
9. **A CONFIRMED-decision reconciliation** — every decision marked `CONFIRMED` in `PROJECT.md` from Stages 0–3 mapped to a specific build-plan script, or an explicit `descoped` note with the reason. A confirmed decision with no build disposition is how scoped work silently vanishes (e.g. a CONFIRMED extra navigation profile, wireframe and all, that never got built). The Stage-6 `ba-agent` conformance cross-check re-verifies this against the actual build — but it belongs in the plan first.

10. **A rendered `progress-report.html`** (`architecture/`) — self-contained progress report derived from the markdown: phases, rows, `done-` versus written scripts, built versus proven, stages P to 6, a Project pages folder tree linking every HTML page found on disk (scanned folders: `PAGE_DIRS` in `progress-report.py`), and, when a session log exists, time, tokens and tips. A row whose State disagrees with its scripts is flagged. The markdown stays the source of truth; never edit the page. Write it with `python3 bin/progress-report.py <project-root> --out architecture/progress-report.html`. No Mendix CLI equivalent of the automatic refresh: re-run it at each stage gate and module close. PROJECT.md `Progress report: off | ask | auto` (default `ask`): at a stage gate or module close, `ask` offers once to open it (`--open`), `auto` opens it, `off` writes nothing. Its Tips column shows only actionable patterns, collapsed, calm severity; costs inherent to the toolkit or Mendix CLI (builds, required gates, waiting) are never shown. An older `build-plan.html` is left alone.

Per-module detail (domain summary, UI pointers, validation rules, the access-table slice for that module) is synthesized into a **module brief** — one per module, produced just-in-time — see `module-brief.md`. The build plan is the project-wide order and scope; the brief is the module-level input the `build-agent` reads. This becomes the checklist `iterative-build-loop.md` executes against.

> **⛔ The build plan contains no scripts.** It names every script (`scripts/<row>.scm`), its scope, and
> its order, it never contains the scripts themselves. The scripts for phase N are drafted only after
> phase N−1 has passed its full gate (`bin/mendix-gate.sh check` at 0 errors, the app started, happy-path
> verification). Scripts written upfront are written against a model state that may never exist: one
> failed `apply`, or a widget redesign in an earlier phase invalidates every downstream script silently. **Plan fully, generate
> incrementally.**

---

## Step 0: Import Confirmed Marketplace Dependencies

**Only when `architecture/fit-gap.md` has a confirmed Buy** (a "maybe" row means the Stage 3 gate is not closed: close it there, never here). The import steps, before Step 1 and before any domain-model script: `brd-to-build-plan-detail.md` §Step 0.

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

This mirrors the BRD generation order — if you generated BRDs in dependency order, the build plan inherits that order for free.

**Every module row carries its test shape.** One column, filled in when the row is written — not
deferred to the brief, because by brief time the module is being built and "what does testing mean
here" is being answered by whatever the harness happens to run. UI and Data are always present;
the column exists to record the two *choices* (Unit, Trace) and the one *fact* (does this module
call out?). Vocabulary and rules: `testing-shape.md` §1–2. The brief expands this row into the
named base set and journeys (`module-brief.md` → Test plan); the plan just fixes the shape.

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
- **Project security.** Set the security level to production on day one: `(set-security-level! 'production)`
  (`skills/mendixcli-idioms.md`, security row; server skill `mendix-security`), then `(save!)` last. Demo users on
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
| **Skills** | required reading before authoring this row, from `bin/lib/skill-routing.tsv`. **`none` is a valid value but must be written** — blank is not. The module brief's "Build skills to read first" is the union of this column across the module's rows. |
| State | `built` / `partial` / `not built` / `blocked` |

- **`BRIEF`** — writes no model. *Check the brief for this phase's module exists and covers this
  phase's rows; create it if absent, extend it if thin.* Exactly one per phase, always first.
- **`BUILD`** — writes model. One use case (or one shared foundation: roles, a module's core domain,
  scaffold) — Step 3. The Step cell lists the row's scripts; each script is one entity, one
  microflow group (≤6), or one page section.
  Produces names every document the row writes, shared ones included (pages, navigation,
  after-startup, shared microflows): the parallel ready set excludes overlapping writers.
- **`PROVE`** — headless and mechanical, mid-phase. A `curl`, a view read-back (`(entity-view 'M.E)`, `(page-view 'M.P)`).
  A unit-test PROVE row is a throwing `TEST_` microflow run with `(run-microflow! 'M.TEST_x)`, 1.5 s
  apart: `failed` = fail (`testing-shape.md` §5; the UnitTesting module needs Marketplace credentials);
  a data-shaped assertion is a view read-back, or the Data rung read back in the UI as a second role. A check that suddenly fails after a tool change is surfacing findings it never
  made before: treat those as bugs found, not regressions introduced.
- **`RUN`** — start the app (`(start-app! 'keep-data)`), walk the happy path as a demo user.
- **`HARNESS`** — invoke a named harness or skill (a `tests/lib.js` journey run, `wiring-sweep.md`, …).

**There is no `LOOK` kind, on purpose.** A look at a page is a `HARNESS` row whose Step names the
LOOK pass (`module-review.md` stage 4, as in the module-close row below). Whether the look
happened is never read from this plan: it is recorded by the files a look leaves behind, and
`gate-check.sh` counts those — the `look` obligation (a `ui-review-*.html` naming the module, with
a denominator, `VALID AT` and a `PROOF-OF-LOOK` screenshot per page) and the look-ledger (each page a script built is owed until
a screenshot newer than the build is seen). A `LOOK` row with its own State cell would be a second
record of the same fact that a person can set by hand, so the plan could say "looked at" while the
gate says nobody did. Write the row; read the answer from `gate-check.sh <project> 5`. (Decided
for #68 / #188 item 6.)

`PROVE`/`RUN`/`HARNESS` rows carry **no test content** — only what to run, what counts as a pass,
and what they depend on. Content lives in `testing-shape.md`, the brief's Test plan, and the
harness. This is the *moment*; the shape is Step 1's column and the detail is the brief.

> **RULE: every phase ends in at least one verification row. A phase of only `BUILD` rows is
> malformed — reject it and add the row.**

> **RULE: a mid-phase PROVE row does not close a module. The plan also carries three closing rows,
> and a plan without them is not finished:**
>
> | Row | Kind | Step | Pass = |
> |---|---|---|---|
> | after each module's last phase | `HARNESS` | `bin/mendix-gate.sh build <Module>` (Mendix CLI fork; was verify-module.sh), then LOOK + CONFIRM per `module-review.md` | the module's summary has no FAULT, and the review states `N of N pages reviewed` |
> | after every 2–3 closed modules | `HARNESS` | `process-coherence-pass.md` on that cluster | the cluster's cross-module journey chains |
> | the plan's **last** row | `RUN` | `gate-check.sh <project> 5` | every Stage 5 obligation is discharged or waived with a reason: 0 PENDING |
>
> Denominator: N modules → N close rows, ⌈N/3⌉ or more coherence rows, and exactly one final gate row.
>
> `gate-check.sh <project> 4` counts them. N is the modules under `architecture/modules/<Module>/`
> plus any `## Module brief — <Module>` section; a close row is a step row naming
> `bin/mendix-gate.sh build <Module>`; coherence rows are owed from two modules up; the last step row
> must be `gate-check.sh … 5`. A plan approved before this rule FAILs Stage 4 until the rows are
> added — re-run the gate after any change to this skill, because an approved plan is not
> reopened by anything else.

Why the closing rows and the verification rows are rows (two field builds, measured): `brd-to-build-plan-detail.md`.


### A module carrying a workflow gets a construct row

**Only for a module whose build includes a workflow:** a construct line per diagram construct, a hand-add construct as its own numbered `RUN` row, N constructs = N rows. Read `brd-to-build-plan-detail.md` §"A module carrying a workflow" before writing the phase.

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
project stops; a step is something you do, and the project continues. No Mendix CLI equivalent for the old `exec.sh` advisory that warned when a script wrote to a module with no brief; nothing refuses a write here either, because
the toolkit is usable à la carte and a project that never opted into the pipeline should not have
its writes blocked by a pipeline artifact. Ordering belongs to the document that orders things.

### How big is a brief for a short phase?

**A brief is per module and grows across that module's phases — it is not rewritten per phase.** The
first `BRIEF` row that hits a module creates it; every later one appends the sections its own rows
need. So the size follows the phase, and a two-row phase legitimately adds two or three lines.

What a `BRIEF` row must add is fixed by *what this phase's rows touch*, not by a word count:

| This phase's rows include… | The brief must gain… |
|---|---|
| any element with access rules | those elements' rows in the access table |
| a page or snippet | its wireframe → page mapping, and the screens-per-role entry |
| an entity or attribute | its field-level validation rules |
| an integration call | its error paths — 401 / 404 / 500 / empty |
| anything at all | the union of that phase's `Skills` column, into "Build skills to read first" |

If a phase's rows touch none of those, the row is satisfied by confirming the existing brief already
covers them, and its `State` becomes `built` with a one-line note. **That is a real outcome, not a
skipped step** — the value is in having looked. What is *not* acceptable is a brief that is one
sentence because writing it felt like overhead: if the phase builds pages with no wireframe mapping
and no access rows, the phase is underspecified and the brief is telling you so.

**Single-module projects: merge it.** The brief's sections become sections of the build plan under
a `## Module brief — <Module>` heading. A project-wide
ordering over one module is that module's ordering; two documents at ~70% overlap is how one of
them ends up unwritten — which is exactly what happened to the workshop project above.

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
     inaccessible and `mendix check` reports no error. Grants belong in the same script as
     the element they protect.
```

Number sequentially across the whole plan, not per-module — this preserves a single audit trail matching `iterative-build-loop.md`'s "scripts are frozen once executed" rule.

---

## Step 5b: Every new row names the BRD leaves it claims

**Write the `claims` field in the same keystrokes as the row.** You have the BRD open, you just
decided what this script is for, and naming the leaves costs one line. Any later — at gate time,
at ledger time, at review time — and it costs re-reading the BRD to reconstruct a decision you
already made and did not write down.

With BRDs, every new row carries a `claims:` block. Format (leaf or counted wildcard), the accepted forms, new rows only, nothing blocks on it: `brd-to-build-plan-detail.md` §Step 5b.

---

## Step 6: Role-to-Access Coverage (authored per-module in the brief; rolled up here)

The role-to-access table for each module is authored **in that module's brief** (`module-brief.md`,
business layer, by `ba-agent`) — that is where the `build-agent` reads it. This build-plan step is the
**cross-module completeness roll-up**: it verifies that, across all briefs, every user role's
composed module roles have grants on every element that role needs to reach. Cross-module
composition is only visible at the project level, which is why the roll-up lives here and the
per-module detail lives in the brief.

**Why this matters:** `mendix check` does not catch missing grants — no error fires for
an ungranted page or microflow. The only runtime signal is a blank screen or an unreachable menu
item. Discovering this at happy-path time means rewriting security scripts. Deciding it here costs
minutes.

**Per-module access table format (lives in the brief):**

| Element | Type | Module role(s) | Access level |
|---------|------|----------------|--------------|
| `ModuleB.Overview` | page | `ModuleB.User`, `ModuleB.Admin` | view |
| `ModuleB.ACT_Save` | microflow | `ModuleB.User`, `ModuleB.Admin` | execute |
| `ModuleB.Widget` | entity | `ModuleB.User` | read `*`, write `(Status)` |
| `ModuleB.Widget` | entity | `ModuleB.Admin` | create, delete, read `*`, write `*` |

**Roll-up check (here in the build plan):** for each user role, trace its composed module roles
(`(role-matrix 'Module)`, `(security-view)`) and confirm every element that role must reach has a grant in some module's
brief. A gap in the roll-up = a silently inaccessible element.

**Source:** BRDs → business roles → which screens/actions each role can reach. If the BRD doesn't
specify, `ba-agent` asks now — not at script time.

**Script placement rule:** grants travel with the element they protect, not to a deferred
end-of-module security script. The `0N-<module>-microflows.scm` script ends with the execute grants for
every microflow it creates. The `0N-<module>-pages.scm` script ends with the view grants (`(allow-page! 'M.Page 'M.Role)`) for every page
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

- **Never touch MxAdmin in a row script.** `bin/init-project.sh --blank` sets a generated administrator password (in the committed model, like every app's; a copy in `~/.mendix-mcp/<project>.admin-password`; never printed) and app rule 8 (`mendixcli-app-rules.md`) says it must not be `1`. Do not wipe, reset or re-create MxAdmin; a row that does is wrong. An existing app still on `1`: one decision row to change it, before any shared deployment.
- **Give every demo user one throwaway password.** Pick one value per project that meets the project's password policy (a demo user also needs security above Off, and a 12-character minimum is common — `walking-skeleton.md`). Record it in the build plan, reuse it for every demo user, and never use a real credential. Signing in as MxAdmin and switching demo user from inside the app still needs no password.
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

**Only when the project has a clickable prototype** (`design-artifacts.md` Step 3): the page list carries a Prototype route column, one `design/wireframes/PAGE-MAP.tsv` line per page: `brd-to-build-plan-detail.md`.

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
  no module is ever closed: `bin/mendix-gate.sh build <Module>`, the LOOK, the coherence pass and the Stage 5 gate
  run only when a row names them. Measured: 137 rows DONE and e2e at 62 pass, 0 fail, with the Stage 5 gate
  at 0 of 7 modules (Step 5, closing rows).
- **Treating every CE error as equally investigatable.** Without a scope boundary, "is this stubbed on purpose" and "is this a design gap" look identical.
- **Skipping the StyleGallery decision and building pages bare-Atlas.** First modules look fine; by module 3 the design is inconsistent and a retrofit is needed. The `✋` gate in Step 4b is cheap — the retrofit is not.
- **Building feature pages before Phase 2 UI scaffold.** `ui-preflight-pages.md` Step 3 has nothing to cross-reference; build-agent invents class names or falls back to bare Atlas. Phase 2 must exist before the first real page is built.
