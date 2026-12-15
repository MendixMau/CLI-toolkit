# Routing on Mendix CLI (Stages 5 to 7)

Which toolkit file fires when, in a project built with Mendix CLI 11.16 (formerly HAM) instead of mxcli.
Stages P to 4 route as in the original toolkit (CLAUDE.md, `conversion-runbook.md` §1-3): they do not touch the
model engine. From Stage 5 on, this file is the router; the loop itself is `skills/mendixcli-build-loop.md`.

Adapted from the arm-B routing of an earlier HAM run (example-app, 2026-10-26, every file opened), with
HAM rc.10 names moved to 11.16: the entry skill is `mendix` (was `mendix-model`), the kit files are `mendixcli-*`
(were `ham-*`), and the per-row gate is `bin/mendix-gate.sh check` (`mendix check`, 0 errors). Paths are relative to
this toolkit; `<company-brain>/skills/...` are skills of an optional private company brain: `bin/wire-company-brain.sh <project-root> <company-brain-dir>` points a project at it (agents read `<company-brain-dir>/ROUTING.md`); with no brain wired, skip those rows. No script reads them. Classes:

- **N**: use as written (judgement, test method, Playwright, screenshots).
- **T**: the method holds but the file names mxcli/MDL; the note gives the Mendix CLI translation. When a T file
  names an mxcli command the note does not translate, skip that command, keep the method.
- Server skill: load on the MCP server with `(skill 'name)`; never copy its text into the project.

Mendix CLI views used below (MCP `read` unless marked): `(find-name "X" 'Page)`, `(usages 'M.E.A)`, `(entity-view 'M.E)`,
`(page-view 'M.P)`, `(microflow-view 'M.MF)`, `(navigation-view)`, `(security-view)`, `(role-matrix 'M)`, `(access-view 'M)`,
`(documents 'Page 'M)`, `(review-modules)`, `(review-view 'M)`, `(unused-documents 'M)`, `(naming-view 'M)`, `(module-edges '(M ...))`,
`(pages-showing 'M.E)`, `(loop-pitfalls 'M.MF)`, `(complex-microflows 'M 25 10)`, `(diagnostics-of 'M 'error)`; through `apply`:
`(save!)`, `(start-app! 'keep-data)`, `(app-log 'error)`. These names were checked on rc.10; on 11.16 load the server
skill (`mendix-review`, `mendix-project`) before the first use and trust it over this list.

## 0. The Stage 5-7 core (always)

