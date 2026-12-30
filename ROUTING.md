# Skill routing — the whole table, in one place

**Generated. Do not hand-edit the block below.** The source of truth is
[`bin/lib/skill-routing.tsv`](bin/lib/skill-routing.tsv); every routing surface in this repo —
this file, the README's two tables, the runbook's baseline block, each agent template, and
`gate-check.sh`'s protocol stage map — is rendered from it by `bin/render-routing.sh`.

```
edit bin/lib/skill-routing.tsv   →   bin/render-routing.sh   →   review the diff
bin/render-routing.sh --check    →   exit 2 if any surface drifted   (wired into gate-check.sh)
```

**Why this exists.** Routing one skill used to take six coordinated edits, plus a seventh copy
inside every project's `CLAUDE.local.md` that no script could reach. Measured on 2026-08-18,
before this table: **17 of 43 skills were routed by nothing a project agent reads**,
`bin/facts-lock.sh` reached 1 of 6 wired projects, and `agent-roles.md` and `source-triage.md`
reached 1 each. Adding a skill without adding it here does not fail loudly — it just quietly
never reaches anyone, which is why the table is the artifact and the surfaces are output.

**Tiers.** `baseline` = always-on; it is written into every project's `CLAUDE.local.md`
(by `bin/init-project.sh` at scaffold, refreshed in place by `bin/sync-project.sh`).
`ondemand` = situational; load it when the task calls for it. Keep `baseline` short — its cost
is paid on every session in every project.

**Adding a skill:** add the file under `skills/`, add one row here, run the renderer, review the
diff, and run `bin/sync-project.sh <project>` on each live project so its `CLAUDE.local.md`
picks the row up. That is the whole procedure — there is no second list to remember.

<!-- ROUTING:BEGIN full -->

