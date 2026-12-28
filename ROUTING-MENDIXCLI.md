# Routing on Mendix CLI (Stages 5 to 7)

Which toolkit file fires when, in a project built with Mendix CLI 11.16 (formerly HAM) instead of mxcli. The kit pins
CLI 0.9.0-beta; new apps are Mendix 11.18, existing 11.17/11.16/11.12 apps keep their version (`ham/INSTALL-CLI.md`).
Stages P to 4 route as in the original toolkit (CLAUDE.md, `conversion-runbook.md` §1-3): they do not touch the
model engine. From Stage 5 on, this file is the router; the loop itself is `skills/mendixcli-build-loop.md`.

Adapted from the arm-B routing of an earlier HAM run (example-app, 2026-10-26, every file opened), with
HAM rc.10 names moved to 11.16: the entry skill is `mendix` (was `mendix-model`), the kit files are `mendixcli-*`
(were `ham-*`), and the per-row gate is `bin/mendix-gate.sh check` (`mendix app check`, 0 errors). Paths are relative to
this toolkit (the optional company-brain rows were cut in lean-2). Classes:

- **N**: use as written (judgement, test method, Playwright, screenshots).
- **T**: the method holds but the file names mxcli/MDL; the note gives the Mendix CLI translation. When a T file
  names an mxcli command the note does not translate, skip that command, keep the method.
- Server skill: load on the MCP server with `(skill 'name)`; never copy its text into the project.

Mendix CLI views used below (MCP `read` unless marked): `(find-name "X" 'Page)`, `(usages 'M.E.A)`, `(entity-view 'M.E)`,
`(page-view 'M.P)`, `(microflow-view 'M.MF)`, `(navigation-view)`, `(security-view)`, `(role-matrix 'M)`, `(access-view 'M)`,
`(documents 'Page 'M)`, `(review-modules)`, `(review-view 'M)`, `(unused-documents 'M)`, `(naming-view 'M)`, `(module-edges '(M ...))`,
`(pages-showing 'M.E)`, `(loop-pitfalls 'M.MF)`, `(complex-microflows 'M 25 10)`, `(diagnostics 'M 'error)`; through `apply`:
`(save!)`, `(start-app!)` (11.16.x: `(start-app! 'keep-data)`, `mendixcli-gotchas.md`), `(app-log 'error)`. These names were checked on rc.10; on 11.16 load the server
skill (`mendix-review`, `mendix-project`) before the first use and trust it over this list.

## 0. The Stage 5-7 core (always)

| When | File |
|---|---|
| Stage 5 start, keep open | skills/mendixcli-build-loop.md |
| Stage 5 start, keep open; Stage 6 proofs | skills/mendixcli-app-rules.md |
| Stage 5 start: TEST-PLAN rows from the BRD (journeys, controls) | skills/journey-proof.md |
| Every entity row, every "module security-ready" | skills/security-is-not-a-later-script.md |
| Stage 6 close (gate-check 6 needs one line each in docs/progress/STAGE6-CLOSE.md) | skills/journey-proof.md, skills/security-is-not-a-later-script.md |
| Writing TEST-PLAN.md: one row per fault class (stale tab, Back, wrong owner by id, empty database, ...) | skills/unhappy-path-testing.md |
| Before the first row, before a helper, a call fails oddly | skills/mendixcli-gotchas.md |
| Before writing any Scheme form (11.16 builds: Lisp) | skills/mendixcli-idioms.md, then server skill `mendix` and the domain skill |
| Per row | project `bin/row.sh`, `bin/mendix-gate.sh`; script in `scripts/<row>.scm` |
| Server | project `bin/mendix-serve.sh start|stop|status|env` |
| App (shell route) | `mendix app run <mpr>` (or `(start-app! 'background)`) |
| Constant changed, module imported | `(save!)`, then start; an 11.16 or 11.17 app first needs project `bin/mendix-constants.sh body` through apply (mendixcli-gotchas.md B-2) |
| Helpers | agents/build-agent.md, test-agent.md, gate-agent.md (Sonnet), review-agent.md (Opus) |
| Built-in DB keeps or loses data | ham/DB-PERSISTENCE.md |
| Change an app that already exists | skills/existing-app-change.md, then the row below; its review: skills/change-review.md |
| Audit or regression-test an app nobody is changing | skills/existing-app-assurance.md |
| An `.mpr` you did not just create: merge two copies, move a module between apps, another Mendix version | skills/mendixcli-existing-app.md (STOP: merge exit 2 or a `modeler-merge-marker` file; the upgrade save is one-way) |

