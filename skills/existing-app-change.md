# Change an existing app — add to or alter a Mendix app you already have

**Applies to:** a live Mendix app, built by people or by an earlier project, usually with no BRDs, architecture or wireframes
on file. Register line: `Entry mode: Change an existing app`.
**Requires:** the app's `.mpr` in git, the Mendix CLI, a runnable local start. Open it per `mendixcli-existing-app.md` first
(version, read-only storage, the one-way upgrade save). **The app keeps its Mendix version.**
**Purpose:** the knowledge comes from **the model itself**, and Stages 2-4 run over **the change**, not over the application.

## When to use this guide

"Add click-and-collect to our webshop." "The approval needs a second approver above 250." "Replace the CSV export with an ERP
integration." "Restructure this module": that is a change like any other.

| You want | Go to |
|---|---|
| To understand, audit or test the app, no change planned | `existing-app-assurance.md` |
| To rebuild a non-Mendix system on Mendix, or a new app | `conversion-runbook.md` → Entry Modes |
| A one-line fix nobody would open a ticket for | Just do it, with the check gate after it |

If the work turns out to be most of the app, that is a new project: say so and ask.

## Ground rules

1. **The regression net comes first.** Other modes check the result against a specification. Here the app is its own
   specification and nobody wrote it down. Before the first write, prove what it does today, at least in the modules the
   change touches: `existing-app-assurance.md` Track B. Without it a bug you made and behaviour that was always there look the same.
2. **The change is the unit of work, not the app.** Every count says which one it means. Wrong: "coverage 12 of 12". Right:
   "12 of 12 requirements of the click-and-collect change; the other 14 modules are not claimed".
3. **The model is ground truth.** Not a screen, not the person who thinks they remember (`query-the-model.md`).
4. **Write the as-is before the to-be.** For each thing you change: what it does now, what it should do. After the change the
   as-is survives only in the git history of an `.mpr`, which nobody reads.

## Size decides how much runs

| Size (`change-intake.md`) | What it owes |
|---|---|
| **S**: one module, no new entity, role, integration or module | CR row, baseline, the touched list in `triage.md`, a proof that is red first, gates. Waive Stages 1-4 with this reason |
| **M**: several artifacts or modules | S plus a BRD (as-is, to-be) and a build-plan row per step. Waive Stage 3 when there is no new module, integration, role model or domain change |
| **L**: a new feature or module, or it contradicts a `CONFIRMED` row | every stage below, over the change |

`bin/gate-check.sh <project> --waive 3 --reason "CR-04 (M): no new module, integration or domain change; screens follow the
app's own styling"`. The user agrees to it: a waiver is a decision. **It covers the project, not the round:** when a later round
needs that stage, delete the line in `PROJECT.md`. *Failure this prevents: round 1 waives design for a grid column, round 3
adds a module and no gate asks for its architecture.*

## Map the app first, before anyone names a scope

At kickoff most people know the change vaguely or not at all, and a scope named before anyone saw the app is a guess. Intake Q4
may say `Unverified — how to verify: named when the change request arrives (Stage 0b)`.

**Stage 0a: the map. Do not ask, run it.** It only reads and takes seconds (0.9.0-beta, 39 entities, 38 pages, 144
microflows: 11 s for the first call, about 0.1 s for each later one). **Start with `bin/app-map.sh <project>`** (no server needed): modules with
their counts, who depends on whom, tangles, and what it could not read, in `analysis/app-map.html`. Exit 3 means a part is missing: name it.
The rest through `mcp__mendix__read`, or `python3 bin/mcp-call.py read '<form>'`:

