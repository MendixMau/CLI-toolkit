# PROJECT.md — build2 Decision Register

Every gate decision lands here as `CONFIRMED` or `ASSUMED`, never silently decided. See
`conversion-runbook.md` §1 for the interview protocol this file supports.

## Current stage

**Stage 6 — Test**, in progress — gates passed: P, 0, 1, 2, 3, 4, 5 (derived by gate-check on 2026-11-26; re-run it rather than editing this line).

Toolkit commit: a157f72
Toolkit: <toolkit-path> (Mendix CLI fork, branch ham)
Model engine: Mendix CLI 11.16.1 (<engine-path>/mendix)
Interview mode: auto
Permission profile: project
Unit tests default: no
Gate mode: check
Pipeline mode: balanced

<!-- Pipeline mode (intake Q14; no line = balanced): high-speed = per row the gate only;
     balanced = plus one LOOK at 1280 of a changed page and one run of the journeys that reach it;
     high-quality = journeys + LOOK at 390 and 1280 on every page row. All three run the full journeys and the
     polish loop at module close (skills/iterative-build-loop.md, Pipeline mode). -->

<!-- Gate mode: check = bin/mendix-gate.sh check (mendix check, 0 errors) after every row and
     bin/mendix-gate.sh build (MxBuild, output outside the project) at module close, before a test start and at
     Stage 6/7 close (skills/mendixcli-build-loop.md). Interview mode: ask (questions in chat, turn ends) or
     unattended (nobody answers: least risky default, written as ASSUMED below and in docs/progress/ASSUMPTIONS.md). -->

## Decisions

| Stage | Decision | Status | Notes |
|---|---|---|---|
| P | Entry mode greenfield; spec = run brief (Requisitions) | ASSUMED | unattended field run |
| P | Interview mode auto (unattended) | ASSUMED | unattended field run |
| P | Pipeline mode balanced | ASSUMED | unattended field run |
| 4 | Build plan architecture/build-plan.md (13 rows, 1 module) approved | ASSUMED | unattended field run; consentBy: auto-mode; consentAt: 2026-11-26 |
| 0-3 | Stages 0-3 adopted: no source, no SME; the brief is the BRD | ASSUMED | unattended field run |

## Change log

Feedback and change requests, one row each, written BEFORE any edit (`skills/change-intake.md`). Status: open → refined → agreed → applied → proven, or rejected (reason); Closed-by cites the commit, journey or test. Escape a `|` inside the ask as `\|`.

| CR | Date | Source | Verbatim ask | Class | Size | Entry artifact | Status | Closed-by |
|---|---|---|---|---|---|---|---|---|

## Open questions

| # | Question | Raised at | Status |
|---|---|---|---|

## Assumptions (ASSUMED, unresolved)

None yet.

## Toolkit position

Adopted at stage: 4 — unattended field run: greenfield from the run brief, no source, no SME; stages 0-3 not performed

Skeleton proven 2026-11-26: Department list page reached by demo_user via menu, check+build PASS, SK-01 2/2 (docs/skeleton-proof.md).

## Toolkit position

Waived obligation design-reaches-app: unattended field run: Stage 3 adopted, no design system was ported; the app uses stock Atlas
