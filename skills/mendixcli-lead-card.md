# Lead card: Stages 5 to 7 on Mendix CLI

**Applies to:** the lead (main session) of a Mendix CLI 11.16 build, Stages 5-7. **Purpose:** the one file to read
before the first row: the loop, the evidence each gate reads, where to stop, which file to open when. Pointers, not
rules: each rule lives in the file named. HAM's own skills are the manual for Lisp forms: `(skill 'mendix)` through
`mcp__mendix__read` first, then the domain skill it names for the row.

## The loop, in order

1. Session start: `bin/status.sh <root> --brief`, post the checklist (runbook §1b).
2. Stage 5 start, once: walking skeleton (`mendixcli-build-loop.md` "The walking skeleton"); `docs/progress/TEST-PLAN.md`
   (open `journey-proof.md` + `unhappy-path-testing.md`).
3. Each row: PACK, WRITE, APPLY (DRY only if destructive: lisp-rules 12), MERGE, SAVE, GATE, LOG (`mendixcli-build-loop.md` "One row"). Then set the
   row's State cell to `DONE`: the Stage 5 gate reads it.
4. After a page row: `ui-loop.md` at the Pipeline mode's viewports.
5. Module close: `bin/mendix-gate.sh lint` and `build <Module>`, journeys, wiring sweep, LOOK (review-agent),
   findings into `docs/improvement-register.md`, `bin/gate-check.sh <root> 5` pasted.
6. Every 2-3 closed modules: the coherence row.
7. Stage 6: `bin/mendix-gate.sh all final`, restart, run the named tests, write `STAGE6-CLOSE.md`, `gate-check.sh <root> 6`.
8. Stage 7: `bin/mendix-gate.sh build release --keep`, the decision row, `bin/harvest-learnings.sh`.

## What each gate reads (so you never read gate source)

**Stage 4** (`bin/gate-check.sh:1882-1913, 2149-2197`). `architecture/build-plan.md`. A Decisions row of
`PROJECT.md` with Stage `4` and a cell starting `CONFIRMED`; under `Interview mode: auto`, `ASSUMED` plus
`consentBy: auto-mode` and `consentAt: <date>` in the same row (`:1486-1503`). Closing rows: per module under
`architecture/modules/` (or a `## Module brief — <M>` section), a row naming `bin/mendix-gate.sh build <M>`; from 2
modules, ⌈N/3⌉ `HARNESS`/`RUN` rows naming the coherence pass; the last numbered row names `gate-check.sh <project> 5`.
Every `Depends on` id exists; the first `BRIEF` row's module has a brief; cited wireframes exist.

**Stage 5** (`:2233-2343`). Plan rows with a Kind cell (`BRIEF|BUILD|PROVE|RUN|HARNESS`); the LAST cell is State,
done = starts with `DONE` or `built`. Each done `BUILD` row's newest `check` line in `docs/progress/GATE-LOG.tsv`
is `PASS` (label = the row number as `07`, `7`, `R7`, `row-7`, or its `scripts/<name>.scm`); each close row's newest
`build <M>` is `PASS`. `bin/mendix-gate.sh` writes the log; never by hand (`:2484`).

**Lint** (`project-bin/mendix-gate.sh:18-43`). Every own-module finding at warning or worse matches a
`docs/progress/LINT-ACCEPTED.tsv` line (code, location key or `*`, reason); an error is never accepted. A blank
app's own findings fail the first lint: fix or `lint --accept <code> <loc|*> --reason "..."`.

**Report disposition** (`bin/gate-check.sh:4225-4262, 4867-4875`, blocks 5 and 6). A report showing findings needs
`docs/improvement-register.md` rows dated the report's date. Printed last, after the stage verdict: read to the end.

**Obligations** (`bin/lib/obligations.tsv:47-56, 112, 175`; modules = folders under `architecture/modules/`,
`obligation-check.sh:197-204`). A denominator is `N of M` or `N/M` in the first 4,000 bytes (`:292-297`).

