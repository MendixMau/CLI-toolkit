---
name: mendixcli-build-loop
description: The Stage 5-7 execution loop of this fork on Mendix CLI 11.16 - per-row Scheme scripts (Lisp in the 11.16 builds), MCP read/apply, merge and save by the lead, the mendix app check and MxBuild gates, app start, tests and close. Replaces the mxcli/MDL flow. Read at Stage 5 start and keep it open; the lead's whole Stage 5-7 path.
---

# The build loop on Mendix CLI (Stages 5 to 7)

This replaces, for this fork, every mxcli step of `iterative-build-loop.md`, `walking-skeleton.md`, `module-review.md`
stages 1-2 and the runbook's §4 decision flow. The method of those skills (one row at a time, gates before the next
row, coverage checklist, the LOOK, the denominator) holds; their mxcli/MDL commands do not. Where a skill names an
mxcli command, `ROUTING-MENDIXCLI.md` gives the translation; a command it does not translate is not used.

## The pieces

| Piece | What | Where |
|---|---|---|
| CLI | `$MENDIX_ENGINE_DIR/mendix-cli/mendix`, default `~/Mendix/engine/mendix-cli/mendix` (resolved by `bin/mendix-bin.sh`: `MENDIX_BIN`, engine dir, PATH, installer folder) | `mendix help <cmd>` |
| MCP server | starts on the first tool call; `bin/mendix-serve.sh start|stop|status` (defers to a server already on the port, e.g. the harness's for arm H on 7363); tools `mcp__mendix__read` (dry run, dropped branch), `mcp__mendix__apply` (one transaction) | one per project; several clients on 0.9, one before it (gotchas, Server and sessions) |
| Server skills | `(skill 'mendix)` first, then the domain skill a row needs (`mendix-domain-model`, `-microflows`, `-pages`, `-ui-design`, `-security`, `-workflows`, `-integrations`, `-app-run`, `-app-testing`, `-review`, `-project`). Load each once per conversation. Do not copy their text into files. | the server |
| Kit skills | `skills/mendixcli-gotchas.md` (traps, verified status per line), `skills/mendixcli-idioms.md` (forms agents guess wrong) | this toolkit |
| CLI version | Pinned: 0.9.0-beta, Mendix 11.18 (`bin/mendix-gate.sh upgrade 11.18`); new apps are 11.18 (`init-project.sh --blank`), existing 11.17/11.16/11.12 apps keep their version. A project on 0.0.11 or 0.0.7 keeps working: the bin/ scripts branch per version; the old rename maps are in `ham/CLI-0.9-DIFF.md` | `mendix --version` |
| Row script | `scripts/<row>.scm`, line 1 `(import (scheme base) (mendix))`, no `(save!)`, committed with the row | the project |
| Gates | `bin/warm-app.sh check <row>` (every row: MxBuild on the warm server plus the CLI's rules, ~3 s, the first of a session ~45 s; a script run's exit 0 is not clean); after a git pull or checkout: `bin/mendix-serve.sh stop` first; with no server, a CLI without `check-build!` or an app under `apps/<App>/`: `bin/mendix-gate.sh check <row>` (~15 s), which misses `System.owner` in an XPath, CE1050 and Java, `bin/warm-app.sh test <Module>` (testflows, the unit rung, on the warm app: ~3 s with its reload; `mendix-gate.sh test` starts its own app, ~56 s, and cannot run beside a warm one), `bin/mendix-gate.sh build <row>` (MxBuild, ~90 s+; when: "When MxBuild runs" below) | log `docs/progress/GATE-LOG.tsv` |
| Shell route | `bin/row.sh lint|dry|apply|body <row>`; `apply` undoes a row that fails the check | when no server runs |
| App | One warm app for the session: `bin/warm-app.sh up` after a `(save!)` (page or flow 3 s, domain 12 s, nothing changed 0 s; a cold start is 50 s, so never stop it between rows). When the lead's session holds the server: `(start-app!)` through apply (11.16.x: `(start-app! 'keep-data)`), then `bin/warm-app.sh mark` | port from the Default configuration |
| Constants | `bin/mendix-constants.sh body` through apply, then `(save!)`, after every constant change or import: 11.16 and 11.17 apps only; a blank 11.18 app on 0.9 needs no sync (gotchas, Running the app) | uses `tools/mfconst-sync.scm` when the harness put it there |
| Tests | Playwright in `tests/` with `tests/lib.js`, run by `bin/journeys-run.js` in lanes (the default: as many as CPUs, RAM and the session budget allow). Write each journey on data of its own (`L.uniq`) and tag it `TAGS[id] = { touches: [] }` as you write it: an untagged one runs alone (`parallel-journeys.md`) | background ("Waiting", below) |

## Who does what (the measured lesson of the HAM runs)

The lead (Opus, the main session) keeps the **critical path**: it writes the rows that the next row depends on itself,
merges, saves, gates, starts the app and commits. In run B3 the lead spent 287 of ~500 minutes waiting on helpers;
a lead that only dispatches is the bottleneck. So:

- Rows on the critical path (domain model, security, the flow the next page calls): the lead writes them on its own
  branch `lead-<row>` or straight on main in one apply.
- Side work only goes to `build-agent` (Sonnet): a page whose Reads exist, a seed flow, a set of independent pages.
  Each helper gets a branch made by the lead (`(create-branch! 'h-<row>)` in an apply from main) and a `dispatching.md`
  brief: the row, the views it reads (pasted in without MCP), the gotchas lines that bear on it, ≤ 3 skills, the
  done-check. Two helpers at most at once; never on the same module document.
- A helper that changes an EXISTING flow is told to edit its current view, never to rewrite it from memory or an old
  script; before the merge the lead compares old and new step counts of each replaced flow (mendixcli-gotchas,
  "set-microflow! drops every step").
- `test-agent` (Sonnet) writes and runs journeys against the app the lead started; `review-agent` (Opus) does the
  LOOK at module close; `gate-agent` (Sonnet) only for a module-close gate batch while the lead builds on.
- While a background helper runs, the lead builds the next critical-path row, then waits on the completion notice,
  never a `sleep`/`pgrep` loop. Background helpers need `CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS=0` in
  `.claude/settings.json` (init-project sets it) or headless runs kill them 10 minutes after the lead's last turn.

**A tool without subagents** (or one you do not trust with them): be the lead, one role at a time. Before you act as the
builder, tester or gate, read `agents/<role>-agent.md`; build the rows in plan order, no helper branches. The review runs
in a fresh session that gets the plan and the app, not your account of them. Git checks the model in every tool:
`bin/commit-guard.sh` refuses a commit whose check fails and a push after a failed build. Any guard that
refuses: commit, wait, or stop and report; never work around it. `MODEL_UNVERIFIED_OK=1` passes one commit, only when
the person says so for that commit.

Read `mendixcli-app-rules.md` with this file at Stage 5 start: its BUILD lines go into the row scripts of every
flow that changes shared state, uses REST, works offline or shows a calendar.

## Every-session rules from on-demand skills

Their files went on demand on 2026-12-15 (why: CHANGELOG-HAM); the rule each carries holds on
every row. Open the file when its trigger fires.

- **Query the model, then the source, then the user** — never ask or assume what an MCP `read` answers (`query-the-model.md`).
- **Silence in a tool's output is not absence in the model.** Before a missing thing becomes a finding, prove the
  view would have shown it (a positive control) (`tool-output-is-not-ground-truth.md`).
- **A missing input changes what you assess against, never whether you assess**: name it, substitute, still give
  a verdict (`degrade-to-judgement.md`).
- **Every document goes in the folder the brief's Document folder plan names, never module root** (`module-folder-convention.md`).
- **A CSS change is done when the pixel changed, not when the script ran**: read the computed style before rewriting
  a rule that did nothing (`learned-css-that-never-applied.md`).
- **Judgement goes in a skill; code only fetches facts a reader cannot** — before writing a script for a check (`skills-over-scripts.md`).

## One row

**Before a module's first row**: `architecture/modules/<M>/module-brief.md` exists, written by ba-agent per
`module-brief.md` (or a `## Module brief — <M>` section of the build plan), every Ready-check box ticked. No brief, no script. Field: sampleappa built 5 of 6 modules with no brief; the operator could write status/decision fields (QA B2).

**After the first module's first 3 to 5 screens, before more copy them**: a fresh `test-agent` checks every control against the spec, never
your tests (`independent-check.md`, moment 1). Failure: own journeys 9 of 9 green, an outside check passed about one in seven.

```
READS  one mcp__mendix__read of the views the row reads    (a Reads element missing -> merge that row first)
WRITE  scripts/<row>.scm                                   (lead, or build-agent on its branch)
DRY    mcp__mendix__read  script=$(bin/row.sh body <row>)  app=<Name> branch=<b>   until 0 errors and no new error diagnostics
APPLY  mcp__mendix__apply same body, same branch           ends with its own verification views
MERGE  apply: (merge-branch! 'h-<row> 'check)  then apply: (merge-branch! 'h-<row>)  (lead; skip when written on main)
SAVE   apply: (save!)                                      ALONE, or as the LAST form: a save before a failing form stays done
GATE   bin/warm-app.sh check <row>                         0 errors, else fix before the next row (no server: `mendix-gate.sh check`, + `build <row>` when it wrote an access rule, an XPath or Java)
CLOSE  bin/row-close.sh <row> scripts/<row>.scm app/<App>.mpr app/mprcontents docs/progress/GATE-LOG.tsv
       logs it, marks the plan row `built`, commits; refused until the gate is PASS. `-m CR-NN` or a finding/test id; a
       model commit without a row says one, or "no-cr: <reason>"
```

Batching (the server skill rule): gather what a row needs in ONE read that returns a list, and do the row in ONE apply.
Row groups: rows that touch one module and depend only on each other may go in one script, one gate.

Two different fixes for one diagnostic failed: stop, write it in `docs/progress/FINDINGS.md`, route around it
(ASSUMED in PROJECT.md), and go on. Nobody answers questions in an unattended run: take the least risky default,
write it in `docs/progress/ASSUMPTIONS.md`.

## Test cadence: the check gate per row, one full run per module close

**The default: the full end-to-end chain runs at module close and on the release candidate, nowhere else; between them the
smoke set and the affected tests.** Drop repeats, not kinds of check. A row owes `bin/warm-app.sh check <row>` and what Pipeline mode (below) gives a
changed page; a row that changes sign-in, access or money also runs the one check that covers it. The full run comes
once, when the module closes: `node bin/journeys-run.js --module <M>` runs every proof TEST-PLAN.md plans for the
module, the ones outside `tests/journeys.js` too (its `Run` column), and ends on
`module-close <M>: N of N planned proofs ran (journey 7 of 7, restart 1 of 1)`; `N < M` or a red is not closed. After a red
or a fix: `node bin/journeys-run.js --smoke T-12`, the red and affected ids (a `Run` command too) plus the plan's line `Smoke set: T-01, T-12` (3 or 4
journeys, about 3 minutes, written with the plan); `--module` again only after a global change (`testing-shape.md` §3, last row of the subject set). `--module all`
once: the last module closes with it, after the behaviour review, its LOOK and lint fixes, and it is the release's full run too. A second green run of an unchanged model proves nothing. Failure: a row built in 35 minutes,
tested for 90 (`learned-ham-runs.md` §9).
`SKIPPED (cascade of T-12/save)` is not a finding and not a pass: fix T-12, run both again.

