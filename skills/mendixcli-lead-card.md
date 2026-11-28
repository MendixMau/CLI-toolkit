# Lead card: Stages 5 to 7 on Mendix CLI

**Applies to:** the lead (main session) of a Mendix CLI 11.16 build, Stages 5-7. **Purpose:** read before the first
row: the loop, what each gate reads, where to stop, what to open when. Pointers, not rules: each rule lives where
named. Lisp forms: HAM's own skills, `(skill 'mendix)` through `mcp__mendix__read` first.

## The loop, in order

1. Session start: `bin/status.sh <root> --brief`, post the checklist (runbook §1b).
2. Stage 5 start, once: walking skeleton (`mendixcli-build-loop.md` "The walking skeleton"); `docs/progress/TEST-PLAN.md`
   (open `journey-proof.md` + `unhappy-path-testing.md`).
3. Each row: PACK, WRITE, APPLY (DRY only if destructive: lisp-rules 12), MERGE, SAVE, GATE, LOG (`mendixcli-build-loop.md` "One row"). Then set its
   State cell to `DONE` (Stage 5 reads it).
4. After a page row: `ui-loop.md`, the Pipeline mode's viewports.
5. Module close: `bin/mendix-gate.sh lint`, `bin/empty-compare.py <Module>` (app rule 11), `build <Module>`, journeys, wiring sweep, LOOK (review-agent),
   findings into `docs/improvement-register.md`, `bin/gate-check.sh <root> 5` pasted.
6. Every 2-3 closed modules: a coherence row.
7. Stage 6: `bin/mendix-gate.sh all final`, restart, run the named tests, final look (`node project-bin/look-shots.js --final`), write `STAGE6-CLOSE.md`, `gate-check.sh <root> 6`.
8. Stage 7: `bin/mendix-gate.sh build release --keep`, the decision row, `bin/harvest-learnings.sh`.

## What each gate reads

**Stage 4** (`gate-check.sh:1897-1930 check_stage_4`). `architecture/build-plan.md`, its rows table with a `State`
column. A Decisions row of `PROJECT.md` with Stage `4` and a cell starting `CONFIRMED`; under `Interview mode: auto`,
`ASSUMED` plus `consentBy: auto-mode` and `consentAt: <date>` in that row (`gate-check.sh:1489-1507 consentby`).
Closing rows (`gate-check.sh:2199-2246 stage4_closing_rows`): per module under `architecture/modules/`, a row naming
`bin/mendix-gate.sh build <M>`; from 2 modules, ⌈N/3⌉ `HARNESS`/`RUN` coherence rows; the last row names
`gate-check.sh <project> 5`. Only Kind `BRIEF`/`BUILD`/`PROVE`/`RUN`/`HARNESS` rows count (not `CLOSE`/`GATE`, build4);
a coherence row is `HARNESS`/`RUN` containing "coherence pass". Every `Depends on` id exists; the first module has a brief; cited wireframes exist.

**Stage 5** (`gate-check.sh:2302-2546 stage5_cli_check`). Plan rows with a Kind cell; State = the cell under the
header State (`gate-check.sh:2345-2362 hdr_state`), done = starts `DONE` or `built`. Each done `BUILD` row's newest
`check` in `docs/progress/GATE-LOG.tsv` is `PASS` (label = row number `07`/`7`/`R7`/`row-7`, or its
`scripts/<name>.scm`); each close row's newest `build <M>` is `PASS`; the newest `check` and `build` overall are not
FAIL. A `control-<what>` FAIL counts until a newer non-control PASS of that gate (`gate_log.py:21-32 effective_runs`,
Stage 6 too). Only `bin/mendix-gate.sh` writes the log (`mendix-gate.sh:14-15 GATE-LOG.tsv`).

**Lint** (`mendix-gate.sh:18-51 LINT`). Each own-module warning or worse matches a
`docs/progress/LINT-ACCEPTED.tsv` line (code, location key or `*`, count, reason); one over the count is new; an
error is never accepted. CW8442, CW8305 and CW0094 keys end with the element's quoted name. Init seeds 8 lines.
`lint --accept` and edits of that file ask a person.

**Report disposition** (`gate-check.sh:4485-4515 DISP_STATUS`, blocks 5 and 6). Findings in a report need
`docs/improvement-register.md` rows of the report's date; the verdict line says so (`gate-check.sh:4628-4637 BLOCKED`).

**Obligations** (`bin/lib/obligations.tsv`; modules = folders under `architecture/modules/`,
`obligation-check.sh:197-204 _ob_modules`). A denominator is `N of M` or `N/M` in the first 4,000 bytes
(`obligation-check.sh:294-297 _ob_has_denominator`).

| Pass | File | Must hold |
|---|---|---|
| look | `design/ui-reviews/ui-review-<date>.html` naming the module | denominator; a `PROOF-OF-LOOK: <Module.Page> = <shot>` per page (10 KB+, newer than its `VALID AT`); each what-I-saw cell filled (look-shots.js reports, any dated 2026-11-27+) (`obligation-check.sh:576-740 WHAT-I-SAW`); STALE after a model commit |
| sweep | `.claude/loop/sweep/<Module>/sweep.md` | denominator; 0 NOTHING HAPPENED, 0 error (`obligation-check.sh:331-398 _ob_sweep_red`) |
| journeys | `tests/results.jsonl` | a step line with an `id`, status `PASS` or `FAIL` (`obligation-check.sh:284-290 _ob_journeys_results_ran`) |
| skeleton | `docs/skeleton-proof.md` | first line `N of N skeleton steps proven` (N = 7 on this route; any shortfall is not proven); register line `Skeleton proven <date>: …` |
| design-reaches-app | `docs/design-reaches-app.md` | denominator |
| final-look (Stage 6) | `design/ui-reviews/final-look-*.html` | as look, `VALID AT` required |

Skipped on purpose: `gate-check.sh <root> --waive look/<Module> --reason "..."`. Stage 6 FAILs over an
obligation FAULT (`gate-check.sh:2947-2950 MXTK_OB_STATUS`).

**Stage 6** (`gate-check.sh:2895-2953 check_stage_6`; proof `gate-check.sh:2655-2893 stage6_proof_check`).
`tests/results.jsonl`, a `ui-review-*.html`, `docs/progress/STAGE6-CLOSE.md` with lines starting
`unhappy-path-testing:`, `journey-proof:`, `security-is-not-a-later-script:` with 10+ characters of evidence;
`app-rule 1:`, `app-rule 8:`, `app-rule 9:` as `PASS <evidence>` or `N/A <reason>`; `partial` needs a dated
`ACCEPTED-RISK: ... rule N` line in `docs/progress/DECISIONS.md`. Test ids written out (`T-01, T-02`). Each id's newest
run: all `PASS`, one `plan` line whose `steps` equals its step lines, not fewer than its largest earlier complete run
(else `T-02: 1 steps <why>`), newer than the last model change or gate run. Newest `check` and `build` `PASS`. Under
auto mode Stage 6 cannot pass: report the assumed ids (`mendixcli-build-loop.md` "One row").

**Stage 7** (`gate-check.sh:2955-3000 check_stage_7`). A Decisions row with Stage `7` or naming the cutover, `CONFIRMED`.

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
| Before writing any Lisp form | `mendixcli-idioms.md`, `mendixcli-lisp-rules.md` |
| A Mendix CLI call or start fails oddly | `mendixcli-gotchas.md`; install, toolchain, JDK, PostgreSQL: `-toolchain.md`; Marketplace, Java, REST forms: `-modules.md` |
| A flow changes shared state, records who acts, uses REST, works offline, shows a calendar | `mendixcli-app-rules.md` |
| Creating an entity; "security-ready" | `security-is-not-a-later-script.md` |
| Dispatching a helper, a fix round, a stop notice | `dispatching.md`; stubs missing: `agent-roles.md` |
| Helpers on branches: setup, hand-back, merge | `several-agents.md` (`bin/branch-diff.py` before every `merge!`) |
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
obligations or each waived, and `K of K` BUILD rows `DONE`. A checklist without that output is not done.
