# Module Brief — What Only This Module's Build Needs, Written When It Starts
**Applies to:** Mendix CLI 11.16, any project entering the build loop.

**Purpose:** One short document per module (target ≤ ~800 words) holding the decisions **no other
document has**: field validation and edge cases, golden-path data effects, open questions, the
folder plan and the build steps. Everything else the builder needs already lives somewhere a script
or gate reads — the brief points there and never restates it. A brief that copies the access table,
the screen list and the journeys is three documents at once: in 9 of 12 field builds the briefs
outweighed the whole build plan (up to 9x), while the part that mattered was a few hundred words.

**Upstream:** `brd-to-build-plan.md` (rows, Skills column, test shape, the role-to-access table),
`interaction-model.md` (screens per role), `journey-proof.md` (`docs/progress/TEST-PLAN.md`)
**Downstream:** the build loop (`mendixcli-build-loop.md` "Before a module's first row"),
`ui-preflight-pages.md`, `module-review.md` (the closing pass — the Ready-check below is a
*pre-build* gate, not the closing one)

---

## Where it lives, when it is written

- **Written when the module's build starts**, by the `BRIEF` row that opens the module's phase
  (`brd-to-build-plan.md` → "The first row of every phase is a `BRIEF` row"): check-then-create,
  extended by each later phase of the same module. Not stockpiled at Stage 4: a brief written
  against a model state that later changes is a brief that lies. Stage 4 owes only the brief of the
  module the plan's **first** `BRIEF` row names (`gate-check.sh` `stage4_briefs_missing`); every
  other module owes its brief **before its first model row** (`obligations.tsv` row `brief`: row
  scripts that wrote a module with no brief = FAULT "BUILT WITHOUT A BRIEF").
- **Multi-module:** `architecture/modules/<Module>/module-brief.md`.
- **One module, two with a lookup module, or `Size tier: small`:** a `## Module brief — <Module>`
  section of `architecture/build-plan.md`, same sections one heading level down. The gate, the
  obligation and the artifact check all accept it. Small-app plan rows are already the build steps:
  that section then says "Build steps: the plan's rows NN–MM".
- **Owner:** `ba-agent` (validation, data effects, questions); it pulls `architect-agent` for the
  folder plan and build steps. Read by the lead and every build helper before the module's rows.

## Point, never copy

| Need | Lives in — the brief carries only the pointer |
|---|---|
| Who may do what (entities, microflows, pages per module role) | the plan's role-to-access table (`brd-to-build-plan.md` Step 6) |
| Screens per role, entry screen, page parameter, data source | `design/interaction-model.md` rows; wireframes `design/wireframes/*.html` |
| Journeys, positive controls, test ids per module | `docs/progress/TEST-PLAN.md` rows whose `Module` column names this module |
| Test shape (Unit / Trace) and the base set | the plan's per-module test-shape column (`testing-shape.md` §1–3) |
| Skills to read before a row | the `Skills` cell of each of the module's plan rows |
| Entities, attributes, associations | the model, read live: `(entity-view 'M.E)` |
| Interactive-element denominator | `wiring-sweep.md` (`N of N … swept`), derived at review time |

A missing pointer target is a gap in *that* document — fix it there, never fill it in the brief.

## Brief format

