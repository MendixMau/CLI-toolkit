---
name: mendixcli-build-loop
description: The Stage 5-7 execution loop of this fork on Mendix CLI 11.16 - per-row Lisp scripts, MCP read/apply, merge and save by the lead, the mendix check and MxBuild gates, app start, tests and close. Replaces the mxcli exec.sh/MDL flow. Read at Stage 5 start and keep it open; the lead's whole Stage 5-7 path.
---

# The build loop on Mendix CLI (Stages 5 to 7)

This replaces, for this fork, every mxcli step of `iterative-build-loop.md`, `walking-skeleton.md`, `module-review.md`
stages 1-2 and the runbook's §4 decision flow. The method of those skills (one row at a time, gates before the next
row, coverage checklist, the LOOK, the denominator) holds; their mxcli/MDL commands do not. Where a skill names an
mxcli command, `ROUTING-MENDIXCLI.md` gives the translation; a command it does not translate is not used.

## The pieces

| Piece | What | Where |
|---|---|---|
| CLI | `$MENDIX_ENGINE_DIR/mendix-cli/mendix`, default `~/Mendix/engine/mendix-cli/mendix` (11.16.1; resolved by `bin/mendix-bin.sh`: `MENDIX_BIN`, engine dir, PATH) | `mendix help <cmd>` |
| MCP server | `bin/mendix-serve.sh start|stop|status|env` (defers to a server already on the port); tools `mcp__mendix__read` (dry run, dropped branch), `mcp__mendix__apply` (one transaction) | one per project; a second session works on 11.16.1 (`dispatching.md`) |
| Server skills | `(skill 'mendix)` first: batching, `read` previews, saving and verifying are HAM's, not restated here. Then the domain skill a row needs (`mendix-domain-model`, `-microflows`, `-pages`, `-ui-design`, `-security`, `-workflows`, `-integrations`, `-app-run` + `references/testing.md`, `-review`, `-project`), each once; never copied into files. | the server |
| Kit skills | `skills/mendixcli-lisp-rules.md` (16 working rules: read it before your first row), `skills/mendixcli-gotchas.md` (traps, verified status per line), `skills/mendixcli-idioms.md` (forms agents guess wrong) | this toolkit |
| Row script | `scripts/<row>.scm`, line 1 `(import (scheme base) (mendix))`, no `(save!)`, committed with the row | the project |
| Context pack | `bin/mendixcli-pack.sh <Module> <row> --out docs/packs/<Module>-<row>.md` | the project |
| Gates | `bin/mendix-gate.sh check <row>` (every row, ~2 s), `bin/mendix-gate.sh build <row>` (MxBuild, ~90 s+) | log `docs/progress/GATE-LOG.tsv` |
| Shell route | `bin/row.sh lint|dry|apply|body <row>` | when no server runs |
| App | `(start-app! 'keep-data)` through apply (lead only, MCP only); shell fallback `bin/app-run.sh` = `mendix run-app <mpr>` | port from the Default configuration |
| Constants | `bin/mendix-constants.sh body` through apply, then `(save!)`, after every constant change or import | uses `tools/mfconst-sync.scm` when the harness put it there |
| Tests | Playwright in `tests/` with `tests/lib.js` | foreground |

## Who does what (the measured lesson of the HAM runs)

The lead (the main session) keeps the **critical path**: it writes the rows that the next row depends on itself,
merges, saves, gates, starts the app and commits. In run B3 the lead spent 287 of ~500 minutes waiting on helpers;
a lead that only dispatches is the bottleneck. So:

- Rows on the critical path (domain model, security, the flow the next page calls): the lead writes them on its own
  branch `lead-<row>` or straight on main in one apply.
- Side work goes to `build-agent` helpers with their pack and gotchas lines, one module each on a lead-made branch.
  Ownership, layers, merge order and the draft-only fallback: `dispatching.md` (single source).
- A helper that changes an EXISTING flow is told to edit its current view, never to rewrite it from memory or an old
  script; before applying or merging the lead compares old and new step counts of each replaced flow (mendixcli-gotchas,
  "replace-microflow! drops every step").
- `test-agent` writes and runs journeys against the app the lead started; `review-agent` does the LOOK at module
  close; `gate-agent` only for a module-close gate batch while the lead builds on.
- The lead never ends a turn to wait: while a helper runs, it builds the next critical-path row. Background helpers
  need `CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS=0` in `.claude/settings.json` (init-project sets it) or headless runs
  kill them 10 minutes after the lead's last turn.

Read `mendixcli-app-rules.md` with this file at Stage 5 start: its BUILD lines go into the row scripts of every
flow that changes shared state, uses REST, works offline or shows a calendar.

