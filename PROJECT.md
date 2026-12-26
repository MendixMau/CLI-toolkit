# PROJECT.md — ham-toolkit Decision Register

Every gate decision lands here as `CONFIRMED` or `ASSUMED`, never silently decided. See
`conversion-runbook.md` §1 for the interview protocol this file supports.

## Current stage

**Stage 5 — Build**, in progress (manual gate: its verdict is a Decisions row, not a file) — gates passed: P, 0, 1, 2, 3, 4 · manual: 5 (derived by gate-check on 2026-12-26; re-run it rather than editing this line).

Toolkit commit: 13faad53
Build type: full
Entry mode: requirements-driven
Toolkit: /root/Mendix/ham-toolkit (Mendix CLI fork, branch HEAD)
Model engine: Mendix CLI 0.9.0-beta (2026-12-16, 6d45dc98dcaf) (/root/.local/bin/mendix)
Interview mode: auto
Permission profile: project
Unit tests default: no
Gate mode: check
Pipeline mode: balanced
Must-haves: bound
Acceptance claims: bound
Postcondition claims: bound
Marketplace default: use the catalogued component; Build only with a reason in its fit-gap row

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
| 0 | ✋ Goal: the whole application of SPEC.md (UC-01..25), no slice | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T05:58:42Z; rejected: a first slice of access, establishments and inspections. Cost if wrong: none: the order in triage.md delivers the slice first |
| 0 | Pipeline: N/A, documents are read whole by hand; no extractor | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T05:58:42Z; rejected: build a Markdown extractor. Cost if wrong: a missed rule; caught by the BR/UC coverage check; reversible |
| 0 | Size tier: normal, 15 screens is over the small-tier bound of 8 | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T05:58:42Z; rejected: small-project tier. Cost if wrong: more documents than needed; reversible |
| 1 | Extraction scope: all four source files, nothing left out | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:01:03Z; rejected: leave the mock code out. Cost if wrong: none; reversible |
| 2 | BRD grouping: nine capability BRDs (F001-F009), one per process area | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:06:00Z; rejected: one BRD per screen. Cost if wrong: regrouping text only; reversible |
| 2 | BRD enrichment order: all nine together, written from the specification in one pass | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:06:00Z; rejected: access first, then the rest. Cost if wrong: none; reversible |
| 2 | State handling: state tables 5.1 to 5.4 become guarded microflows on enumerations, no Workflow module | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:06:00Z; rejected: Mendix Workflow. Cost if wrong: a later move to Workflow touches every state microflow; reversible |
| 2 | Use case review: 25 of 25 use cases accepted as complete against the specification | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:06:00Z; rejected: a workshop with users. Cost if wrong: a misread rule shows up in the review; reversible |
| 3 | ✋ Module structure: one app, seven business modules (Core, Establishments, Checklists, Inspections, Laboratory, Penalties, Oversight) plus the generated AppShell | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:10:11Z; rejected: one module, or several apps. Cost if wrong: moving entities between modules later is a refactor; reversible |
| 3 | ✋ Target role model: six user roles, one per user, each mapped to a module role of the same name in every module | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:10:11Z; rejected: combined roles or a Mendix Administrator with full rights. Cost if wrong: access rules rewritten; reversible |
| 3 | Cross-module strategy: direct associations, services as SUB_ microflows; no events, no duplicated data except the answer snapshot | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:10:11Z; rejected: id references without associations. Cost if wrong: tighter coupling; reversible |
| 3 | Workflow scope: none; the four state tables are enumerations with guarded microflows, state diagrams in blueprint.md | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:10:11Z; rejected: Workflow Commons with user tasks: the tables are button events, not task lists. Cost if wrong: a workflow could be added on top; reversible |
| 3 | Agent wiring scope: none, the sources ask for no AI | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:10:11Z; rejected: an assistant nobody asked for. Cost if wrong: none |
| 3 | NFRs and data volume: some thousands of inspections, tens of users; indexes on numbers, states and dates; every list pages at 20 rows | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:10:11Z; rejected: design for millions of rows. Cost if wrong: indexes and archiving added later; reversible |
| 3 | Integration contract: LabLink REST as in sources/mock/README.md, no sign-in, 5 s limit, called from two places only | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:10:11Z; rejected: a published callback, which the laboratory does not offer. Cost if wrong: none |
| 3 | Optional artifacts: none for Stage 3 (state diagrams, ERD and the integration contract are inside blueprint.md) | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:10:11Z; rejected: separate files. Cost if wrong: none |
| 3 | Layout: Atlas sidebar layout AppShell.App_Layout for every role; the sidebar closes at phone width | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:10:11Z; rejected: a separate phone layout for contacts. Cost if wrong: one layout swap; reversible |
| 3 | Role homes: one Core.Home with a part per role; the auditor's part leads to the dashboard, the contact's to My establishments | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:10:11Z; rejected: six separate home pages. Cost if wrong: home page split later; reversible |
| 3 | Platform target: responsive web, no native app, no offline | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:10:12Z; rejected: offline tablet app: the sources do not ask for it. Cost if wrong: an offline profile is a new build; inspectors need a connection |
| 3 | ✋ Design direction: calm enterprise, own Atlas-based palette (deep teal on cool grey), state chip, deadline and next step at the top of every record | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:10:12Z; rejected: a fetched design library, or stock Atlas blue. Cost if wrong: colours are variables in one file; reversible |
| 3 | Design assets: none supplied, a text name instead of a logo | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:10:12Z; rejected: an invented emblem of an authority. Cost if wrong: none |
| 3 | Style gallery page: not built; design/design-system.html is the reference and the theme check compares it with the app | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:10:12Z; rejected: a gallery page in the released app. Cost if wrong: none |
| 4 | ✋ Build plan approved: 55 rows in 9 phases, 31 build rows for 25 use cases | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:29:14Z; rejected: a first slice with a stop for feedback. Cost if wrong: order of work only; reversible |
| 4 | ✋ MDL generation strategy: phase-by-phase, one Scheme script per layer of a row | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:29:14Z; rejected: all scripts written before the first apply. Cost if wrong: none; reversible |
| 4 | ✋ Security setup timing: layer1, grants land in the same apply as each entity, page and flow | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:29:14Z; rejected: a security script at the end. Cost if wrong: none; reversible |
| 4 | Deadline: none given besides the run limit; Priority feature: SC-06 inspection | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:29:14Z; rejected: equal effort on every screen. Cost if wrong: none |
| 4 | Optional artifacts: none for Stage 5 | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-26T06:29:14Z; rejected: a written user manual. Cost if wrong: none; reversible |

