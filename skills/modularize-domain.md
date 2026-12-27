# Modularize Domain — Deciding Mendix Module Boundaries

**Applies to:** migration | requirements-driven, normal mode, Stage 3; works from documents or SME input, no legacy source needed. (Small-app mode decides its modules in the light plan, `poc-build.md`.)

**Purpose:** Decide *how many* Mendix modules an app should have and *where the boundaries fall*, on their own merits, not by copying the source's structure. Produces a human-facing module-design rationale (HTML) and a sign-off before boundaries are frozen into `.mx-brd.json`.

**Upstream:** `source-triage.md` Step 2 (Business Capability Map) and, for a migration, `migration-pipeline.md` Phase 6: run this skill *inside* Phase 6, before you write the `.mx-brd.json` module assignments. If `source-triage.md` Step 5 flagged a multiple-Mendix-apps question, that gets resolved *before* this skill runs; this skill only decides module boundaries within one app.
**Downstream:** `architecture-blueprint.md` (documents the boundaries you decided here), then `brd-to-build-plan.md` (turns them into build order).
**Companion:** `design-artifacts.md` (the UI/brand half of the architecture phase).

---

## When to Use This Skill

- You have enriched BRDs (`F{NNN}.brd.json`) and are about to assign entities, logic and screens to Mendix modules.
- Someone is about to create a module for each *source* file, service, controller, or BRD. **Stop and run this first.**
- You inherited a module layout and suspect it is over- or under-split.

If boundaries are already decided *and validated against the criteria below*, skip to `architecture-blueprint.md`.

---

## Why This Step Exists

Boundaries go wrong in two directions.

**Too many: mapping source artifacts 1:1 onto Mendix modules.** Source structure reflects how the *old* codebase was organized (controllers, services, screens, BRD count). It says nothing about correct *target* boundaries.

> **Cautionary case (PROJECT-H, an inventory pilot).** Three source BRDs (`item`, `itemAction`, `itemSummary`) became three Mendix modules, one entity each. They were one bounded context: `ItemAction` references `Item`, `ItemSummary` aggregates both. The split forced a **cross-module association**, plus a bespoke cascade microflow to substitute for a delete behaviour the split had broken. Collapsing to a single `Inventory` module (entities grouped, sub-areas as *folders*) deleted both problems. On a 3-entity app the cost was small; the same reflex on a 200-entity app produces dozens of chatty cross-module dependencies that are expensive to unwind.

**Too few: never looking for the boundaries.**

> **Cautionary case.** A 20-entity inspection app with separate establishment, inspection and penalty areas ended as one module, because the rule opened with "start from one module".

The rule: **BRD/file/table count is never the module count. Business capabilities are the candidates; size and users decide.**

---

## Step 1: List the Candidates and Gather What a BRD Cannot Contain

### Start from the business capabilities

Take the capabilities (functional domains) from the triage's Business Capability Map (`source-triage.md` Step 2), or from the requirements when there is no map. **Each capability is a candidate module.** Then, in this order:

1. **Size.** Merge a candidate that is too thin (about one entity, nothing reusable) or always used together with another. Split one past ~15–20 persistent entities.
2. **Users.** For what is left: who works in it? A user group with **its own data and its own process** is a boundary. Two roles on the same data are access rules, not a boundary.

A screen group, a role's home page or a report over another module's data is a sub-feature, not a capability.

### Ask the organizational questions

Module boundaries are an *organizational* decision as much as a technical one. The source and the BRDs cannot tell you these; get them from the user or a domain architect **before** proposing boundaries, per `interview-protocol.md`:

| Input | Question | Why it drives a boundary |
|-------|----------|--------------------------|
| **Team ownership** | Who owns which part? | Separate owners → separate modules. |
| **Reuse intent** | What will be reused in another app? | A capability you plan to lift out earns its own (self-contained) module. |
| **Release cadence** | What must release on its own? | Anything that must ship independently needs its own module. |
| **Security / regulatory segregation** | What must be kept apart? | A distinct access domain (customer-facing vs. back-office, PII-isolated data) earns a boundary. |

If the user can't answer these yet, record `no driver known` in `PROJECT.md`; don't invent one. The candidates from the capabilities still stand: criteria 1 and 5 need no answer from this table. Under `Interview mode: auto`: record per `interview-protocol.md` and go on.

---

## Step 2: Apply the Boundary Criteria

A candidate module **earns its own boundary** only if it clears **at least one** of these:

