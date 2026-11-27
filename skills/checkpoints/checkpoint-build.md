# CAC-5 — Build Plan Checkpoint

**Fires after:** Design sign-off (design-artifacts.md complete)
**Feeds into:** `brd-to-build-plan.md` + the Stage 5 row scripts (`mendixcli-build-loop.md`)
**Template:** See `checkpoint-template.md` for format rules.

---

## Close out Stage 4 first

This checkpoint fires at the close of Stage 4. Open the message with the generated block —
`bin/gate-check.sh --closeout <project-root> 4` — pasted as-is (`checkpoint-template.md`
→ "Stage close-out and stage open"). It carries the plan, brief and ledger as produced (or
PENDING), every Stage-4 decision, everything still open going into the build, the Stage-4
gate line in plain words, and the Stage-5 open: what the build does and how it is worked
and tested (apply, a `read` preview only when destructive → `(save!)` → check gate → happy path per row; build, gate, prove, LOOK
per module with the denominator stated; live checklist in chat throughout), the governing
skills and instruments, and the optional artifacts on offer. The brainstorm below then
starts from a reader who knows where the project stands.

## What to Surface

Pull from all `.mx-brd.json` files and design decisions:
- Full POC scope: modules, entity count, microflow count, page count
- Dependency order already determined at Stage 3 (module boundaries)
- Any deferred items (marked in BRDs as post-POC, flagged in validation)
- Known tech-debt items from enrichment (`mendixNotes` entries)

## What's Next

`brd-to-build-plan.md` turns `.mx-brd.json` + design decisions into a dependency-ordered,
numbered build plan (which domain rows first, which microflows before which pages).
The Stage 5 row scripts follow the build plan strictly — no ad-hoc ordering.

---

## Brainstorm First (before any predefined question)

This checkpoint opens with a **divergent conversation** about build scope. Present the
module/script map from the build plan with rough effort per module, then genuinely discuss:

- Build everything in the plan, or a subset first? What ordering delivers value soonest?
- Anything to add that the plan missed, or to defer/kill now that you see the full list?
- Any constraints the plan should bend around — deadlines, demos, people?

No option lists — iterate until the user says the plan's scope feels right. Then run the
predefined questions below to record it, and quote any Stage-3/4 decisions being reused
(never skip silently — see checkpoint-template.md's skip conditions).

## Predefined Questions

### Q1 — Row script order by layer

**When to ask:** Always.

**How to generate options:** Count entities + enumerations (domain rows), microflows, pages.
If page count > 5, suggest writing pages in batches.

**Hard rule regardless of the answer:** this question decides the *drafting unit within a phase*,
never the gate cadence. The script for row N (`scripts/<row>.scm`) is drafted only after row N−1
has passed its full gate (`bin/mendix-gate.sh check <row>` on the saved model + happy-path
verification; `bin/mendix-gate.sh build` at module close) — no option below authorizes writing
all scripts upfront. See `brd-to-build-plan.md` ("The build plan contains no script").

> "We have [N] entities, [M] microflows, [P] pages to build. Within each phase, in what order do we write the row scripts?"
> - A) Phase-by-phase in dependency order — draft + apply + gate each row before drafting the next *(recommended — default)*
> - B) Layer by layer with review between — domain rows, gate, then microflows, then pages
> - C) Feature-by-feature — complete one BRD end-to-end before moving to the next

**Record as:** `PROJECT.md` → `## Decisions` → `Row script order:`

---

### Q2 — Security setup timing

**When to ask:** When security level in BRDs is Production or Prototype (not Off/Demo).

**Skip if:** All BRDs have security marked as Demo or Off (POC-only, no role enforcement needed yet).

**How to generate options:** Check which module roles and user roles were defined in BRDs.

> "Security roles are defined for [N] modules. When should we wire up security?"
> - A) With the domain rows — roles and access rules in the same apply as each entity *(recommended — catch issues early; `security-is-not-a-later-script.md`)*
> - B) Last — build everything first, add security as a final step
> - C) Per-feature — add security immediately after each feature's rows are merged

**Record as:** `PROJECT.md` → `## Decisions` → `Security setup timing:`

---

## Optional artifacts for Stage 5 (the Offer — ask after Q2, before the open question)

> "Before the first script: anything else you want written down?"
> - Demo script — the narrated walk-through a human will give: beats, pages, fixtures on
>   screen, what the audience must see happen *(recommended whenever the open question below
>   names a demo — the build then front-loads what the demo needs)*
> - Test plan (if not taken at the Stage-4 open) — per module: journeys to prove, fixtures,
>   data read-backs in the UI, edge cases
> - Acceptance criteria per module (if not taken at the Stage-4 open) — what "done" means
>   beyond a clean check gate
> - Something else — name it

**Record as:** `Opt-in artifact <id>: <why>` lines in `PROJECT.md` (`demo-script`,
`test-plan`, `acceptance-criteria`), or `Optional artifacts: none for Stage 5` as a Stage-4
decision.

**Test strategy (in the same Offer, not a separate question).** Show the defaults; the
developer may change any cell in the same answer:

> "Testing during the build, unless you want otherwise:
>
> | Moment | Unit tests | Journeys |
> |---|---|---|
> | Every change (build and feedback) | none | none |
> | Module done | none | module |
> | Build complete, and before every later deploy | none | full |
>
> Unit tests: No Mendix CLI equivalent (no unit runner, `testing-shape.md`); the column stays `none`.
> Per change (`Pipeline mode: balanced`, intake Q14): a changed page gets one LOOK
> at 1280 and one run of the journeys that reach it. The full journey set and the 390 + 1280 LOOK run
> at module close. Write `affected` in the first row to run touched journeys per change;
> `Pipeline mode: high-quality` runs them per change too.
> `affected` = the journeys of what the change touched and its callers (`testing-shape.md` §3,
> chosen by hand: no script); `module` = the module's own; `full` = everything once; `none` = skip.
> Build complete = you say the app is ready for UAT or production; I do not declare it alone.
> Say 'run everything' any time.
> Change a cell or say 'defaults'."

**Record as:** `PROJECT.md` → `## Test strategy`, the table plus a `Status` column (`CONFIRMED`, or
`ASSUMED` in auto mode). No script reads it (No Mendix CLI equivalent of the affected-tests
selector): the lead reads the table at each moment; no section: these defaults.
At build end ask "full run now?", a confirmation, not a decision.

## Open Question

> "Is there a deadline, a demo milestone, or a specific feature that must be working first?
>
> If yes — name the feature and the date. We'll front-load it in the build plan.
> If no — say 'no deadline' and we'll optimize for dependency order."

**What to do with the answer:**
- If a deadline is given: convert to absolute date, record in `PROJECT.md` under `## Decisions` → `Deadline:`
- If a specific feature is prioritized: move its BRD to top of build order in `brd-to-build-plan.md`, even if it creates a non-ideal dependency order
- If 'no deadline': proceed with pure dependency-ordered build plan

---

## Decision Recording

```
PROJECT.md → ## Decisions:
  Row script order: [phase-by-phase / layer-by-layer / feature-by-feature]
  Security setup timing: [with domain rows / last / per-feature]
  Deadline: [date or 'none']
  Priority feature: [name or 'none']
  Optional artifacts: [none for Stage 5 | one "Opt-in artifact <id>: <why>" line per artifact taken]
```
