# Routing on Mendix CLI (Stages 5 to 7)

Which toolkit file fires when, in a project built with Mendix CLI 11.16 (formerly HAM) instead of mxcli.
Stages P to 4 route as in the original toolkit (CLAUDE.md, `conversion-runbook.md` §1-3): they do not touch the
model engine. From Stage 5 on, this file is the router; the loop itself is `skills/mendixcli-build-loop.md`.

Adapted from the arm-B routing of an earlier HAM run (example-app, 2026-10-26, every file opened), with
HAM rc.10 names moved to 11.16: the entry skill is `mendix` (was `mendix-model`), the kit files are `mendixcli-*`
(were `ham-*`), and the per-row gate is `bin/mendix-gate.sh check` (`mendix check`, 0 errors). Paths are relative to
this toolkit; `<company-brain>/skills/...` are skills of an optional private company brain; with no brain wired, skip those rows. Classes:

- **N**: use as written (judgement, test method, Playwright, screenshots).
- **T**: the method holds but the file names mxcli/MDL; the note gives the Mendix CLI translation. When a T file
  names an mxcli command the note does not translate, skip that command, keep the method.
- Server skill: load on the MCP server with `(skill 'name)`; never copy its text into the project.

Mendix CLI views used below (MCP `read` unless marked): `(find-name "X" 'Page)`, `(usages 'M.E.A)`, `(entity-view 'M.E)`,
`(page-view 'M.P)`, `(microflow-view 'M.MF)`, `(navigation-view)`, `(security-view)`, `(role-matrix 'M)`, `(access-view 'M)`,
`(documents 'Page 'M)`, `(review-modules)`, `(review-view 'M)`, `(unused-documents 'M)`, `(naming-review 'M)`, `(module-edges '(M ...))`,
`(pages-showing 'M.E)`, `(loop-pitfalls 'M.MF)`, `(complex-microflows 'M 25 10)`, `(diagnostics-of 'M 'error)`; through `apply`:
`(save!)`, `(start-app! 'keep-data)`, `(app-log 'error)`. These names were checked on rc.10; on 11.16 load the server
skill (`mendix-review`, `mendix-project`) before the first use and trust it over this list.

## 0. The Stage 5-7 core (always)

| When | File |
|---|---|
| Stage 5 start, keep open | skills/mendixcli-build-loop.md |
| Stage 5 start, keep open; Stage 6 proofs | skills/mendixcli-app-rules.md |
| Stage 5 start: TEST-PLAN rows from the BRD (journeys, controls, unhappy cases) | skills/journey-proof.md, skills/unhappy-path-testing.md |
| Every entity row, every "module security-ready" | skills/security-is-not-a-later-script.md |
| Stage 6 close (gate-check 6 needs one line each in docs/progress/STAGE6-CLOSE.md) | skills/unhappy-path-testing.md, skills/journey-proof.md, skills/security-is-not-a-later-script.md |
| Before the first row, before a helper, a call fails oddly | skills/mendixcli-gotchas.md |
| Before writing any Lisp form | skills/mendixcli-idioms.md, then server skill `mendix` and the domain skill |
| Per row | project `bin/mendixcli-pack.sh`, `bin/row.sh`, `bin/mendix-gate.sh`; script in `scripts/<row>.scm` |
| Server | project `bin/mendix-serve.sh start|stop|status|env` |
| App (shell route, `mendix app run`) | project `bin/app-run.sh` |
| Constant changed, module imported | project `bin/mendix-constants.sh body` through apply, then `(save!)` |
| Helpers | agents/build-agent.md, test-agent.md, gate-agent.md (Sonnet), review-agent.md (Opus) |
| Built-in DB keeps or loses data | ham/DB-PERSISTENCE.md |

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
| Starting a helper or a fix round | skills/dispatching.md | N: Sonnet for row/test/gate helpers, Opus lead and review-agent (agents/); fresh agent, not fork |
| Stage 5 or 6 discipline | bin/runbook-slice.sh | T: no mxcli call. Run `runbook-slice.sh 5` / `6` for the gate rules only. BUILD = helper's Scheme on its branch; GATE = `read` dry run, `apply`, merge, `(save!)`, `bin/mendix-gate.sh check` |
| A STOP or workaround costs a detour (also a mendixcli-gotchas.md line) | skills/retesting-learned-rules.md | T: probe on 11.16: `read` dry run, `apply` on a throwaway branch, `bin/mendix-gate.sh check`; write the verdict back into mendixcli-gotchas.md |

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
| Designing or reviewing a page | ~/Mendix/company-brain/skills/calm-ui.md | N |
| A page with more than one grid | ~/Mendix/company-brain/skills/one-main-grid-tabs.md | N |
| Workflow task page or inbox | ~/Mendix/company-brain/skills/task-page-pattern.md | T: `list snippets in WorkflowCommons` = `(documents 'Snippet 'WorkflowCommons)` |
| Designing or reviewing a workflow's shape | skills/workflow-structure-rules.md | T: the shape rules hold for any writer. The MDL "proven / hand-add in SP" table does not apply. `mxcli check` = `(diagnostics-of 'M 'error)` + `bin/mendix-gate.sh check` |
| Collapsible sidebar nav | skills/learned-sidebar-collapse-icons.md | T: an icon per menu item, written with the forms `(navigation-view)` prints; CSS part as written |
| File upload on a page | skills/learned-file-upload-widget.md | T: FileDocument specialisation, create/delete flows, grants, upload proof by Playwright `setInputFiles` hold. The MDL section and CE0463 round-trip are mxcli |
| A constant, a key, a PAT | skills/learned-constants-and-secrets.md | T: values live in the Default configuration; `bin/mendix-constants.sh body` (through apply) writes them into the MicroflowConstants custom setting (mendixcli-gotchas.md B-2), re-run after every constant change. No `.mxcli/constants.json`. Values reach the model only through the project secrets route (PROJECT.md), never an MCP call |
| GenAI agents | skills/mendix-agents.md | T: JSON schema, tool microflows, KB loading hold. Create documents with Mendix CLI (`mendix-integrations`), not MDL `create agent` |
| Copilot chat panel | skills/mendix-agent-ui.md | T: four-layer route holds; placement through Mendix CLI page writes |
| Standing up agents (key import, model binding) | skills/mendix-agent-setup.md | T: mostly runtime UI. The GenAI key reaches the model only through the project secrets route, never in an MCP call |
| "Is there a best practice for this" | skills/mendix-best-practices-index.md | T: the lint column = server skill `mendix-review` queries |

