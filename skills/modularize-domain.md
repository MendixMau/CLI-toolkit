# Modularize Domain: how many modules, and where the lines go

**Applies to:** migration | requirements-driven, normal mode, Stage 3. (Small-app mode decides its modules in the light plan, `poc-build.md`.)

**Purpose:** Decide the module boundaries of one Mendix app on their own merits, before the blueprint and the build plan. Several apps or one is a separate, earlier question (`source-triage.md`).

**The rule: start from one module with folders. A second module has to earn its place.** Every module costs a domain model, a role mapping, a brief, a close and its journeys. The number of BRDs, tables or source files is never the module count.

> **The failure this prevents.** Three source BRDs (`item`, `itemAction`, `itemSummary`) became three modules with one entity each. They were one subject: the split forced cross-module associations and a hand-written cascade delete. One `Inventory` module with folders removed both.

## Step 1: Ask what the sources cannot tell you

Four questions, asked per `interview-protocol.md`: who owns which part (team), what will be reused in another app, what must release on its own, what must be kept apart for security or regulation. The user does not know: record `no driver known` in `PROJECT.md`; do not invent a driver. Under `Interview mode: auto`: record per `interview-protocol.md`.

## Step 2: The five criteria

A candidate gets its own module only when it clears at least one:

1. **Bounded context**: a distinct business capability (Sales, Inventory), not a sub-feature of one. A screen group, a role's home page or a report over another module's data is a sub-feature.
2. **Reuse**: you would lift it into another app as it is.
3. **Own lifecycle or owner**: another team or release rhythm (Step 1).
4. **Security segregation**: a separate access domain, such as customer-facing next to back-office (Step 1). Two roles on the same data are access rules, not a boundary.
5. **Size**: one context holds more than about 15 to 20 persistent entities.

**Over-split: merge when**
- two entities that are always used together sit in different modules;
- a module holds about one entity and nothing reusable;
- a module exists only because the source had a matching file, service or BRD;
- a microflow exists only to bridge a boundary you drew.

**Under-split: split when**
- one module is past about 15 to 20 persistent entities with separable parts;
- one module mixes a customer-facing access domain with back-office data;
- separate teams keep colliding in it.

## Step 3: Otherwise, one module plus folders

No criterion cleared means a folder in an existing module, laid out per `module-folder-convention.md`. Associations and delete behaviour stay inside one domain model.

## Step 4: Record it and get it confirmed

Write `architecture/module-design.html` (small tier: waived, a Decisions row instead, `small-project-tier.md`): per module its name and one-line mission, the roles and journeys it serves, the entities it owns, the modules it depends on, **the number of the criterion it cleared**, and the split you rejected with the reason. **Ask for confirmation now, end your turn and wait**, before `.mx-brd.json`, the blueprint or any new module (`auto`: record and go on). Record the answer in `PROJECT.md`.

**Done when** N of N modules name a criterion (or the design is the one default module), no over-split signal is left without a written reason, and the decision is in `PROJECT.md`. Next: `architecture-blueprint.md`.