## One row

```
PACK   bin/mendixcli-pack.sh <Module> <row> --out docs/packs/<Module>-<row>.md   (exit 1: a Reads element is missing -> merge that row first)
WRITE  scripts/<row>.scm                                   (lead, or build-agent)
DRY    mcp__mendix__read  script=$(bin/row.sh body <row>)  project=<Name> branch=<b>   until 0 errors and no new error diagnostics
APPLY  mcp__mendix__apply same body, same branch           (lead, or the helper on its branch) ends with its verification views
MERGE  apply: (merge! '<branch> 'check)  then apply: (merge! '<branch>)        (lead; skip when applied on main)
SAVE   apply: (save!)                                      ALONE, or as the LAST form: a save before a failing form stays done
GATE   bin/mendix-gate.sh check <row>                      0 errors, else fix before the next row
LOG    one line in docs/progress/METRICS.md (row, start, end, gate, loops); commit at the checkpoint the plan names
```

Row groups: rows that touch one module and depend only on each other may go in one script, one gate.

Two different fixes for one diagnostic failed: stop, write it in `docs/progress/FINDINGS.md`, route around it
(ASSUMED in PROJECT.md), and go on. Nobody answers questions in an unattended run: take the least risky default,
write it in `docs/progress/ASSUMPTIONS.md`. **An unattended run cannot pass Stage 6:** with `Interview mode: auto` it
ends at "underlying check: PASS" plus `N ✋ decision(s) assumed by auto-mode`; `gate-check.sh 6` FAILs until a person
confirms or overturns each listed id in PROJECT.md (`interview-protocol.md`, "What `auto` obliges you to do"). Report
that state with the ids, never "Stage 6 passed" (F-4).

## The walking skeleton (Stage 5 start, before the first module)

`walking-skeleton.md`'s method with these commands: the project is already startable (init `--blank` or the harness
did it, B-1..B-4: do not redo it; a start that exits 111/104/101: gotchas §Running the app). One entity + access, one
microflow, one page with a URL, one nav item, one demo user role → `bin/mendix-gate.sh all skeleton` →
`(start-app! 'keep-data)` → curl the page bundle `dist/pages/<Module.Page>.js` for 200 → one journey with
`tests/lib.js` → one screenshot opened and looked at → register line `Skeleton proven <date>: …` in PROJECT.md. The `skeleton` obligation (owner: build) reads `docs/skeleton-proof.md`, whose first line states the denominator (`N of N skeleton steps proven`) followed by one line per step with its evidence.

## When MxBuild runs

`mendix check` is a subset of MxBuild. Run `bin/mendix-gate.sh build`:
after every Marketplace import (then `update-widgets!` per module, then the build), after a module's last row,
before the app start a test run depends on (`start-app!` builds too, but its errors arrive as an app failure), and
at Stage 6 and 7 close. Never `mendix create-portable-package` by hand into the project folder or its parent.

## Running the app and the UI loop