| Pass | File | Must hold |
|---|---|---|
| look | `design/ui-reviews/ui-review-<date>.html` naming the module | denominator; `VALID AT: <commit>`; one `PROOF-OF-LOOK: <Module.Page> = <shot path>` per reviewed page, shot at least 10 KB and newer than its section's `VALID AT` (`:441-540`); a later model commit makes it STALE |
| sweep | `.claude/loop/sweep/<Module>/sweep.md` | denominator |
| journeys | `tests/results.jsonl` | a step line with an `id` and status `PASS` or `FAIL` (`:276-290`) |
| skeleton | `docs/skeleton-proof.md` | first line `N of N skeleton steps proven`; register line `Skeleton proven <date>: …` |
| design-reaches-app | `docs/design-reaches-app.md` | denominator |
| final-look (Stage 6) | `design/ui-reviews/final-look-*.html` | as look, `VALID AT` required |

Not performed on purpose: `gate-check.sh <root> --waive look/<Module> --reason "..."`. Stage 6 FAILs over any
obligation FAULT (`bin/gate-check.sh:2705-2708`).

**Stage 6** (`:2653-2711`, proof `:2452-2651`). `tests/results.jsonl`, `docs/progress/STAGE6-CLOSE.md`, a
`ui-review-*.html`. In STAGE6-CLOSE, lines starting `unhappy-path-testing:`, `journey-proof:`,
`security-is-not-a-later-script:`, each 10+ characters of counts with a denominator; `app-rule 1:`, `app-rule 8:`,
`app-rule 9:` as `PASS <evidence>` or `N/A <reason>`; `partial` needs a dated `ACCEPTED-RISK: ... rule N` line in
`docs/progress/DECISIONS.md`. Test ids written out (`T-01, T-02`). Each id's newest run: all `PASS`, a `plan` line
whose `steps` equals the step lines, not fewer than its largest earlier complete run (else `T-02: 1 steps <why>`),
newer than the last `GATE-LOG.tsv` row. Newest `check` and `build` in the log `PASS`. Under auto mode Stage 6
cannot pass: report the assumed ids (`mendixcli-build-loop.md` "One row").

**Stage 7** (`:2713-2758`). A Decisions row with Stage `7` or naming the cutover, status `CONFIRMED`.

## Stop and ask

Before asking, open `interview-protocol.md` §3. Under `Interview mode: auto` nobody answers: write the default to
`docs/progress/ASSUMPTIONS.md` instead.

- Module start: the coverage checklist, the module's definition of done (runbook Stage 5, "User defines").
- The user asks for a change: `change-intake.md`, CR row before any edit.
- Module boundaries, security model, a new integration, a real choice between alternatives: full protocol (runbook §1).
- Two different fixes for one diagnostic failed: stop, `docs/progress/FINDINGS.md`, route around, ASSUMED.
- An app rule you cannot finish: `partial` only with a person's `ACCEPTED-RISK:` line.
- Stage 6 closed in migration mode: CAC-6 (`checkpoints/checkpoint-cutover.md`). Stage 7: the cutover decision.

## When X happens, open Y

| When | Open |
|---|---|
| Before writing any Lisp form | `mendixcli-idioms.md`, `mendixcli-lisp-rules.md` (first row of a session) |
| A Mendix CLI call or start fails oddly | `mendixcli-gotchas.md`; install, toolchain, JDK, PostgreSQL: `-toolchain.md`; Marketplace, Java, REST forms: `-modules.md` |
| A flow changes shared state, records who acts, uses REST, works offline, shows a calendar | `mendixcli-app-rules.md` |
| Creating an entity; "security-ready" | `security-is-not-a-later-script.md` |
| Dispatching a helper, a fix round, a stop notice | `dispatching.md`; stubs missing: `agent-roles.md` |
| A page or snippet | `ui-preflight-pages.md`, `design-spacing.md` |
| Seed data, empty pages | `fixture-seeding.md`, `empty-widget-triage.md` |
| Writing or judging a test | `testing-shape.md`, `journey-proof.md`, `journey-examples.md` |
| Beyond the happy path | `unhappy-path-testing.md` |
| Module close | `module-review.md`, `wiring-sweep.md`, `improvement-register.md` |
| Writing STAGE6-CLOSE.md | `report-schema.md` |
| Writing a script for a check | `skills-over-scripts.md` |
| An input is missing | `degrade-to-judgement.md` |
| Anything else | `ROUTING-MENDIXCLI.md` |

## Done

A stage is done when its `gate-check.sh <root> <stage>` output is pasted showing `PASS` or `WAIVED`, `0 PENDING`
obligations or each one waived, and `K of K` BUILD rows `DONE`. A checklist without that output is not done.