## 1. Routing by when it fires

### Every session, every dispatch

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Before the first helper; a Mendix CLI call fails oddly | skills/mendixcli-gotchas.md | Mendix CLI: put the gotchas that bear on a step into the helper prompt |
| Any question, before asking the user or writing | skills/query-the-model.md | T: "query the model" = MCP `read` with `find-name`, `usages`, `entity-view`, `page-view`, `microflow-view` |
| A tool's output or a helper's report becomes a finding | skills/tool-output-is-not-ground-truth.md | N |
| Citing behaviour as evidence | skills/measured-claims.md | N |
| An input is missing, before writing N/A or skipping | skills/degrade-to-judgement.md | N |
| About to write a script for a check or gate | skills/skills-over-scripts.md | N |
| Putting a question to the user | skills/interview-protocol.md | N |
| Deep interview on one topic | skills/grill-mode.md | N |
| Stage transition (2+1 format, register in PROJECT.md) | skills/checkpoints/checkpoint-template.md | N |
| A command refused or blocked | skills/agent-permission-friction.md | N |
| User asks for a change mid-run | skills/change-intake.md | N: CR row in PROJECT.md `## Change log` before touching the model |
| Applying or proving a CR | skills/change-intake-detail.md | N |
| Starting a helper or a fix round | skills/dispatching.md | T: Sonnet for row/test/gate helpers, Opus lead and review-agent (agents/); fresh agent, not fork. "One writer per `.mpr` (`exec.sh`)" = one MCP client per server, the lead's; helpers `apply` on their own branch, the lead merges. No `bin/project-facts.sh` or `.mxcli/project-facts.md`: put the MCP server port (`.mendix-port`; it is NOT the app's port) and the app URL (from the `start-app!` result), `bin/` script names and `tests/lib.js` in the brief by hand. "`exec.sh` prints restart needed" / `app-restart.sh` = the lead's data-keeping start (`mendixcli-gotchas.md`); a helper never starts or stops the app |
| Stage 5 or 6 discipline | bin/runbook-slice.sh | T: no mxcli call. Run `runbook-slice.sh 5` / `6` for the gate rules only. BUILD = helper's Scheme on its branch; GATE = `read` dry run, `apply`, merge, `(save!)`, `bin/mendix-gate.sh check` |

### Before the first module

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Stage 5 start | skills/walking-skeleton.md | T: one entity, flow, page, nav item, demo user, lib.js journey and screenshot. exec.sh gate = `bin/mendix-gate.sh check` + `(start-app!)` |
| Porting ds.css into the theme | project-bin/check-design-portability.sh | N: script, no mxcli call; lints design/ds.css |
| First `start-app!` after the theme port | project-bin/check-design-reaches-app.sh | T: no mxcli call. Pass both paths: `design/ds.css deployment/web/theme.compiled.css`. the build writes there only after the first `start-app!` (before: `theme-cache/web/`) |
| Building the StyleGallery module | skills/learned-stylegallery.md | T: the gallery-as-twin method holds. `mxcli theme apply` and gallery MDL become SCSS on disk plus Mendix CLI page writes |
| A CSS change shows nothing | skills/learned-css-that-never-applied.md | N |

