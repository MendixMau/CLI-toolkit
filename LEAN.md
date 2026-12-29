# LEAN.md: the lean Mendix Agent Harness kit (branch kit-lean, from kit-round-1)

Goal: a short route and method text in Mendix CLI 11.16 forms. Input: the toolkit audit.
Tracked files 1423 to 284 (markdown 422 to 121). Skills 151 to 81 files. mxcli/MDL mentions in skills/*.md 1656 to 167.
## Cut, by folder (before to after)
- tests 715 to 26 (kept run-tests.sh, wave2 runner, fixtures for gate, routing, status, journeys, interview gate)
- Removed whole: bug-logs 84, pipelines 100, contrib 44, evals 43, examples 23, fixtures 16, lint-rules 19,
  process 23, docs 8, commands 3, AGENTS/CHANGELOG/CONTRIBUTING, toolkit-guide.html
- skills 151 to 81 (migration, existing-app, brain, demo video, multi-app, GenAI agents, generated rules, examples);
  58 rows left skill-routing.tsv, routing re-rendered. bin 80 to 69, project-bin 31 to 29, claude-hooks 9 to 8
- Audit corrections: most of bin/, bin/lib, project-tests/e2e are CUT in files.tsv but gate-check, status, init and the
  harness load them, so they stay. Also kept: source-triage, query-the-model, measured-claims, load-test,
  tool-output-is-not-ground-truth, mendix-service-seam, platform-link.

## Adapted to Mendix CLI (method kept; a "No Mendix CLI equivalent" line where none exists)
- First: unhappy-path-testing, journey-proof, testing-shape, security-is-not-a-later-script, module-review,
  iterative-build-loop (849 to 257 lines), learned-stylegallery.
- Then 24: brd-to-build-plan, module-brief, module-folder-convention, workflow-structure-rules, ui-preflight-pages,
  microflow-preflight, constants-and-secrets, popup-feedback, multilingual-app, rest-integration, platform-link,
  agent-roles, tool-output-is-not-ground-truth, measured-claims, query-the-model, wiring-sweep, empty-widget-triage,
  process-coherence-pass, improvement-register, microflow-loop-antipatterns, walking-skeleton, ui-loop,
  e2e-harness-base, design-artifacts.

## Routing: the night run never opened the proofs
- skill-routing.tsv: security-is-not-a-later-script, journey-proof, unhappy-path-testing are baseline, lead at Stage 5.
- mendixcli-build-loop.md, ROUTING-MENDIXCLI.md: TEST-PLAN at Stage 5 start, security on every entity row.
- gate-check.sh 6 stays PENDING in a Mendix CLI project until docs/progress/STAGE6-CLOSE.md has one
  `<skill>: <evidence>` line per proof. test, build and review agents name the skills.
## Not done
- Still mxcli text: conversion-runbook (35), checkpoint-build, brd-generation, change-intake-detail,
  architecture-blueprint, report-schema, sidebar-collapse-icons, agent-permission-friction, README, agents/README,
  HAM-PORT, CLAUDE.md prose. The existing-app branches of status.sh and gate-check are live again (below); mentions of cut skills
  remain in CLAUDE.md, README and artifact-manifest.tsv.
- Lisp forms in adapted text come from ROUTING-MENDIXCLI.md and idioms, not run on a live 11.16 server.
- Dropped tests that already failed on base or need cut scripts. Still failing as on base: test-routing-tier, portability.
## Kit round 2 (branch kit-round-2, from kit-lean f49599ed): the Stage 6 gate becomes strict
Evidence: pilot project round 2 (KIT-ROUND-2-PROPOSAL.md). H2 scored below H after its fix round: a close that counted fix-run results, journeys that opened the form directly, one date in one month, actor taken from client-writable objects, rules 1/8/9 "partial" and the gate green.
1. gate-check.sh 6: every `T-<n>` named in STAGE6-CLOSE.md needs an all-PASS newest run in tests/results.jsonl newer than the last row of GATE-LOG.tsv; `app-rule N: partial` fails without a dated `ACCEPTED-RISK:` line in DECISIONS.md. tests/lib.js `record()` writes results.jsonl.
2. journey-proof: journeys open from the tap a user makes, carried context is asserted.
3. App rule 5: every time-based feed fires changes this month, next month, across a year boundary.
4. App rule 10 (new): acting user from `$currentUser`; review row S2 in the security checklist and review-agent.
5. App rules 1, 8, 9 are gate rows (`app-rule N: PASS|N/A`) at Stage 6 close.
Tests: tests/wave2/test-stage6-proof.sh (14 cases). Routing re-rendered.

## Verify
    for f in $(git ls-files '*.sh'); do bash -n $f; done
    bin/render-routing.sh --check          # about 2 min
    bash tests/run-tests.sh; bash tests/wave2/run-all.sh   # includes test-stage6-proof.sh
    mkdir /tmp/p && git -C /tmp/p init -q && bin/init-project.sh /tmp/p && bin/gate-check.sh /tmp/p 6

## Restored 2026-12-27: the migration route and the module rule
Owner's rule: only mxcli/MDL-specific material should have been cut. These were cut with it and were not. The lists above stay as they were written.
- **Ten skills**, from upstream, adapted where a line was an mxcli command: migration-pipeline, migrate-general, migrate-outsystems, assess-migration, source-os11, os-xml-schema, source-node-express-react, extractor-quality-loop, corpus-extraction-integrity, learned-skill-scope-delta. All on demand, no baseline words.
- **Three pipelines**: `pipelines/outsystems`, `pipelines/java-angular`, `pipelines/node-express-react`. They read legacy source and write BRDs. Left out: the MDL generator of the OutSystems one (nothing on the BRD path calls it).
- **`modularize-domain.md`** in full. Business capabilities are the candidate modules; one module plus folders is the fallback. Today's short version opened with "start from one module", and a 20-entity app with separate areas ended as one module.
- **Still absent, because they need mxcli:** the rehost pipeline (`upstream/pipelines/mendix-mpr/`) and its skill. The other cuts above were not reviewed here.

## Restored 2026-12-27: Mendix build knowledge
Cut as "MDL skills", but the lessons are about Mendix. Rewritten short for the Mendix CLI, on demand; the upstream texts keep the long stories.
- **Four guides:** `learned-microflow-patterns` (takes in the microflow cookbook), `learned-page-patterns` (takes in `learned-dg2-patterns`), `oneshot-page-structure-patterns`, `learned-detection-gaps`.
- **Lessons of the lint rules and of `learned-mdl-preflight`** went into the guides that were still here: `mendixcli-traps`, `microflow-preflight`, `ui-preflight-pages`, `architecture-blueprint`, `must-haves`, and one line in `mendixcli-app-rules`.
- **Stay out, because they are mxcli or MDL:** statement syntax, `ALTER PAGE`, `SHOW` and `DESCRIBE` reading, BUG numbers, canvas annotations as MDL, the lint engine, `learned-mdl-cannot-express`, `learned-datagrid-customcontent-binding`.
- **Five lint rules came back on 2026-12-28, the engine did not** (CONV020, ERR001, MPR018, SEC008, SEC011): a planted mistake for each passed `mendix app check` unseen. `mendix-gate.sh lint` runs them only where mxcli happens to be installed, on a copy of the model, as advice; nothing needs mxcli and nothing fails without it.

## Restored 2026-12-27: change an existing app, and change review
- **Three guides**, from upstream, with every model read, gate and proof in Mendix CLI form: `existing-app-change.md`, `existing-app-assurance.md`, `change-review.md`. All on demand.
- **The entry mode**: intake Q1, `kickoff.sh --mode change`, both runbooks. This mode does not owe the marks that read the whole of a new app (walking skeleton, design-reaches-app, workflow count, the look at the sign-in page). A hand-written `architecture/app-dossier.md` counts as the map.
- **The script that makes the review pack** (`review-branch.sh`) is back since 2026-12-28, see "splitting an app, branch review" below. The map is back since 2026-12-28, see "app map" below.
- **Dropped from the texts:** `mxcli brain plan` (the coverage ledger does it), the BSON patch route, the full MDL diff (`mendix legacy diff` does it), the Marketplace diff (no CLI equivalent known).

## Restored 2026-12-28: delivery
- **Three guides**, on demand, from upstream and rewritten for the Mendix CLI: `deploy-to-sandbox.md`, `handoff-to-studio-pro.md` (with the hand-over page `docs/handover.md`), `teamserver-alignment.md`.
- **`platform-link.md`**: "Teach Team Server a commit made elsewhere" is back, as an ordinary git merge beside the project plus `bin/mendix-merge.sh`, in place of the replay script it needed upstream.
- **`bin/mendix-constants.sh list`** does the work of the cut `constants-audit.sh`: every constant with a verdict, never a value; also the demo users.
- **The gate names a missing hand-over page** at Stage 7 of a full build. It never blocks, and a small app or a changed app does not owe it.
- **Taken in, not as files:** what is not mxcli in `preview-over-hub-tunnel.md` (proxy, proof of the new build, a real call) is in `deploy-to-sandbox.md`; in `mpr-corruption-and-sp-load-errors.md` (a commit can carry half a model) in `teamserver-alignment.md`.
- **Stays out, because it is mxcli:** storage hash repair and script replay after a merge, the hub tunnel itself.
- **Decided on 2026-12-28:** buttons on the sign-in page that sign in as a demo user are back, on the builder's own machine only ("demo and support" below).

## Restored 2026-12-28: page checks at module close
- **Accessibility (axe), page title and H1, demo data**: the parts of `design-audit` and `check-page-shell` that need only the running app. They run inside `bin/fast-look.sh`, which already visits every page per role, so there is no second runner, no new obligation and nothing that blocks. Without axe-core the result is UNMEASURED.
- **Was on main already, not built twice:** fields without a label and lists without an empty text (`look-dom-check.js`), and lists that are empty for one role on a fresh start (`demo-coverage.js`).
- **Left out:** design-audit's class and design-token audit and the rest of check-page-shell (layout and page column): they read the model through mxcli. Landmarks: no axe rule for them is in WCAG A or AA.

## Restored 2026-12-28: workflows at run time
- **`learned-workflow-runtime.md`**, on demand: the run-time lessons of `learned-workflow-patterns` (14,133 words) in about 2,750, with one complete Scheme example that ran. The probed table of what a form can write is in `workflow-structure-rules.md` §11.
- **Stay out, because they are mxcli or MDL:** version gates by BUG number, the `$Type` census, terminator and caption patch scripts, MDL syntax, `DESCRIBE` and catalog defects, `.mpr` byte checks, snapshot bisecting, lint codes.
- **Dropped, because no longer needed:** the ways around a missing split or decision (a form writes both, and they ran), and the hand-made link as the only way to get data on a task page (a page with a second parameter gets it from the engine).
- **Dropped, because not checked again:** an empty container that crashes a page, a shared error page for a step, and `= empty` on an association as a general rule.
- **Dropped, because not checked on this version:** the Java code that completes a task as another user (`Core.getUser`, `Core.initializeSession`, a microflow call in that session, `Core.logout`). The guide keeps one FIELD line that it worked once.
- **Dropped, because not true here:** "targeting by role name hides the tasks from administrators". In a running app someone with `System.Administrator` saw every task, and opened and approved one without being targeted. The guide now warns about that instead.

## Restored 2026-12-28: test report and release questions

- **`project-bin/test-report.js`** (new; the job of the old report engine): `reports/test-report.html` from the test plan and `tests/results.jsonl`, what did not run first, no pass rate. Every module run writes it. Nothing is kept by hand.
- **The progress page shows proof again:** per module its last module build, tests passed, failed and not run, and open findings; per row whether its script exists and when it was built. It read files only the old engine wrote, so the section was empty on every Mendix CLI build.
- **A second review on the same day can no longer hide:** a review report with findings that no register row names gives a warning at Stages 5 and 6. The verdict is unchanged.
- **Back as rules, no engine:** from `lint-that-actually-runs`, a check that sees nothing reports a clean pass (`tool-output-is-not-ground-truth.md`); from `mxcli-reports`, the release questions on lost customer data, libraries and cleared findings (`build-judge.md`, Security 4). The first has a command that ran here: `mendix legacy diff` lists an entity that was removed and made again.
- **`test-result-audit.md`** reads what a run writes now. All its checks stayed.
- **Still accepted:** `docs/report.json` with `docs/verification/report.html`, the older format of the test report. A project that has the pair keeps its Stage 6 verdict and gets a note on how to make the new page; `report-disposition-check.sh` still reads the file. Dropping either is the owner's choice.
- **Stays out:** what wrote those two files (the old normalizer and renderer), the design fidelity score, the lint engine with its rule files, ledgers and vendor list, the platform's report commands and their score.
- **Kept, the owner's choice:** `report-schema.md` describes a file this route no longer writes. Its verdict words and page rules are still used, so it stays with a note at the top.
- **Not solved:** nothing checks libraries for known holes. The judge must write `NOT RUN`, never "clean".

## Restored 2026-12-28: test knowledge and test helpers

- **Back, rewritten for Mendix CLI and tried in a running app:** `skills/unit-test.md` (which flow deserves a testflow, break it once, what a test leaves behind), database assertions in `e2e-harness-base.md` (from `learned-db-assertions`), one complete REST example (`skills/rest-call-example.md`), and two one-liners: an app that replaces the login refuses every demo password, and a widget gets a real name before a journey clicks it.
- **Back as they were (no mxcli in them):** `link-proxy.js` and `exactly-once.js` with their self-test, now installed in a project's `bin/`, and `templates/state-fixture.template.sh`. Stricter than before after an independent review: a mistyped fault or link name is an error, a delivery without an id fails, and the state fixture proves it can save the old value before it changes the row.
- **New:** the integrity pack opens every page once per role and fails it when data changed. A page not opened, or opened without the rows being readable, keeps the result at INCOMPLETE, and so does a first read of the rows that fails, unless `INTEGRITY_DB=off` was chosen: then the gate line names the weaker measurement.
- **Corrected, because not true here:** "no SQL or OQL channel on Mendix CLI" stood in seven guides. `(app-query …)` reads any stored row of the running app, as any user, on both databases.
- **Already there, not added again:** a mapping test as a testflow, and one expected outcome per check.
- **Stays out:** the old e2e engine, the lint engine, `.test.mdl` files, the `@expect`/`@verify`/`@cleanup` lines and the runner's bugs (the form does not exist here), the admin-API route for queries (`app-query` replaces it), the `docker exec` SQL seeds (seed through a microflow), and the unit runner's scratch copies (`bin/warm-app.sh test` needs none).

## Restored 2026-12-28: agent rules and method guides

- **Four guides, rewritten short for the Mendix CLI, on demand:** `full-harness-audit.md` (now also the card to fill before a big run: app, roles, data, scope, what "done" means), `sandbox-ab-tool-defect-probe.md`, `retesting-learned-rules.md`, `mendix-best-practices-index.md` (15 Mendix pages, checked that day). Their commands ran here on scratch apps, except the MxBuild step and the running-app steps of the audit.
- **Agent files:** only the lines that were still missing. Review: check the coverage ledger, Measured or Judged. Gate: valid is not "what was asked", never raise a baseline, a replaced page may have lost its roles. Test: the order of sources, never an old build, assert who is signed in. Build: an open question in the brief is a stop.
- **Lessons from the old inbox, as lines in guides that exist:** a commit that left the navigation behind and a business rule that quietly became a habit (`iterative-build-loop.md`), the first page beside its rendered wireframe (`walking-skeleton.md`), where each entity's data comes from (`architecture-blueprint.md` 6d), a report without its count is UNREVIEWED (`full-harness-audit.md`).
- **Was on main already, not added twice:** the reason a plan row needs when it names no skill (`brd-to-build-plan.md`), and a judged verdict on a finished test run (`test-result-audit.md`).
- **Stays out, because it is mxcli:** the lint rule numbers in the index, `SHOW` and `DESCRIBE` probes, snapshot and restore around a probe, the old report engine's layers in the audit. The counter that said when a coherence pass was due (`coherence-cadence`) stays out too: that pass is on demand here.

## Restored 2026-12-28: demo and support
- **Eleven guides**, on demand, rewritten for the Mendix CLI: `record-demo-video`, `demo-recording-polish`, `live-demo-autopilot`, `share-demo-package`, `anonymize-client-app-for-demo`, `mendix-epics-api`, `cloud-dev-environment`, `speed-setup`, `doctor-triage`, `field-run`, `upstream-feedback`. About 8,100 words, from about 21,800.
- **`bin/demo-login-tiles.sh`**: one button per demo user on the sign-in page, on localhost only. The build for another machine refuses while they are there, and the package itself is read once more. The password file is written only after the repository that holds the folder ignores it. Left out of the old one: showing them on another host, a password per user, and the comparison with the model (it read the model through mxcli).
- **`bin/demo-polish.js`**: the recorder and camera for a film, with its rules as a test.
- **`bin/file-bugs.sh`** drafts a redacted report about the Mendix CLI or this toolkit; it has no code to send one. The posting options of the old script are refused.
- **The status page `index.html` belongs in git** (owner, 2026-12-28): it links to the pages that git holds, has no path of the machine in it, and a run without news leaves it alone.
- **`bug-submission-checklist`** is folded into `upstream-feedback.md`: smallest repeat, a check that can fail, not written or only not shown, one fault per report.
- **Stay out, because they are mxcli:** the binary's own build and `mxcli init`, the hub tunnel, model snapshots before a local run, the BSON probes and BUG numbers of the checklist, the asks for the Studio Pro MCP server.
- **Dropped, because the published API does not have it:** the wrapper script for the Epics board, and `epicId` and DELETE for a story as facts (now marked FIELD).

## Restored 2026-12-28: several apps together
- **Four guides**, on demand, rewritten for the Mendix CLI: `multi-app-system`, `multi-app-release`, `rest-between-mendix-apps` with its register of 26 failures (`rest-between-mendix-apps-register`, which stood in `process/`), and new `multi-app-example`: two apps and one contract that ran.
- **`bin/contract-check.sh`**, written new: it makes both apps' JSON structure from one OpenAPI file and compares the file, its last commit and both models. The old one read mxcli's catalog and a snapshot per app. The new one compares the example of an answer, not its schema, and says `NOT CHECKED` where it has nothing to compare.
- **One toolkit project per app beside a system folder**, in place of "not supported". One verdict per project root still holds, and there is no gate for the system.
- **Corrected, because not true here:** "modules of your own carry no version" (they do, and the package keeps it), and "the sign-in check must live in the microflow" (the published service has its own).
- **Not back:** `contract-check --impact`, and joining OData services and business events (they are counted, not compared). The one company-brain use is now the system folder.
- **Stay out, because they are mxcli:** the test runner's fixed ports, the lock per project, the injected test module, the BUG numbers as rules (they stay in the register as history). `decompose-app` (splitting one app into several) came back the same day, see below, and `company-brain` was not reviewed here.
- **Not shown on the Mendix CLI yet**, and marked so in the guides: pages of results, `since`, correlation ids, single sign-on across apps, tokens between apps, a stand-in server, data changes that run once.

## Restored 2026-12-28: app map
- **`bin/app-map.sh`**, written new for the Mendix CLI, in place of `app-facts.sh`: per module the entities, flows and pages, which module depends on which and how, tangles, and what could not be read. It feeds `bin/app-layer-map.sh`, which had no producer here, and the freshness line of `bin/status.sh` is back.
- **One guide**, on demand: `module-dependencies`, from `module-dependency-review` and `layering-review`. Kept: the kinds, the thresholds, the three questions, the verdicts, what is not a finding, what the map cannot see. Dropped: the finding ids and the SQL on mxcli's catalog (the CLI has a form for each).
- **Better than the old one:** it finds a module that is named only in an expression or XPath, and it says so when a part was not read.
- **Not back yet:** the loop, security and lint facts of the old map, so `bin/app-report.sh` still has no producer. `decompose-app`, its cut score and `review-branch.sh` are back, see below.

## Restored 2026-12-28: AI agents

- **Three guides, on demand, rewritten for the Mendix CLI:** `mendix-agents.md` (the agent's JSON, tools, knowledge bases, one question without a chat), `mendix-agent-ui.md` (the chat panel) and `mendix-agent-setup.md` (modules, keys, model binding, the proof that it answers). About 5,000 words, from about 6,500. Each says per part what was shown here, what comes from earlier field builds, and what nobody has run on this route.
- **`skills/agents-examples/`:** the six `.mdl` examples are Scheme now, plus two new ones (the domain they use, and an agent made at startup). All eight applied and built in a scratch app; a chat, a write tool with its confirmation, and a single call ran against a stand-in for the model service, then with a real model.
- **Changed, not only translated:** `catalog-copilot.agent.json` named tools that no example makes, so it is rewritten around the ones that are there. `configure-genai.example.js` imports only the keys you name, keeps the key out of errors and screenshots, and ends with exit 0 only when it saw a known success; it used to take every key it found and end with exit 0 on a refusal. `import-agents.example.js` deletes only an exact title, and fails when an import did not happen.
- **Corrected, because not true here:** the model does see a tool's parameter names; enumerations, numbers and dates are allowed as parameters; the confirmation card does not show the values; a panel without a height hides the answer; a changed prompt lands as a new version, without deleting the agent. The write tool checks in the flow whether this user may move items: a tool runs outside entity access.
- **Stays out, because it is mxcli or MDL:** `create agent` and its bundled syntax file, the truncated output of its query command, its widget repair, the association corruption in its write path, the Studio Pro page patches with their comment-only `.mdl` records, and lint rule MXTK-AI001 (the lint engine is gone).
- **Proven with a real model** (Mendix Cloud GenAI, one small run, before the review changes): import of a text, an embeddings and a knowledge base key; a single call, a chat with read tools, a write tool confirmed and refused; a load and a question on it.
- **Not proven:** with a real model, what the review changed after that run (only the item code in the prompt, the role check in the write tool inside a chat, the new prompts in the agent files); a valid key registered at startup; the shipped text of the key script against the real page.

## Restored 2026-12-28: splitting an app, branch review
- **`decompose-app.md`**, on demand, rewritten for the Mendix CLI and shorter: first whether to split at all, then the cut, the decisions, six steps with a way back each (after a start on real rows: the backup, not git), data, and three levels to report. Kept: the levels, business before coupling, publish the core first, one owner per entity, a page of decisions before the first cut, native and offline apps, service calls that use up the sessions of a trial licence. The guides on several apps are linked, not repeated.
- **`bin/cut-score.sh`**, written new on the data of `bin/app-map.sh`: what each cut breaks in the old and in the new app, with copied modules counted. One cut was really made, and the CLI reported the same two numbers. No verdict: the old one said "blocked" for every cut of a tangled app.
- **`project-bin/review-branch.sh`**, written new on `mendix legacy diff`: the changes of a branch in words. The old one read the model through mxcli.
- **Dropped:** `cut-ledger.sh` (the CE7710 list of the CLI and the score show each broken reference; the hand-overs are counted by hand), the traps of mxcli and of Mendix 9, and the rehost route.
- **Not shown on this route:** moving the data, two apps side by side, one sign-in for both, taking the part away from an app in use. The guide marks them.

## Restored 2026-12-28: maintainers' set and the last comparison
- **`bin/parity-check.sh <checkout of the old toolkit>`**, new: it compares every old path with this repo and names what nobody decided on, what is here but lost more than 40% of its words without a reason, and rows that no longer hold. The decisions are in `bin/lib/parity.tsv`, one row per path or folder. A file that the old toolkit adds later counts as undecided, also below a wide row. A text that changed there later is not reported. State `partly` means: a part is here, and the row names what is missing. It blocks nothing; exit 2 means it compared nothing, also when the checkout is shallow and lacks the pinned commit.
- **The routing audit**, `tests/advisory/authoring-audit.py` (free, no model): 120 questions as a user asks them, against the trigger text of the guides. The old questions were relabelled, those about cut guides left out, 41 are new. `--uncovered` lists on-demand guides without a question. 17 trigger texts gained the word a user would say; no always-loaded word was added. First hit for 92 of 120, in the first three for 109; it was 74 and 91. **This is not a blind test:** the triggers were changed after reading the misses, so the number says what these questions find, not what a new one will.
- **`CONTRIBUTING.md`, `contrib/`** (the inbox lane and its template) and **`bin/check-moved-text.sh`** (a move that lost a line).
- **Every wide row was read again, file by file, after a review** found files in it that have nothing to do with mxcli. A test and its input now follow the state of their script. 52 files are `partly`.
- **Back in on-demand text:** the two fixed grades of a look (thin demo data, a page that differs from its wireframe) in `agents/review-agent.md`, with their test; can a control be built, asked before the wireframe promises it (`design-artifacts.md`); no count over a link in a list, and a button one role sees (`learned-page-patterns.md`); a first click after typing that is lost is an app finding, blank links after seeding reference rows again, orphans in OQL (`e2e-harness-base.md`, `fixture-seeding.md`); small lines in `unit-test.md`, `record-demo-video.md`, `field-run.md`, `upstream-feedback.md`, `handoff-to-studio-pro.md`, `CONTRIBUTING.md`. The Mendix lessons come from earlier field builds and were not tried again here; each line says so.
- **Corrected:** the test agent was told there is no database access on the built-in database; `(app-query ...)` reads any stored row.
- **Not back yet, in order of value** (the changelog check, the release guide, the incident history, two checks on the model, the worked examples, the note Mendix Cloud needs, the dossier guide and use cases without a test came back since, see below): running a ledger row's acceptance again against the model. `bin/parity-check.sh <old> --list missing-high` (or `-medium`, `-low`) prints the files.
- **Stay out, because they are mxcli:** the rows with state `out-mxcli` in the list, each with its reason.

## Restored 2026-12-28: old tests

- **38 old tests are back.** 29 passed here as they were, and each fails when the script it watches is replaced by a stub. 9 are adapted: only the cases about a cut file were taken out or given another sample file. `test-assemble-prototype-screens.sh` holds the old cases next to the test this fork already had. `test-sync-clean-project.sh` is new, from two cases of the old sync test.
- **Lost by accident, and back:** agent files that follow the toolkit, a clean end of sync, sync without a `PROJECT.md`, the negative skeleton verdict on odd text, the brief headings of Stage 4 at build-ready, and `own-modules.awk` (now in `bin/lib/`; it went with the mxcli pipeline, but the Marketplace check reads it).
- **Not back, because their case cannot happen here:** `test-status-lint-unversioned.sh` (baseline files of the mxcli lint gate) and `test-mxbuild-deno-reap.sh`, and seven more that pass but watch only helpers of the mxcli/mxbuild route or repair what `mxcli init` wrote.
- **Not back, because the behaviour was changed or cut on purpose:** the other old tests that fail here, among them those of hooks, lint rules, `exec.sh`, `page-fidelity.js`, `model-stamp.sh` and `file-bugs.sh` (rewritten here with tests of its own).
- **Not back yet:** the old change-log, property-sets and freshness tests, which need a few cases taken out, and the dashboard page that init should write.

## Restored 2026-12-28: maintainers' rules and the incident history

- **`bin/check-pr-discipline.sh`**, adapted, in CI on every pull request: a change to a file that projects use needs a new line in `CHANGELOG-HAM.md` (a rule of `CLAUDE.md`), or a commit message that says `No-changelog: <reason>`. A line in the wrong place or without its reason only warns; the old one failed on a missing credit. Its check on BUG numbers stays out, there is no numbered bug log here. On the last 15 merged pull requests: no failure, no warning.
- **`docs/RELEASE-PROCESS.md`**, about a third of the old one: what triage asks, test tiers, the size cap, the Impact table, the time budget (with this fork's own measurements), and the release as it was really done. Left out because it does not exist here: release days, a release branch, `cut-release.sh`, milestones, grades and verdict labels, the limit on open pull requests, the merge queue, model tiers.
- **Changed on purpose:** a pull request over the size cap that cannot be split may say why; the old rule knew only splitting.
- **`process/baseline-incident-history.md`**, on demand: 30 stories, so every pointer from a guide has its section. Names of a project are out, and what only mxcli did is said in general words. Out: three sections only about mxcli or MDL and one mostly (`PF1`: its two plain Mendix facts, a constant in a nanoflow and one association hop per data view, are in `mendixcli-traps.md` and `learned-page-patterns.md`), and six that a guide here tells itself.
- **A brief needs a module name:** a heading `## Module brief —` with nothing after it no longer counts, at build-ready and in the artifact list of Stage 4.

## Restored 2026-12-28: two checks on the model
- **`project-bin/risk-checks.scm`**, run by `bin/mendix-gate.sh risk-checks`, and by itself after `lint` and a passing release build. Written new in Scheme for the old lint rules SEC014 and UX001, so it needs no mxcli. It reports and never blocks: an app that was green stays green.
- **SEC014, an outside role with write rights.** The old rule needed the role names in its own configuration and was silent without them. This one takes the anonymous role from the project security, and prints every other role it takes for an outsider as a guess with the reason, until `Outside roles:` stands in `PROJECT.md`. Kept: write or delete without an XPath; and inside one, the state, who and when, and the association that says whose the row is.
- **UX001, a delete without a question.** Kept: the delete action, a flow below the button that deletes the clicked object or creates and changes nothing, names that say final (now a weaker line, `LOOK AT`). Better: it follows every called flow, not three levels; a nanoflow counts as asking only when it reads the answer before it deletes; a page that is itself the question is not counted as a fault but named as a guess, also in `lint` and the build; flows that delete as part of something else are counted apart.
- **Not seen, and the output says so:** a delete in Java, a called service, a workflow or an entity event handler, menu items, a state kept as Boolean or String, what a flow does for an outsider.
- **Not back:** the other old lint rules without an equal here (`bin/parity-check.sh <old> --list missing-medium`), and a list of accepted findings that a tool reads.

## Restored 2026-12-28: worked examples

- **`examples/`** is back, on demand: a BRD, five journeys with their controls and test plan, the small app they walk, and a finished design system page. `examples/README.md` has the commands; `journey-examples.md`, `journey-proof.md`, `brd-generation.md`, `design-artifacts.md` and `learned-stylegallery.md` point at them.
- **The journeys are written new in JavaScript.** The old JSON ones never ran, and there is no runner for that form here. These ran on their app, and each control went red where it should. The first run found a real fault in the app: the first tap on Submit after a correction did nothing. The review found that nothing tested who may see a request, so a fifth journey does.
- **The design system page is written new:** message under the field with room kept for it, numbers on the right, empty state, a dark set with its own colours, phone width, and the Atlas names of Mendix 11.18. The old one had none of these.
- **`journey-examples.md`** starts with the present form. The reference of the old JSON form stays below it, marked as not ours.
- **Not back:** `examples/validate-journeys.js`, which checked the fields of the JSON form; `bin/journeys-run.js --plan` checks the file and the plan, `bin/lib/acceptance-check.sh` the criteria. Its old test, `test-validate-journeys-spans.sh`, has nothing left to test and still skips. The gallery as MDL pages and the prompt that ports the mxcli harness stay out as mxcli.

## Restored 2026-12-29: the note on a commit, the app dossier; use cases without a test

- **`bin/mx-metadata-note.sh`**, adapted: writes the note without which Mendix Cloud makes no package from a commit made outside Studio Pro. It finds the model at the top of the commit or in `app/`, and adds the two keys that Mendix lists now. `sync` keeps the remote's note where both sides have one, and leaves out notes of commits that are not pushed yet. A command and no hook: the format is internal to Mendix, so somebody should choose to use it. Tried on local repositories only, never on a Team Server, Mendix Cloud or in Studio Pro.
- **`skills/app-analysis.md`**, on demand, under a third of the old one: the layout of `architecture/app-dossier.md`, a `fault` for each part nobody read, and a refresh that loses no decision. Out: the page with scores (`bin/app-report.sh` needs facts nothing here collects) and its input files, which are answers of mxcli.
- **`uc-coverage.sh` does not come back:** `bin/plan-render.sh` answers it. It writes a planned test for each BRD use case that no test names, and the test report and gate 6 show that test as "did not run". It did call an id such as `UC-F003-07` ambiguous when another BRD's id stood before it; on a real project of nine BRDs it reported 14 of 93 use cases without a test, and there were none. Fixed.

## Restored 2026-12-29: microflows that are easy to read

- **`mf-canvas-facts.py` stays out; what it found is taken out at the source.** Run on eight apps of this route it showed what the CLI's auto layout leaves: parameter labels over each other, and the line of an empty branch straight through the steps. `project-bin/layout-app.scm` now corrects both after each layout, so nobody has to run a measure and repair by hand. `mxpatch.py` and `mxunit_bson.py` had no other use here.
- **Not back:** the measure for a flow somebody drew by hand, and its list of captions too long for their shape. Its question "does true mean yes?" is one line in `learned-microflow-patterns.md`.
