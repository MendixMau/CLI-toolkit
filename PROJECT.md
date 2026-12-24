# PROJECT.md — ham-toolkit Decision Register

Every gate decision lands here as `CONFIRMED` or `ASSUMED`, never silently decided. See
`conversion-runbook.md` §1 for the interview protocol this file supports.

## Current stage

**Stage 5 — Build**, PENDING: nothing built yet (no gate run in docs/progress/GATE-LOG.tsv) — gates passed: P · manual: 5 · waived: 0, 1, 2, 3, 4, 6, 7 (derived by gate-check on 2026-12-24; re-run it rather than editing this line).

Toolkit commit: 7c642598
Build type: poc
Entry mode: poc
Toolkit: /root/Mendix/ham-toolkit (Mendix CLI fork, branch HEAD)
Environment: cloud
Model engine: Mendix CLI 0.9.0-beta (2026-12-16, 6d45dc98dcaf) (/root/.local/bin/mendix)
Interview mode: steering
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
| P | Entry mode: poc | CONFIRMED | kickoff (bin/kickoff.sh) — consentBy: coordinator-prepared · consentAt: 2026-12-24 |
| P | Build type: poc | CONFIRMED | kickoff (bin/kickoff.sh) — consentBy: coordinator-prepared · consentAt: 2026-12-24 |
| P | Size warning noted: 17 entities, ~35 pages, 6 roles against the measured POC size of 3/5/2; build the full app | ASSUMED (prepared answers) | answers/PREPARED.md, 2026-12-24 |
| 1 | Prototype or design: Nothing | ASSUMED (prepared answers) | answers/PREPARED.md, 2026-12-24 |
| 1 | Users and devices: inspectors tablet 768-1024, office roles desktop 1440, contacts phone 390 or laptop | ASSUMED (prepared answers) | sources/README.md, 2026-12-24 |
| 1 | Look and feel: calm enterprise | ASSUMED (prepared answers) | sources/README.md, 2026-12-24 |
| 1 | The screen to impress: the inspection (SC-06) | ASSUMED (prepared answers) | sources/README.md, 2026-12-24 |
| 4 | Prototype approved: 348 elements, 0 unchecked; 25 of 25 use cases have a wireframe | ASSUMED (prepared answers) | answers/PREPARED.md approval rule, design/BUILDABILITY.md, 2026-12-24 |
| 5 | Sign-in: stand-in (demo users), real SSO not built | ASSUMED (prepared answers) | answers/PREPARED.md, 2026-12-24 |
| 5 | Four Java actions, each for something no microflow step does: NewUuid, ReadDemoPassword (environment variable), WriteTextFile (text into a file document), CommitNow (end the transaction before the call to the laboratory) | ASSUMED | agent, 2026-12-24 |
| 5 | Demo users are made at the start of the app from DEMO_PW, not as Mendix demo users: no password in the model or in git | ASSUMED | agent, 2026-12-24 |
| 5 | All records are read-only for every role in entity access; every change goes through a microflow that checks role, district, conflict and state again | ASSUMED | agent, 2026-12-24 |
| 5 | Walking skeleton: not built as a separate slice; the first start with sign-in and demo data (18:00 UTC) and the first look played that part | ASSUMED | agent, 2026-12-24 |
| 9 | Access rights and security warnings (docs/progress/SECURITY.md): waits for approval by a person | OPEN | nobody available during the build |

## Change log

Feedback and change requests, one row each, written BEFORE any edit (`skills/change-intake.md`). Status: open → refined → agreed → applied → proven, or rejected (reason); Closed-by cites the commit, journey or test. Escape a `|` inside the ask as `\|`.

| CR | Date | Source | Verbatim ask | Class | Size | Entry artifact | Status | Closed-by |
|---|---|---|---|---|---|---|---|---|

## Open questions

| # | Question | Raised at | Status |
|---|---|---|---|

## Assumptions (ASSUMED, unresolved)

None yet.