### Each build row (lead dispatches, helper writes)

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Dispatching a helper for a row | skills/module-brief.md | T: paste the row's Build steps line and the views of its Reads into the helper prompt. A Reads name missing = merge that row first |
| Helper starts a row | skills/module-brief.md | T: the brief is the one input. Ignore "Domain MDL" and mdlsource pointers |
| Placing any document | skills/module-folder-convention.md | T: folder from the brief's Document folder plan. Confirm in the view output after the write, never a module root |
| Creating an entity; calling a module security-ready | skills/security-is-not-a-later-script.md | T: entity and its access rules in the same `apply`. Ready = `(role-matrix 'M)` + `(access-view 'M)`, not SHOW SECURITY MATRIX |
| Microflow with a loop or >20 activities | skills/microflow-preflight.md | T: tier and checklist before the first line. MDL067/`mxcli check` = `(loop-pitfalls 'M.MF)` + `(complex-microflows 'M 25 10)` after the write |
| Button or popup that commits | skills/learned-popup-feedback-pattern.md | T: owes the user feedback. MDL `show message` = the show-message activity per server skill `mendix-microflows` |
| Popup microflow with a retry branch | skills/learned-popup-navigation.md | N: close before you show |
| Page or snippet, before the first widget | skills/ui-preflight-pages.md | T: wireframe, tokens, gallery reuse, cross-check. `mxcli impact/callers` = `(usages 'X)`; DESCRIBE PAGE = `(page-view 'M.P)` |
| Writing or reviewing a page | skills/design-spacing.md | N: Atlas spacing classes are the same in Mendix CLI |
| Building, designing or reviewing a workflow | skills/learned-workflow-runtime.md; shape: skills/workflow-structure-rules.md | T: the shape rules hold for any writer. `mxcli check` = `(diagnostics 'M 'error)` + `bin/mendix-gate.sh check` |
| Collapsible sidebar nav | skills/learned-sidebar-collapse-icons.md | T: an icon per menu item, written with the forms `(navigation-view)` prints; CSS part as written |
| A constant, a key, a PAT | skills/learned-constants-and-secrets.md | T: values live in the Default configuration; a start reads them on 11.18 with CLI 0.9; on 11.16 and 11.17 `bin/mendix-constants.sh body` (through apply) first writes them into the MicroflowConstants custom setting (mendixcli-gotchas.md B-2), re-run after every constant change. A secret for a local run: `app/.mendix-cache/cli/constants.json` or `MX_<Module>_<Constant>` in the server's (or `mendix app run`'s) environment, read at a start from stopped; the env var wins (VERIFIED 0.0.7-beta, 2026-12-11). Values reach the model only through the project secrets route (PROJECT.md), never an MCP call. The PAT section (`mxcli auth login`, `~/.mxcli/auth.json`, `MENDIX_PAT`): no Mendix CLI command takes a PAT, because none searches or downloads the Marketplace; download .mpk files by hand, or from the Marketplace API with a PAT (mendixcli-gotchas.md, Marketplace import). The `exec.sh` refusal on a missing constant: none here, `mendix app check` and the start log (exit 104) catch it |

### After each merge

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Gate per row, before the next row | skills/iterative-build-loop.md | T: next row only after this one passes: dry run clean, `apply`, merge, `(save!)`, `bin/mendix-gate.sh check` = `(build ok)`, row's coverage items checked. The `done-` rename = `bin/row-close.sh <row> <paths>`. Skip exec.sh, SP reopen. Loop: skills/mendixcli-build-loop.md |
| After every page row | skills/ui-loop.md | T: `(save!)`, 0.x: `(start-app!)`; 11.16.x: `(start-app! 'keep-data)`, one lib.js `shot()`, four questions. Ignore exec.sh, `--watch`, app-restart.sh |