#### Spine — what am I doing, who decides, how do I ask

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| The whole runbook, on demand — a cross-stage question the slice does not answer (Entry Modes, the stage matrix, §1 interview protocol, §3b drift-sync, §4), or moving a project between stages. Every session reads its slice instead: bin/runbook-slice.sh <stage> (§1b + that stage's section); gate-check.sh prints the same line spans | `skills/conversion-runbook.md` | lead,ba,architect | P,0,1,2,3,4,5,6,7 | ondemand |
| Any pipeline work at all — every session, every role (lead included), before producing any stage artifact: run the toolkit's bin/runbook-slice.sh <stage>, which prints §1b plus your stage's section of the conversion runbook, the gate-verdict table and §3b ownership; open skills/conversion-runbook.md whole only for a cross-stage question | `bin/runbook-slice.sh` | all | P,0,1,2,3,4,5,6,7 | baseline |
| Script or skill? Before writing any .js or bash/.sh for a check, checker, linter, gate or report, or adding a rule or regex to an existing one — judgement goes in a skill, code only fetches facts a reader cannot | `skills/skills-over-scripts.md` | all | - | ondemand |
| Any pass whose input is missing, stale or unresolvable — before recording UNMEASURED, N/A or a silent skip: name what was missing, say what you assessed against instead, still deliver a verdict | `skills/degrade-to-judgement.md` | all | - | ondemand |
| Putting a question TO the user — any gate, any stage: ask in chat not in a file, each with its context, two options and your recommendation, at most three at a time then end the turn | `skills/interview-protocol.md` | lead,ba,architect | P,0,1,2,3,4,5,6,7 | baseline |
| Wanting a worked example of a gate question (the two-option shape, typical user-only questions) or arguing with an IP-n incident in interview-protocol.md: the examples and full incident prose moved out of the baseline file | `skills/interview-protocol-detail.md` | lead,ba,architect | P,0,1,2,3,4,5,6,7 | ondemand |
| The user gives feedback or asks for a change mid-project — "change X", "it also needs Y" (a field, a column, a button), a remark on a screenshot or the running app, a stakeholder's ask relayed in chat: log a CR row in PROJECT.md ## Change log BEFORE any edit, size it, then edit the highest artifact it alters (BRD, decision, architecture, wireframe), never the MDL first | `skills/change-intake.md` | lead,ba | 2,3,4,5,6,7 | baseline |
| Applying or proving a change request (CR row), a change whose class, size or status is unclear, or a "Change log:" gate line to explain: full class/size/ask tables, the wrong-vs-right example, apply and prove steps, the owners table and what the warn-only gate check counts | `skills/change-intake-detail.md` | lead,ba,architect | 2,3,4,5,6,7 | ondemand |
| "Interview me", "grill me": deep, adaptive interview on one topic, on demand, when a checkpoint's 2+1 or a single question batch isn't enough | `skills/grill-mode.md` | ba,architect | P,0,1,2,3,4,5,6,7 | ondemand |
| Any stage transition — the 2+1 format every CAC uses, and the one-register rule (answers land in PROJECT.md, never in a separate state file). The seven CACs themselves are routed per stage in the situational table | `skills/checkpoints/checkpoint-template.md` | lead,ba,architect | 0,1,2,3,4,6,7 | baseline |
| CAC-1, closing Stage 0 in EVERY entry mode — scope IN: full scope or a slice, and in what order. Opens with a brainstorm, not options | `skills/checkpoints/checkpoint-scope.md` | ba,architect | 0 | ondemand |
| CAC-1b, after Stage 1 — scope OUT: is what extraction produced what you meant. No gate stops you; run it late against the BRDs if it was skipped | `skills/checkpoints/checkpoint-extraction.md` | ba | 1 | ondemand |
| CAC-2, after BRD scaffolding and before enrichment — capability grouping and enrichment order | `skills/checkpoints/checkpoint-brd.md` | ba | 2 | ondemand |
| CAC-3, after BRD validation and before architecture locks — the hidden business rules that are expensive to discover later | `skills/checkpoints/checkpoint-architecture.md` | ba,architect | 2 | ondemand |
| CAC-4, after rearchitect sign-off and before any design artifact — branding and UI direction. Opens with a brainstorm | `skills/checkpoints/checkpoint-design.md` | architect | 3 | ondemand |
| CAC-5, after design sign-off and before the build plan — build order and slice boundaries. Opens with a brainstorm | `skills/checkpoints/checkpoint-build.md` | architect,build | 4 | ondemand |
| Going live / cutover: CAC-6, after Stage 6 passes and before any cutover or old-data migration step — migration mode only, and a hard gate: every answer lands CONFIRMED, no ASSUMED defaults | `skills/checkpoints/checkpoint-cutover.md` | gate,test | 6,7 | ondemand |
| An agent stub still has {{...}} placeholders (gate-check, status.sh, sync-project.sh and check-stubs-filled.sh name it), or adding or changing a project's dev-process subagents — init-project.sh already writes all six stubs, so this is setup, not every session | `skills/agent-roles.md` | lead | P,4 | ondemand |
| Starting a subagent, sending it a fix round, or reading an agent-stop notice — name the model, fresh not fork, fresh fixer not resume, coalesce notices | `skills/dispatching.md` | lead | P,1,2,3,4,5,6 | baseline |
| Arguing with a dispatching.md rule or one of its numbers: what each harness default cost, the helper prefix, the parallel-pages run, the LOOK helper start count, the lead's time spent polling helpers | `skills/dispatching-detail.md` | lead | - | ondemand |
| Stage 0 sign-off when the inventory is at or under 1 module / 8 screens / 25 use cases, or the user says the app is small — also when they ask whether all the stages are needed: declare the tier, then apply its per-stage caps and the three artifact waivers | `skills/small-project-tier.md` | ba,architect | 0,1,2,3,4 | ondemand |
| Deciding who answers a question — before putting any batch to the user. gap/conflict/choice/user-only is what keeps a gate batch at four questions instead of 127 | `bin/question-kinds.sh` | ba | 1,2,3 | ondemand |
| Cutover and retrospective — promoting proven patterns back into the toolkit; hand-over in either build mode: write the trace table docs/trace.md | `skills/close-the-loop.md` | all | 7 | ondemand |
| Any review pass that runs more than once — module-review, coherence, monkey, wiring-sweep: findings accumulate across runs, a per-run report cannot show a trend | `skills/improvement-register.md` | build,gate,test,review | 5,6 | ondemand |
| The first command of every session, and any time someone asks "where are we" or "what next" — one screen: stage, done/overdue, the ONE next action, from the instruments, never from memory | `bin/status.sh` | all | P,0,1,2,3,4,5,6,7 | baseline |
| Any question before asking the user or writing anything — query the model, then read the source, then ask the human, in that order | `skills/query-the-model.md` | all | P,0,1,2,3,4,5,6,7 | ondemand |
| Before citing ANY behavioural claim about the harness, the Mendix runtime or a test tool as evidence, or counting tokens from transcripts — a claim not in the register may not be cited | `skills/measured-claims.md` | all | - | ondemand |
| Generating a new project's CLAUDE.md — baseline routing plus project-specific facts | `skills/bootstrap-project.md` | ba | P | ondemand |
| The work runs in a container that does not last (Claude Code on the web or phone, a Codespace): setting a project up there, or a session starts and yesterday's files or tools are gone | `skills/cloud-dev-environment.md` | all | P,0,1,2,3,4,5,6,7 | ondemand |

#### Source — reading a legacy system (migration entry mode)

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Taking in a new source — before generating anything from it. Grades what the source can support; nothing else in this toolkit reads a source | `bin/source-sufficiency.sh` | ba | 0,1 | baseline |
| Closing Stage 1, or adding files to a source folder — every inventoried file must name the artifact that consumed it (text AND embedded diagrams), or carry a waiver; blocks Stages 1–2 until it does | `bin/source-ledger.sh` | ba | 0,1,2 | baseline |
| HTML in the source corpus — convert once before anyone reads it: `bin/html-to-md.sh <project>` writes each page as Markdown under analysis/knowledge-base/text/ (3–10× fewer tokens than the raw export; inline images decoded to files; section list with line numbers as the read's denominator) plus documents-index.md over EVERY file (the denominator; never a ledger artifact). A session that opens a .html itself has skipped this | `bin/html-to-md.sh` | ba | 0,1 | baseline |
| Pictures in the source corpus — decks, Word files, PDFs, screenshots: one worklist of unique images with context, one description file each, coverage checked | `bin/images-to-md.sh` | ba | 0,1,2 | baseline |
| Rendering a filled triage.md for review — the triage.html surface Stage 0 names. Renders only; the Stage 0 verdict stays with gate-check and the judgement with source-triage.md | `bin/triage-report.sh` | ba | 0 | ondemand |
| Reviewing what the extraction actually produced — the Stage 1 surface, and the file the Stage 1 gate looks for. Renders a code-extracted and a document knowledge base alike, so a requirements-driven project gets the surface too; prints no zero that a second record does not agree with | `bin/extraction-report.sh` | ba | 1 | ondemand |
| Stage 0, filling triage.md: deciding whether to extract at all (migration mode, or a corpus with extractable structure), before any BRD gets generated — the triage.md scaffold and gate-check's Stage 0 line both point here | `skills/source-triage.md` | ba | 0 | ondemand |
| Assessing or planning a migration up front, before any pipeline is chosen | `skills/assess-migration.md` | ba | 0 | ondemand |
| Running the extraction pipeline | `skills/migration-pipeline.md` | ba | 0,1 | ondemand |
| Migrating from a stack that has no dedicated pipeline | `skills/migrate-general.md` | ba | 0 | ondemand |
| Migrating an OutSystems app | `skills/migrate-outsystems.md` | ba | 0 | ondemand |
| Understanding OutSystems 11 source | `skills/source-os11.md` | ba | 0,1 | ondemand |
| Reading the OutSystems XML export schema | `skills/os-xml-schema.md` | ba | 0,1 | ondemand |
| Understanding Node/Express+React source, its layout assumptions and its gaps | `skills/source-node-express-react.md` | ba | 0,1 | ondemand |
| Validating an extractor's output before its BRDs are trusted | `skills/extractor-quality-loop.md` | ba | 0,1 | ondemand |
| The spec is screenshots, scans or photos, or images to read are listed by images-to-md or the documents index — describe each unique picture once, into its own file, before Stage 2 closes | `skills/image-transcription.md` | all | 0,1,2 | ondemand |
| Scanning or classifying an unstructured document folder | `skills/document-discovery.md` | ba | 0,1 | ondemand |
| Extracting Excel/Word/PDF specs into a knowledge base | `skills/kb-generation.md` | ba | 1,2 | ondemand |

#### Requirements — what must be built

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Writing BRDs, especially several in parallel — "build" before the fan-out, "check" before any BRD is called done | `bin/facts-lock.sh` | ba | 2 | baseline |
| Reviewing what the BRDs actually say — the Stage 2 surface, for BRDs from any source. Reads every knowledge base at once, and keeps a section that is absent-because-not-applicable apart from one that is absent-because-expected | `bin/brd-report.sh` | ba | 2 | ondemand |
| Building any module — before the first script. The mdl-agent's single per-module input | `skills/module-brief.md` | ba,build | 4,5 | baseline |
| Validating a new stack pipeline's extraction quality | `skills/qa-loop-goal-pattern.md` | ba | 0,1 | ondemand |
| Writing a BRD JSON from requirements, or enriching one | `skills/brd-generation.md` | ba | 2 | ondemand |
| Is this BRD complete and correct? Validating BRDs against the code and document KB | `skills/brd-validation.md` | ba | 2 | ondemand |
| Turning BRDs plus architecture into a numbered, dependency-ordered build plan | `skills/brd-to-build-plan.md` | architect | 3,4 | ondemand |
| Building the Stage 4 coverage ledger — every requirement either claimed by a build-plan row or catalogued with a reason, never invisible | `skills/coverage-ledger.md` | architect,gate | 4 | ondemand |
| Checking a coverage ledger against its BRD — every scalar leaf CLAIMED, LEDGERED, UNCLAIMED, PHANTOM or DOUBLE-CLAIMED, so coverage is measured rather than remembered | `bin/coverage-check.sh` | architect,gate | 4 | ondemand |
| Writing or fixing a journey in tests/journeys.js, its positive control, or a row/fill selector that matches nothing in a list view or grid row — a seed value, a span claim — a worked journey, piece by piece, for the contract journey-proof.md argues for | `skills/journey-examples.md` | test,review | 5,6 | ondemand |
| Extracting structured requirements from a large delivered document corpus into per-scope knowledge-base files | `skills/corpus-extraction-integrity.md` | ba | P,0,1 | ondemand |

#### Architecture — how it is shaped

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Placing any document in a module — before the first `create`. Feature group, then Pages/Microflows/Services/Resources; the path comes from the brief's folder plan, and the table says which types mxcli can actually place | `skills/module-folder-convention.md` | architect,build | 4,5 | ondemand |
| Deciding how many modules an app gets, before the blueprint or the first new module: candidates from the business capabilities, five criteria, over- and under-split signals, one module plus folders as fallback | `skills/modularize-domain.md` | architect | 3 | ondemand |
| Diagramming target architecture — module defs, wiring, fit-gap, marketplace, security, NFRs, integrations | `skills/architecture-blueprint.md` | architect | 3 | ondemand |
| Writing a fit-gap row, or about to build your own pluggable widget, or to hand-build an LLM call, AI agent, embeddings, SSO, Kafka/events, PDF, Excel import/export, encryption, chart or e-mail capability: which Marketplace component covers it and when Build is acceptable | `skills/marketplace-catalogue.md` | architect,build | 3,5 | ondemand |
| Writing down what an existing or inherited Mendix app is and what was decided about it (`architecture/app-dossier.md`), or bringing that file up to date after the model changed: what nobody read is a fault, decisions stay | `skills/app-analysis.md` | lead,architect,review | 0,3,6 | ondemand |
| Which module depends on which in an existing Mendix app, a tangle or a wrong layer, or how far a change to one module reaches: after bin/app-map.sh, before the scope or a finding is written | `skills/module-dependencies.md` | lead,architect,review | 0,3,6 | ondemand |
| Someone wants to split a running Mendix app into two or more, or to take a module out into an app of its own: before a module is exported or a second app is created, also when the answer may be not to split | `skills/decompose-app.md` | lead,architect | 0,3 | ondemand |

#### Design — how it looks, before any MDL

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Building any page or snippet — before the first widget. Wireframe, tokens, gallery reuse, cross-check; no wireframe means STOP | `skills/ui-preflight-pages.md` | build | 5 | ondemand |
| Writing or reviewing any page or snippet — the spacing scale (8/16/24/32/48), section rhythm, and the page-header scaffold every full page starts with; sections at 0px apart and pages with no H1 are the defects it retires | `skills/design-spacing.md` | build?,review | 5 | baseline |
| Building or using the in-app design gallery | `skills/learned-stylegallery.md` | build | 5 | ondemand |
| After every page-building script, and any time the UI looks wrong — the cheap repeatable look during the build: one page, one screenshot, four questions, scored when a wireframe exists. Feeds Gate: UI, never replaces it | `skills/ui-loop.md` | build?,review | 5 | baseline |
| Before porting ds.css into SCSS, and at the Stage-3 gate — greps the stylesheet for rules that cannot match the HTML Mendix emits (rem against the real root, table/th/td selectors, positional row selectors). mx check, mxcli check and mxcli lint are all blind to CSS | `project-bin/check-design-portability.sh` | architect,build,gate | 3,5 | ondemand |
| After the FIRST build that follows any design-system port, and before any page is built on it — reads the BUILT stylesheet and reports how many framework knobs point at a design token, how many tokens arrived, how many component classes arrived, each with its denominator. Measured on a real run: 55 tokens ported correctly into the right file, 0 of 35 knobs bound and 0 of 20 classes present, two build phases shipped in the framework's default blue with mx check, mxcli lint, the MDL suite and two e2e journeys all green | `project-bin/check-design-reaches-app.sh` | architect,build,gate,review | 3,5 | baseline |
| After every wireframe edit: assembles design/wireframes/*.html into design/prototype.html, one hash-routed page a stakeholder can click through instead of twenty separate files. Generated, never edited (design-artifacts.md Step 3). Before the Stage 3 sign-off question, review-agent LOOKs at its output at 390/360/320/1280 px (design-artifacts.md Step 3d, obligation prototype-look) | `project-bin/assemble-prototype.js` | architect,review | 3 | ondemand |
| Before wireframes pass to the build loop, and with --brd before a BRD is signed off: dead #/route links, orphan screens, controls with no data-bind and no data-cut, BRD routes no screen has, screens no use case walks (design-artifacts.md Step 3c, brd-validation.md check 8) | `project-bin/check-prototype-links.js` | architect,review | 3 | ondemand |
| Designing the brand and ONE ANNOTATED WIREFRAME PER SCREEN before building pages — the design system alone is half the deliverable | `skills/design-artifacts.md` | architect | 3 | ondemand |
| Stage 2 close, before the open questions are raised (pass 1), and Stage 3 after the wireframes (pass 2): draw the process map. Required, both gates stay PENDING without it: one swimlane map per process, each step on its wireframe, every open question and ASSUMED decision pinned to a step (project-bin/process-map.js validate, anchor, build) | `skills/process-map.md` | lead,ba,architect,review | 2,3 | ondemand |
| Stage 3, after the screen inventory and BEFORE DRAWING A WIREFRAME — and whenever use cases are thin ("shows all records"), or which page type, primary action, empty/error state or screen list is undecided: gap questions, object-action-role trace, one brief per screen | `skills/screen-brief.md` | architect | 3 | ondemand |
| Stage 3, after the role model is CONFIRMED and BEFORE THE FIRST WIREFRAME — and any time a page shows ONE object, a menu item or home page is added, or a data source retrieves the current/first record: role homes, inboxes, and per page how it is reached and which object it takes as parameter | `skills/interaction-model.md` | lead,ba,architect | 3 | ondemand |
| A CSS/SCSS or style change that appears to have done nothing (a colour or class that won't show), a focus ring or outline that paints on every page landing or load, or an app still grey after a design port every instrument called green — the three ways a correct rule paints nothing (matches nothing / matches chrome / loses the cascade), the two reads that tell them apart, and the class that arrived in the stylesheet and is bound to no widget | `skills/learned-css-that-never-applied.md` | build,review,gate | 5,6 | ondemand |

#### Build — the loop itself

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Is the module done? Reviewing any module before calling it done — the ONE pass, the once-over: build, gate, prove, LOOK (is it logical, does it look right, does it match our design, over every page not just the tested ones), confirm with the denominator stated | `skills/module-review.md` | build?,review,test | 5,6 | baseline |
| Validating the module-review loop itself (seeded-defect pass, recall/precision), choosing an improvement-register defect class, or arguing with an MR-n incident in module-review.md: the full narratives and the twelve-row anti-pattern table | `skills/module-review-detail.md` | review,test | 5,6 | ondemand |
| The review standard for any Mendix change: correctness, security (IDOR, over-permissive access), quality, UI, performance, docs and tests, config and logging, merge hygiene, ranked by ~8,500 real peer-review remarks; cite the section (C1, S1...) on every finding | `skills/review-checklists.md` | review | 5,6 | ondemand |
| A guard, gate or lock refused a write or a commit, or building a module row by row: what to do on a refusal, Pipeline mode, coverage checklist | `skills/iterative-build-loop.md` | build,gate | 5 | ondemand |
| Adding a second language, a language picker or a translation script — and the moment a language picker errors, shows a blank label or changes nothing: an app in two or more languages, source language, enabled languages, the user's starting language, a switch a non-admin role can use | `skills/learned-multilingual-app.md` | architect,build,review | 3,5,6 | ondemand |
| Sharing the project with a colleague on Mendix Team Server while the build loop stays on GitHub — content-transplant snapshots between the two clones (status/push/pull); SUPERSEDED by platform-link.md §3 (adopt without rewriting history, field-proven) — only if that path fails; UNPROVEN against a real Team Server | `project-bin/ts-sync.sh` | build,gate | 6,7 | experimental |
| Stage 5 start, before the first module of any entry mode — one entity, flow, page, nav, demo user, journey and screenshot proven in the running app, so build/run/look/test are known to work before a module depends on them | `skills/walking-skeleton.md` | build,gate,test | 5 | ondemand |
| Stage 5 start and every build row: the Mendix CLI loop (row script, read/apply, merge, save, gates, app start); claiming READY or done: close a module and Stage 6 with docs/progress/STAGE6-CLOSE.md, never a bare READY line (gate-check Stage 6 FAILs on it) | `skills/mendixcli-build-loop.md` | lead,build,gate,test,review | 5,6,7 | baseline |
| Stages 5-7 on Mendix CLI, before opening any other skill there: which toolkit file fires when, and the Mendix CLI translation of a skill that names mxcli or MDL | `ROUTING-MENDIXCLI.md` | lead,build,gate,test,review | 5,6,7 | baseline |
| Before the first row, before a helper, when a Mendix CLI call or app start fails oddly | `skills/mendixcli-gotchas.md` | lead,build,gate,test,review | 5,6,7 | baseline |
| Installing or updating the Mendix CLI, or a script says "mendix CLI: NOT FOUND" | `ham/INSTALL-CLI.md` | lead,build | 5,6,7 | ondemand |
| Stage 5 start for every flow that changes shared state, records who acts, uses REST, works offline or shows a calendar or time-based feed; its PROOF rows at Stage 6 close, rules 1, 8 and 9 are gate rows | `skills/mendixcli-app-rules.md` | lead,build,test,review | 5,6 | baseline |
| Before writing any Scheme form (11.16 builds: Lisp) for the Mendix CLI server | `skills/mendixcli-idioms.md` | lead,build | 5,6 | baseline |
| The user wants to add to, alter or restructure a Mendix app that already exists (Entry mode: Change an existing app), or a change request arrives for one — map the live model, prove what works today, scope what the change touches, build it, re-run the baseline | `skills/existing-app-change.md` | lead,ba,architect | P,0,1,2,3,4,5,6 | ondemand |
| Opening an .mpr you did not just create, merging two copies of an app, moving a module between apps, or a project on another Mendix version — STOP rows for merge exit 2 / modeler-merge-marker, the one-way upgrade save and module import order | `skills/mendixcli-existing-app.md` | lead,build,gate | 4,5,6 | ondemand |
| At project birth (before the first build script) and any time a model needs a platform home: creating the Team Server app, adopting an existing GitHub-born model into it without rewriting history, or deploying; also when the Platform SDK returns 403, git rejects the PAT, a deploy cannot be triggered from a PAT, or the app turns out to be a Free App | `skills/platform-link.md` | all | P,5,6,7 | ondemand |
| The code host and Mendix Team Server drift apart: a session starts on an app that has both, before an agent writes a model a colleague also opens in Studio Pro, before each push to Team Server, or git there says 403, non-fast-forward or shallow — fetch both, take the outside commit in, push, read the ref back | `skills/teamserver-alignment.md` | lead,build,gate | 5,6,7 | ondemand |
| Before the first deploy to a free or sandbox environment or cloud node, somebody needs a public link, or the app works on my laptop and is blank, silent or half broken there — what a free app cannot do, who sets each constant, proof that the running build is yours, one real call per integration | `skills/deploy-to-sandbox.md` | lead,build,test | 3,5,6,7 | ondemand |
| A finished app leaves the session it was built in: somebody will open it in Studio Pro, demo it or take it over, or it runs empty on their machine — the hand-over page docs/handover.md: constants, accounts, what does not travel, known gaps | `skills/handoff-to-studio-pro.md` | lead,build,review | 6,7 | ondemand |
| PROJECT.md says Build type: poc, or choosing small-app mode at kickoff (Q16); POC, proof of concept, demo, pilot or quick build asked for, something clickable to show (designed first, one human stop, not the nine stage gates) | `skills/poc-build.md` | lead,ba,architect,build,test,gate,review | - | ondemand |

#### Build · MDL — the language and tool reference

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Writing a microflow with any loop, a retrieve/commit/call inside a loop, nested or multiple loops, >20 activities counting loop bodies, or a list built from a list — post the checklist before the first MDL line | `skills/microflow-preflight.md` | build | 5 | ondemand |
| Reading what loop bodies do (LOOP_TQ, deferred commit, nested loop, REST in loop, transaction control per item, scheduled-event reachability) from described MDL; the catalog holds top-level activities only and cannot see inside a loop | `skills/microflow-loop-antipatterns.md` | architect,review,build | 0,5,6 | ondemand |
| Writing or reviewing a microflow that commits, validates, imports rows (keep the good ones), handles an error, stores who acted, or runs without a signed-in user (REST, a schedule) — five answers before the first form | `skills/learned-microflow-patterns.md` | build,review | 5,6 | ondemand |
| Writing a popup page's microflow with a retry/validation-failure branch that re-shows the same popup — missing close page stacks duplicate dialogs | `skills/learned-popup-navigation.md` | build | 5 | ondemand |
| Writing ANY microflow behind a button that commits, completes a workflow task, or triggers a backend flow — popup or full page: it owes the user a message, a close, and a control that stops offering the action once done | `skills/learned-popup-feedback-pattern.md` | build | 5 | ondemand |

#### Build · Pages — page-building patterns

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Building or auditing a collapsible sidebar nav — Atlas Core's collapsed state needs icons assigned per menu item or it silently clips label text | `skills/learned-sidebar-collapse-icons.md` | build | 5 | ondemand |
| Writing or fixing a page with a list, a data grid or inputs: an input nobody can type in, a page nobody can open, rows without an order, a button above a grid, a grid cut off on a phone | `skills/learned-page-patterns.md` | build,review | 5,6 | ondemand |
| A page looks like a stack: texts run together, buttons stack beside filters in a row, blocks do not stand apart — or before the first container of a new page | `skills/oneshot-page-structure-patterns.md` | build | 5 | ondemand |

#### Build · Agents — Mendix AI agents, tools, knowledge bases, chat UI

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| The app gets an AI agent, a copilot or a "why?" button: before you write a tool microflow, an agent's JSON, a knowledge base load or a call to a model; and when the build is green but the agent does nothing, invents rows, or an edited prompt does not land | `skills/mendix-agents.md` | architect,build | 3,5 | ondemand |
| A chat or copilot panel goes on a page; or the panel stays empty, shows two input bars, hides the answer or the Confirm button, or answers without knowing which record is open | `skills/mendix-agent-ui.md` | build,review | 5,6 | ondemand |
| Installing the GenAI or Agent Commons modules, importing a GenAI key, binding a model to an agent, or proving that an agent answers; and any 400 or "no models" from an agent | `skills/mendix-agent-setup.md` | build,test | 5,6 | ondemand |

#### Build · Workflow

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Building a workflow with approve, decline or send back, or a workflow that builds but misbehaves: blank task page, task not in the inbox, button does nothing, "assigned to someone else", case failed or stuck — one complete example that ran, and the run-time rules | `skills/learned-workflow-runtime.md` | build,architect,test,review | 4,5,6 | ondemand |
| Designing or reviewing a Workflow's SHAPE before or after it is written — where a path may end, boundary event vs event sub-process, parallel-split limits, outcome minimums, targeting from the sentence, multi-user decision methods, which edits break running instances; which constructs a Mendix CLI form writes; and any CE6689/CE1844/CE6682/CE6686 from the check | `skills/workflow-structure-rules.md` | architect,build,review | 3,4,5,6 | ondemand |

#### Build · Integration

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Building a REST integration (consumed or published) for the first time on a project — the checks that avoid a rebuild after the first live call | `skills/rest-integration-first-time-right.md` | build | 4,5 | ondemand |
| Writing the script of a REST call, an import mapping or its error branch: one complete Mendix CLI example that ran (call, mapping, message, test, page), to copy from | `skills/rest-call-example.md` | build | 5 | ondemand |
| Adding a constant, installing a marketplace module, deploying to a new environment, or needing a Mendix PAT — where an encryption key, API credential, endpoint or access token gets its value, why a free node has only one channel, and why a token missing from the files you grepped is not missing | `skills/learned-constants-and-secrets.md` | build,architect,gate | 4,5,6 | ondemand |
| Wiring a service seam between two Mendix apps — one app's OData or REST consumed by another, replacing a stub by an external entity, joining data that lives in the other app, or choosing keys and auth for an app-to-app service | `skills/mendix-service-seam.md` | lead,architect,build | 3,5 | ondemand |
| Several Mendix apps are planned as one system: before the first intake; or a second Mendix app joins the project, or sessions build two or more apps of one system: before the next app's first script, where each app, the contracts and the shared decisions live, and one sign-in for all apps | `skills/multi-app-system.md` | lead,architect | P,0,1,2,3,4,5 | ondemand |
| One of your own Mendix apps is about to read another's data over REST, or its copy shows old, empty or contradicting data: before the contract, the publisher or the reader is built, and to choose the cross-app tests | `skills/rest-between-mendix-apps.md` | lead,architect,build,test | 3,5,6 | ondemand |
| Writing the row script for a published REST service with a sign-in, or for the app that reads it: two apps and one contract that ran, to copy | `skills/multi-app-example.md` | build | 5 | ondemand |
| A change touches a contract, a shared module or reference data that more than one Mendix app uses: before the first app is changed or the order to deploy publisher and consumers is written | `skills/multi-app-release.md` | lead,architect | 5,6,7 | ondemand |
| Tracing a numbered failure in rest-between-mendix-apps.md back to what happened | `skills/rest-between-mendix-apps-register.md` | lead,review | - | ondemand |

#### Build · Security

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Stage 5, every time you create an entity or call a module security-ready: entity and grants land in the same apply, and ready means (role-matrix M) plus (access-view M) prove it, not a later security script | `skills/security-is-not-a-later-script.md` | lead,build,gate,review | 5 | baseline |

#### Verify — does it work

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Closing a module's LOOK or re-checking pages after a fix round on Mendix CLI: bin/fast-look.sh <Module> (warm app, parallel capture, dom-check, one tile per page) for an independent reviewer in about a minute; --changed for fix rounds only | `skills/fast-look.md` | lead,build,review | 5,6 | ondemand |
| Before calling any module tested, or before re-running tests after a change — what testing a module means, which re-runs a change owes (UI-only vs logic lane), and the false-green register of confirmed ways a test reports green over a broken feature | `skills/testing-shape.md` | test,gate,review | 5,6 | baseline |
| Standing up or extending the Playwright e2e harness; reading a stored row in a test (app-query, psql names); breaking the line to another system on purpose | `skills/e2e-harness-base.md` | test | 6 | ondemand |
| Writing or fixing a testflow, choosing which flow deserves a unit test, or a testflow is green and nobody has seen it red, or it passes once and fails on the second run | `skills/unit-test.md` | build,test | 5,6 | ondemand |
| Seed data, test data, demo data or fixtures are needed, or pages come up empty — BEFORE a journey run. Explore the data structure, choose rows by use case, scan for reset/delete actions, derive and measure, interview only the residue, never seed from inside the harness | `skills/fixture-seeding.md` | test,review | 5,6 | ondemand |
| Stage 5 when writing TEST-PLAN rows (one journey per requirement, each with a named positive control), and Stage 6 for every module: prove the journey end to end as each actor; use whenever an instrument is green and you cannot say what would have made it red. Its result is a line in docs/progress/STAGE6-CLOSE.md (gate-check 6 needs it) | `skills/journey-proof.md` | lead,test,review | 5,6 | baseline |
| Stage 5 start, writing TEST-PLAN.md: one row per fault class (wrong input, double submit, wrong role or owner via /xas/, stale tab, two sessions on a rule marked concurrent, browser Back, empty database, bad input to a skip rule, forbidden URL, delete scope), once for the whole app, never per module; a separate pass on the release package is on demand. Every case cites a requirement or a house rule | `skills/unhappy-path-testing.md` | lead,test,review | 6 | baseline |
| Wording an unhappy case from a case class (required, length, duplicate, cancel, wrong state, backend down, concurrency, empty result, security posture), or a case that must prove something did NOT happen inside a time window, or a test that would wait for a deadline, retry or age limit | `skills/unhappy-path-reference.md` | test,review | 5,6 | ondemand |
| A BRD rule the business relies on (never negative, only its own, one open per parent, "set to counted") at Stage 2; at Stage 6 on demand, for an app with a shared balance (stock, money, seats): every write action's second request (a double click that creates it twice, Back or stale tab after posting, reopen after the final state, a peer of the same role, two sessions at once, a page opened and left), result docs/progress/integrity.txt | `skills/data-integrity-pack.md` | ba,build,test,review | 2,6 | ondemand |
| A journey suite takes minutes, or you are about to run journeys (browser tests) in parallel, side by side, or over several processes, or a sign-in says only "Sign in failed." (HTTP 560, trial cap 6 sessions), or a killed run left the app refusing sign-ins: lanes by declared touches, one session per user, session budget 5, seed snapshot, dev session timeout | `skills/parallel-journeys.md` | test,review | 5,6 | ondemand |
| On demand, before a public demo or a cutover: running the fuzz/crash net (about 50 actions per role) — and reading the result, which is NOT evidence the app works | `skills/monkey-test.md` | test,review | 6 | ondemand |
| Building a new report, or a second page over the same results: which verdicts exist (ran, failed, did not run) and how a page must show them; also when an older project still holds docs/report.json | `skills/report-schema.md` | test,review,gate | 5,6 | ondemand |
| On demand: checking whether the whole journey hangs together rather than each piece — finds correctly-built components nothing reaches, which per-element conformance and UI tests both miss | `skills/process-coherence-pass.md` | review | 5,6 | ondemand |
| Turning an already-rigorous run into a narrated proof a stakeholder can trust without running anything | `skills/e2e-evidence-report.md` | test,review | 6 | ondemand |
| The first module's first screens work and more are about to copy them, an app is finished, or "ready" is near: a fresh agent that did not build the app checks its controls, journeys, access and outages against the spec, never against the builder's tests; own tests green while an outside check fails | `skills/independent-check.md` | lead,test | 5,6 | ondemand |
| A build reached RELEASE CANDIDATE, Stage 6 or 7 closed, small-app mode is about to hand over, or someone asks to judge the build or whether it is demo-ready: start a FRESH judge-agent (never the builder); in normal mode the build is not done until its verdict is DEMO-READY | `skills/build-judge.md` | lead | 6,7 | ondemand |
| Every module with a page: list each field, button, link and dialog the spec names and look it up on the running page by role and exact name, before the module is called done ("Named controls"); also when a finding says a control cannot be filled or found. On demand: buttons, links or actions that do nothing when clicked, or a module with pages no journey opens — does every clickable thing actually do something; run AFTER the happy-path journey is green, never before | `skills/wiring-sweep.md` | build,test,review | 5,6 | ondemand |
| Closing any module with pages, any build type — empty states, friendly refusals, active nav on first landing, list caps, 1280 and 390, every region the design shows; the floor owed even when planning was skipped | `skills/must-haves.md` | build,test,review | 5,6 | ondemand |
| End of any build+test cycle, once tests/results.jsonl and reports/test-report.html are there — did the testing itself hold up, not just get filed; one level up from finding-disposition | `skills/test-result-audit.md` | test,review | 5,6 | ondemand |
| Tracking scope delta between the BRD and the built state | `skills/learned-skill-scope-delta.md` | review | 6 | ondemand |
| Any report from a test/review run is about to be published — no report ends without a disposition for every finding | `skills/finding-disposition.md` | test,review,gate | 5,6 | ondemand |
| Handing the human a batch of steps only they can perform (Stage 7 cutover, browser-only GitHub settings) — generate a paced confirm-and-verify walkthrough script instead of a prose checklist; hypothesis under trial, no field run yet | `skills/wizard-walkthrough.md` | gate,review | P,7 | experimental |
| Starting Stage 5 from a supplied spec and prototypes, writing a brief for helpers, a gate line reading "nothing owed", or about to write READY / close a fix round — process traps of the HAM build runs: unopened prototypes, a brief that contradicts the spec, own gates narrower than the acceptance, stubs hiding cross-app defects, fix checks that do not reproduce the failure | `skills/learned-ham-runs.md` | lead,build,test,review | 5,6,7 | ondemand |
| Audit, understand or regression-test an existing Mendix app nobody is changing yet, or record what it does today before an upgrade, a refactor or a change | `skills/existing-app-assurance.md` | lead,test,review | 0,5,6 | ondemand |
| Someone asks for a full test, "test everything" or "does everything work", or doubts a report that says end to end: the card to fill before a big run, the order of the checks, the line the report must open with | `skills/full-harness-audit.md` | lead,test,review | 5,6 | ondemand |
| Review one change request, round or branch on an app people already rely on, before it is pushed or merged — a fresh reviewer, the model diff against the base, REVIEW.md with a verdict | `skills/change-review.md` | lead,review | 5,6 | ondemand |
| Load, performance or stress testing a page ("will it hold 1000 users", concurrent users, k6, JMeter) — record the real /xas/ calls with Playwright and replay them instead of correlating tokens by hand, and report what the number does NOT prove (requests vs users, empty data, whose limit was hit) | `skills/load-test.md` | lead,test,review | 5,6 | ondemand |
| Somebody asks for a demo film, a video of the app or a walkthrough recording, or a film came back with "nothing happens at the start", "you do not explain the steps" — script, captions, and each claim checked against its frame | `skills/record-demo-video.md` | lead,test,build | 6,7 | ondemand |
| Writing the recording script of a demo film, or it looks jerky, the scroll jumps, nobody sees where it clicks, a zoom makes people dizzy — bin/demo-polish.js | `skills/demo-recording-polish.md` | lead,test,build | 6,7 | ondemand |
| A demo in a room or a call that must not depend on somebody clicking right: a script plays the app while you present, and the presenter can take over; also one-press sign-in buttons for demo users on this machine | `skills/live-demo-autopilot.md` | lead,test,build | 6,7 | ondemand |
| A guide, screenshots, a film or a quick start is about to go to somebody outside the project — it has to work without your folder and give nothing away | `skills/share-demo-package.md` | lead,review | 6,7 | ondemand |

#### Diagnose — something is broken and it may be the tooling

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| An e2e rung reports a UI defect (widget never appeared, click did nothing, screen contradicts the data, fixture count wrong) — check the locator before blaming the app: :visible, click order, poll, derived fixtures | `skills/e2e-locators-that-lie.md` | test,review | 5,6 | ondemand |
| Any refused, denied or blocked command, or a permission prompt on every call — BEFORE rewriting a permission rule and before telling the user a tool is blocked. A rule matches the START of the command line, so an allowlisted tool prefixed with cd matches nothing | `skills/agent-permission-friction.md` | all | - | ondemand |
| A page/grid/list/combobox renders or shows empty ('0 to 0 of 0', blank cells, zero rows, zero options) during UI review or an e2e run — before assuming a single cause (seed, access rule, datasource, binding) | `skills/empty-widget-triage.md` | build,test,review | 5,6 | ondemand |
| Check and build are green and the running app is wrong, or you are about to call something verified on a green check — which step catches it first | `skills/learned-detection-gaps.md` | build,test,review | 5,6 | ondemand |
| A rule here costs you a detour ("not supported, do it another way") and its version stamp is older than your CLI or missing: probe it first, then correct the rule in place | `skills/retesting-learned-rules.md` | lead,build,review | - | ondemand |
| You are about to write "this is a CLI bug" or to change the CLI version, or a probe could damage the model: two copies, one difference | `skills/sandbox-ab-tool-defect-probe.md` | lead,build,gate | - | ondemand |
| gate-check.sh reports a Stage 0 file not found that plainly exists — ANALYSIS_BASE falls back to project root until Stage 1; move the file, do not debug the script | `skills/gate-check-file-locations.md` | ba,gate | 0 | ondemand |
| A Mendix CLI write, check or build returns a code the gotchas and idioms do not explain (CE0548, CE0582, CE5601, CE0148, CE2729, CE7710, CE7801, CE7811, CE7812, CE7813, CE6686, MML2002, MML5009), or a running app misbehaves: handler 404, zombie or orphan sessions, trial shutdown, Basic-auth 401/403 after wrong passwords or in parallel, one app signing another out | `skills/mendixcli-traps.md` | lead,build,gate,test,review | 5,6,7 | ondemand |
| Any time an exit code, a tool's output or a subagent's report is about to become a stated finding, and before you believe a clean result (a check or lint with 0 findings, "all tests passed") — verify before you conclude | `skills/tool-output-is-not-ground-truth.md` | all | - | ondemand |
| "The toolkit is slow", "can this be faster on my machine", or a request to update the toolkit and run doctor — measure, one fix, measure again | `skills/speed-setup.md` | lead | - | ondemand |
| bin/doctor.sh prints FAIL or WARN and you are about to fix it, wave it away or ask a colleague — is the machine wrong, the check, or does it not matter here | `skills/doctor-triage.md` | all | - | ondemand |
| The Mendix CLI, or a guide, gate or script of this toolkit, turns out to be wrong and its maker should know — log it, prove it, draft it; a person sends | `skills/upstream-feedback.md` | all | - | ondemand |

#### Reference — lookup tables, not method

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Arguing with a false-green register row or a §4a/§5 rule in testing-shape.md, or wanting its worked example: the full incident behind each TS-n tag (logout helper, 403 sign-out, clipped chat panel, Docker localhost, the landing-guard code) | `skills/testing-shape-detail.md` | test,gate,review | 5,6 | ondemand |
| A journey step fails oddly (combobox commits a neighbour, CSS.escape, DEMO_SPEED, admin-API curl), or arguing with a JP-n incident in journey-proof.md: the measured traps table and the full field cases behind the suite-setup and green-suite rules | `skills/journey-proof-detail.md` | test,review | 5,6 | ondemand |
| Asked for a Mendix best practice or what Mendix recommends (performance, security), or about to state one from memory, or an MXP or MXS code needs its reason | `skills/mendix-best-practices-index.md` | architect,build,review | - | ondemand |
| An app made for one customer (client) will be shown to others, at a conference or without their logo or data, or used in a public film or repository — nothing in it may lead back to that customer | `skills/anonymize-client-app-for-demo.md` | lead,build | - | ondemand |
| Stories or epics have to be read from or put on the Mendix Epics board, or kept in step with the build plan | `skills/mendix-epics-api.md` | lead,ba | 4,5,6,7 | ondemand |
| Testing this toolkit itself: does its text carry a first-time reader through a real source — driver, persona, grader, friction log | `skills/field-run.md` | lead | - | ondemand |
<!-- ROUTING:END -->
