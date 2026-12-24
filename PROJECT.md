# PROJECT.md — ham-toolkit Decision Register

Every gate decision lands here as `CONFIRMED` or `ASSUMED`, never silently decided. See
`conversion-runbook.md` §1 for the interview protocol this file supports.

## Current stage

**Stage 3 — Architecture & Design**, needs attention — gates passed: P, 0, 2 · waived: 1 (derived by gate-check on 2026-12-24; re-run it rather than editing this line).

Toolkit commit: 7c642598
Build type: full
Entry mode: requirements-driven
Toolkit: /root/Mendix/ham-toolkit (Mendix CLI fork, branch HEAD)
Model engine: Mendix CLI 0.9.0-beta (2026-12-16, 6d45dc98dcaf) (/root/.local/bin/mendix)
Interview mode: auto
Permission profile: project
Unit tests default: no
Gate mode: check
Pipeline mode: balanced
Wireframes frozen: 606f34b
Must-haves: bound
Acceptance claims: bound
Postcondition claims: bound

<!-- Acceptance claims / Postcondition claims: bound = every BRD acceptance criterion / postcondition owes its own exact
     claim and a test that names it (skills/coverage-ledger.md, obligation row acceptance). sync-project.sh writes the same lines. -->
<!-- Must-haves: bound = every module with pages owes docs/progress/must-haves/<Module>.md at module close
     (skills/must-haves.md, obligation row must-haves). Same line sync-project.sh writes on a first sync. -->

<!-- Pipeline mode (intake Q15; no line = balanced): high-speed = per row the gate only;
     balanced = plus one LOOK at 1280 of a changed page and one run of the journeys that reach it;
     high-quality = journeys + LOOK at 390 and 1280 on every page row. All three run the full journeys and the
     polish loop at module close (skills/iterative-build-loop.md, Pipeline mode). -->

<!-- Gate mode: check = bin/mendix-gate.sh check (mendix app check, 0 errors) after every row and
     bin/mendix-gate.sh build (MxBuild, output outside the project) at module close, before a test start and at
     Stage 6/7 close (skills/mendixcli-build-loop.md). Interview mode: steering (questions in chat, turn ends), assist
     (questions batched at gates) or auto (nobody answers; skills/interview-protocol.md says how ASSUMED is written). -->

## Decisions