### PROVE and RUN rows (testing)

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Before calling a module tested; re-run after a change | skills/testing-shape.md | T: UI + Data rungs and the false-green register hold. Lane = what the merged branch changed (UI-only vs logic). `mxcli docker/run` = `(start-app!)`. Unit lane: `bin/warm-app.sh test <Module>` on the warm app, `bin/mendix-gate.sh test <Module>` with no app up (testflows, 11.18+) |
| Seed data needed; pages empty | skills/fixture-seeding.md | T: choose rows by use. Channel = AcceptanceSeed module flow or the UI. The data-keeping start (`mendixcli-gotchas.md`) keeps them. Read and set rows: `(app-query …)`, `(execute-app-oql! …)` |
| Setting up the e2e harness | skills/e2e-harness-base.md | T: suite shape and widget discovery hold. Helpers = lib.js. DB assertions: `(app-query …)`, `psql` on PostgreSQL. Faults between two systems: `bin/link-proxy.js`. Stack bring-up: `mxcli docker run/status/reload/down` and `run --local` = the lead's data-keeping start (`mendixcli-gotchas.md`), `(app-status)`, `(stop-app!)` (shell fallback `mendix app run`, empty database); a run configuration = `(start-app! '(configuration "Test"))` (11.16.x adds `'keep-data`). `.mxcli/runtime.log` = `(app-log 'error)`. `--hub` tunnel: none, not available on this route. `mxcli test --attach` / `--test-endpoint` / `mxcli test --local` and the MxTest after-startup repair: none apply; unit tests are native testflows (`bin/mendix-gate.sh test`) (seed and assert with `(run-microflow! 'M.Flow)`, mendixcli-gotchas.md). `alter settings runtime (AfterStartupMicroflow ...)` = `(transform! (ref (settings-part 'RuntimeSettings)) ...)`, server skill `mendix-app`. "A gate build breaks the running client" holds: restart after `bin/mendix-gate.sh build` (gotchas). Scheduled events: see gotchas B-11 |
| Writing a testflow, or one is green and nobody has seen it red | skills/unit-test.md | N: which flow, break it once, what it leaves behind |
| Writing a scenario run | project-bin/journeys-lib.js (project: tests/lib.js) | Mendix CLI: login, xas-checked logout, `step()`, `pickCombo`, `shot` |
| Proving a module's journey | skills/journey-proof.md | T: claims, named positive controls and verdict rules hold. Runner = lib.js `step()`, not journey-runner.js (spawns `mxcli oql`). Data rung = `(app-query …)`, or the UI as a second role. No OTel |
| Writing a journey contract | skills/journey-examples.md | T: use its fields (persona, claim, requirement pointer, control) per scenario; executed by lib.js |
| An e2e step reports a UI defect | skills/e2e-locators-that-lie.md | N: the shared copy is the newer one; PT copy also N |
| Beyond the happy path: fault classes as journeys, once for the whole app | skills/unhappy-path-testing.md | T: DESCRIBE = `(page-view)` / `(entity-view)` for required fields and lengths |
| On demand: a click does nothing, or pages no journey opens | skills/wiring-sweep.md | T: `mxcli playwright snapshot/click` = `playwright-cli` or lib.js. Element list from `(page-view 'M.P)`, page set from `(documents 'Page 'M)` |
| On demand: fuzz net before a public demo, about 50 actions per role | skills/monkey-test.md | T: rules hold. monkey.js has no mxcli call but needs the toolkit harness's helpers.js/config.js: port the rules to a lib.js script |
| A grid or list shows empty | skills/empty-widget-triage.md | T: UI / data / security split holds. SHOW SECURITY MATRIX = `(role-matrix 'M)`; DESCRIBE ENTITY = `(entity-view 'M.E)`; rebuild = the data-keeping start (`mendixcli-gotchas.md`); row count = `(app-query …)` |
| Load test, on request only | skills/load-test.md | N |

### Module close

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Claiming READY for a module or the app (the baseline `ready` row) | skills/mendixcli-build-loop.md | bin/ready.sh was cut (lean-2). Write no READY line (gate-check Stage 6 FAILs a hand-written one); report done as the module-close results: `bin/mendix-gate.sh build`, `bin/gate-check.sh <p> 5` / `6`, journeys, LOOK. The `.mpr-snapshots/.build-ready-pass` stamp gate-check writes is read only by exec.sh |
| Is the module done | skills/module-review.md | T: first the five close steps of `mendixcli-build-loop.md` § Module close (access, coverage walk, LOOK at 390 + 1280, ledger to `built`, counts); 1–2 = helper `apply` + `bin/mendix-gate.sh check`; 3 PROVE = lib.js journeys; 4 LOOK over every page of `(documents 'Page 'M)`; 4b says what is measured and what is UNMEASURED, 4c–4e unaided; 5 confirm with the denominator |
| Module LOOK, or pages after a fix | skills/fast-look.md | N |
| Model side of the review | server skill `mendix-review` (load with `(skill 'mendix-review)`) | Mendix CLI: `(review-view 'M)`, `(unused-documents 'M)`, `(naming-view 'M)` |
| On demand: the modules pass, the process does not chain | skills/process-coherence-pass.md | T: QUAL004 / catalog graph = `(unused-documents 'M)`, `(module-edges '(M ...))`, `(usages)`, `(pages-showing 'M.E)`. |
| Loop bodies in a module | skills/microflow-loop-antipatterns.md | T: `(loop-pitfalls 'M.MF)` + `(microflow-view 'M.MF)` in place of app-facts MDL |
| A review pass runs more than once | skills/improvement-register.md | N: skip the "Ingesting mxcli lint" section |
| A report is about to be published | skills/finding-disposition.md | N |

### End of the run

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Every requirement claimed by a built row | skills/coverage-ledger.md | T: ledgers are in architecture/modules/. coverage-check.sh has no mxcli call. Acceptance cells written as SHOW/DESCRIBE: re-run them by hand as Mendix CLI views |
| End of a build+test cycle | skills/test-result-audit.md | R: reads the test plan, `tests/results.jsonl` and the page of `node bin/test-report.js` |
| Narrated proof for a stakeholder | skills/e2e-evidence-report.md | T: DB evidence = before/after in the UI; logs = `(app-log)` |
| Release build done (RELEASE CANDIDATE, package start PASS); "is it demo-ready" | skills/build-judge.md, agents/judge-agent.md | N: a fresh judge-agent; `bin/judge-video.js`, `bin/judge-report.js`. Done = its verdict DEMO-READY (normal mode) |
| Retrospective | skills/close-the-loop.md | T: Mendix CLI trap → mendixcli-gotchas.md; Mendix CLI defect → REPORT.md; decision → PROJECT.md. Skip close-task.sh, `mxcli brain`, BUILD-LOG |

## 1b. Upstream files that still name mxcli, MDL or exec.sh

Moved to `ham/MXCLI-TRANSLATIONS.md` §1b (on demand): open it when a file not in §1 names mxcli, MDL, exec.sh or
`SHOW MODULES`. Its rule, kept here: a row that says **not available** has no Mendix CLI form; do the "instead",
or record `Waived <item>: no Mendix CLI equivalent` in PROJECT.md, never improvise a command.

## 2. Cut from this fork (not on any route)

Do not look for a cut file; a skill that still names one: follow its method, use the translation. The list is
`ham/MXCLI-TRANSLATIONS.md` §2; the reasons are in HAM-PORT.md.

## 3. Agents

The agents in `agents/` are the Mendix CLI versions (build-agent replaces mdl-agent). Their bodies follow the arm-B
rewrite: a build helper writes Scheme on its own branch, `read` dry run until clean, `apply`, never merges, never saves,
never starts the app; the test helper never calls `start-app!` (one MCP client per server, the lead's). ba-agent and
architect-agent are Stage 2-4 roles and unchanged apart from a banner.