1. **Bounded context** — a genuinely distinct business capability (Sales vs. Inventory vs. Finance), not a sub-feature of one.
2. **Reuse** — you'd lift it into another app as-is.
3. **Independent lifecycle / ownership** — a different team or release cadence owns it (from Step 1).
4. **Security segregation** — a distinct access domain (from Step 1).
5. **Size** — a single context genuinely exceeds **~15–20 persistent entities** (Mendix's own MPR003 threshold flags >15).

If a candidate clears **none**, it does **not** get its own module.

### Over-split signals (merge these)
- Two entities that are **always used together** sit in different modules → you get a **cross-module association** (module coupling, and delete behaviour you must write by hand).
- A module holds **~1 entity** and nothing reusable.
- A module exists only because the *source* had a matching file/service/BRD.
- You're writing a microflow purely to bridge a boundary you created (e.g. a cascade-delete substitute).

### Under-split signals (split these)
- One module past ~15–20 persistent entities with clearly separable sub-domains. **Staying one module here needs a written reason** in the rationale (Step 4).
- One module mixing a customer-facing access domain with back-office data.
- Distinct teams editing the same module and colliding.

### Indexes
Index every attribute used as a sort item, in an XPath on an entity expected past ~10k rows, or as a published OData key. Lead with the most selective attribute, keep indexes under 3 attributes (max 5), never create two indexes with the same leading attribute, and skip Boolean and enumeration attributes (Recommender MXP003/007/016).

---

## Step 3: The Fallback, One Module + Folders

When the candidates merge into one, or none clears the Step 2 bar (common for small apps), the answer is **one module**, with **folders** for sub-areas (`Items/`, `Transactions/`, `Reporting/`). This is where the steps above can end, never where they start. Folders give the organizational clarity of the source grouping with **none** of the boundary cost:

- entities share one domain model → associations stay intra-module (delete behavior "just works"),
- one security scope, one navigation contribution,
- documents (pages, microflows) still grouped legibly, laid out per `module-folder-convention.md` when they are created.

Reserve folders for pages, microflows and so on; entities all live in the module's single domain model (that co-location is the point: the relationships are visible in one diagram). The same folders serve sub-areas inside each module of a multi-module app.

---

## Step 4: Produce the Module-Design Rationale (HTML) + Get Sign-off

Boundaries are a decision the user must own. Present them for feedback **before** freezing; don't announce them after.

Write `architecture/module-design.html` in the project workspace (small tier: waived, a Decisions row instead, `small-project-tier.md`). It is the human-facing sign-off artifact. For each proposed module, show **not just what, but why**:

- **Module name + one-line mission**, and the capability or capabilities it came from.
- **The business process / user journeys it serves** (which actors, which flows).
- **Users / roles** who touch it (ties to the security-segregation criterion).
- **Closely-tied data** — the entities it owns, with their count, and the associations *within* it (the cohesion argument).
- **Dependencies** — which other modules it may import, and explicitly **why there are no cross-module associations** for tightly-coupled data (or, if there are, the justification and which module owns the association).
- **Which Step 2 criterion earned the boundary** (or "single module — no criterion met, folders used").
- **Rejected alternatives** — e.g. "considered splitting Transactions out; rejected because it shares the Item association." Every capability that did not become a module is listed here with its reason.

Match the project's design system if one exists (`design/design-system.html`): reuse its CSS variables (palette, fonts, radii, light+dark). If it doesn't exist yet (this skill usually runs *before* Stage 3c creates it), use the neutral bootstrap tokens from the `:root` block in `bin/brd-report.sh`, the shared shell every stage HTML starts from. Self-contained single file, no external assets. Keep it a **rationale document**, not a dashboard: cards + prose, one section per module, a dependency summary, and a closing **"Does this match how your teams and processes are actually organized?"** feedback prompt listing the Step 1 inputs so the reviewer can correct any assumption.

**The checkpoint is mandatory:** share the HTML, ask the four Step 1 questions explicitly, **end your turn and wait for confirmation** before writing `.mx-brd.json` boundaries, starting the blueprint or creating any module (`auto`: record and go on). Record the user's answers (and any correction to your proposed split) in `PROJECT.md`, the single decision register (`conversion-runbook.md` §"One decision register"); there is no separate `architecture/open-issues.md`.

---

## Checklist Before Freezing Boundaries

- [ ] N of N capabilities listed as candidates, each one a module, merged or split, with the reason.
- [ ] Step 1 org-context inputs gathered (or `no driver known` recorded).
- [ ] N of N proposed modules clear ≥1 Step 2 criterion, or the design is a single module + folders.
- [ ] No over-split signal present (especially: no cross-module association for always-together entities).
- [ ] No module past ~15–20 persistent entities with separable parts, or its written reason to stay one.
- [ ] `architecture/module-design.html` written, with per-module *rationale* (process, users, tied data, dependencies, criterion); small tier: the Decisions row.
- [ ] HTML shared with the user, four Step 1 questions asked, **confirmation received** (`auto`: recorded).
- [ ] Decision + user answers recorded in `PROJECT.md`.
- [ ] Only then: write `.mx-brd.json` boundaries → hand off to `architecture-blueprint.md`.