| When | File |
|---|---|
| Stage 5 start, keep open | skills/mendixcli-build-loop.md |
| Stage 5 start, keep open; Stage 6 proofs | skills/mendixcli-app-rules.md |
| Stage 5 start: TEST-PLAN rows from the BRD (journeys, controls) | skills/journey-proof.md |
| Every entity row, every "module security-ready" | skills/security-is-not-a-later-script.md |
| Stage 6 close (gate-check 6 needs one line each in docs/progress/STAGE6-CLOSE.md) | skills/journey-proof.md, skills/security-is-not-a-later-script.md |
| Last Stage 6 step, before the judge: one light unhappy pass on the release package (`final-unhappy:` line) | skills/unhappy-path-testing.md |
| Before the first row, before a helper, a call fails oddly | skills/mendixcli-gotchas.md |
| Before writing any Scheme form (11.16 builds: Lisp) | skills/mendixcli-idioms.md, then server skill `mendix` and the domain skill |
| Per row | project `bin/mendixcli-pack.sh`, `bin/row.sh`, `bin/mendix-gate.sh`; script in `scripts/<row>.scm` |
| Server | project `bin/mendix-serve.sh start|stop|status|env` |
| App (shell route, `mendix run-app`) | project `bin/app-run.sh` |
| Constant changed, module imported | project `bin/mendix-constants.sh body` through apply, then `(save!)` |
| Helpers | agents/build-agent.md, test-agent.md, gate-agent.md (Sonnet), review-agent.md (Opus) |
| Built-in DB keeps or loses data | ham/DB-PERSISTENCE.md |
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
| Starting a helper or a fix round | skills/dispatching.md | T: Sonnet for row/test/gate helpers, Opus lead and review-agent (agents/); fresh agent, not fork. "One writer per `.mpr` (`exec.sh`)" = one MCP client per server, the lead's; helpers `apply` on their own branch, the lead merges. No `bin/project-facts.sh` or `.mxcli/project-facts.md`: put the MCP server port (`.mendix-port`; it is NOT the app's port) and the app URL (from the `start-app!` result), `bin/` script names and `tests/lib.js` in the brief by hand. "`exec.sh` prints restart needed" / `app-restart.sh` = the lead's `(start-app! 'keep-data)`; a helper never starts or stops the app |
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
| Dispatching a helper for a row | project-bin/mendixcli-pack.sh (project: bin/) | Mendix CLI: replaces context-pack.sh. Exit 1 = merge the missing Reads step first |
| Helper starts a row | skills/module-brief.md | T: the brief is the one input, read through the pack. Ignore "Domain MDL" and mdlsource pointers |
| Placing any document | skills/module-folder-convention.md | T: folder from the brief's Document folder plan (in the pack). Confirm in the view output after the write, never a module root |
| Creating an entity; calling a module security-ready | skills/security-is-not-a-later-script.md | T: entity and its access rules in the same `apply`. Ready = `(role-matrix 'M)` + `(access-view 'M)`, not SHOW SECURITY MATRIX |
| Microflow with a loop or >20 activities | skills/microflow-preflight.md | T: tier and checklist before the first line. MDL067/`mxcli check` = `(loop-pitfalls 'M.MF)` + `(complex-microflows 'M 25 10)` after the write |
| Button or popup that commits | skills/learned-popup-feedback-pattern.md | T: owes the user feedback. MDL `show message` = the show-message activity per server skill `mendix-microflows` |
| Popup microflow with a retry branch | skills/learned-popup-navigation.md | N: close before you show |
| Page or snippet, before the first widget | skills/ui-preflight-pages.md | T: wireframe, tokens, gallery reuse, cross-check. `mxcli impact/callers` = `(usages 'X)`; DESCRIBE PAGE = `(page-view 'M.P)` |
| Writing or reviewing a page | skills/design-spacing.md | N: Atlas spacing classes are the same in Mendix CLI |
| Designing or reviewing a page | <company-brain>/skills/calm-ui.md | N |
| A page with more than one grid | <company-brain>/skills/one-main-grid-tabs.md | N |
| Workflow task page or inbox | <company-brain>/skills/task-page-pattern.md | T: `list snippets in WorkflowCommons` = `(documents 'Snippet 'WorkflowCommons)` |
| Designing or reviewing a workflow's shape | skills/workflow-structure-rules.md | T: the shape rules hold for any writer. The MDL "proven / hand-add in SP" table does not apply. `mxcli check` = `(diagnostics-of 'M 'error)` + `bin/mendix-gate.sh check` |
| Collapsible sidebar nav | skills/learned-sidebar-collapse-icons.md | T: an icon per menu item, written with the forms `(navigation-view)` prints; CSS part as written |
| A constant, a key, a PAT | skills/learned-constants-and-secrets.md | T: values live in the Default configuration; `bin/mendix-constants.sh body` (through apply) writes them into the MicroflowConstants custom setting (mendixcli-gotchas.md B-2), re-run after every constant change. A secret for a local run: `app/.mendix-cache/cli/constants.json` or `MX_<Module>_<Constant>` in the server's (or `mendix run-app`'s) environment, read at a start from stopped; the env var wins (VERIFIED 0.0.7-beta, 2026-12-11). Values reach the model only through the project secrets route (PROJECT.md), never an MCP call. The PAT section (`mxcli auth login`, `~/.mxcli/auth.json`, `MENDIX_PAT`): no Mendix CLI command takes a PAT, because none searches or downloads the Marketplace; skip it, download .mpk files by hand (Marketplace row below). The `exec.sh` refusal on a missing constant: none here, `mendix check` and the start log (exit 104) catch it |

### After each merge

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Gate per row, before the next row | skills/iterative-build-loop.md | T: next row only after this one passes: dry run clean, `apply`, merge, `(save!)`, `bin/mendix-gate.sh check` = `(build ok)`, row's coverage items checked. The `done-` rename = TIMELOG row + `Step <n>` commit. Skip exec.sh, SP reopen. Loop: skills/mendixcli-build-loop.md |
| After every page row | skills/ui-loop.md | T: `(save!)`, `(start-app! 'keep-data)`, one lib.js `shot()`, four questions. Ignore exec.sh, `--watch`, app-restart.sh |
| Any claim that a UI works | <company-brain>/skills/verify-rendered-ui-by-looking.md | N |

### PROVE and RUN rows (testing)

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Before calling a module tested; re-run after a change | skills/testing-shape.md | T: UI + Data rungs and the false-green register hold. Lane = what the merged branch changed (UI-only vs logic). `mxcli docker/run` = `(start-app!)`. Unit lane: none on Mendix CLI |
| Seed data needed; pages empty | skills/fixture-seeding.md | T: choose rows by use. Channel = AcceptanceSeed module flow or the UI. `(start-app! 'keep-data)` keeps them. No SQL channel |
| Setting up the e2e harness | skills/e2e-harness-base.md | T: suite shape and widget discovery hold. Helpers = lib.js. No DB-assertion instrument on Mendix CLI: say so. Stack bring-up: `mxcli docker run/status/reload/down` and `run --local` = the lead's `(start-app! 'keep-data)`, `(app-status)`, `(stop-app!)` (shell fallback `bin/app-run.sh` = `mendix run-app`, empty database); a run configuration = `(start-app! 'keep-data '(configuration "Test"))`. `.mxcli/runtime.log` = `(app-log 'error)`. `--hub` tunnel: none, not available on this route. `mxcli test --attach` / `--test-endpoint` / `mxcli test --local` and the MxTest after-startup repair: no unit-test runner, so none of those sections apply (seed and assert with `(run-microflow! 'M.Flow)`, mendixcli-gotchas.md). `alter settings runtime (AfterStartupMicroflow ...)` = `(transform! (ref (settings-part 'RuntimeSettings)) ...)`, server skill `mendix-app`. "A gate build breaks the running client" holds: restart after `bin/mendix-gate.sh build` (gotchas). Scheduled events: see gotchas B-11 |
| Writing a scenario run | project-bin/journeys-lib.js (project: tests/lib.js) | Mendix CLI: login, xas-checked logout, `step()`, `pickCombo`, `shot` |
| Proving a module's journey | skills/journey-proof.md | T: claims, named positive controls and verdict rules hold. Runner = lib.js `step()`, not journey-runner.js (spawns `mxcli oql`). Data rung = read the row back in the UI as a second role. No OTel |
| Writing a journey contract | skills/journey-examples.md | T: use its fields (persona, claim, requirement pointer, control) per scenario; executed by lib.js |
| Any UI test run | <company-brain>/skills/ui-safety-net.md | T: guards a–c (sign-out, error dialog, console/HTTP) hold. Guard d reads `.mxcli/runtime.log`: use `(app-log 'error)` over the action window. Skip OTel |
| An e2e step reports a UI defect | skills/e2e-locators-that-lie.md | N: the shared copy is the newer one; PT copy also N |
| Beyond the happy path: the final pass only, never per module | skills/unhappy-path-testing.md | T: DESCRIBE = `(page-view)` / `(entity-view)` for required fields and lengths |
| Every module before done; a click does nothing | skills/wiring-sweep.md | T: `mxcli playwright snapshot/click` = `playwright-cli` or lib.js. Element list from `(page-view 'M.P)`, page set from `(documents 'Page 'M)` |
| Fuzz net: one case of the final unhappy pass, about 50 actions per role | skills/monkey-test.md | T: rules hold. monkey.js has no mxcli call but needs the toolkit harness's helpers.js/config.js: port the rules to a lib.js script |
| A grid or list shows empty | skills/empty-widget-triage.md | T: UI / data / security split holds. SHOW SECURITY MATRIX = `(role-matrix 'M)`; DESCRIBE ENTITY = `(entity-view 'M.E)`; rebuild = `(start-app! 'keep-data)`; no OQL count |
| Validation messages vanish; date input odd | <company-brain>/skills/mendix-runtime-validation-race-and-native-date.md | N |
| Parallel runs; a batch over 20 min | <company-brain>/skills/trial-licence-budget.md | T: 6-seat and 2–4 h limits hold. licence-budget.py reads `.mxcli/runtime.log`: count seats by hand, look for licence lines in `(app-log)`. Seat jam fix = restart (keep-data) |
| Load test, on request only | skills/load-test.md | N |

### Module close

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Claiming READY for a module or the app (the baseline `ready` row) | bin/ready.sh | No Mendix CLI equivalent: NOT USABLE on this route. Its look denominator `.claude/loop/look/owed.tsv` is written only by exec.sh (cut), so it prints NOT MEASURED, never READY. Write no READY line (gate-check Stage 6 FAILs a READY line ready.sh did not write); report done as the module-close results: `bin/mendix-gate.sh build`, `bin/gate-check.sh <p> 5` / `6`, journeys, LOOK. The `.mpr-snapshots/.build-ready-pass` stamp gate-check writes is read only by exec.sh |
| Is the module done | skills/module-review.md | T: first the five close steps of `mendixcli-build-loop.md` § Module close (access, coverage walk, LOOK at 390 + 1280, ledger to `built`, counts); 1–2 = helper `apply` + `bin/mendix-gate.sh check`; 3 PROVE = lib.js journeys + wiring sweep; 4 LOOK over every page of `(documents 'Page 'M)`; design-audit.js absent, so 4c–4e unaided and say so; 5 confirm with the denominator |
| Model side of the review | server skill `mendix-review` (load with `(skill 'mendix-review)`) | Mendix CLI: `(review-view 'M)`, `(unused-documents 'M)`, `(naming-view 'M)` |
| Every 2–3 modules | skills/process-coherence-pass.md | T: QUAL004 / catalog graph = `(unused-documents 'M)`, `(module-edges '(M ...))`, `(usages)`, `(pages-showing 'M.E)`. Count modules by hand (no coherence-cadence input) |
| Loop bodies in a module | skills/microflow-loop-antipatterns.md | T: `(loop-pitfalls 'M.MF)` + `(microflow-view 'M.MF)` in place of app-facts MDL |
| A review pass runs more than once | skills/improvement-register.md | N: skip the "Ingesting mxcli lint" section |
| A gate goes green | <company-brain>/skills/sense-gates-not-just-green.md | N |
| Findings from several passes → one list | <company-brain>/skills/findings-to-triage-plan.md | N |
| A report is about to be published | skills/finding-disposition.md | N |
| Whole-app UI pass | <company-brain>/skills/full-ui-loop.md | T: SHOW MODULES = `(review-modules)`; drop the Docker/DB section; `start-app! 'keep-data` |

### End of the run

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Every requirement claimed by a built row | skills/coverage-ledger.md | T: ledgers are in architecture/modules/. coverage-check.sh has no mxcli call. Acceptance cells written as SHOW/DESCRIBE: re-run them by hand as Mendix CLI views |
| End of a build+test cycle | skills/test-result-audit.md | T: audit lib.js results, screenshots and REPORT.md in place of docs/report.json; DESCRIBE USER ROLE = `(security-view)` |
| Narrated proof for a stakeholder | skills/e2e-evidence-report.md | T: DB evidence = before/after in the UI; logs = `(app-log)` |
| Every number in REPORT.md | <company-brain>/skills/honest-figures-no-zero-for-missing-file.md | N |
| Release build done (RELEASE CANDIDATE, package start PASS); "is it demo-ready" | skills/build-judge.md, agents/judge-agent.md | N: a fresh judge-agent; `bin/judge-video.js`, `bin/judge-report.js`. Done = its verdict DEMO-READY |
| Retrospective | skills/close-the-loop.md | T: Mendix CLI trap → mendixcli-gotchas.md; Mendix CLI defect → REPORT.md; decision → PROJECT.md. Skip close-task.sh, `mxcli brain`, BUILD-LOG |

## 1b. Upstream files that still name mxcli, MDL or exec.sh

These files are upstream text and are not rewritten here (merges stay cheap). Each row translates the instructions an
agent meets in them on this route. "MDL script" anywhere means a Scheme row script, `scripts/<row>.scm`, sent through
`read` then `apply` (skills/mendixcli-build-loop.md); "mdl-agent" means build-agent; "`mxcli check`" means
`bin/mendix-gate.sh check`; "mxbuild gate" means `bin/mendix-gate.sh build`; "SHOW MODULES" means `(review-modules)`
through `read`. A row that says **not available** has no Mendix CLI form: do the "instead", or record a waiver in
PROJECT.md (`Waived <item>: no Mendix CLI equivalent`), never improvise a command. Commands below were checked against
`mendix --help` and `(describe ...)` on 0.0.7-beta (2026-12-09).

| File (where it names mxcli) | Translation on this route |
|---|---|
| skills/architecture-blueprint.md (Step 1, Step 3 "created via `CREATE ASSOCIATION` in mxcli", Step 5 OI-2/OI-4) | Cross-module associations are written with `add-association!` (or `add-domain!`) in the owning module's row script. OI-4 "mxcli known bugs" = skills/mendixcli-gotchas.md; `bug-logs/mxcli-bugs.md` is cut |
| skills/architecture-blueprint.md Step 4 (fit-gap: `SHOW MODULES`, "Workaround (mxcli limitation)", `mxcli marketplace search/install`) | Module name of a Buy = as `(review-modules)` or `(marketplace-modules)` lists it after import. Workaround verdict = a Mendix CLI limitation (gotchas line or "not available" here). Search: **not available**; look the module up on the Marketplace website and record its name and version in the row. Install: Step 0 of brd-to-build-plan.md (next row) |
| skills/brd-to-build-plan.md Step 0 (import confirmed Marketplace modules); line "`mxcli --version` is 0.30 or later (`mxcli git merge`)" | Download each .mpk from the Marketplace website by hand (no CLI download), dependencies first, then `(import-module! "path/x.mpk")` through `apply` (it saves; `(describe 'import-module!)` on 0.0.7-beta), or with the server stopped `mendix module-import <x.mpk> <App.mpr>`. Then `(update-widgets! 'Module)`, `(update-design-properties! 'Module)`, `(save!)`, `bin/mendix-gate.sh check`, and `bin/mendix-constants.sh body` (gotchas). A widget .mpk goes to `widgets/`. Parallel slices: condition 4 = `(branch! 'x)` / `(merge! 'x 'check)` on one server (gotchas "Helper branch flow"); `mendix merge BASE MINE THEIRS` merges .mpr files |
| skills/marketplace-catalogue.md (`mxcli marketplace search "<name>"`) | **Not available**: confirm each name on the Marketplace website and write "checked on the site, <date>" in the row; the catalogue's names stay UNVERIFIED until then |
| skills/architecture-blueprint.md 7b A ("per `multi-app-system.md`"), skills/marketplace-catalogue.md sso-oidc row (`multi-app-system.md` for role mapping) | `multi-app-system.md` is cut (lean kit). **Multi-app is unsupported on this route for now (issue #9)**: gate-check, the Stage 6 proof, the obligations and `tests/lib.js` give one verdict per project root, and `bin/mendix-serve.sh` keeps one state dir per root. A CONFIRMED multi-app scope is built as: one Mendix project per app at `apps/<App>/<App>.mpr`, every script run with `MENDIX_PROJECT=apps/<App>/<App>.mpr`; one MCP server per app with its own port and state dir (a small project wrapper `bin/apps.sh <App> serve/gate ...` that sets them; a field build used MCP 7340+n, runtime 8080+n, admin 8090+n); contracts first: `architecture/integration-contracts.md` names every endpoint, payload, the app that owns each shared record and the session, and cross-app identity and role mapping, before the second app's first script. Record `ASSUMED: multi-app without kit support (#9)` in PROJECT.md. Expect one gate verdict for all apps; a module close row must still spell `mendix-gate.sh build <Module>` beside the wrapper (wrapper only: Stage 4 FAILs "no bin/mendix-gate.sh build <Module> close row for: <Apps>") |
| skills/checkpoints/checkpoint-build.md (Q1 "MDL layer strategy", "exec.sh mxbuild gate + SP reopen") | Q1 asks the same question about row scripts; record it as `Row script strategy:`. The gate per phase = `bin/mendix-gate.sh check` per row and `bin/mendix-gate.sh build` at module close; no SP reopen (no Studio Pro on this route) |
| skills/checkpoints/checkpoint-template.md, checkpoint-architecture.md, checkpoint-design.md, checkpoint-scope.md ("no MDL before CAC-5", "Phase 7 MDL generation") | Read MDL as row scripts; the gates are unchanged |
| skills/checkpoints/checkpoint-cutover.md (`bin/file-bugs.sh`, "toolkit/mxcli bugs") | Cut. Mendix CLI defects go to `docs/progress/FINDINGS.md` and a gotchas line via `bin/harvest-learnings.sh` (build loop, Stage 7) |
| skills/poc-build.md (`mxcli theme create --from <css>`, `theme apply`, `bin/exec.sh --commit-first`, `mxcli test`, exec approval mode) | Theme: **not available** as one command; port the CSS as SCSS per server skill `mendix-ui-design`, then `(start-app! 'keep-data)` compiles a Sass change into the running app (`(applied styling)`); check with project-bin/check-design-reaches-app.sh. Writes: row scripts through `apply` after a git commit; `mxcli test` skipped as the skill already says. Exec approval = the lead's own `apply` |
| skills/design-artifacts.md (`mxcli theme create <name> --from <css>`) | Same as poc-build: SCSS per server skill `mendix-ui-design`, no theme command |
| skills/platform-link.md (`mxcli fix hashes`, `./bin/exec.sh` replay, `mxcli git merge teamserver/main`, `mx diff`) | `fix hashes`: **not available**; after a checkout run `bin/mendix-gate.sh check` and report a refusal as a finding. Replay = re-`apply` the kept `scripts/<row>.scm`. Model-aware merge = `mendix merge BASE MINE THEIRS` (.mpr files) or MCP `merge!` between branches; `mx diff` = `mendix diff BASE MINE [out.json]` |
| skills/learned-constants-and-secrets.md | See its row under "Each build row" (PAT section included) |
| skills/e2e-harness-base.md | See its row under "PROVE and RUN rows" (stack bring-up included) |
| skills/dispatching.md | See its row under "Every session" (project facts, restarts included) |
| skills/report-schema.md (`SHOW MODULES`, `.mxcli/catalog.db`, `mxcli run --local` identity, "no `mxcli exec` without approval") | Module names from `(review-modules)`. Catalog reads = MCP views (`usages`, `documents`, `entity-view`); no catalog.db. Port identity = the URL `start-app!` returned for this project. `needsApproval` holds for any `apply` |
| skills/review-checklists.md (`mxcli diff-local`) | `mendix diff BASE MINE` (two .mpr files, e.g. a worktree of the base commit) or `(view-branch ...)` against main |
| skills/mendix-service-seam.md (published OData/REST, "passes mxcli", `impact`/`refs`) | Writing: server skill `mendix-integrations` (`(skill 'mendix-integrations)`); published REST: the repair row in mendixcli-idioms.md. `impact`/`refs` = `(usages 'M.E.A)`. The "grep the MDL" count = grep `scripts/*.scm` and `(microflow-view ...)` |
| skills/rest-integration-first-time-right.md (`mxcli test` runner) | The text already says what to do; shorter route: `(run-microflow! 'M.Test)` through `apply` on an app the lead started, `finished` vs `failed` (gotchas) |
| skills/small-project-tier.md (Stages 5-6 "unchanged: exec.sh, gate-agent after every exec") | The Stage 5-6 loop is skills/mendixcli-build-loop.md: gate-agent after every merge |
| skills/brd-generation.md, skills/kb-generation.md ("From BRD to MDL", `CREATE PERSISTENT ENTITY` / `CREATE MICROFLOW` / `CREATE PAGE`) | The BRD is read the same way; its layers become row scripts with `add-entity!`/`add-domain!`, `create-microflow!`, `create-page!` (server skills `mendix-domain-model`, `mendix-microflows`, `mendix-pages`) |
| skills/bootstrap-project.md (`mxcli init` ordering, mxcli invocation style, `mxcli setup mxbuild`, mxcli's bundled `.ai-context/skills/`) | `bin/init-project.sh` replaces `mxcli init` (HAM-PORT.md). Invocation style = the `mendix` binary `bin/mendix-bin.sh` prints. MxBuild = `mendix toolchain list|download` (gotchas). Bundled skills = the server's `(skill 'mendix)` family, `mendix export-skills <dir>` to read them offline; Oracle Forms and K2/Nintex sources = server skill `mendix-migration` |
| agents/README.md (upstream agent set: mdl-agent drafts MDL, `mxcli check`, never `mxcli exec`) | The agents installed on this route are `agents/*.md` (build, gate, test, review, check, ba, architect), §3 below; build-agent replaces mdl-agent |
| agents/ba-agent.md, agents/architect-agent.md ("never run `mxcli exec`", domain MDL pointers) | Their banner applies: read "never `apply`"; domain names come from `(entity-view 'M.E)` or the brief, not a domain MDL file |
| Files that only say "Applies to: any mxcli project" (gate-check-file-locations.md, image-transcription.md, qa-loop-goal-pattern.md, wizard-walkthrough.md, review-checklists.md, report-schema.md) | Any project on this route |

## 2. Cut from this fork (not on any route)

Removed because they run or teach mxcli, MDL, catalog.db, `.mxcli/` or Studio Pro live edit. Do not look for them;
a skill that still names one: follow its method, use the translation above.

- MDL: learned-mdl-preflight, bin/mdl-rules.sh, bin/mdl-scan.sh, learned-microflow-patterns, mdl-cookbook-*,
  build/mdl/, learned-page-patterns, oneshot-page-structure-patterns, learned-mdl-cannot-express, learned-dg2-patterns,
  learned-datagrid-customcontent-binding, learned-workflow-patterns, learned-detection-gaps,
  project-bin/check-page-shell.sh, project-bin/page-fidelity.js. Server skills `mendix-pages`, `mendix-workflows`,
  `mendix-microflows` cover the writing.
- mxcli runners: bin/exec-approval.sh, project-bin/exec.sh, context-pack.sh (→ mendixcli-pack.sh),
  verify-module.sh, app-facts.sh, conformance-check.sh, graph-sweep.sh, test-stack-up.sh, lint-gate.sh,
  constants-audit.sh, coherence-cadence.sh, build-plan-status.sh, lint-that-actually-runs, unit-test,
  harness-architecture, learned-db-assertions, bin/run-hub.sh, preview-over-hub-tunnel.
- Defect ledger: bug-logs/mxcli-bugs.md, bin/bug-lookup.sh, bin/file-bugs.sh. Mendix CLI defects go to
  `docs/progress/FINDINGS.md` and a gotchas line.
- Studio Pro and Docker: mpr-corruption-and-sp-load-errors, restart-sp-reopen-and-hang-detection,
  scriptable-sp-verification, learned-local-db-confusion, snapshot/restore-mpr.
- The mxcli wiring: bin/wire-agents.sh, bin/init-agents.sh (agents are installed by bin/init-project.sh).

- Lean kit (branch kit-lean): migration and existing-app skills, company brain, demo video, multi-app, GenAI agent skills,
  tests/ except the HAM-relevant fixtures, bug-logs, pipelines, evals, contrib. See LEAN.md. Rows for them are gone from the tables above.

The full list with reasons is in HAM-PORT.md.

## 3. Agents

The agents in `agents/` are the Mendix CLI versions (build-agent replaces mdl-agent). Their bodies follow the arm-B
rewrite: a build helper writes Scheme on its own branch, `read` dry run until clean, `apply`, never merges, never saves,
never starts the app; the test helper never calls `start-app!` (one MCP client per server, the lead's). ba-agent and
architect-agent are Stage 2-4 roles and unchanged apart from a banner.
