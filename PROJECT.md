# PROJECT.md — ham-toolkit Decision Register

Every gate decision lands here as `CONFIRMED` or `ASSUMED`, never silently decided. See
`conversion-runbook.md` §1 for the interview protocol this file supports.

## Current stage

**Stage 5 — Build**, in progress (manual gate: its verdict is a Decisions row, not a file) — gates passed: P, 0, 1, 2, 3, 4 · manual: 5 (derived by gate-check on 2026-12-26; re-run it rather than editing this line).

Toolkit commit: bd95573d
Build type: full
Entry mode: requirements-driven
Toolkit: /root/Mendix/ham-toolkit (Mendix CLI fork, branch HEAD)
Model engine: Mendix CLI 0.9.0-beta (2026-12-16, 6d45dc98dcaf) (/root/.local/bin/mendix)
Interview mode: auto
Permission profile: project
Unit tests default: no
Gate mode: check
Pipeline mode: balanced
Environment: cloud
Progress report: auto
Must-haves: bound
Acceptance claims: bound
Postcondition claims: bound
Rubric vs spec: 6 of 6 aspects compared, 1 conflicts
Wireframes frozen: 2131d62
Unit flows: TEST_Date_WorkingDays, TEST_Score_Examples, TEST_Penalty_Example, TEST_Deadlines

<!-- Acceptance claims / Postcondition claims: bound = every BRD acceptance criterion / postcondition owes its own exact
     claim and a test that names it (skills/coverage-ledger.md, obligation row acceptance). sync-project.sh writes the same lines. -->
<!-- Must-haves: bound = every module with pages owes docs/progress/must-haves/<Module>.md at module close
     (skills/must-haves.md, obligation row must-haves). Same line sync-project.sh writes on a first sync. -->

<!-- Pipeline mode (intake Q15; no line = balanced): high-speed = per row the gate only;
     balanced = plus one LOOK at 1280 of a changed page and one run of the journeys that reach it;
     high-quality = journeys + LOOK at 390 and 1280 on every page row. All three run the full journeys and one
     LOOK at module close (skills/iterative-build-loop.md, Pipeline mode). -->

<!-- Gate mode: check = bin/mendix-gate.sh check (mendix app check, 0 errors) after every row and
     bin/mendix-gate.sh build (MxBuild, output outside the project) at module close, before a test start and at
     Stage 6/7 close (skills/mendixcli-build-loop.md). Interview mode: steering (questions in chat, turn ends), assist
     (questions batched at gates) or auto (nobody answers; skills/interview-protocol.md says how ASSUMED is written). -->

## Decisions