- **New tests**: run each id alone until it has passed once, then the full run. Field: 4 near-full runs before the first close.
- **A red the test caused** (time limit, shared user, day or mock): fix the test, run that id alone; the other greens stand.
- **No check, build or layout on an app a test run is using.** Field: it rebuilt the pages, 404 on a page file.
- **A rule that says never, only, once, final or per user**: the row that builds it also builds what stops the breach (a check on
  the fresh object, an access rule, a unique index) and one refusal test (the first attempt works, the second is refused), and says so on its claim line:
  `(guard: <flow, rule or index>; refused by: T-14)`. Failure: only the button was hidden; a second tab did it again.
  Two users can hit it at the same moment (one balance, one slot, one approval): write `concurrent` on the claim line too.
- **New words, new test.** A row that changes a caption, message, format or layout corrects the tests that name it in the same
  commit; the commit hook lists them (`bin/copy-check.js`). Assert on `mx-name-` hooks and numbers, never on copy, named controls excepted.
- **Waiting.** Start a long run in the background and end the turn; its end wakes you. Read notifications between test
  parts, never in a sleep loop. Field: messages waited up to 207 minutes on open turns.

## Module close (after the module's last row; `iterative-build-loop.md` steps 10-15)

0. **The one full run**: the test cadence above, on the module's last-row build.
1. **Access before the happy path**: every page and flow in `(documents 'Page 'M)` / `(documents 'Microflow 'M)` is
   granted to the module roles each user role needs (`(role-matrix 'M)`, `(access-view 'M)`); `check` never flags a missing grant.
