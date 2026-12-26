# PROJECT.md — ham-toolkit Decision Register

Every gate decision lands here as `CONFIRMED` or `ASSUMED`, never silently decided. See
`conversion-runbook.md` §1 for the interview protocol this file supports.

## Current stage

**Stage 1 — Analysis**, in progress — gates passed: P, 0 (derived by gate-check on 2026-12-26; re-run it rather than editing this line).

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