| Question | Form |
|---|---|
| Can it be written, and by which engine? | `(storage)` then `(save-plan)` |
| What is in it, and what stands out? | the map; then `(review-view 'M)` per own module |
| How do the modules hang together? | the map, read with `module-dependencies.md`; `(architecture-view)` |
| Who may do what, and from where? | `(security-view)`, `(access-view 'M)`, `(navigation-view)`, `(posture-view)` |
| What does the CLI already complain about? | `mkdir -p docs/baseline`, then `mendix app check <mpr> --best-practice --info -w --write-baseline docs/baseline/check.txt` **Exit 1 = findings: read the `N errors` in its summary line. Write each error in the map first; the baseline hides them, and the next `--baseline` run says "No errors" (seen with 2).** Exit 3, 4 or 9 (no folder) is a real failure |

Write what it means into `architecture/app-dossier.md`: version, modules with their entity, page and microflow counts (copy them from
the map), dependencies and tangles, roles, published and consumed services, scheduled events, the top findings each with the form that showed it. No script
writes this page; its layout, its verdicts and how to refresh it without losing a decision: `app-analysis.md`. The gate reads it as a map only when it holds a count ("38 pages", or a number in a table). Compare the counts with what the user said: "about twenty modules" against 6 is a talk for now, not for Stage 4.

**Then ask what to do with the top findings:** fix as part of this work, log for later, or accept with a reason. Record it in
`PROJECT.md` and behind the finding's id in the dossier. A cycle through most of the app's modules, or a commit in a loop inside its main flow, is in nobody's request and
decides how risky every change there is.

**Then it may park.** Mapped, with no change yet, is a normal state: gate-check reports Stage 0 and 1 `PENDING`, waiting on the
change. If no change is ever wanted, the mode was wrong: `existing-app-assurance.md`.

**Stage 0b: when the change arrives, ask** (1) what do you want to work on, in your own words; (2) are there input documents
(`sources/`; "none" is a fine answer); (3) this is what it touches, is that right (below); (4) of what we touch, what must stay
exactly as it is? Default: nothing beyond the ask changes. Then log the CR row.

## What the change touches

The requester knows what they want, not what it hits. Work outward from the entities, pages and flows of the change:

1. `(impact 'M.Entity.Attribute 1)` names the documents one step away; raise the number for the next ring. `(usages 'M.X)` lists the uses.
2. `(pages-showing 'M.Entity)`: every page on it. `(entity-view 'M.Entity)`: associations, and so entities in modules nobody mentioned.
3. Flows that write the entity: `(usages 'M.Entity)` shows a `CreateObjectAction` per flow that creates one, `(usages 'M.Entity.Attribute)` a
   `MemberChange` per step that sets it. Deletes are not in either: read the flows `(impact 'M.Entity 1)` names. A validation change lands in all of them, not only the one behind the screen you were shown.
4. `(module-edges …)`, `(module-cycles)`: a module in a cycle brings the whole cycle.
5. Services: `(integration-documents 'M)` lists those of a module, `(service-view 'M.Service)` shows one. A changed entity behind a published service is a contract change, and its consumer is not in this
   `.mpr`. Ask who consumes it.

`page-view` leaves out custom-content columns, and a green check says nothing about what a user sees: **open the page in the
running app before you scope it.** *Failure (dry run): the first change picked was "show the rating"; the column already existed.*

Write the list into `triage.md` under `## What this change touches`, plus `## Must stay as it is`, and get the sign-off on it. From that heading
on Stage 0 no longer parks: a missing sign-off is a FAIL.

## What runs, stage by stage

| Stage | Runs? | In this mode |
|---|---|---|
| **P** | light | `bin/init-project.sh <root>` without `--blank`: the app stays as it is. `bin/kickoff.sh <root> --mode change`. Propose intake answers from the model; the user confirms |
| **0** | always | 0a the map, 0b the change. The extraction rows of `triage.md` are N/A: no source to extract. Closes with CAC-1 |
| **1** | Path D | **Path D is the live model**: the forms above, over the change and what it touches, with counts. A person tells you *why* it is so; the model cannot. CAC-1b: what of the app is out of this change |
| **2** | the change | One BRD per capability being changed, with as-is and to-be. Say how many capabilities have none, and why. CAC-2, CAC-3 |
| **3** | conditional | In full for a new module, integration, role model or domain change. Else waived. Never redraw the module boundaries of an app that has them; its own styling is the design system; wireframes only for screens that change. CAC-4 on those |
| **4** | the change | `brd-to-build-plan.md`. An entity that is live holds data: a new required attribute, a changed type or a deleted attribute needs its data step in the plan. CAC-5 |
| **5-6** | yes | `mendixcli-build-loop.md`, plus the regression rule below |
| **7** | no | No cutover: the app is live and stays live. The gate reports it not owed |

