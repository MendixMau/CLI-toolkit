# PROJECT.md — build4 Decision Register

Every gate decision lands here as `CONFIRMED` or `ASSUMED`, never silently decided. See
`conversion-runbook.md` §1 for the interview protocol this file supports.

## Current stage

**Stage 6 — Test**, in progress — gates passed: P, 0, 1, 2, 3, 4, 5 (derived by gate-check on 2026-11-28; re-run it rather than editing this line).

Toolkit commit: d9f28e6
Toolkit: <toolkit-path> (Mendix CLI fork, branch ham)
Model engine: Mendix CLI 11.16.1 (<engine-path>)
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

<!-- One row per gate decision. Under Interview mode: auto (unattended) a stage gate that needs a decision passes
     only on a row for that stage that is ASSUMED and carries both consentBy: auto-mode and a consentAt starting
     with a digit (bin/gate-check.sh has_auto_assumed_decision; interview-protocol.md, "What auto obliges you to
     do"); Stage 6 then FAILs until a person confirms or overturns it by putting their name in consentBy.
     Example (copy it without the indent and the backticks):
     `| 4 | Build plan architecture/build-plan.md (13 rows, 1 module) approved | ASSUMED | unattended run; consentBy: auto-mode; consentAt: 2026-11-26 |` -->

| Stage | Decision | Status | Notes |
|---|---|---|---|
| P | Entry mode greenfield; brief = intake.md Q2 | ASSUMED | unattended run; consentBy: auto-mode; consentAt: 2026-11-28 |
| 0 | Scope: modules Rooms, Bookings, nothing else (triage.md) | ASSUMED | unattended run; consentBy: auto-mode; consentAt: 2026-11-28 |
| 4 | Build plan architecture/build-plan.md (12 rows, 2 modules) approved | ASSUMED | unattended run; consentBy: auto-mode; consentAt: 2026-11-28 |
| 5 | "Over capacity" = the room already holds Capacity bookings on that Date (count of other bookings same room + date >= Capacity refuses) | ASSUMED | brief does not define it; consentBy: auto-mode; consentAt: 2026-11-28 |
| 5 | Tests act as MxAdmin (Administrator: Rooms.Manager + Bookings.Booker); no demo users created | ASSUMED | smallest path; consentBy: auto-mode; consentAt: 2026-11-28 |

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


## Toolkit position

Skeleton proven 2026-11-28: 6 of 7 steps (step 5 NOT DONE: admin, not a demo user) — docs/skeleton-proof.md
