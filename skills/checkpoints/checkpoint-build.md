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
and tested (dry run → `apply` → save → check gate → commit per row; MxBuild, journeys and LOOK
per module with the denominator stated; live checklist in chat throughout), the governing
skills and instruments, and the optional artifacts on offer. The brainstorm below then
starts from a reader who knows where the project stands.

## What to Surface

Pull from all `.mx-brd.json` files and design decisions:
- Full POC scope: modules, entity count, microflow count, page count
- Dependency order already determined by `modularize-domain.md`
- Any deferred items (marked in BRDs as post-POC, flagged in validation)
- Known tech-debt items from enrichment (`mendixNotes` entries)

## What's Next

`brd-to-build-plan.md` turns `.mx-brd.json` + design decisions into a dependency-ordered,
numbered build plan (entities with their access first, which microflows before which pages).
The Stage 5 row scripts follow the build plan strictly — no ad-hoc ordering.

---

## Brainstorm First (before any predefined question)

This checkpoint opens with a **divergent conversation** about build scope. Present the
module/row map from the build plan with rough effort per module, then genuinely discuss:

- Build everything in the plan, or a subset first? What ordering delivers value soonest?
- Anything to add that the plan missed, or to defer/kill now that you see the full list?
- Any constraints the plan should bend around — deadlines, demos, people?

No option lists — iterate until the user says the plan's scope feels right. Then run the
predefined questions below to record it, and quote any Stage-3/4 decisions being reused
(never skip silently — see checkpoint-template.md's skip conditions).

## Predefined Questions

### Q1 — Row script strategy

**When to ask:** Always.

**How to generate options:** Count entities + enumerations, microflows and pages in the build plan. If
one module has more than 5 pages, suggest page rows in batches.

**Hard rule regardless of the answer:** this question decides the *order and drafting unit within a
phase*, never the gate cadence. A row script (`scripts/<row>.scm`) is dry-run, applied, saved and passed
by the check gate before the next row that depends on it; MxBuild, the journeys and the LOOK run at
module close. Scripts for phase N are drafted only after phase N−1 passed its gate — no option below
authorizes writing all scripts upfront. See `brd-to-build-plan.md` ("The build plan contains no scripts").

> "We have [N] entities, [M] microflows, [P] pages to build. Within each phase, how should we order the row scripts?"
> - A) In dependency order — entities with their access, then microflows, then pages *(recommended — default)*
> - B) Feature by feature — one use case from entity to page to journey, then the next; something to click sooner, more forward stubs
> - C) In dependency order, with a stop for your review after the entities and again after the microflows

**Record as:** `PROJECT.md` → `## Decisions` → `Row script strategy:`

---

### Q2 — Who may do what, before the first row

**When to ask:** Always when the app has a login. **Skip if:** the BRDs mark security as Off (a throwaway
demo without roles); record `Security: off (demo)` with the reason.

**Not a question: when security is built.** A script that creates an entity, a microflow or a page sets
its access in the same `apply`, and every module role is mapped to a user role before the module closes
(`security-is-not-a-later-script.md`). Do not offer "security last": it once gave 12 errors and a page
nobody could read.

**How to generate options:** Put the plan's role-to-access table (Step 6) in the message: user roles
across, entities and pages down, and mark each row the BRDs do not settle.

> "These are the [N] user roles and what each may see and change. Is this right?"
> - A) Yes, build it like this *(recommended when no row is marked)*
> - B) Change these rows: [the marked rows, one line each]
> - C) A role is missing, or one is not needed — name it

**Record as:** `PROJECT.md` → `## Decisions` → `Security roles:` (the plan's table stays the one copy of the detail)

---

## Optional artifacts for Stage 5 (the Offer — ask after Q2, before the open question)

> "Before the first script: anything else you want written down?"
> - Demo script — the narrated walk-through a human will give: beats, pages, fixtures on
>   screen, what the audience must see happen *(recommended whenever the open question below
>   names a demo — the build then front-loads what the demo needs)*
> - Test plan, `docs/progress/TEST-PLAN.md` (if not taken at the Stage-4 open) — per module: journeys to prove, fixtures,
>   DB assertions, edge cases
> - Acceptance criteria per module (if not taken at the Stage-4 open) — what "done" means
>   beyond CE-error-free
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
> | Every change (build and feedback) | none (check gate only) | none |
> | Module done | module, modules on only | module |
> | Build complete, and before every later deploy | full | full |
>
> Per change (`Pipeline mode: balanced`, intake Q14): no unit tests; a changed page gets one LOOK
> at 1280 and one run of the journeys that reach it. The full journey set and the 390 + 1280 LOOK run
> at module close. Write `affected` in the first row to run touched tests per change;
> `Pipeline mode: high-quality` runs them per change too.
> `affected` = what the change touched and its callers (`testing-shape.md` §3, the subject set); `module` = every
> proof the plan gives the module, once (`node bin/journeys-run.js --module <M>`); `full` = everything once
> (`--module all`); `none` = skip.
> Build complete = you say the app is ready for UAT or production; I do not declare it alone.
> Say 'run everything' any time.
> Unit tests: only flows you name, written while the logic is fresh (writing is not running), a
> reason each (calculation, money/date, mapping, REST/Java logic, a fixed bug). Default: off.
> Change a cell, name flows, or say 'defaults'."

**Record as:** `PROJECT.md` → `## Test strategy`, the table plus a `Status` column (`CONFIRMED`, or
`ASSUMED` in auto mode); each named flow goes in its module brief as `Unit flows:` (`- ACT_X: reason`). Unit cells are scopes.
No section: these defaults. `Test guard: on` under the table refuses repeated test runs (`testing-shape.md` §3).
Unit is **off** unless `Unit tests default: yes` (absent = no) or a brief lists `Unit flows:`
(`Unit modules:` / `Unit tests: yes` still flip a whole module); the Unit cell is a scope only.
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
  Row script strategy: [dependency order / feature by feature / dependency order with review stops]
  Security roles: [confirmed as in the plan's role-to-access table / changed: … / off (demo): reason]
  Deadline: [date or 'none']
  Priority feature: [name or 'none']
  Optional artifacts: [none for Stage 5 | one "Opt-in artifact <id>: <why>" line per artifact taken]
```
