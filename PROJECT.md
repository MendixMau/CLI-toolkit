# PROJECT.md — ham-toolkit Decision Register

Every gate decision lands here as `CONFIRMED` or `ASSUMED`, never silently decided. See
`conversion-runbook.md` §1 for the interview protocol this file supports.

## Current stage

**Stage 5 — Build**, in progress (manual gate: its verdict is a Decisions row, not a file) — gates passed: P, 0, 2, 3, 4 · manual: 5 · waived: 1 (derived by gate-check on 2026-12-25; re-run it rather than editing this line).

Toolkit commit: 7baf40fc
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
| P | Entry mode: requirements-driven | CONFIRMED | kickoff (bin/kickoff.sh) — consentBy: coordinator-prepared · consentAt: 2026-12-25 |
| P | Build type: full | CONFIRMED | kickoff (bin/kickoff.sh) — consentBy: coordinator-prepared · consentAt: 2026-12-25 |
| P | Interview mode: auto | CONFIRMED | kickoff (bin/kickoff.sh) — consentBy: coordinator-prepared · consentAt: 2026-12-25 |
| 0 | ✋ No extractor; the text corpus is read whole and lifted by hand into BRDs | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-25T21:10:55Z; rejected: building a Markdown extractor. Cost if wrong: none, reversible |
| 0 | ✋ Scope: the full specification in one pass, order Register, Inspections, Laboratory, Actions, Penalties, Oversight | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-25T21:10:55Z; rejected: a slice. Cost if wrong: rework of plan order |
| 1 | Extraction scope: all four source files are in, nothing left out | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-25T21:13:59Z; rejected: narrowing. Cost if wrong: none |
| 3 | ✋ One Mendix app with three modules: Core, Inspections, Oversight | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-25T21:17:43Z; rejected: five modules, one per state table. Cost if wrong: moving documents, reversible |
| 3 | ✋ Nothing bought from the Marketplace; two small Java actions (end transaction, text to file) | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-25T21:17:43Z; rejected: Community Commons. Cost if wrong: one import, reversible |
| 3 | ✋ Role model: six user roles as in SPEC section 2, rows by entity access, no persistent entity writable by a client except the answer remark | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-25T21:17:43Z; rejected: row filtering in microflows only. Cost if wrong: rework of access rules |
| 3 | ✋ Volumes assumed: hundreds of establishments, thousands of inspections; 20 rows a page | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-25T21:17:43Z; rejected: endless scrolling. Cost if wrong: one property |
| 3 | ✋ Laboratory link is real, tested against the supplied mock | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-25T21:17:43Z; rejected: a stub. Cost if wrong: none |
| 3 | ✋ Look: calm enterprise, deep teal, colour only for state, strip with state, deadline and next step on every detail page | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-25T21:17:43Z; rejected: Atlas defaults. Cost if wrong: theme file only |
| 3 | ✋ Runtime: database built into the runtime, one time zone UTC | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-25T21:17:43Z; rejected: PostgreSQL started by the script. Cost if wrong: start script only |
| 3 | ✋ Wireframes signed off again after the prototype look (0 P1, 8 P2 open on the drawings) | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-25T22:52:00Z; rejected: keeping the first set, which lacked five controls. Cost if wrong: drawings only |
| 4 | ✋ Rubric against the run contract: the package holds demo users only when `run/start.sh` switches the demo constants on; both constants are off in the model | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-25T23:02:00Z; rejected: no demo users at all, which the run contract forbids. Cost if wrong: one constant |
| 4 | ✋ Rubric against the demo data: a list that the supplied demo data leaves empty stays empty, with a sentence that says so | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-25T23:02:00Z; rejected: inventing extra demo records. Cost if wrong: demo data only |
| 4 | ✋ Build plan accepted: 19 BUILD rows for 25 use cases, done = every postcondition holds in its journey | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-25T21:19:51Z; rejected: one row per page. Cost if wrong: plan order |
| 4 | ✋ Environment: one local runtime started by run/start.sh, no other target | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-25T21:19:51Z; rejected: a cloud node. Cost if wrong: start script |
| 4 | ✋ No StyleGallery module in the plan; the design system page and theme classes are the reference | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-25T21:19:51Z; rejected: a gallery module. Cost if wrong: one module |

Skeleton proven 2026-12-25: exec pass, journey pass/fail-control, look done

Rubric vs spec: 6 of 6 aspects compared, 2 conflicts

## Change log

Feedback and change requests, one row each, written BEFORE any edit (`skills/change-intake.md`). Status: open → refined → agreed → applied → proven, or rejected (reason); Closed-by cites the commit, journey or test. Escape a `|` inside the ask as `\|`.

Wireframes frozen: d3fa307

The first sign-off of the wireframes (7941d67) was given before the prototype look that the process asks for. It was given again by auto-mode after that look, on the corrected set d3fa307; CR-1 and CR-2 below say what changed between the two. No person has confirmed either.

| CR | Date | Source | Verbatim ask | Class | Size | Entry artifact | Status | Closed-by |
|---|---|---|---|---|---|---|---|---|
| CR-1 | 2026-12-25 | auto-mode, found while building (SPEC BR-03, BR-49; no person asked) | Give the business contact and the auditor their own read-only screens (Action_Contact, Penalty_Contact, Inspection_Result, Settings_View), draw the export popup, and correct columns and buttons on 13 pages to what SPEC says | requirement gap | S | design/wireframes | applied | b542db4 |
| CR-2 | 2026-12-25 | independent prototype look (auto-mode, no person asked) | Draw the buttons each state offers, Remove on contacts, holidays and questions, column labels on a phone, record numbers in the titles; the app already had these controls | design defect | S | design/wireframes | applied | d3fa307 |

## Open questions

| # | Question | Raised at | Status |
|---|---|---|---|

## Assumptions (ASSUMED, unresolved)

- Intake Q10: starting from scratch here — nothing done outside the toolkit — ASSUMED at kickoff under Interview mode: auto (the template's default); consentBy: auto-mode · consentAt: 2026-12-25; a person confirms or overturns it
- Intake Q12: project — ASSUMED at kickoff under Interview mode: auto (the template's default); consentBy: auto-mode · consentAt: 2026-12-25; a person confirms or overturns it
- Intake Q13: no — ASSUMED at kickoff under Interview mode: auto (the template's default); consentBy: auto-mode · consentAt: 2026-12-25; a person confirms or overturns it
- Intake Q15: balanced — ASSUMED at kickoff under Interview mode: auto (the template's default); consentBy: auto-mode · consentAt: 2026-12-25; a person confirms or overturns it

## Toolkit position

Waived stage 1: text-native corpus: read whole into KB.md, no extractor applies