2. **Coverage walk**: each item of the brief's coverage checklist answered with a view; `N of N items` in the close
   note, an open item is a sub-task. **Named controls** (`wiring-sweep.md`): every field, button, link and dialog the spec names, by role and
   exact name: `N of N rows`. Fix a red to the named control, never to one that just passes.
3. **LOOK**, once, at 390 and 1280: `bin/fast-look.sh <Module>` (`fast-look.md`), judged by review-agent (`module-review.md` 4d).
   Fix its P1s and look at those pages; no polish rounds. Open P2s, and what later rows change, go to the final LOOK.
4. **Ledger**: flip the module's `coverage-ledger` status cells to `built` for what the walk found (field: 259 of 259 SampleAppA ledger rows still read CLAIMED at release).
5. **Lint, counts not a score**: `bin/mendix-gate.sh lint <Module>` lists the warnings, notes and best-practice findings the row
   gate hides, this module only (never a loader or import module). Fix each warning and each `MXP`/`MXS` (security), or write why not in
   `docs/progress/FINDINGS.md` with the `MXS` count before → after; notes are advice.
   So are the `extra rules` (mxcli, only where installed): fix a real one, dismiss a false one in a few words; SKIP is not clean. Fixes go in before step 0's full run. A cleared
   security finding is fixed only once the journey over that flow passes again.

