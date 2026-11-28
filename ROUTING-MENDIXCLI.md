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
| The lead, Stages 5-7, before the first row of a session: the loop, the evidence each gate reads, when to open what | skills/mendixcli-lead-card.md |
| Stage 5 start, keep open | skills/mendixcli-build-loop.md |
| Stage 5 start, keep open; Stage 6 proofs | skills/mendixcli-app-rules.md |
| Stage 5 start: TEST-PLAN rows from the BRD (journeys, controls, unhappy cases) | skills/journey-proof.md, skills/unhappy-path-testing.md |
| Every entity row, every "module security-ready" | skills/security-is-not-a-later-script.md |
| Stage 6 close (gate-check 6 needs one line each in docs/progress/STAGE6-CLOSE.md) | skills/unhappy-path-testing.md, skills/journey-proof.md, skills/security-is-not-a-later-script.md |
| Before the first row, before a helper, a call fails oddly | skills/mendixcli-gotchas.md (install, toolchain, JDK, PostgreSQL route: skills/mendixcli-gotchas-toolchain.md; Marketplace, Java actions, REST forms, HAM conflicts: skills/mendixcli-gotchas-modules.md) |
| An `.mpr` you did not just create: merge two copies, move a module between apps, another Mendix version | skills/mendixcli-existing-app.md (STOP: merge exit 2 or a `modeler-merge-marker` file; the upgrade save is one-way) |
| Before writing any Lisp form | skills/mendixcli-idioms.md, then server skill `mendix` and the domain skill |
| Per row | project `bin/mendixcli-pack.sh`, `bin/row.sh`, `bin/mendix-gate.sh`; script in `scripts/<row>.scm` |
| Server | project `bin/mendix-serve.sh start|stop|status|env` |
| App (shell route, `mendix run-app`) | project `bin/app-run.sh` |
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
| A command refused or blocked | skills/agent-permission-friction.md | T: allow-list and reshaping rules hold. `./mxcli exec`, `bin/exec.sh --patch` = MCP `apply` (shell: `bin/row.sh apply <row>`) + `bin/mendix-gate.sh check`; no snapshot, no BUILD-LOG |
| User asks for a change mid-run | skills/change-intake.md | T: CR row in PROJECT.md `## Change log` before touching the model. MDL + `exec.sh --cr CR-NN` = the row script, CR id in its header comment and the `Step <n>` commit message |
| Applying or proving a CR | skills/change-intake-detail.md | T: as the row above; proof a CR ran = script header + `Step <n>` commit, not a BUILD-LOG row |
| Starting a helper or a fix round | skills/dispatching.md | T: model tier on every call (agents/ frontmatter); fresh agent, not fork. HAM's several-agents model: one lead-made branch per helper, ownership by module, layers, `'check` before each merge. The lead merges, saves and starts the app |
| Stage 5 or 6 discipline | bin/runbook-slice.sh | T: no mxcli call. Run `runbook-slice.sh 5` / `6` for the gate rules only. BUILD = helper's Scheme on its branch; GATE = `apply` (a `read` preview first only when destructive or unsure: lisp-rules rule 12), merge, `(save!)`, `bin/mendix-gate.sh check` |

### Before the first module

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Stage 5 start | skills/walking-skeleton.md | T: one entity, flow, page, nav item, demo user, lib.js journey and screenshot. exec.sh gate = `bin/mendix-gate.sh check` + `(start-app!)` |
| Porting ds.css into the theme | project-bin/check-design-portability.sh | N: script, no mxcli call; lints design/ds.css |
| First `start-app!` after the theme port | project-bin/check-design-reaches-app.sh | T: no mxcli call. Pass both paths: `design/ds.css deployment/web/theme.compiled.css`. the build writes there only after the first `start-app!` (before: `theme-cache/web/`) |
| Building the StyleGallery module | skills/learned-stylegallery.md | T: the gallery-as-twin method holds. `mxcli theme apply` and gallery MDL become SCSS on disk plus Mendix CLI page writes |
| A CSS change shows nothing | skills/learned-css-that-never-applied.md | N: computed-style read before any rewrite; a class's carriers = `(page-view 'M.P)` |

### Each build row (lead dispatches, helper writes)

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Dispatching a helper for a row | project-bin/mendixcli-pack.sh (project: bin/) | Mendix CLI: replaces context-pack.sh. Exit 1 = merge the missing Reads step first |
| Helper starts a row | skills/module-brief.md | T: the brief is the one input, read through the pack. Ignore "Domain MDL" and mdlsource pointers |
| Placing any document | skills/module-folder-convention.md | T: folder from the brief's Document folder plan (in the pack). Confirm in the view output after the write, never a module root |
| Creating an entity; calling a module security-ready | skills/security-is-not-a-later-script.md | T: entity and its access rules in the same `apply`. Ready = `(role-matrix 'M)` + `(access-view 'M)`, not SHOW SECURITY MATRIX |
| Microflow with a loop or >20 activities | skills/microflow-preflight.md | T: tier and checklist before the first line. MDL067/`mxcli check` = `(loop-pitfalls 'M.MF)` + `(complex-microflows 'M 25 10)` after the write |
| Button or popup that commits | skills/learned-popup-feedback-pattern.md | T: owes the user feedback. MDL `show message` = the show-message activity per server skill `mendix-microflows` |
| Popup microflow with a retry branch | skills/learned-popup-navigation.md | N: close before you show; review in `(microflow-view 'M.MF)` |
| Page or snippet, before the first widget | skills/ui-preflight-pages.md | T: wireframe, tokens, gallery reuse, cross-check. `mxcli impact/callers` = `(usages 'X)`; DESCRIBE PAGE = `(page-view 'M.P)` |
| Writing or reviewing a page | skills/design-spacing.md | T: Atlas spacing classes are the same in Mendix CLI. MDL `Class:` = the widget's `class` in the row script, read back with `(page-view 'M.P)`; skip `examples/stylegallery/` |
| Designing or reviewing a page | <company-brain>/skills/calm-ui.md | N |
| A page with more than one grid | <company-brain>/skills/one-main-grid-tabs.md | N |
| Workflow task page or inbox | <company-brain>/skills/task-page-pattern.md | T: `list snippets in WorkflowCommons` = `(documents 'Snippet 'WorkflowCommons)` |
| Designing or reviewing a workflow's shape | skills/workflow-structure-rules.md | T: the shape rules hold for any writer. The MDL "proven / hand-add in SP" table does not apply. `mxcli check` = `(diagnostics-of 'M 'error)` + `bin/mendix-gate.sh check` |
| Collapsible sidebar nav | skills/learned-sidebar-collapse-icons.md | T: an icon per menu item; the form is UNVERIFIED: `(apropos "menu")`, read back with `(navigation-view)`; CSS part as written |
| A constant, a key, a PAT | skills/learned-constants-and-secrets.md | T: a secret for a local run goes in the local secret channel `app/.mendix-cache/cli/constants.json` (keys `"<Module>.<Constant>"`), read by `start-app!` at each start, the model keeps an empty default: proven (V 11.16.1, probeC 08). `MX_<Module>_<Constant>` in the environment of the MCP server or of `mendix run-app` is VERIFIED (11.16.1, Linux x64, 2026-11-28): it beats constants.json and a shared configuration value. A non-secret value: the Default configuration, written into the runtime by `bin/mendix-constants.sh body` (through apply; gotchas B-2), re-run after every constant change. Values reach the model only through the project secrets route (PROJECT.md), never an MCP call |

### After each merge

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Gate per row, before the next row | skills/iterative-build-loop.md | T: next row only after this one passes: `apply` clean (dry run first only when destructive: lisp-rules rule 12), merge, `(save!)`, `bin/mendix-gate.sh check` prints `GATE check PASS`, row's coverage items checked. The `done-` rename = TIMELOG row + `Step <n>` commit. Skip exec.sh, SP reopen. Loop: skills/mendixcli-build-loop.md |
| After every page row | skills/ui-loop.md | T: `(save!)`, `(start-app! 'keep-data)` (read `(applied …)`: `reload` ~2 s, `restart` ~13 s for the domain model, no stop between), one lib.js `shot()`, four questions. No fidelity score. Module LOOK: `node bin/look-shots.js <Module>` (every page as each role, 1280 + 390, review skeleton), fill each "what I saw" cell, `--close` |
| Any claim that a UI works | <company-brain>/skills/verify-rendered-ui-by-looking.md | N |

### PROVE and RUN rows (testing)

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Before calling a module tested; re-run after a change | skills/testing-shape.md | T: UI + Data rungs and the false-green register hold. Data rung = UI read-back or an assert microflow run with `(run-microflow! 'Mod.Flow)`. Lane = what the merged branch changed (UI-only vs logic). Unit: a throwing `TEST_` flow run with `run-microflow!` 1.5 s apart (UnitTesting module: needs Marketplace credentials, not run by us); trace: the `Call microflow M.F` count in `(app-trace 100)`, +1 per step (probeC 30-33, 70) |
| Seed data needed; pages empty | skills/fixture-seeding.md | T: choose rows by use. Seed flow + `(run-microflow!)`, assert flow `failed` then `finished` (calls 1.5 s apart, F-5), accounts by `add-demo-user!`. `(save-app-data! 'clean)` once, `(restore-app-data! 'clean)` before each run (probeC 20-23). No SQL channel |
| Setting up the e2e harness | skills/e2e-harness-base.md | T: suite shape and widget discovery hold. Helpers = lib.js. No SQL channel; the debugger reads objects at a breakpoint (`paused-object`, probeC 50): say which you used |
| Writing a scenario run | project-bin/journeys-lib.js (project: tests/lib.js) | Mendix CLI: login, xas-checked logout, `step()`, `pickCombo`, `shot` |
| Proving a module's journey | skills/journey-proof.md | T: claims, named positive controls and verdict rules hold. Runner = lib.js `step()`, not journey-runner.js (spawns `mxcli oql`). Data rung = read the row back in the UI as a second role, an assert microflow or the debugger. Order rung: `Call microflow M.F` count in `(app-trace 100)` (probeC 33) |
| Writing a journey contract | skills/journey-examples.md | Mendix CLI: the lib.js helper table, what `step()` counts as PASS, the `record()` fields |
| Any UI test run | <company-brain>/skills/ui-safety-net.md | T: guards a–c (sign-out, error dialog, console/HTTP) hold. Guard d reads `.mxcli/runtime.log`: use `(app-log 'error)` over the action window. Skip OTel |
| An e2e step reports a UI defect | skills/e2e-locators-that-lie.md | N: the shared copy is the newer one; PT copy also N |
| Beyond the happy path | skills/unhappy-path-testing.md | T: DESCRIBE = `(page-view)` / `(entity-view)` for required fields and lengths |
| Every module before done; a click does nothing | skills/wiring-sweep.md | T: `node bin/wiring-sweep.js <Module>` (lib.js + MCP; writes `.claude/loop/sweep/<Module>/sweep.md`). Element list from `(page-view 'M.P)`, page set from `(documents 'Page 'M)`; destructive clicks restored with `restore-app-data!` |
| Fuzz net after journeys pass | skills/monkey-test.md | T: rules hold. NOT RUN with the reason, or a lib.js script with `(app-trace 100)` and `(app-log 'error)` as the server arm |
| A grid or list shows empty | skills/empty-widget-triage.md | T: UI / data / security split holds. SHOW SECURITY MATRIX = `(role-matrix 'M)`; DESCRIBE ENTITY = `(entity-view 'M.E)`; rebuild = `(start-app! 'keep-data)`; no OQL count |
| Validation messages vanish; date input odd | <company-brain>/skills/mendix-runtime-validation-race-and-native-date.md | N |
| Parallel runs; a batch over 20 min | <company-brain>/skills/trial-licence-budget.md | T: 6-seat and 2–4 h limits hold. licence-budget.py reads `.mxcli/runtime.log`: read `(app-status)` (`license`, `sessions`) and `(app-statistics)`. 6 sessions, the 7th sign-in HTTP 560 (probeC 101). Seat jam fix = restart (keep-data) |
| Load test, on request only | skills/load-test.md | N: target picked by response size, said in the report; `(app-trace 100)` shows what requests ran (probeC 31); helpers = lib.js; `(app-log 'error)` |

### Module close

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Is the module done | skills/module-review.md | T: 1–2 = helper `apply` + `bin/mendix-gate.sh check`; 3 PROVE = lib.js journeys + wiring sweep; 4 LOOK over every page of `(documents 'Page 'M)` with `bin/look-shots.js`; design-audit.js, page-audit.js and look-ledger reshoot are not runnable here (they need mxcli), so 4c–4e unaided and say so; 5 confirm with the denominator |
| Model side of the review | server skill `mendix-review` (load with `(skill 'mendix-review)`) | Mendix CLI: `(review-view 'M)`, `(unused-documents 'M)`, `(naming-view 'M)` |
| Every 2–3 modules | skills/process-coherence-pass.md | T: QUAL004 / catalog graph = `(unused-documents 'M)`, `(module-edges '(M ...))`, `(usages)`, `(pages-showing 'M.E)`. Count modules by hand (no coherence-cadence input) |
| Loop bodies in a module | skills/microflow-loop-antipatterns.md | T: `(loop-pitfalls 'M.MF)` + `(microflow-view 'M.MF)` in place of app-facts MDL |
| A review pass runs more than once | skills/improvement-register.md | N: skip the "Ingesting mxcli lint" section |
| A gate goes green | <company-brain>/skills/sense-gates-not-just-green.md | N |
| Findings from several passes → one list | <company-brain>/skills/findings-to-triage-plan.md | N |
| A report is about to be published | skills/finding-disposition.md | N: fix class = row script, manual step or data repair; the hook is silent on lib.js runs, gate-check 5 and 6 is the backstop |
| Whole-app UI pass | <company-brain>/skills/full-ui-loop.md | T: SHOW MODULES = `(review-modules)`; drop the Docker/DB section; `start-app! 'keep-data` |

### End of the run

| Trigger | File | Class: note / Mendix CLI translation |
|---|---|---|
| Every requirement claimed by a built row | skills/coverage-ledger.md | T: ledgers are in architecture/modules/. coverage-check.sh has no mxcli call. Acceptance cells are Mendix CLI views; re-run by hand, nothing re-runs them |
| End of a build+test cycle | skills/test-result-audit.md | N: reads tests/results.jsonl, STAGE6-CLOSE.md and GATE-LOG.tsv |
| Narrated proof for a stakeholder | skills/e2e-evidence-report.md | T: DB evidence = before/after in the UI or an assert microflow (`run-microflow!`); logs = `(app-log 'error)` |
| Every number in REPORT.md | <company-brain>/skills/honest-figures-no-zero-for-missing-file.md | N |
| Retrospective | skills/close-the-loop.md | T: Mendix CLI trap or defect → the project's docs/progress/FINDINGS.md + CHANGELOG-HAM.md, then `bin/harvest-learnings.sh`; decision → PROJECT.md |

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
rewrite: a build helper writes Lisp on its own lead-made branch, `apply` (a `read` preview only when destructive or unsure, lisp-rules rule 12), never merges,
never saves, never starts the app (`skills/dispatching.md`); the test helper never calls `start-app!`. ba-agent and
architect-agent are Stage 2-4 roles and unchanged apart from a banner.