| Stage | Decision | Status | Notes |
|---|---|---|---|
| P | Entry mode: requirements-driven | CONFIRMED | kickoff (bin/kickoff.sh) — consentBy: coordinator-prepared · consentAt: 2026-12-24 |
| P | Build type: full | CONFIRMED | kickoff (bin/kickoff.sh) — consentBy: coordinator-prepared · consentAt: 2026-12-24 |
| P | Interview mode: auto | CONFIRMED | kickoff (bin/kickoff.sh) — consentBy: coordinator-prepared · consentAt: 2026-12-24 |
| 0 | ✋ Scope: the whole specification in one app, ordered establishments, inspections, laboratory, actions, penalties, operations; no extraction pipeline (text-native corpus) | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:41:36Z; rejected: a first slice only. Cost if wrong: re-ordering of modules |
| 1 | Extraction scope: in = all 52 rules, 25 use cases, 15 screens, demo data, run contract; out = what SPEC §1 names not in scope and the mock's /control calls | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:42:03Z; rejected: narrowing to the core chain |
| 3 | ✋ One app, three modules: Core, Inspections, Enforcement; no workflow; no Marketplace module | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:49:28Z; rejected: one module per capability (six). Cost if wrong: moving documents between modules |
| 3 | ✋ Role model: six user roles, one module role each per module; entities read-only for the client with XPath rows; forms on non-persistent objects | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:49:28Z; rejected: writable entities with validation rules. Cost if wrong: rework of forms |
| 3 | ✋ Volumes and NFR: hundreds of establishments, thousands of inspections, tens of users; one Mutex row serialises state changes | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:49:28Z; rejected: a lock per record. Cost if wrong: a busier service waits longer on writes |
| 3 | ✋ Integration: LabLink for real, base URL in Settings, Java call with a 5-second deadline, tested against the supplied mock | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:49:28Z; rejected: Mendix REST call with import mapping. Cost if wrong: one Java action to rewrite |
| 3 | ✋ Look: calm enterprise, teal accent, Atlas base, sidebar; no logo or brand supplied | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:49:28Z; rejected: Atlas defaults. Cost if wrong: one theme partial |
| 4 | ✋ Build plan: 36 rows, 23 BUILD rows for 28 use cases, Core then Inspections then Enforcement | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:50:19Z; rejected: domain-only first release. Cost if wrong: re-ordering of rows |
| 4 | ✋ Acceptance per module: every acceptance criterion of its BRDs has a named test that passes on the running app | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:50:19Z; rejected: 0 errors in the model check. Cost if wrong: more test time |
| 4 | ✋ Environment: one, run/start.sh on Linux with the built-in database; no PostgreSQL | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:50:19Z; rejected: PostgreSQL package route (no database server allowed). Cost if wrong: a start-script change |
| 5 | Date entry fields read yyyy-mm-dd, shown dates read 24 Dec 2026 | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T19:26:00Z; rejected: one format for both. Typed entry must be short and mean one thing in every country; the field shows its format and has a calendar. Accepted divergence, all pages with a date field: intentional. Cost if wrong: one line in tools/pg.py |
| 5 | On a phone a table is drawn as cards, each value under its heading; the wireframes scroll sideways | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T19:26:00Z; rejected: sideways scrolling, which hid the state and the buttons. Cost if wrong: one block of the theme |
| 5 | A checklist question is removed from its Change window, not from the list | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T19:26:00Z; rejected: a button per row, which cannot see a change by somebody else. Cost if wrong: one button |
| 5 | Demo inspections with a score show a submission time of 15:00 UTC on the inspection day; the sources give none | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T19:26:00Z; rejected: an empty time. Cost if wrong: one line of the demo data |
| 5 | Rubric conflict: the judge wants no empty list per role; the sources fix the demo data and name a contact with no data at all | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T19:28:00Z; rejected: extra demo records. The sources win; each empty list gets its reason in tests/demo-coverage-skip.tsv. Cost if wrong: extra demo records |
| 5 | Rubric conflict: amounts are whole euros without a thousands separator, as in the sources | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T19:26:00Z; rejected: 2,437. Cost if wrong: one format |

## Change log

Feedback and change requests, one row each, written BEFORE any edit (`skills/change-intake.md`). Status: open → refined → agreed → applied → proven, or rejected (reason); Closed-by cites the commit, journey or test. Escape a `|` inside the ask as `\|`.

| CR | Date | Source | Verbatim ask | Class | Size | Entry artifact | Status | Closed-by |
|---|---|---|---|---|---|---|---|---|

## Open questions

| # | Question | Raised at | Status |
|---|---|---|---|

## Assumptions (ASSUMED, unresolved)

- Intake Q10: starting from scratch here — nothing done outside the toolkit — ASSUMED at kickoff under Interview mode: auto (the template's default); consentBy: auto-mode · consentAt: 2026-12-24; a person confirms or overturns it
- Intake Q12: project — ASSUMED at kickoff under Interview mode: auto (the template's default); consentBy: auto-mode · consentAt: 2026-12-24; a person confirms or overturns it
- Intake Q13: no — ASSUMED at kickoff under Interview mode: auto (the template's default); consentBy: auto-mode · consentAt: 2026-12-24; a person confirms or overturns it
- Intake Q15: balanced — ASSUMED at kickoff under Interview mode: auto (the template's default); consentBy: auto-mode · consentAt: 2026-12-24; a person confirms or overturns it

## Toolkit position

Waived stage 1: text-native corpus: read whole into KB.md, no extractor applies

Skeleton proven 2026-12-24: 7 of 7 steps, docs/skeleton-proof.md
Rubric vs spec: 6 of 6 aspects compared, 2 conflicts