## The walking skeleton (Stage 5 start, before the first module)

`walking-skeleton.md`'s method with these commands: the project is already startable (init `--blank` or the harness
did it, B-1..B-4: do not redo it; a start that exits 111/104/101: gotchas §Running the app). `docs/skeleton-proof.md`
(the `skeleton` obligation, owner: build) starts `N of N skeleton steps proven` (N = 7 on this route; any shortfall is
INCOMPLETE), then one line per step naming its proof; a step not done stays in the 7 as `NOT DONE: <why>` (field build2
wrote 7 of 7 with step 2 undone). 1 entity + access: `(entity-access-view …)`. 2 the skeleton's own microflow, not the
template's: `(microflow-view …)`. 3 a page: curl `dist/pages/<Module.Page>.js` 200 after the data-keeping start.
4 nav item: `(navigation-view …)`. 5 a demo user role signed in. 6 `bin/mendix-gate.sh all skeleton` PASS. 7 a
`tests/lib.js` journey PASS and its screenshot, opened. Then `Skeleton proven <date>: …` in PROJECT.md.

## When MxBuild runs

`mendix app check` is a subset of MxBuild. Run `bin/mendix-gate.sh build`:
after every row that writes an access rule, an XPath or Java and was gated by `mendix-gate.sh check` (it misses part of each: `System.owner` CE0161, CE1050, a Java syntax error, and CE0117 on 0.0.7, passed as 0 errors; `warm-app.sh check` is MxBuild and catches them), after every Marketplace import (then `update-widgets!` per module, then the build), after a module's last row,
before the app start a test run depends on (`start-app!` builds too, but its errors arrive as an app failure), and
at Stage 6 and 7 close. Never `mendix app build` by hand into the project folder or its parent.
A build that is not a release and has no `--run` goes through a kept MxBuild (`bin/warm-build.py`, Linux and macOS): the first costs
as much as a cold build, the next skip the ~30 s every new MxBuild idles. It can only PASS; a problem of any kind is built again,
cold, and that result counts. It stops itself after 30 minutes without a build, and before a release build.
Studio Pro's auto layout of new and changed flows is no step of yours: `journeys-run.js --module <M>` does it before the tests, `mendix-gate.sh build release` before the package (`Auto layout: off` in PROJECT.md: none). It can change the model: commit that with the close or the fix. The whole app, only a new one: `bin/mendix-gate.sh layout <row>`.
The two `check` misses seen so far (field, 0.0.7-beta: row gates 0 errors, first MxBuild 17): CE0161 `System.owner` in
an access rule or retrieve XPath on an entity that does not store its owner (`hasOwner` #f, the default); set it on
the ROOT of the hierarchy, `(transform! (locate 'M.E (selector Entity (part generalization))) (lambda (r) (with r
'hasOwner #t)))` (on a specialization this fails MML5002: its generalization part has no `hasOwner`). CE0117: an
expression stepping object, association, attribute (`$It/M.Item_Sku/Code`): retrieve over the association first.

## Running the app and the UI loop

When a page row's LOOK is due (Pipeline mode, below): save, start (App row), curl one `dist/pages/<Module.Page>.js` (200, else the
page-bundle cycle in the gotchas), one `shot()`, open the PNG, the four questions of `ui-loop.md`. Summarise a
`start-app!` result (URL, `applied`); it carries sign-in passwords. `(app-log 'error)` before guessing at a failure.
A constant added or a module imported: `(save!)`, start. On an 11.16 or 11.17 app first `bin/mendix-constants.sh body` through apply (B-2).

