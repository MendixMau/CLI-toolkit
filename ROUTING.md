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
| Any pipeline work at all — every session, before producing any stage artifact: read §1b plus your own stage's section, not the whole file (gate-check.sh prints the line spans); READMEs and the guide are orientation only | `skills/conversion-runbook.md` | lead,ba,architect | P,0,1,2,3,4,5,6,7 | baseline |
| Any pipeline work at all, as a helper — every dispatch, before producing anything: run the toolkit's bin/runbook-slice.sh <stage>, which prints §1b plus your stage's section of the conversion runbook; never open skills/conversion-runbook.md whole | `bin/runbook-slice.sh` | build,gate,test,review | P,0,1,2,3,4,5,6,7 | baseline |
| Script or skill? Before writing any .js or bash/.sh for a check, checker, linter, gate or report, or adding a rule or regex to an existing one — judgement goes in a skill, code only fetches facts a reader cannot | `skills/skills-over-scripts.md` | all,lead?,build?,review? | - | baseline |
| Any pass whose input is missing, stale or unresolvable — before recording UNMEASURED, N/A or a silent skip: name what was missing, say what you assessed against instead, still deliver a verdict | `skills/degrade-to-judgement.md` | all | - | baseline |
| Putting a question TO the user — any gate, any stage: ask in chat not in a file, two named options plus your recommendation, one batch per gate then end the turn | `skills/interview-protocol.md` | lead,ba,architect | P,0,1,2,3,4 | baseline |
| Stages 5-7: about to put a question TO the user (the module's coverage checklist, a change request, a real choice between alternatives) — ask in chat, two named options plus your recommendation, then end the turn; a helper ends its report with the question block (§3) | `skills/interview-protocol.md` | lead,ba,architect | 5,6,7 | ondemand |
| The user gives feedback or asks for a change mid-project — "change X", "it also needs Y" (a field, a column, a button), a remark on a screenshot or the running app, a stakeholder's ask relayed in chat: log a CR row in PROJECT.md ## Change log BEFORE any edit, size it, then edit the highest artifact it alters (BRD, decision, architecture, wireframe), never the MDL first | `skills/change-intake.md` | lead,ba | 2,3,4,5,6,7 | baseline |
| Applying or proving a change request (CR row), a change whose class, size or status is unclear, or a "Change log:" gate line to explain: full class/size/ask tables, the wrong-vs-right example, apply and prove steps, the owners table and what the warn-only gate check counts | `skills/change-intake-detail.md` | lead,ba,architect | 2,3,4,5,6,7 | ondemand |
| Deep, adaptive interview on one topic, on demand, when a checkpoint's 2+1 or a single question batch isn't enough | `skills/grill-mode.md` | ba,architect | P,0,1,2,3,4,5,6,7 | ondemand |
| Any stage transition — the 2+1 format every CAC uses, and the one-register rule (answers land in PROJECT.md, never in a separate state file). The seven CACs themselves are routed per stage in the situational table | `skills/checkpoints/checkpoint-template.md` | lead,ba,architect | 0,1,2,3,4,6,7 | baseline |
| CAC-1, closing Stage 0 in EVERY entry mode — scope IN: full scope or a slice, and in what order. Opens with a brainstorm, not options | `skills/checkpoints/checkpoint-scope.md` | ba,architect | 0 | ondemand |
| CAC-1b, after Stage 1 — scope OUT: is what extraction produced what you meant. No gate stops you; run it late against the BRDs if it was skipped | `skills/checkpoints/checkpoint-extraction.md` | ba | 1 | ondemand |
| CAC-2, after BRD scaffolding and before enrichment — capability grouping and enrichment order | `skills/checkpoints/checkpoint-brd.md` | ba | 2 | ondemand |
| CAC-3, after BRD validation and before architecture locks — the hidden business rules that are expensive to discover later | `skills/checkpoints/checkpoint-architecture.md` | ba,architect | 2 | ondemand |
| CAC-4, after rearchitect sign-off and before any design artifact — branding and UI direction. Opens with a brainstorm | `skills/checkpoints/checkpoint-design.md` | architect | 3 | ondemand |
| CAC-5, after design sign-off and before the build plan — build order and slice boundaries. Opens with a brainstorm | `skills/checkpoints/checkpoint-build.md` | architect,build | 4 | ondemand |
| Going live / cutover: CAC-6, after Stage 6 passes and before any cutover or old-data migration step — migration mode only, and a hard gate: every answer lands CONFIRMED, no ASSUMED defaults | `skills/checkpoints/checkpoint-cutover.md` | gate,test | 6,7 | ondemand |
| Setting up or completing a project's dev-process subagents — once, at project start, not "on demand" | `skills/agent-roles.md` | lead | P,4 | baseline |
| Stage 5 kickoff, once: completing the build, gate, test and review stubs (a stub refuses to run until completed), or adding a role mid-build | `skills/agent-roles.md` | lead | 5 | ondemand |
| Starting a subagent, sending it a fix round, or reading an agent-stop notice — name the model, fresh not fork, fresh fixer not resume, coalesce notices | `skills/dispatching.md` | lead | P,1,2,3,4 | baseline |
| Stages 5-7: starting a build, test, gate or review helper, sending it a fix round, or reading an agent-stop notice — name the model, fresh not fork, one lead-made branch per helper | `skills/dispatching.md` | lead | 5,6,7 | ondemand |
| Arguing with a dispatching rule, or a run whose numbers disagree with one: the measured harness-default costs, what parallel model writes proved on 11.16.1, the claim-document! and git-merge failures | `skills/dispatching-detail.md` | lead | 5,6,7 | ondemand |
| Splitting model work across helper agents on branches, writing a helper brief or HELPER-ENV, a helper hand-back, or merging a helper branch — setup on main, OWNERSHIP.md, --agent on every call, the BRANCH-DONE line, branch-diff.py before merge! | `skills/several-agents.md` | lead,build | 5,6,7 | ondemand |
| Stage 0 sign-off when the inventory is at or under 1 module / 8 screens / 25 use cases, or the user says the app is small — declare the tier, then apply its per-stage caps and the three artifact waivers | `skills/small-project-tier.md` | ba,architect | 0,1,2,3,4 | ondemand |
| Deciding who answers a question — before putting any batch to the user. gap/conflict/choice/user-only is what keeps a gate batch at four questions instead of 127 | `bin/question-kinds.sh` | ba | 1,2,3 | baseline |
| Cutover and retrospective — promoting proven patterns back into the toolkit | `skills/close-the-loop.md` | all | 7 | ondemand |
| Any review pass that runs more than once — module-review, coherence, monkey, wiring-sweep: findings accumulate across runs, a per-run report cannot show a trend | `skills/improvement-register.md` | build,gate,test,review | 5,6 | ondemand |
| The first command of every session, and any time someone asks "where are we" or "what next" — one screen: stage, done/overdue, the ONE next action, from the instruments, never from memory | `bin/status.sh` | all | P,0,1,2,3,4,5,6,7 | baseline |
| Any question before asking the user or writing anything — query the model, then read the source, then ask the human, in that order | `skills/query-the-model.md` | all | P,0,1,2,3,4,5,6,7 | baseline |
| Before citing ANY behavioural claim about the harness, the Mendix runtime or a test tool as evidence, or counting tokens from transcripts — a claim not in the register may not be cited | `skills/measured-claims.md` | all | - | ondemand |
| Setting up a new project's instructions after init-project.sh — what init already wrote, the CLAUDE.md pointer, project-specific facts | `skills/bootstrap-project.md` | ba | P | ondemand |

#### Source — reading a legacy system (migration entry mode)

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Taking in a new source — before generating anything from it. Grades what the source can support; nothing else in this toolkit reads a source | `bin/source-sufficiency.sh` | ba | 0,1 | baseline |
| Closing Stage 1, or adding files to a source folder — every inventoried file must name the artifact that consumed it (text AND embedded diagrams), or carry a waiver; blocks Stages 1–2 until it does | `bin/source-ledger.sh` | ba | 0,1,2 | baseline |
| HTML in the source corpus — convert once before anyone reads it: `bin/html-to-md.sh <project>` writes each page as Markdown under analysis/knowledge-base/text/ (3–10× fewer tokens than the raw export; inline images decoded to files; section list with line numbers as the read's denominator) plus documents-index.md over EVERY file, which one ledger glob mark points at. A session that opens a .html itself has skipped this | `bin/html-to-md.sh` | ba | 0,1 | baseline |
| Pictures in the source corpus — decks, Word files, PDFs, screenshots: one worklist of unique images with context, one description file each, coverage checked | `bin/images-to-md.sh` | ba | 0,1,2 | baseline |
| Rendering a filled triage.md for review — the triage.html surface Stage 0 names. Renders only; the Stage 0 verdict stays with gate-check and the judgement with source-triage.md | `bin/triage-report.sh` | ba | 0 | ondemand |
| Reviewing what the extraction actually produced — the Stage 1 surface, and the file the Stage 1 gate looks for. Renders a code-extracted and a document knowledge base alike, so a requirements-driven project gets the surface too; prints no zero that a second record does not agree with | `bin/extraction-report.sh` | ba | 1 | ondemand |
| Deciding whether to extract at all, before any BRD gets generated | `skills/source-triage.md` | ba | 0 | baseline |
| Images to read listed by images-to-md or the documents index — describe each unique picture once, into its own file, before Stage 2 closes | `skills/image-transcription.md` | all | 0,1,2 | ondemand |
| Scanning or classifying an unstructured document folder | `skills/document-discovery.md` | ba | 0,1 | ondemand |
| Extracting Excel/Word/PDF specs into a knowledge base | `skills/kb-generation.md` | ba | 1,2 | ondemand |

#### Requirements — what must be built

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Writing BRDs, especially several in parallel — "build" before the fan-out, "check" before any BRD is called done | `bin/facts-lock.sh` | ba | 2 | baseline |
| Reviewing what the BRDs actually say — the Stage 2 surface, for BRDs from any source. Reads every knowledge base at once, and keeps a section that is absent-because-not-applicable apart from one that is absent-because-expected | `bin/brd-report.sh` | ba | 2 | ondemand |
| Building any module — before its first row script. The build-agent's single per-module input | `skills/module-brief.md` | ba,build | 4,5 | baseline |
| Validating a new stack pipeline's extraction quality | `skills/qa-loop-goal-pattern.md` | ba | 0,6 | ondemand |
| Writing or enriching a BRD JSON | `skills/brd-generation.md` | ba | 2 | ondemand |
| Validating BRDs against the code and document KB | `skills/brd-validation.md` | ba | 2 | ondemand |
| Turning BRDs plus architecture into a numbered, dependency-ordered build plan | `skills/brd-to-build-plan.md` | architect | 3,4 | ondemand |
| Writing a build plan with a confirmed Marketplace Buy (Step 0), a module that carries a workflow, BRD leaves to claim (Step 5b), or a clickable prototype (page routes) | `skills/brd-to-build-plan-detail.md` | architect | 3,4 | ondemand |
| Building the Stage 4 coverage ledger — every requirement either claimed by a build-plan row or catalogued with a reason, never invisible | `skills/coverage-ledger.md` | architect,gate | 4 | ondemand |
| Checking a coverage ledger against its BRD — every scalar leaf CLAIMED, LEDGERED, UNCLAIMED, PHANTOM or DOUBLE-CLAIMED, so coverage is measured rather than remembered | `bin/coverage-check.sh` | architect,gate | 4 | ondemand |
| Writing a journey script over tests/lib.js — which helpers exist, what step() counts as PASS, what record() writes | `skills/journey-examples.md` | test,review | 5,6 | ondemand |

#### Architecture — how it is shaped

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Placing any document in a module — before the first `create-…!` form. Feature group, then Pages/Microflows/Services/Resources; the path comes from the brief's folder plan | `skills/module-folder-convention.md` | architect,build | 4,5 | baseline |
| Diagramming target architecture — module defs, wiring, fit-gap, marketplace, security, NFRs, integrations | `skills/architecture-blueprint.md` | architect | 3 | ondemand |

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
| At Stage 2 close (draft, before the questions are raised) and again after the wireframes (Stage 3 re-render), when a reviewer cannot tell where the open questions and ASSUMED decisions fit: one swimlane map per process, each step on its wireframe, every question pinned to a step (project-bin/process-map.js validate, anchor, build) | `skills/process-map.md` | architect,review | 3 | ondemand |
| Stage 3, after the role model is CONFIRMED and BEFORE THE FIRST WIREFRAME — and any time a page shows ONE object, a menu item or home page is added, or a data source retrieves the current/first record: role homes, inboxes, and per page how it is reached and which object it takes as parameter | `skills/interaction-model.md` | lead,ba,architect | 3 | ondemand |
| A CSS/SCSS or style change that appears to have done nothing (a colour or class that won't show), a focus ring or outline that paints on every page landing or load, or an app still grey after a design port every instrument called green — the three ways a correct rule paints nothing (matches nothing / matches chrome / loses the cascade), the two reads that tell them apart, and the class that arrived in the stylesheet and is bound to no widget | `skills/learned-css-that-never-applied.md` | build?,review,gate? | 5,6 | baseline |

#### Build — the loop itself

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Is the module done? Reviewing any module before calling it done — the ONE pass, the once-over: build, gate, prove, LOOK (is it logical, does it look right, does it match our design, over every page not just the tested ones), confirm with the denominator stated | `skills/module-review.md` | build?,review,test | 5,6 | baseline |
| Closing a module's rows: the per-module coverage checklist (every brief item checked off before `bin/mendix-gate.sh build <Module>`); the row loop itself is mendixcli-build-loop.md | `skills/iterative-build-loop.md` | build,gate | 5 | ondemand |
| Adding a second language, a language picker or a translation script — and the moment a language picker errors, shows a blank label or changes nothing: source language, enabled languages, the user's starting language, a switch a non-admin role can use | `skills/learned-multilingual-app.md` | architect,build,review | 3,5,6 | ondemand |
| Sharing the project with a colleague on Mendix Team Server while the build loop stays on GitHub — content-transplant snapshots between the two clones (status/push/pull); SUPERSEDED by platform-link.md §3 (adopt without rewriting history, field-proven) — only if that path fails; UNPROVEN against a real Team Server | `project-bin/ts-sync.sh` | build,gate | 6,7 | experimental |
| Stage 5 start, before the first module of any entry mode — one entity, flow, page, nav, demo user, journey and screenshot proven in the running app, so build/run/look/test are known to work before a module depends on them | `skills/walking-skeleton.md` | build,gate,test | 5 | ondemand |
| Stage 5 start and every build row: the Mendix CLI loop (row script, read/apply, merge, save, gates, app start) | `skills/mendixcli-build-loop.md` | lead,build,gate,test,review | 5,6,7 | baseline |
| Stage 5, 6 or 7 as the lead, before the first row of a session — the loop in order, the evidence file and line each gate reads, where to stop and ask, and which file each trigger opens | `skills/mendixcli-lead-card.md` | lead | 5,6,7 | baseline |
| Before the first row of a session, before briefing a helper, and when a Mendix CLI call or app start fails oddly — server and sessions, save, replace, exit codes, stale replies, the session cap; install and toolchain traps are in mendixcli-gotchas-toolchain.md, Marketplace, Java and REST forms in mendixcli-gotchas-modules.md | `skills/mendixcli-gotchas.md` | lead,build,gate,test,review | 5,6,7 | baseline |
| Installing or moving the Mendix CLI, MxBuild or JDK 25, a Linux host or container mode, MML2005 or CE6208 or a refused toolchain, the PostgreSQL package route, or MDB_READERS_FULL — the install traps split out of mendixcli-gotchas.md | `skills/mendixcli-gotchas-toolchain.md` | lead,build,gate,test,review | 5,6,7 | ondemand |
| Importing a Marketplace module or widget .mpk, writing a Java action, building a JSON structure, mapping or REST service, or a HAM skill that disagrees with a field result — the traps split out of mendixcli-gotchas.md | `skills/mendixcli-gotchas-modules.md` | lead,build,gate | 4,5,6 | ondemand |
| Opening an .mpr you did not just create, merging two copies of an app, moving a module between apps, or a project on another Mendix version — STOP rows for merge exit 2 / modeler-merge-marker, the one-way upgrade save and module import order | `skills/mendixcli-existing-app.md` | lead,build,gate | 4,5,6 | ondemand |
| Stage 5 start for every flow that changes shared state, records who acts, uses REST, works offline or shows a calendar or time-based feed; its PROOF rows at Stage 6 close, rules 1, 8 and 9 are gate rows | `skills/mendixcli-app-rules.md` | lead,build,test,review? | 5,6 | baseline |
| Before writing any Lisp form for the Mendix CLI server | `skills/mendixcli-idioms.md` | lead,build | 5,6 | baseline |
| Before the first row script of a session, and before any read or apply of Lisp you wrote: the 16 working rules (dry run, save last, one apply, check after) | `skills/mendixcli-lisp-rules.md` | lead,build | 5,6 | baseline |
| At project birth (before the first build script) and any time a model needs a platform home: creating the Team Server app, adopting an existing GitHub-born model into it without rewriting history, or deploying; also when the Platform SDK returns 403, git rejects the PAT, a deploy cannot be triggered from a PAT, or the app turns out to be a Free App | `skills/platform-link.md` | all | P,5,6,7 | ondemand |

#### Build · MDL — the language and tool reference

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Writing a microflow with any loop, a retrieve/commit/call inside a loop, nested or multiple loops, >20 activities counting loop bodies, or a list built from a list — post the checklist before the first line of the row script | `skills/microflow-preflight.md` | build | 5 | ondemand |
| Reading what loop bodies do (LOOP_TQ, deferred commit, nested loop, REST in loop, transaction control per item, scheduled-event reachability) from a `(microflow-view 'M.F)` or a described flow | `skills/microflow-loop-antipatterns.md` | architect,review,build | 0,5,6 | ondemand |
| Writing a popup page's microflow with a retry/validation-failure branch that re-shows the same popup — missing close page stacks duplicate dialogs | `skills/learned-popup-navigation.md` | build | 5 | ondemand |
| Writing ANY microflow behind a button that commits, completes a workflow task, or triggers a backend flow — popup or full page: it owes the user a message, a close, and a control that stops offering the action once done | `skills/learned-popup-feedback-pattern.md` | build | 5 | ondemand |

#### Build · Pages — page-building patterns

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Building or auditing a collapsible sidebar nav — Atlas Core's collapsed state needs icons assigned per menu item or it silently clips label text | `skills/learned-sidebar-collapse-icons.md` | build | 5 | ondemand |

#### Build · Workflow

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Designing or reviewing a Workflow's SHAPE before or after its row script — where a path may end, boundary event vs event sub-process, parallel-split limits, outcome minimums, targeting from the sentence, multi-user decision methods, which edits break running instances; and any CE6689/CE1844/CE1845/MW0012 after a clean `mendix check` | `skills/workflow-structure-rules.md` | architect,build,review | 3,4,5,6 | ondemand |

#### Build · Integration

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Building a REST integration (consumed or published) for the first time on a project — the checks that avoid a rebuild after the first live call | `skills/rest-integration-first-time-right.md` | build | 4,5 | ondemand |
| Adding a constant, installing a marketplace module, deploying to a new environment, or needing a Mendix PAT — where an encryption key, API credential, endpoint or access token gets its value, why a free node has only one channel, and why a token missing from the files you grepped is not missing | `skills/learned-constants-and-secrets.md` | build,architect,gate | 4,5,6 | ondemand |
| Wiring a service seam between two Mendix apps — one app's OData or REST consumed by another, replacing a stub by an external entity, joining data that lives in the other app, or choosing keys and auth for an app-to-app service | `skills/mendix-service-seam.md` | lead,architect,build | 3,5 | ondemand |

#### Build · Security

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Stage 5, every time you create an entity or call a module security-ready: entity and grants land in the same apply, and ready means (role-matrix M) plus (access-view M) prove it, not a later security script | `skills/security-is-not-a-later-script.md` | lead,build,gate,review | 5 | baseline |

#### Verify — does it work

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| Before calling any module tested, or before re-running tests after a change — what testing a module means, which re-runs a change owes (UI-only vs logic lane), and the false-green register of confirmed ways a test reports green over a broken feature | `skills/testing-shape.md` | test,gate,review | 5,6 | baseline |
| Running the app under test in Docker or any container, or needing the field case behind a testing-shape rule | `skills/testing-shape-detail.md` | test,gate,review | 5,6 | ondemand |
| Standing up or extending the Playwright e2e harness | `skills/e2e-harness-base.md` | test | 6 | ondemand |
| Seed data, test data, demo data or fixtures are needed, or pages come up empty — BEFORE a journey run. Explore the data structure, choose rows by use case, scan for reset/delete actions, derive and measure, interview only the residue, never seed from inside the harness | `skills/fixture-seeding.md` | test,review | 5,6 | ondemand |
| Stage 5 when writing TEST-PLAN rows (one journey per requirement, each with a named positive control), and Stage 6 for every module: prove the journey end to end as each actor; use whenever an instrument is green and you cannot say what would have made it red. Its result is a line in docs/progress/STAGE6-CLOSE.md (gate-check 6 needs it) | `skills/journey-proof.md` | lead?,test,review | 5,6 | baseline |
| Arguing with a journey-proof rule (the measurements behind it), or running the old-route report pipeline (journey-findings files, normalizer, renderer) | `skills/journey-proof-detail.md` | test,review | 5,6 | ondemand |
| Stage 6 for every module with a form, a role-gated action or a REST backend, after journey-proof: blank/over-length/duplicate/cancel/double submit/wrong state/wrong role/backend stopped on purpose/two sessions one stale write/empty search. Every case cites a requirement; GAP counts carry the denominator. Its result is a line in docs/progress/STAGE6-CLOSE.md (gate-check 6 needs it) | `skills/unhappy-path-testing.md` | lead?,test,review? | 5,6 | baseline |
| Running the fuzz/crash net on a module whose journeys are already green — and reading the result, which is NOT evidence the module works | `skills/monkey-test.md` | test,review | 5,6 | ondemand |
| Writing docs/progress/STAGE6-CLOSE.md or reading tests/results.jsonl — the exact lines and fields gate-check 6 reads; open BEFORE the Stage 6 close (docs/report.json: old route only, Part 2) | `skills/report-schema.md` | test,review,gate | 5,6 | ondemand |
| Checking whether the whole journey hangs together rather than each piece — finds correctly-built components nothing reaches, which per-element conformance and UI tests both miss | `skills/process-coherence-pass.md` | review | 5,6 | ondemand |
| Turning an already-rigorous run into a narrated proof a stakeholder can trust without running anything | `skills/e2e-evidence-report.md` | test,review | 6 | ondemand |
| Every module before it is called done; buttons, links or actions that do nothing when clicked — does every clickable thing actually do something; run AFTER the happy-path journey is green, never before | `skills/wiring-sweep.md` | build,test,review | 5,6 | ondemand |
| End of any build+test cycle that wrote docs/report.json — did the testing itself hold up, not just get filed; one level up from finding-disposition | `skills/test-result-audit.md` | test,review | 5,6 | ondemand |
| Any report from a test/review run is about to be published — no report ends without a disposition for every finding | `skills/finding-disposition.md` | test,review,gate | 5,6 | ondemand |
| Handing the human a batch of steps only they can perform (Stage 7 cutover, browser-only GitHub settings) — generate a paced confirm-and-verify walkthrough script instead of a prose checklist; hypothesis under trial, no field run yet | `skills/wizard-walkthrough.md` | gate,review | P,7 | experimental |
| Load, performance or stress testing a page ("will it hold 1000 users", concurrent users, k6, JMeter) — record the real /xas/ calls with Playwright and replay them instead of correlating tokens by hand, and report what the number does NOT prove (requests vs users, empty data, whose limit was hit) | `skills/load-test.md` | lead,test,review | 5,6 | ondemand |

#### Diagnose — something is broken and it may be the tooling

| Always relevant for | Load this | Agent(s) | Stage(s) | Tier |
|---|---|---|---|---|
| An e2e rung reports a UI defect (widget never appeared, click did nothing, screen contradicts the data, fixture count wrong) — check the locator before blaming the app: :visible, click order, poll, derived fixtures | `skills/e2e-locators-that-lie.md` | test,review | 5,6 | ondemand |
| Any refused, denied or blocked command — BEFORE rewriting a permission rule and before telling the user a tool is blocked. A rule matches the START of the command line, so an allowlisted tool prefixed with cd matches nothing | `skills/agent-permission-friction.md` | all | - | ondemand |
| A page/grid/list/combobox renders or shows empty ('0 to 0 of 0', blank cells, zero rows, zero options) during UI review or an e2e run — before assuming a single cause (seed, access rule, datasource, binding) | `skills/empty-widget-triage.md` | build,test,review | 5,6 | ondemand |
| gate-check.sh reports a Stage 0 file not found that plainly exists — ANALYSIS_BASE falls back to project root until Stage 1; move the file, do not debug the script | `skills/gate-check-file-locations.md` | ba,gate | 0 | ondemand |
| Any time an exit code, a tool's output or a subagent's report is about to become a stated finding — verify before you conclude | `skills/tool-output-is-not-ground-truth.md` | all | - | baseline |
<!-- ROUTING:END -->