Wireframes frozen: 6ebb69e
Skeleton proven 2026-12-26: exec pass, journey pass/fail-control, look done
MDL generation strategy: phase-by-phase
Security setup timing: layer1
Optional artifacts: none for Stage 5
Rubric vs spec: 6 of 6 aspects compared, 0 conflicts

## Test strategy

| Moment | Unit tests | Journeys | Status |
|---|---|---|---|
| Every change | none | none (the journeys that reach a changed page once) | ASSUMED |
| Module done | module | module | ASSUMED |
| Build complete | full | full | ASSUMED |

## Rulings (unattended)

Nobody answers during this build (sources and the coordinator's task brief are the only authorities).

- Ruling: open points in the sources take the simplest reading that breaks no rule and are listed in RUN.md — sources/README.md says so — a reviewer may read one differently; reversible in one row.
- Ruling: toolkit stays pinned at 13faad53, the session-start pull is skipped — the task brief says do not update — a newer fix is missed; reversible.
- Ruling: Marketplace packages that need a personal access token are not fetched — no token exists and none may be asked for — a native build instead of a module; reversible.

## Change log

Feedback and change requests, one row each, written BEFORE any edit (`skills/change-intake.md`). Status: open → refined → agreed → applied → proven, or rejected (reason); Closed-by cites the commit, journey or test. Escape a `|` inside the ask as `\|`.

| CR | Date | Source | Verbatim ask | Class | Size | Entry artifact | Status | Closed-by |
|---|---|---|---|---|---|---|---|---|

## Open questions

| # | Question | Raised at | Status |
|---|---|---|---|

## Assumptions (ASSUMED, unresolved)

None yet.
