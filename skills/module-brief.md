# Module Brief — The build-agent's Single Entry Point Per Module
**Applies to:** Mendix CLI 11.16, any project entering the build loop.

**Purpose:** Collapse the 6+ sources a `build-agent` would otherwise synthesize at build time
(BRDs, wireframes, blueprint, build plan, existing domain model, access table) into **one document
per module** that the agent reads first. The brief is a *synthesis and index* — it points to the
source-of-truth artifacts and synthesizes the per-module decisions that live nowhere else. It is
the fix for improvised synthesis: the moment an agent guesses because the answer wasn't written
down anywhere it could read.

**Upstream:** `brd-to-build-plan.md` (build plan + role-to-access table), `architecture-blueprint.md`
(module boundaries, fit-gap), `design-artifacts.md` (wireframes, design system)
**Downstream:** `iterative-build-loop.md` (the brief is the per-module input its Pre-Module
Checklist requires), `ui-preflight-pages.md` (the brief's UI pointers name the exact wireframe files),
`module-review.md` (the pass that defines "done" for the module this brief opens — see
"Ready-check" below: the brief's own checklist is a *pre-build* gate, not the closing one)

---

## Why This Exists

A rearchitected BRD says *what* a module contains. The build plan says *what order* to build in.
Neither says, in one place: which roles touch this module, which screens each role reaches, what
each field's validation rule is, which wireframe maps to which page, what CRUD each module role
gets. That translation — business requirements → module-level Mendix decisions — is real work, and
until now it had no home. It happened in chat, or it didn't happen and the `build-agent` improvised
it from training data. Every access-rights, wrong-class-name, and bad-binding incident traces to
that missing translation.

The brief gives that translation a durable home, produced by the domain expert (`ba-agent`), read
by the builder (`build-agent`).

---

## Ownership: BA Drives, Pulls Architect

The brief is business-rule-heavy, so **`ba-agent` owns the file** and writes the business layer.
It pulls `architect-agent` for the technical layer. One owner, two contributors:

| Layer | Author | Contents |
|-------|--------|----------|
| **Business** | `ba-agent` (translation mode) | User journeys per role · screens-per-role map · field-level validation rules · edge cases / error paths · the access-table slice for this module · open business questions |
| **Technical** | `architect-agent` (requested by ba-agent) | Entities/attributes/associations for this module (summary + pointer to the model for exact names, read with `(entity-view 'M.E)`) · write route per element · cross-module dependencies · stub-vs-real integrations · arch constraints that apply here |

`ba-agent` in **translation mode** is distinct from its **extraction mode** (Stages P–2, producing
BRDs from source/SME). Translation mode runs at Stage 4 and turns validation-clean BRDs into this
brief. If you have BRDs but no briefs, translation mode was skipped — that is the gap this skill
closes. See `agent-roles.md`.

---

## Synthesis, Not Duplication

The brief **points to** the source of truth and **synthesizes** only the decisions that live
nowhere else. This keeps drift risk low: when a wireframe or the domain model changes, the brief's
pointer still resolves; only the synthesized decisions (which are module-local anyway) need review.

- **Point to** (never copy): wireframe HTML files, blueprint sections, BRD JSONs, the domain
  model (read live, never copied), the numbered build-plan rows and their `scripts/<row>.scm`.
- **Synthesize** (lives only here): the per-module access table, screens-per-role map, field-level
  validation rules, edge cases, the write-route plan per element, open questions.

If you find yourself pasting a wireframe's full widget list or the domain model's full attribute
list into the brief, stop — link it instead and synthesize the *decision* about it.

---

## Location & Timing

- **Location:** `architecture/modules/<ModuleName>/module-brief.md` — one directory per module, holding its brief (and any per-module assets alongside it).
- **Timing — it is a row in the build plan.** Every phase opens with a `BRIEF` row
  (`brd-to-build-plan.md` Step 5), written as a **check-then-create**: *does the brief for this
  phase's module exist and cover this phase's rows? Create it if absent, extend it if thin.* Not
  stockpiled upfront, not produced after the previous module's gate — a brief written against a
  model state that later changes is a brief that lies, and a brief written after the build is a
  transcript rather than an input.
- **It grows; it is not rewritten per phase.** One brief per module, extended by each phase's
  `BRIEF` row with the sections that phase's rows require — access rows for elements with access
  rules, wireframe→page mapping for pages, validation rules for attributes, error paths for
  integration calls, and always the union of that phase's `Skills` column. A short phase therefore
  adds a short increment; see `brd-to-build-plan.md` → "How big is a brief for a short phase?".
- **A step, not a gate.** Do not stockpile all briefs upfront — `gate-check.sh` cannot mechanically
  require them all at Stage 4 for that reason. The ordering guarantee lives in the build plan, where
  it is a numbered row with a `State` cell rather than a rule someone has to have read.
  No Mendix CLI equivalent for the old `exec.sh` advisory that warned when a script wrote to a
  module with no brief: the BRIEF row and `bin/mendixcli-pack.sh` (exit 2 when there is no brief) carry
  that check. À-la-carte use is a supported choice and must not be blocked by a pipeline artifact.
- **Single-module projects: merge the brief into the build plan** under a `## Module brief — <M>`
  heading. Two documents at ~70% overlap is how one goes
  unwritten.

---

## Brief Format

```markdown
# Module Brief — <ModuleName>

- **Dependency order:** <N> (depends on: <ModuleA, ModuleB>)
- **Build status:** not started | in progress | gated
- **Toolkit commit:** <HEAD sha at authoring — for freshness>

## Pointers (source of truth — read these, don't duplicate them)
- Wireframes:   design/wireframes/<file>.html, <file2>.html
- Blueprint:    architecture/blueprint.md#<section>
- BRDs:         analysis/<source>/knowledge-base/F<NNN>.brd.json
- Domain model: read live: `(entity-view 'Module.Entity)`; no domain file is kept
- Build-plan rows: <the numbered rows for this module, with their scripts/<row>.scm>

## Business layer  (ba-agent)
### Roles & journeys
| Role | What they do in this module | Entry screen |
|------|-----------------------------|--------------|

### Screens per role
| Screen (→ wireframe file) | Roles that reach it | Nav wire point |
|---------------------------|---------------------|----------------|

### Access table  (feeds co-located grants — see brd-to-build-plan.md)
| Element | Type | Module role(s) | Access level |
|---------|------|----------------|--------------|

### Field-level validation & edge cases
| Field / action | Rule | Error path |
|----------------|------|-----------|

### Golden-path data effects (what each key action must persist)
| Action | Creates/changes | Associations that MUST be set |
|--------|-----------------|-------------------------------|
| e.g. Scan barcode | new TransportOrder | `TransportOrder_TransportUnit`, `TransportOrder_SourceLocation` |
<!-- A scoped journey that creates an object almost always must link it. An order created with no
     association to the unit/location it's for is a broken golden path even though it "saved" — a real
     WMS incident. List every association the action must set here so the build-agent writes them and
     the review loop can verify them. How an association is set inside a microflow on 11.16: load
     server skill `mendix-microflows`; do not guess the form. Never drop the set. -->

### Open business questions
- [ ] <anything unresolved — build-agent must escalate, not guess>

## Test plan  (ba-agent drafts, confirmed with the user at brief sign-off)

**This section is not optional and may not be left blank.** Without it nothing per module says
what testing this module means, and the answer degrades to "whatever the harness happened to run"
— which is how an end-to-end run executes journeys, DB assertions and a monkey pass, reports them
all, and never looks at a page.

### Declared shape  (vocabulary and rules: `testing-shape.md` §1–2)
| Part | This module | Why |
|------|-------------|-----|
| UI (Playwright) | **always** | — |
| Data (source of truth) | **always** — say which: count delta (UI read-back or assert microflow) \| upstream REST response \| documented n/a + the query proving it | `testing-shape.md` §1: "Data" means check the source of truth, not always query a database |
| Unit (unit test, see `testing-shape.md` §2) | **no** / flows listed | **no** unless a flow has calculation, mapping, date/money logic, a Java action or REST call, or a fixed bug: list those below (`testing-shape.md` §2). Written as throwing `TEST_` flows run with `run-microflow!` (`testing-shape.md` §5). |
| Trace | **yes** when the module calls out (REST, import mapping, external data), else no | count `Call microflow M.F` in `(app-trace 100)` (+1 per step) and `(app-log 'error)`: the only instrument that sees a silent empty import (`testing-shape.md` §1) |

One line and a reason per flow; only these get tests.
```
Unit flows:
- ACT_Order_CalculateTotal: money calculation
```

### Base set — the trigger  (`testing-shape.md` §3)
The named scripts that constitute this module's base logic. **When every script in this list is
done, testing opens.** Scripts added later do not move the goalpost, because the goalpost was
placed before they existed. This list must cover the module's coverage checklist — otherwise two
scripts get declared "base", the suite goes green, and the module isn't built.

- [ ] `<NN-row-id>` (`scripts/<row>.scm`)
- [ ] `<NN-row-id>` (`scripts/<row>.scm`)

### Journeys  (compiled to `journeys/<Module>.journey.json`)
One row per golden path. **The steps come from the Roles & journeys table above and the data
effects come from the Golden-path table above — this is a projection of those two, not a third
hand-authored list.** Step ids are stable and are what the journey JSON keys on.

| Journey id | Persona | Trigger → outcome | Steps (from Roles & journeys) | Data effect asserted (from Golden-path) |
|---|---|---|---|---|
| e.g. `receive-order` | Operator | scans a unit → order exists and is linked | 1 open list · 2 scan · 3 confirm | +1 TransportOrder with both associations set |

Cross-module journeys do **not** live here — a journey that fits in one module is a use case; one
that crosses modules belongs to the process-level artifact (`journey-map.md`) and is exercised by
`process-coherence-pass.md`, not by this brief.

### Interactive elements — the wiring sweep's denominator  (`wiring-sweep.md`)

Journeys walk the golden path. **The bugs are in the affordances no journey walks** — a button
that renders, styles and reads correctly and does nothing when clicked. The sweep enumerates them
mechanically (a Playwright snapshot of each page, as `wiring-sweep.md` describes), so this brief does not list elements; it records the
claim the sweep must be able to make:

> `N of N interactive elements swept across P of P pages in <Module>`

That line is the first line of `.claude/loop/sweep/<Module>/sweep.md`, and a sweep report without
it is **fault**, not pass. Sampling is not sweeping — "clicked the main buttons" discharges
nothing. If some affordance genuinely cannot be exercised (needs a third-party callback, needs
production data), name it here at brief time so the sweep can report it as a known exclusion with
its reason, rather than as a silent shortfall in the denominator.

| Known exclusion | Why it cannot be swept |
|---|---|
| _(usually none — leave empty rather than inventing rows)_ | |

### Pages to LOOK at  (`module-review.md` stage 4)
Derived from the model at review time (`(documents 'Page 'Module)`), **not** listed here — a copy
would go stale the first time a page is added. What this brief owes stage 4 is the *intent* each
screen was built to serve, which the "Screens per role" table above already carries. If a screen
in that table has no wireframe, say so there: it tells the reviewer to use §4d's unaided rubric
rather than wondering whether they missed a file.

## Technical layer  (architect-agent)
### Domain summary (exact names live in the model: `(entity-view 'M.E)`)
- Entities: <names> · key associations: <names>

### Build skills to read first  (every build group, not just Workflow/Agent)
<!-- Populated by matching this module's element types against bin/lib/skill-routing.tsv — ALL of
     its build groups: build/integration, build/pages, build/model, build/workflow, build/agents (use the group names the file actually has).
     Never leave silently empty — say "none detected for this module" explicitly, same stop-sign
     convention as Open business questions.

     WHY THIS IS NOT WORKFLOW/AGENT-ONLY ANY MORE. It was, and integration fell straight through
     the gap. A customer training round, 2026-08-25: the module built a REST-fed filterable DataGrid,
     skill-routing.tsv had rest-integration-first-time-right.md sitting in build/integration, and
     because this field only asked about Workflow and Agent decisions nothing ever named it. All
     15 import-mapping calls shipped with a keyword omitted (silent EMPTY, clean at every check) and
     all 4 wrapper associations pointed child->parent. A day of debugging for two rules that were
     written down three days earlier.

     This is a ROLL-UP, not a second authoring pass: it is the union of the Skills field on this
     module's build-plan rows (brd-to-build-plan.md "Row schema"). Author at row level, collect
     here. 77 of 101 skills are ondemand — a project only ever meets the ones something names. -->
- <e.g. "This module builds a native Workflow → read skills/workflow-structure-rules.md and
  load server skill `mendix-workflows` before writing the row's script.">
- <e.g. "This module calls an AI agent (see architecture/blueprint.md Step 3c) — no toolkit skill
  exists yet for this pattern. Escalate to ba-agent/architect-agent before scripting; the first
  real build here should produce one.">

### Write-route plan
<!-- No Mendix CLI equivalent for the old CLI-versus-Studio-Pro choice: every element goes through
     `apply`. List only an element that cannot be written by a Lisp form, and say who does it. -->
| Element | Apply (Lisp) / by hand | Why |
|---------|--------------------------|-----|

### Document folder plan  (layout: module-folder-convention.md — feature group, then type)
<!-- Type folders: Pages | Microflows (nanoflows too) | Services | Resources, plus
     module-level Common/. module-folder-convention.md carries the per-type table, incl.
     how each type is placed. -->
- **Feature groups:** <RouteDefinition, Sequencing, Assignment> · plus `Common/` if module-wide docs exist

| Document | Folder |
|----------|--------|
| e.g. Route_Overview | `RouteDefinition/Pages` |
| e.g. ACT_Route_Save | `RouteDefinition/Microflows` |
| e.g. SUB_Route_Publish | `RouteDefinition/Services` |
| e.g. RouteStatus (enum) | `RouteDefinition/Resources` |
<!-- Naming the feature groups is an ARCHITECTURE call, which is why it lives here and not in the
     build-agent. An agent improvising a group per script is how one module ends up with three
     schemes. One row per document to be built in this phase; the build-agent copies the path into
     the create call's folder and never invents one. A document with no row and no derivable feature
     (module-folder-convention.md, "Deciding the path") is escalated, NOT swept into Common/. -->

### Build steps  (one row per dispatch, i.e. per script — `bin/mendixcli-pack.sh <Module> <Step>` turns a row into the helper's pack)
| Step | Builds | Reads | Example | Slice |
|------|--------|-------|---------|-------|
| e.g. 5.1 | Sales.ACT_Order_ApproveAll | Sales.Order, Sales.Order_Customer, Sales.ENUM_OrderStatus | Sales.ACT_Order_Approve | 02-approvals |
<!-- A step is one dispatch, NOT one build-plan row. The build plan sizes rows by use case
     (brd-to-build-plan.md Step 3); one use-case row lists several steps here. Do not size
     the build plan from this table.
     Names only, comma-separated, fully qualified — the model describes them, this table never
     does. Builds: the documents this step creates or changes (each needs a folder-plan row).
     Reads: every existing element the step touches — entities, associations, enums, called
     microflows; the pack reads each one live (`entity-view`, `microflow-view`), so a wrong name fails loudly at dispatch
     instead of inside the helper's script. Example: the app's own closest document to copy
     (same kind of flow, same security pattern) — in the 2026-10-01 A/B the microflow
     cookbook skill added no quality; the app's own example already carried the patterns. Slice: the brain slice whose requirements this step builds, or "—". No Mendix CLI equivalent for `mxcli brain`: take the slice from the BRD or the build-plan row.

     WHY (2026-10-01 A/B, 3 helper runs with a pack vs 3 without, same brief, same task):
     without a pack the helper assembles its own context — read one entity, read the BRD,
     hunt for an example — and each lookup re-sends the whole conversation. With the pack:
     ~40% fewer tool calls and ~40% less time; tokens ~9% lower, within run-to-run noise, so
     not proven. 0 new errors and the right folder with and without a pack. The saving is the lookups; the rest is the agent's fixed start-up. -->


### Cross-module dependencies & integrations
- Depends on: <ModuleX.Entity via assoc> · Integrations: <stub | real>

### Arch constraints that apply here
- <module boundary rules, security scoping, etc.>

## Ready-check  (all must be true before build-agent reads this)
- [ ] Every screen has a wireframe file that exists
- [ ] Access table covers every page, microflow, and entity to be built
- [ ] No open business question blocks the elements in this build phase
- [ ] Write route stated for every element that no Lisp form writes
- [ ] Folder plan names the module's feature groups and covers every document to be built
- [ ] Build steps has a row for every document to be built in this phase, and
      `bin/mendixcli-pack.sh <Module> <Step>` exits 0 for each (exit 1 = a Reads name is wrong;
      exit 3 = packs switched off in PROJECT.md, so this half of the item is skipped)
- [ ] Test plan complete: shape declared, base set named and covering the coverage checklist, at least one journey with its data effect
- [ ] Build skills to read first is filled in — or explicitly says "none detected" — for every
      build group this module touches (integration, pages, model, workflow, agents), not just
      Workflow/Agent-wiring. It must agree with the union of the Skills field on this module's
      build-plan rows
```

**This Ready-check gates the start of the build, not the end of it.** This brief's job is
finished once `build-agent` has enough to build without guessing. **The module is not "done" when
this checklist is satisfied** — it is done when `module-review.md`'s five-stage pass (build, gate,
prove, LOOK, confirm) closes clean against what this brief specified. A `module-review.md` finding
that traces back to a gap in this brief (an access table row that was wrong, a screen the wireframe
never covered) is fed back here, not silently fixed in the model with the brief left stale.

---

## How the build-agent Uses It

1. **Step 1 of every build task:** read the module brief. It replaces "read the task spec and hunt
   for context" — the brief *is* the context, pre-synthesized.
   **Dispatching a helper?** Run `bin/mendixcli-pack.sh <Module> <Step> --out
   <pack-dir>/<Module>-<Step>.md` and hand it the path: the step's Build steps row, the brain
   brief, live views of every Reads element, the example and the folder, in one file.
2. **Gap escalation, not guessing:** if a business rule the agent needs is missing or an open
   question is unresolved, the agent surfaces the specific question to `ba-agent` (which updates the
   brief) — it never fills the gap from training data. This is why the brief has an explicit "open
   business questions" section: an unchecked box is a stop sign, not a suggestion.
3. **Not every session needs `ba-agent` live:** a complete brief means the `build-agent` reads and
   goes. `ba-agent` is the escalation path for gaps found at script time, not a standing
   participant on every script. Domain/security/nav scripts rarely escalate; business-logic
   microflows and conditional-visibility pages are where gaps surface.
4. **No model write?** The brief still applies: the main session reads it directly before MCP
   `read`/`apply` work. If there is no build at all (analysis, config, investigation), the brief isn't relevant.

---

## Anti-Patterns This Skill Prevents

| Anti-pattern | What goes wrong |
|---|---|
| build-agent synthesizing 6 sources at build time | Improvised access rights, invented class names, wrong bindings — every incident logged to date |
| BA agent stops at BRDs ("the spec exists, my job is done") | Translation mode never runs; the brief is never produced; the builder inherits the translation and guesses |
| Copying wireframe/domain content into the brief | Duplication → drift when the original changes; the brief must point and synthesize, not copy |
| Stockpiling all module briefs at Stage 4 | Briefs written against a model state that changes in Phase 1 → they lie; produce just-in-time |
| build-agent guessing past an open question | The unchecked question box is a stop sign; escalate to ba-agent, which updates the brief |
| Brief with an incomplete access table | Silently inaccessible pages/microflows — `mendix check` reports no error for a missing grant |