**Stage 6 is per release; an S or M change closes on its CR row, its red/green proof and the baseline.** CAC-n are the checkpoints in
`skills/checkpoints/`; a waived stage skips its own.

The marks that read the whole of a new app are not owed here: walking skeleton, design-reaches-app, workflow count, the look at the
sign-in page. A change that adds or alters a workflow still does the count, for that workflow (`workflow-structure-rules.md` §12); **the gate will not ask
for it in this mode**, so put it in the CR row.

## Build one change

1. **Baseline green, or its reds written down.** `bin/mendix-gate.sh check`, `bin/mendix-gate.sh test` or `bin/warm-app.sh test`,
   the Track B journeys. Record the start used and the data loaded, and use the same for the re-run. *Failure (dry run): 1 of 5
   testflows was red on the untouched app under one start and green under the other, which had demo data.*
2. **The new proof is red on the unchanged app.** A journey for the change that passes before it proves nothing.
3. **One row, one script:** `scripts/<row>.scm`, `bin/row.sh dry <row>`, then `apply` (`ROUTING-MENDIXCLI.md`, "Per row"). Copy the form
   of the neighbour you extend. No restyling, renaming or re-layout of what you did not come for.
4. **Gates:** check (0 errors), then no new finding against the baseline:
   `mendix app check <mpr> --best-practice --info -w --baseline docs/baseline/check.txt`.
5. **Proof green, baseline still green**, and look at the changed page before and after. Then `bin/mendix-gate.sh build`.
6. **Review** M and L changes: `change-review.md`.
7. Commit with `CR-NN` in the message.

**Every gate from Stage 5 on is also a regression gate.** It asks "did we build it" and "does everything it did yesterday still
work". Green on the new work and never run against the baseline is half an answer. At a module gate run the baseline journeys of the touched
modules (`node bin/journeys-run.js --module <M>`, by the `Module` column of `docs/progress/TEST-PLAN.md`); before release, all of them.

## Rounds: the unit of status

Small stories are delivered in rounds. Stages 1-4 run per round over its stories; the map is made once. The stage line does not see
rounds (field run: "Stage 1, in progress" after four delivered rounds). Add this to `PROJECT.md` when the first round starts:

```markdown
## Rounds

| Round | Title | Stories | State |
|---|---|---|---|
| 1 | Export fixes | S-101, S-102 | delivered |
| 2 | Approval rework | S-110, S-111 | in test |
```

Append, never reorder: the last row is the round in flight, and `bin/status.sh` prints it. State is `planned`, `building`, `in
test` or `delivered`. Stories names ids; the record of each stays in its CR row.

**An edit the CLI cannot make** (`mendixcli-gotchas.md`) goes into `docs/manual-steps.md`, from `templates/manual-steps.md`: document, why, exact
clicks, a Check a person can run, one `- [ ] Done` line. `status.sh` counts them; a round with a pending one is not `delivered`.

## Done when

- `PROJECT.md`: entry mode `CONFIRMED`, findings of the map each with a disposition, CR row closed with its evidence, round row current.
- `architecture/app-dossier.md` with counts; `triage.md` with what it touches and what must stay, signed off.
- The coverage sentence: "N of N requirements of this change; the other M modules are not claimed" (`coverage-ledger.md`: untouched modules stay at Level 4).
- The new proof: red before, green after. The baseline: N journeys over M modules, the same result before and after, reds named.
- 0 new findings against `docs/baseline/check.txt`, or each one accepted by name.