| Stage | Decision | Status | Notes |
|---|---|---|---|
| P | Entry mode: requirements-driven | CONFIRMED | kickoff (bin/kickoff.sh) — consentBy: coordinator-prepared · consentAt: 2026-12-26 |
| P | Build type: full | CONFIRMED | kickoff (bin/kickoff.sh) — consentBy: coordinator-prepared · consentAt: 2026-12-26 |
| P | Interview mode: auto | CONFIRMED | kickoff (bin/kickoff.sh) — consentBy: coordinator-prepared · consentAt: 2026-12-26 |
| 0 | ✋ Scope: the whole of SPEC.md in one Mendix app, no slice left out; extraction by lifting tables verbatim, no extractor | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T21:07:47Z; rejected: a first slice without penalties. Cost if wrong: rework of the plan, reversible |
| 0 | ✋ Interview mode stays auto: the sources are a specification without contradictions | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T21:07:47Z; rejected: steering. Cost if wrong: a wrong default surfaces at review, reversible |
| 1 | Extraction scope: all four source files; out: nothing. Paths A and C declared unavailable (no legacy code, no SME in this run) by auto-mode | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T21:07:47Z; rejected: asking an SME. Cost if wrong: an open point read wrongly, reversible |
| 1 | Missing dependency policy: LabLink runs as the supplied mock; the app must work without it (BR-27) | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T21:07:47Z; rejected: own stub in the model. Cost if wrong: none |
| 3 | ✋ Module boundaries: one module FoodSafety with folders per subject | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T21:12:43Z; rejected: separate Penalties and contact portal modules. Cost if wrong: splitting later, medium |
| 3 | ✋ One Mendix app | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T21:12:43Z; rejected: a separate portal app for contacts. Cost if wrong: large, unlikely |
| 3 | ✋ Fit-gap: nothing imported from the Marketplace; Java only for the laboratory call, transaction release, CSV file and unique id | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T21:12:43Z; rejected: Community Commons and Excel Exporter. Cost if wrong: small |
| 3 | ✋ Role model: six user roles, one module role each, no anonymous access; row rules in entity access | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T21:12:43Z; rejected: filtering lists in microflows only. Cost if wrong: security rework |
| 3 | ✋ Volumes: hundreds of establishments, thousands of inspections, tens of users | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T21:12:43Z; rejected: designing for millions of rows. Cost if wrong: indexes and paging, reversible |
| 3 | ✋ Integration: LabLink over plain HTTP at the base URL of the settings, test double is the supplied mock | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T21:12:44Z; rejected: a stub inside the app. Cost if wrong: none |
| 3 | ✋ Branding and design direction: calm enterprise from sources/README.md with own tokens in design/ds.css; ideation library offered, declined | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T21:12:44Z; rejected: Atlas defaults. Cost if wrong: theme values, reversible |
| 3 | ✋ Navigation: top bar with one menu per role, menu button on a phone | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T21:12:44Z; rejected: side bar, takes width on the inspector's tablet. Cost if wrong: layout only |
| 4 | ✋ Acceptance criteria per module: every acceptance criterion of the BRDs has a named test, plus race, restart and run-contract proofs | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T21:20:03Z; rejected: 0 errors and a demo walk. Cost if wrong: more or fewer tests, reversible |
| 4 | ✋ Environment: portable package started by run/start.sh on port 8080 with the built-in database; no Mendix Cloud, no acceptance stage | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T21:20:03Z; rejected: a PostgreSQL server the tester has to install. Cost if wrong: another start script |
| 4 | ✋ Granularity: one BUILD row per one to four small use cases, 17 rows for 25 use cases | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T21:20:03Z; rejected: one row per layer. Cost if wrong: none, planning only |
| 4 | ✋ StyleGallery module: no; design/design-system.html is the showcase | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T21:20:03Z; rejected: a gallery module in the app. Cost if wrong: none |
| 4 | ✋ Build order: domain and security, shared logic, demo data, administration, inspections, enforcement, operations | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T21:20:03Z; rejected: penalties before inspections. Cost if wrong: none, planning only |
| 4 | ✋ Rubric against the specification: the demo data is exactly that of sources/README.md; a list it leaves empty says so and gets a line in tests/demo-coverage-skip.tsv | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T21:20:30Z; rejected: extra demo records the specification does not name. Cost if wrong: one seed flow |
| 5 | Build closed: 17 of 17 build rows, 25 of 25 use cases, check 0 errors, 38 of 38 pages looked at with 0 P1 and 0 P2 | RECORDED | evidence: docs/progress/STAGE6-CLOSE.md, docs/progress/GATE-LOG.tsv |
| 6 | GATE package start PASS on b921ec0: production mode, no debugger, no demo data without the demo constants | RECORDED | evidence: docs/progress/STAGE6-CLOSE.md |

## Change log

Feedback and change requests, one row each, written BEFORE any edit (`skills/change-intake.md`). Status: open → refined → agreed → applied → proven, or rejected (reason); Closed-by cites the commit, journey or test. Escape a `|` inside the ask as `\|`.

| CR | Date | Source | Verbatim ask | Class | Size | Entry artifact | Status | Closed-by |
|---|---|---|---|---|---|---|---|---|

## Dependencies

| ID | Item | Type | Resolution / owner |
|---|---|---|---|
| OI-1 | LabLink laboratory service | Dependency | the supplied mock, started by the tester; the app works without it |
| OI-2 | Marketplace imports | Dependency | none |

Surfaces: [triage](analysis/triage.html), [source ledger](analysis/source-ledger.html), [BRD report](analysis/brd-report.html), [module design](architecture/module-design.html), [blueprint](architecture/blueprint.html), [design system](design/design-system.html), [prototype](design/prototype.html), [process map](design/process-map.html)

## Open questions

| # | Question | Raised at | Status |
|---|---|---|---|

## Assumptions (ASSUMED, unresolved)

- Intake Q10: starting from scratch here — nothing done outside the toolkit — ASSUMED at kickoff under Interview mode: auto (the template's default); consentBy: auto-mode · consentAt: 2026-12-26; a person confirms or overturns it
- Intake Q12: project — ASSUMED at kickoff under Interview mode: auto (the template's default); consentBy: auto-mode · consentAt: 2026-12-26; a person confirms or overturns it
- Intake Q13: no — ASSUMED at kickoff under Interview mode: auto (the template's default); consentBy: auto-mode · consentAt: 2026-12-26; a person confirms or overturns it
- Intake Q15: balanced — ASSUMED at kickoff under Interview mode: auto (the template's default); consentBy: auto-mode · consentAt: 2026-12-26; a person confirms or overturns it

## Rulings (unattended)

Ruling: one database lock row for all changes — simplest way to make BR-51 true everywhere — cost if wrong: throughput, one shared flow to change
Ruling: a sample is marked busy for up to 15 seconds while its call runs — no lock is held during HTTP — cost if wrong: one attribute and one flow
Ruling: popup forms on form objects instead of editing stored records — BR-50 and BR-52 — cost if wrong: page rework

Skeleton proven 2026-12-26: exec pass, journey pass/fail-control, look done
