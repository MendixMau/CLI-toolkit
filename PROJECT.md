# PROJECT.md — ham-toolkit Decision Register

Every gate decision lands here as `CONFIRMED` or `ASSUMED`, never silently decided. See
`conversion-runbook.md` §1 for the interview protocol this file supports.

## Current stage

**Stage 3 — Architecture & Design**, in progress — gates passed: P, 0, 2 · waived: 1 (derived by gate-check on 2026-12-24; re-run it rather than editing this line).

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