**Demo passwords** (app rule 8). One per session, in the environment only, 12+ characters (CW8465):
`export DEMO_PW="$(python3 -c 'import secrets; print("Demo-" + secrets.token_urlsafe(12) + "-7q")')"` (the tail: the blank
app's policy wants a digit, and without one the runtime silently skips the demo user). Never a file under
`~/.*-secrets` or `~/.mxtk-secrets`: the project's settings deny reads there, and a wrapper that reads one is refused.
Rows write `"@@DEMO_PW@@"` and are sent as `"$(bin/row.sh body <row> | sed "s|@@DEMO_PW@@|$DEMO_PW|g")"`; journeys read
`process.env.DEMO_PW` (`tests/lib.js`). The password is stored in the model, so before every commit: remove the demo
users (`(for-each remove-element! (select (unit 'ProjectSecurity) (selector ProjectSecurity (part demoUsers))))`, then
`(save!)`), check that `grep -rlF --exclude-dir=.mendix-cache -e "$DEMO_PW" app/` prints nothing (`DEMO_PW` empty matches
every file: say so and stop; run the scan once on a value that IS in the model), and apply the demo row again
at the next app start. Other substituted secrets: gotchas, "Model secrets". `(set-demo-users! #f)` alone leaves the password in `app/` (field: in git for 10 commits).

**Demo data per role** (DemoMode on). On a fresh demo start every demo role sees realistic items in every inbox, list
and dashboard panel its menu opens. Write the seed from the role list: per role, records in each status it works on
and at least one per approval band, each waiting at the step that role decides (pr-lean2's CFO had an empty inbox:
no seeded request over 25,000, judge P1). Proof: the pre-judge gate opens them as each role; for many roles or lists `node bin/demo-coverage.js` on the release package
started in demo mode, with `--started <run-dir or ISO time>` and before any test runs (tests fill lists), prints `empty: <role> <page> (<lists>)` per empty list, exits 1, and writes
`docs/progress/demo-coverage.txt`. On demand (Stage 6, below). Empty on purpose: a `role<TAB>page<TAB>reason` line in
`tests/demo-coverage-skip.tsv`.

**Browser passes are the slow part, not builds** (`learned-ham-runs.md` §9). So:
- `mendix app check` after every apply; it catches model errors without a restart.
- Batch fixes: apply and check all rows of one flow, then one restart and one test pass, never restart per fix.

**Pipeline mode** (PROJECT.md `Pipeline mode:`, intake Q15; no line or an unknown value = `balanced`; env
`MXTK_PIPELINE_MODE` wins; `bin/status.sh` prints the active mode). It sets how much runs between restarts:

| | high-speed | balanced (default) | high-quality |
|---|---|---|---|
| Restart (`start-app!`) | none between rows; one at module close | once per flow, before that flow's LOOK and journeys | same as balanced |
| Journeys between restarts | none | only those reaching the pages the flow changed | the journeys of every reached page |
| LOOK, per page row (a module's first page also at 390) | none | 1280 | 390 and 1280 |
| Module close | all journeys + one independent LOOK at 1280 and 390 to 0 P1 (`module-review.md` 4d; `bin/fast-look.sh <Module>`, `fast-look.md`) | same | same; full build before every push to a shared remote |

`UI polish: <N>% / <R> rounds` in PROJECT.md still asks for that many polish rounds. There is no fidelity score on this route:
the LOOK is written (`module-review.md`), never a number alone. The full table with its measurements is
`iterative-build-loop.md` § "Pipeline mode".

## Stage 6 (test) and Stage 7 (close)

- Stage 5 start (lead, once, before the first row): write `docs/progress/TEST-PLAN.md` from the BRD with
  `journey-proof.md` (one journey per requirement, a named positive control each, run as every actor). Plan them
  now, not after the last module. Add one row per fault class that applies to the app (`unhappy-path-testing.md` § "The fault
  classes"), once for the whole app; a rule marked `concurrent` owes one two-session row (Kind `race`).
  Write the tests as ONE table: `| Id | Module | Kind | Run | Requirement | ... |` (a test that spans modules lists them,
  `Packing, Approval`). `Kind`: journey, controls (one per module with a page, rows from the spec before its pages are built: `wiring-sweep.md`), testflow, restart, lock, health, ...; `Run`: the command of a proof that is not a
  journey (`bash tests/restart.sh`; exit 0 PASS, 1 FAIL, else NOT RUN; a server it starts gets its output redirected, or the run waits on it), empty for a journey. `Needs` (optional): the ids whose data it uses; the runner adds them. A row that depends on time says how it moves it, `time: record moved` or `time: <constant>=<short>` (`unhappy-path-reference.md`, "Timed windows"). A proof script with no row is
  in no denominator: nobody will say it was skipped. Every REST call takes a trial-licence seat: run REST tests one by one, not beside the lanes (`parallel-journeys.md`). With a `Kind` column the obligation below wants every row run and a `--module` run. The `journeys` obligation (gate-check 5) counts a
  module only through a test id this column gives it and a step line for that id in `tests/results.jsonl` (PASS or
  FAIL; green is Stage 6's question). Without the column every module stays owed:
  `NO RUN OF THIS MODULE: Core Roster — TEST-PLAN.md has no table with a Module column: add a ...`. A module whose tests have
  not run: `Dashboard(planned T-16, none in tests/results.jsonl)`.
- Every entity row (lead or build-agent): open `security-is-not-a-later-script.md` first. The entity and its
  access rules go in the same apply; ready means `(role-matrix 'M)` and `(access-view 'M)` show the grants.
- Stage 6 close: the two proofs below are gate rows. `bin/gate-check.sh <root> 6` stays PENDING until
  `docs/progress/STAGE6-CLOSE.md` has one line each, `journey-proof: <result and evidence path>`,
  `security-is-not-a-later-script: ...` (the review-agent's S-check counts); an older `unhappy-path-testing:` line is ignored. A line that
  only cites the file name is not a read: open the file in this session and report counts with the denominator.
  Name each test by TEST-PLAN id (`T-01, T-02`, no ranges);
  `gate-check 6` fails when a named test's newest run in `tests/results.jsonl` is not all PASS or is older than the last
  row of `docs/progress/GATE-LOG.tsv` (after a fix: `re-run:` line, below). Order: build, restart, tests, gate.
  Rows `app-rule 1`, `app-rule 8` (lock, committed config) are gate rows in the same file; rule 9 is computed (`model-checks`);
  `partial` fails unless DECISIONS.md has a dated `ACCEPTED-RISK:` line. Journeys open from the tap a user makes.
  An unattended run (`Interview mode: auto`) finishes at the gate's `Stage 6: RELEASE CANDIDATE (auto-mode)` line, with
  Stage 6 still FAIL by design: the rule is `interview-protocol.md` → "`✋` gates under `auto`".
- Stage 6: `testing-shape.md`, `journey-proof.md`, the PROOF rows of `mendixcli-app-rules.md`
  (race script, both parties, offline reload, calendar months and feeds, backend down, acting user from the session),
  the final LOOK (`module-review.md`), with the test-agent and review-agent above. Gate: `bin/gate-check.sh <root> 6`.
  The data rung reads the stored row: `(app-query …)` (`e2e-harness-base.md`), or the UI as a second role.
  Once before Stage 6 closes, run the journeys after a start on an EMPTY database (a fresh clone, or `(stop-app!)`
  then `(start-app! 'fresh-data)`, ignored while the app runs; 11.16: a bare `(start-app!)`, which on 0.0.11 and 0.9 keeps the data).
  Failure: an after-startup flow failed only there (`learned-ham-runs.md` §9).
- Before any READY line or fix-round close: a known gap against a rule of the spec (unless `PROJECT.md` has it `CONFIRMED`) is a fault, fix it first; `learned-ham-runs.md` §4-7; a code or runtime symptom no baseline row explains: `mendixcli-traps.md`.
- Stage 7 (greenfield = close, migration = cutover decision): `bin/mendix-gate.sh build release --keep` produces the
  portable package outside the project (path printed), makes it production-clean (DTAPMode P, no dev constant
  overrides, no model admin or debugger password) and starts it once as production would: record `GATE package start
  PASS` in PROJECT.md. Never ship or hand-edit a package the gate did not strip: 3 builds shipped DTAPMode D packages
  and the judge signed in with the 1-char dev admin password. Production constants a startup flow needs (P mode
  enforces the password policy) go in `MXTK_PKG_ENV=<file of CONSTANTS_*=value>`. The package has no demo users:
  sign in with the admin and `RUNTIME_ADMINUSER_PASSWORD`, or accounts a startup seed creates. `(export-package! "dir")` writes an
  .mpk for a hand-off. Then `close-the-loop.md`: a Mendix CLI trap → `docs/progress/FINDINGS.md` and one line in
  the PROJECT's CHANGELOG-HAM.md (night run self-heal; never the toolkit's, harvest carries it back); a decision → PROJECT.md. **Last step of Stage 7:** run
  `bin/harvest-learnings.sh <project-root>` from the toolkit clone; it drafts `contrib/inbox/<date>-project-gotchas.md`
  from `docs/progress/FINDINGS.md` and the project's `CHANGELOG-HAM.md` (entries the toolkit does not carry yet).
  Strip client names and local paths from the draft, then hand it to triage; without this step the traps stay in the project.
- **First complete version, before polish, `--module all` and the final LOOK: the behaviour review** by fresh agents, one per app or
  area, **and at the same moment the page look** (`build-judge.md` § "The behaviour review"; moments 2 and 3 of `independent-check.md`); you keep working, then one fix batch for both.
  Failures: run last, it found 3 serious faults after the polish; the look waited for the review, then found the only P1.
- **Each item below runs in full once.** After a fix: what failed and what covers the changed code, one `re-run:` line
  per round: `build-judge.md` § "The release chain runs once".
- **On demand, never owed** (gate-check prints `ON DEMAND`): run one when its trigger fires, or when `PROJECT.md` says
  `Required obligation <id>: <reason>`, which makes it owed again.
  `sweep` (`wiring-sweep.md`): a click did nothing, or pages no journey opens. `integrity` (`data-integrity-pack.md`): stock, money
  or another shared balance. `demo-coverage`: a demo with many roles or lists. `coherence` (`process-coherence-pass.md`): the pieces
  pass and the process does not chain. Monkey run and a separate unhappy pass (`unhappy-path-testing.md`): before a public demo. Why: `learned-ham-runs.md` §9.
- **Pre-judge gate** (beside the full test run and the final LOOK, on one commit; then one fix batch; before any release, demo video or polish row): the judge's works, UI and
  testing questions on a fresh documented start, by agents that did not build it: `build-judge.md` § "The pre-judge gate".
  gate-check 6 is PENDING without its `pre-judge:` line in STAGE6-CLOSE.md. Never write "all green" without N/N per
  TEST-PLAN suite (field: "all green" over 3 failing checks).
- **The judge.** After the release build (RELEASE CANDIDATE or package start PASS), start a fresh `judge-agent`
  (`skills/build-judge.md`) with only the repository and release commit, the role users and the password source, and
  the reference build when there is one (`JUDGE_REFERENCE=<repo@commit>`, its UI check 5).
  The build is not done until its verdict line reads DEMO-READY; route its P1 and P2 back as findings, then a new
  agent judges what changed. An open P1, or P2 under security, FAILs gate-check 6.
  Then, for the hand-over, write `docs/trace.md` (`close-the-loop.md` → "The trace table").

## Not on this path (cut from the fork, do not look for them)

mxcli (except the optional extra rules in `mendix-gate.sh lint`), MDL, `upstream/project-bin/exec.sh`, `mdlsource/`, `mxcli check/lint/describe/docker/run/oql/test`, `.mxcli/`, catalog.db,
Studio Pro live edit or reopen, `upstream/project-bin/snapshot-mpr.sh`/`upstream/project-bin/restore-mpr.sh` (git is the history; an apply is one transaction),
`upstream/skills/learned-mdl-preflight.md`, `upstream/bin/mdl-rules.sh`, the MDL cookbooks, `upstream/bug-logs/mxcli-bugs.md`. A skill that still
mentions one of them: follow its method, ignore that command, use the translation in `ROUTING-MENDIXCLI.md`.