### After each merge

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Gate per row, before the next row | skills/iterative-build-loop.md | T: next row only after this one passes: dry run clean, `apply`, merge, `(save!)`, `bin/mendix-gate.sh check` = `(build ok)`, row's coverage items checked. The `done-` rename = TIMELOG row + `Step <n>` commit. Skip exec.sh, SP reopen. Loop: skills/mendixcli-build-loop.md |
| After every page row | skills/ui-loop.md | T: `(save!)`, `(start-app! 'keep-data)`, one lib.js `shot()`, four questions. Ignore exec.sh, `--watch`, app-restart.sh |
| Any claim that a UI works | ~/Mendix/company-brain/skills/verify-rendered-ui-by-looking.md | N |

### PROVE and RUN rows (testing)

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Before calling a module tested; re-run after a change | skills/testing-shape.md | T: UI + Data rungs and the false-green register hold. Lane = what the merged branch changed (UI-only vs logic). `mxcli docker/run` = `(start-app!)`. Unit lane: none on Mendix CLI |
| Seed data needed; pages empty | skills/fixture-seeding.md | T: choose rows by use. Channel = AcceptanceSeed module flow or the UI. `(start-app! 'keep-data)` keeps them. No SQL channel |
| Setting up the e2e harness | skills/e2e-harness-base.md | T: suite shape and widget discovery hold. Helpers = lib.js. No DB-assertion instrument on Mendix CLI: say so |
| Writing a scenario run | project-bin/journeys-lib.js (project: tests/lib.js) | Mendix CLI: login, xas-checked logout, `step()`, `pickCombo`, `shot` |
| Proving a module's journey | skills/journey-proof.md | T: claims, named positive controls and verdict rules hold. Runner = lib.js `step()`, not journey-runner.js (spawns `mxcli oql`). Data rung = read the row back in the UI as a second role. No OTel |
| Writing a journey contract | skills/journey-examples.md | T: use its fields (persona, claim, requirement pointer, control) per scenario; executed by lib.js |
| Any UI test run | ~/Mendix/company-brain/skills/ui-safety-net.md | T: guards a–c (sign-out, error dialog, console/HTTP) hold. Guard d reads `.mxcli/runtime.log`: use `(app-log 'error)` over the action window. Skip OTel |
| An e2e step reports a UI defect | skills/e2e-locators-that-lie.md | N: the shared copy is the newer one; PT copy also N |
| Beyond the happy path | skills/unhappy-path-testing.md | T: DESCRIBE = `(page-view)` / `(entity-view)` for required fields and lengths |
| Every module before done; a click does nothing | skills/wiring-sweep.md | T: `mxcli playwright snapshot/click` = `playwright-cli` or lib.js. Element list from `(page-view 'M.P)`, page set from `(documents 'Page 'M)` |
| Fuzz net after journeys pass | skills/monkey-test.md | T: rules hold. monkey.js has no mxcli call but needs the toolkit harness's helpers.js/config.js: port the rules to a lib.js script |
| A grid or list shows empty | skills/empty-widget-triage.md | T: UI / data / security split holds. SHOW SECURITY MATRIX = `(role-matrix 'M)`; DESCRIBE ENTITY = `(entity-view 'M.E)`; rebuild = `(start-app! 'keep-data)`; no OQL count |
| Validation messages vanish; date input odd | ~/Mendix/company-brain/skills/mendix-runtime-validation-race-and-native-date.md | N |
| Parallel runs; a batch over 20 min | ~/Mendix/company-brain/skills/trial-licence-budget.md | T: 6-seat and 2–4 h limits hold. licence-budget.py reads `.mxcli/runtime.log`: count seats by hand, look for licence lines in `(app-log)`. Seat jam fix = restart (keep-data) |
| Load test, on request only | skills/load-test.md | N |