When a page row's LOOK is due (Pipeline mode, below): save, `(start-app! 'keep-data)`, curl one `dist/pages/<Module.Page>.js` (200, else the
page-bundle cycle in the gotchas), one `shot()`, open the PNG, the four questions of `ui-loop.md`. Summarise a
`start-app!` result (URL, `applied`), never paste it: it lists the sign-in user names (11.16.0 also the passwords). `(app-log 'error)` before guessing at a failure.
A constant added or a module imported: `bin/mendix-constants.sh body` through apply, `(save!)` alone, start (B-2).

**The change loop on a running app** (V 11.16.1, probeC 10, 12-15): change, `(save!)`, `(start-app! 'keep-data)`, read
the `(applied …)` word; no `(stop-app!)` between changes; gates may run beside it (gotchas). Page caption and microflow
`(applied reload)` 2.2 s; new attribute `(applied restart)` 12.7 s, data kept; `.scss` `(applied styling)` 0.4 s (the
first after a restart `(applied reload)` 8.3 s); first start `(applied start)` 28 s; the signed-in session survived
each. Browser tests stay the slow part (31 to 56 min per arm). So:
- `mendix check` after every apply.
- Pages, microflows, styling: start and look after each fix; group domain-model changes into one 13 s restart.
- Run only the tests for the flows you touched between changes; the full browser suite at module close and Stage 6.

**Pipeline mode** (PROJECT.md `Pipeline mode:`, intake Q14; no line or an unknown value = `balanced`; env
`MXTK_PIPELINE_MODE` wins; `bin/status.sh` prints the active mode). It sets how much runs between restarts:

| | high-speed | balanced (default) | high-quality |
|---|---|---|---|
| Restart (`start-app!`) | none between rows; one per polish round at module close | once per flow, before that flow's LOOK and journeys | same as balanced |
| Journeys between restarts | none | only those reaching the pages the flow changed | the journeys of every reached page |
| LOOK, per page row (a module's first page also at 390) | none | 1280 | 390 and 1280 |
| Module close | all journeys + a written LOOK, polish max 3 rounds | same, max 3 rounds | same, max 5 rounds; full build before every push to a shared remote |

`UI polish: <N>% / <R> rounds` in PROJECT.md still overrides the rounds. There is no fidelity score on this route:
the LOOK is written (`module-review.md`), never a number alone. The full table with its measurements is
`iterative-build-loop.md` § "Pipeline mode".

## Stage 6 (test) and Stage 7 (close)

- Stage 5 start (lead, once, before the first row): write `docs/progress/TEST-PLAN.md` from the BRD with
  `journey-proof.md` (one journey per requirement, a named positive control each, run as every actor) and
  `unhappy-path-testing.md` (the case classes per form, role-gated action and REST backend, including backend
  stopped on purpose and two sessions on one record). Plan them now, not after the last module.
- Every entity row (lead or build-agent): open `security-is-not-a-later-script.md` first. The entity and its
  access rules go in the same apply; ready means `(role-matrix 'M)` and `(access-view 'M)` show the grants.
- Stage 6 close: the three proofs below are gate rows. `bin/gate-check.sh <root> 6` stays PENDING until
  `docs/progress/STAGE6-CLOSE.md` has one line each, `unhappy-path-testing: <result and evidence path>`,
  `journey-proof: ...`, `security-is-not-a-later-script: ...` (the review-agent's S-check counts). A line that
  only cites the file name is not a read: open the file in this session and report counts with the denominator.
  Kit round 2: the proof must be a run of the final build. Name each test by TEST-PLAN id (`T-01, T-02`, no ranges);
  `gate-check 6` fails when a named test's newest run in `tests/results.jsonl` is not all PASS or is older than the last
  row of `docs/progress/GATE-LOG.tsv`. Order: last `mendix-gate.sh build`, restart, run the tests, then the gate.
  Rows `app-rule 1`, `app-rule 8`, `app-rule 9` (lock, committed config, indexes) are gate rows in the same file;
  `partial` fails unless DECISIONS.md has a dated `ACCEPTED-RISK:` line. Journeys open from the tap a user makes.
- Stage 6: `testing-shape.md`, `journey-proof.md`, `unhappy-path-testing.md`, the PROOF rows of `mendixcli-app-rules.md`
  (race script, both parties, offline reload, calendar months and feeds, backend down, acting user from the session), `wiring-sweep.md`, `monkey-test.md` (rules
  ported to a lib.js script), `module-review.md` app-wide, with the test-agent and review-agent above. Gate: `bin/gate-check.sh <root> 6`.
  Data rung: UI read-back as a second role, or the debugger: `(add-breakpoint! …)`, `run-microflow!`, `(paused-object
  "<id>" "Var")` (every attribute), `(continue! 'all)`, `(remove-breakpoint! 'all)` (V 11.16.1, probeC 50;
  `(skill 'mendix-app-run "references/debugging.md")`).
- Stage 7 (greenfield = close, migration = cutover decision): `bin/mendix-gate.sh build release --keep` produces the
  portable package outside the project (path printed); record it in PROJECT.md. `(export-package! "dir")` writes an
  .mpk for a hand-off. Then `close-the-loop.md`: a Mendix CLI trap → `docs/progress/FINDINGS.md` and one line in
  the PROJECT's CHANGELOG-HAM.md (night run self-heal; never the toolkit's, harvest carries it back); a decision → PROJECT.md. **Last step of Stage 7:** run
  `bin/harvest-learnings.sh <project-root>` from the toolkit clone; it drafts `contrib/inbox/<date>-project-gotchas.md`
  from `docs/progress/FINDINGS.md` and the project's `CHANGELOG-HAM.md` (entries the toolkit does not carry yet).
  Strip client names and local paths from the draft, then hand it to triage; without this step the traps stay in the project.

## Not on this path (cut from the fork, do not look for them)

mxcli, MDL, `bin/exec.sh`, `mdlsource/`, `mxcli check/lint/describe/docker/run/oql/test`, `.mxcli/`, catalog.db,
Studio Pro live edit or reopen, `snapshot-mpr.sh`/`restore-mpr.sh` (git is the history; an apply is one transaction),
`learned-mdl-preflight.md`, `bin/mdl-rules.sh`, the MDL cookbooks, `bug-logs/mxcli-bugs.md` (a skill that names one:
see the top of this file).