```markdown
# Module Brief — <ModuleName>

- **Dependency order:** <N> (depends on: <ModuleA, ModuleB>) · **Build status:** not started | in progress | gated
- **Pointers:** BRD <F00N file> · plan rows <NN–MM> · access: plan Step 6 table · screens:
  design/interaction-model.md (<role homes>) · tests: TEST-PLAN.md <T-ids for this module>
- **Write route:** none — every element goes through `apply` | <element: by hand, who, why>

## Field-level validation & edge cases
| Field / action | Rule (BRD R-nn where it exists) | Error path the user sees |
|----------------|------|-----------|
| e.g. AssetTag | required, ≤ 20, unique | message on AssetTag, nothing saved |
<!-- Refine the BRD to the field and error-path level. Every integration call gets its 401 / 404 /
     500 / empty rows. An affordance the wiring sweep cannot exercise (third-party callback,
     production-only data) is named here with its reason, so the sweep reports it as a known exclusion. -->

## Golden-path data effects (what each key action must persist)
| Action | Creates/changes | Associations that MUST be set |
|--------|-----------------|-------------------------------|
| e.g. Scan barcode | new TransportOrder | `TransportOrder_TransportUnit`, `TransportOrder_SourceLocation` |
<!-- A scoped journey that creates an object almost always must link it. An order created with no
     association to the unit/location it's for is a broken golden path even though it "saved" — a real
     WMS incident. List every association the action must set here so the build-agent writes them and
     the review loop can verify them. How an association is set inside a microflow on 11.16: load
     server skill `mendix-microflows`; do not guess the form. Never drop the set. -->

## Open business questions
- [ ] <anything unresolved — the builder escalates, never guesses; "none" written out, never blank>

## Document folder plan  (layout: module-folder-convention.md — feature group, then type)
- **Feature groups:** <RouteDefinition, Sequencing> · plus `Common/` if module-wide docs exist

| Document | Folder |
|----------|--------|
| e.g. ACT_Route_Save | `RouteDefinition/Microflows` |
<!-- Naming the feature groups is an ARCHITECTURE call. One row per document this phase builds; the
     helper copies the path into the create call and never invents one. A document with no row is
     escalated, NOT swept into Common/. -->

## Build steps  (one row per dispatch — the lead pastes the row and the views of its Reads into the helper prompt)
| Step | Builds | Reads | Example | Slice |
|------|--------|-------|---------|-------|
| e.g. 5.1 | Sales.ACT_Order_ApproveAll | Sales.Order, Sales.Order_Customer, Sales.ENUM_OrderStatus | Sales.ACT_Order_Approve | 02-approvals |
<!-- A step is one dispatch, NOT one plan row; do not size the plan from this table. Names only,
     fully qualified. Reads: every existing element the step touches — the lead reads each live
     (`entity-view`, `microflow-view`), so a wrong name fails at dispatch, not inside the helper.
     Example: the app's own closest document to copy. Slice: the BRD use case or plan row, or "—".
     WHY (2026-10-01 A/B): handing the helper the views up front cut ~40% of its tool calls. -->

## Ready-check  (all must be true before the module's first model row)
- [ ] Every pointer resolves: the plan's access table has a row for every element this phase
      builds, every screen this phase builds has an interaction-model row, and TEST-PLAN.md has at
      least one row whose Module column names this module
- [ ] Every attribute and action this phase builds has a validation row, and every integration call
      its error-path rows
- [ ] Every create/change action this phase builds has a golden-path row naming its associations
- [ ] No open business question blocks the elements in this build phase
- [ ] Write route stated for every element no Lisp form writes (usually "none: every element goes
      through `apply`")
- [ ] Folder plan names the module's feature groups and covers every document to be built
- [ ] Build steps has a row for every document to be built in this phase, and every Reads
      name resolves in one `mcp__mendix__read` of its view
```

**This Ready-check gates the start of the build, not the end of it.** The module is done when
`module-review.md`'s pass closes clean. A review finding that traces back to a gap here (a missing
validation row, an unset association) is fed back into the brief, not fixed silently in the model.

## How the build uses it

1. **Before every row of the module:** read the brief; for a helper, paste the step's Build steps
   row, live views of its Reads, the example and the folder.
2. **An unchecked open question is a stop sign**, not a suggestion: surface the specific question
   to `ba-agent`, which updates the brief. Never fill a gap from training data.
3. **Brief and plan disagree** (a grant, a row): the plan wins for order and access, the brief for
   validation and data effects; fix the other one in the same commit.

| Anti-pattern | What goes wrong |
|---|---|
| Copying the access table, screens or journeys into the brief | Copies drift: x4-lean2 held the access table three times |
| Writing every module's brief at Stage 4 | Briefs written against a model state that changes in Phase 1 → they lie |
| Building a module with no brief | The modules without one held the QA's worst findings (no four-eyes, operators writing status) |
| Guessing past an open question | The unchecked box is a stop sign; escalate |