### Module close

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Is the module done | skills/module-review.md | T: 1–2 = helper `apply` + `bin/mendix-gate.sh check`; 3 PROVE = lib.js journeys + wiring sweep; 4 LOOK over every page of `(documents 'Page 'M)`; design-audit.js absent, so 4c–4e unaided and say so; 5 confirm with the denominator |
| Model side of the review | server skill `mendix-review` (load with `(skill 'mendix-review)`) | Mendix CLI: `(review-view 'M)`, `(unused-documents 'M)`, `(naming-review 'M)` |
| UX audit, screenshot discipline | skills/learned-skill-ux-audit.md | T: DESCRIBE PAGE dumps = `(page-view)`; "SP restarted after exec" = a `start-app!` after the last save |
| Every 2–3 modules | skills/process-coherence-pass.md | T: QUAL004 / catalog graph = `(unused-documents 'M)`, `(module-edges '(M ...))`, `(usages)`, `(pages-showing 'M.E)`. Count modules by hand (no coherence-cadence input) |
| Module tangles | skills/module-dependency-review.md | T: dependencies.json = `(module-edges '(...))` |
| Loop bodies in a module | skills/microflow-loop-antipatterns.md | T: `(loop-pitfalls 'M.MF)` + `(microflow-view 'M.MF)` in place of app-facts MDL |
| A review pass runs more than once | skills/improvement-register.md | N: skip the "Ingesting mxcli lint" section |
| A gate goes green | ~/Mendix/company-brain/skills/sense-gates-not-just-green.md | N |
| Findings from several passes → one list | ~/Mendix/company-brain/skills/findings-to-triage-plan.md | N |
| A report is about to be published | skills/finding-disposition.md | N |
| Whole-app UI pass | ~/Mendix/company-brain/skills/full-ui-loop.md | T: SHOW MODULES = `(review-modules)`; drop the Docker/DB section; `start-app! 'keep-data` |
| Full e2e asked; unsure which test skill | skills/full-harness-audit.md | T: its routing holds; its mxcli stage lines map to the rows above |

### End of the run

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Every requirement claimed by a built row | skills/coverage-ledger.md | T: ledgers are in architecture/modules/. coverage-check.sh has no mxcli call. Acceptance cells written as SHOW/DESCRIBE: re-run them by hand as Mendix CLI views |
| End of a build+test cycle | skills/test-result-audit.md | T: audit lib.js results, screenshots and REPORT.md in place of docs/report.json; DESCRIBE USER ROLE = `(security-view)` |
| Narrated proof for a stakeholder | skills/e2e-evidence-report.md | T: DB evidence = before/after in the UI; logs = `(app-log)` |
| Every number in REPORT.md | ~/Mendix/company-brain/skills/honest-figures-no-zero-for-missing-file.md | N |
| A Mendix CLI defect to write up | skills/bug-submission-checklist.md | T: pin 11.16, repro as a `read`/`apply` script, a negative control; into REPORT.md (no file-bugs.sh) |
| Retrospective | skills/close-the-loop.md | T: Mendix CLI trap → mendixcli-gotchas.md; Mendix CLI defect → REPORT.md; decision → PROJECT.md. Skip close-task.sh, `mxcli brain`, BUILD-LOG |
| Demo package outside the repo | skills/share-demo-package.md | N |
| Demo film | skills/record-demo-video.md, skills/demo-recording-polish.md | N |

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

The full list with reasons is in HAM-PORT.md.

## 3. Agents

The agents in `agents/` are the Mendix CLI versions (build-agent replaces mdl-agent). Their bodies follow the arm-B
rewrite: a build helper writes Lisp on its own branch, `read` dry run until clean, `apply`, never merges, never saves,
never starts the app; the test helper never calls `start-app!` (one MCP client per server, the lead's). ba-agent and
architect-agent are Stage 2-4 roles and unchanged apart from a banner.
