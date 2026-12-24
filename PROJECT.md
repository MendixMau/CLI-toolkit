# PROJECT.md — ham-toolkit Decision Register

Every gate decision lands here as `CONFIRMED` or `ASSUMED`, never silently decided. See
`conversion-runbook.md` §1 for the interview protocol this file supports.

## Current stage

**Stage 5 — Build**, PENDING: nothing built yet (no gate run in docs/progress/GATE-LOG.tsv) — gates passed: P · manual: 5 · waived: 0, 1, 2, 3, 4, 6, 7 (derived by gate-check on 2026-12-24; re-run it rather than editing this line).

Toolkit commit: 7c642598
Build type: poc
Entry mode: poc
Toolkit: /root/Mendix/ham-toolkit (Mendix CLI fork, branch HEAD)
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
| 1 | Size: 26 entities, 45 screens, 3 user roles; the measured POC size is 3/5/2. Full app is built, scope not cut | ASSUMED (prepared answers) | order of the coordinator · 2026-12-24 |
| 1 | Prototype or design: Nothing | ASSUMED (prepared answers) | answers/PREPARED.md · 2026-12-24 |
| 5 | Sign-in: stand-in (demo users), real SSO not built | ASSUMED (prepared answers) | answers/PREPARED.md · 2026-12-24 |
| 1 | Users and devices: writers/admins desktop from 1280 px, readers phone and desktop at 390 px | ASSUMED (prepared answers) | sources/README.md "Design answers" |
| 1 | Look and feel: calm enterprise | ASSUMED (prepared answers) | sources/README.md "Design answers" |
| 1 | Screen to impress: entry editor | ASSUMED (prepared answers) | sources/README.md "Design answers" |
| 4 | Prototype approved: 39 pages, 45 of 45 scope screens covered, 0 unchecked elements, 6 deviations (design/BUILDABILITY.md) | ASSUMED (prepared answers) | rule in answers/PREPARED.md · 2026-12-24 |
| 5 | Security level Production; anonymous readers on; stored records have no client access rules, every write goes through a microflow that checks the right | ASSUMED (prepared answers) | said in chat before the change |
| 5 | Password rule: only "not empty", as sources/MIGRATION-SCOPE.md 5.7 asks; a real server needs a stricter one | ASSUMED (prepared answers) | scripts/26-app.scm |
| 5 | No client-side demo users of the platform: the accounts come from the demo data, password from DEMO_PW at start | ASSUMED (prepared answers) | scripts/12-seed.scm |

## Security check

Shown for approval: the rights per role below. **Approval: OPEN.** Nobody answers during this build, and an agent never approves.

| Subject | What is set |
|---|---|
| Level | Production. Visitors without an account have the role Anonymous |
| Stored records | No role can read or change a stored record of the app directly, except the three kinds in the next row |
| Direct read | Media file (name and content) for Author and Admin of its weblog and for administrators; list of time zones and of locales for everyone; an upload in progress for its owner |
| Screens | 6 pages for everyone, 29 for signed-in users, 11 for administrators (pop-ups included) |
| Actions | 34 microflows for everyone, 130 for signed-in users, 40 for administrators; 82 helpers that no role can call. Each action for signed-in users checks the right on the weblog again |
| Passwords | None in the repository. The administrator password of the platform is random at each start |

Source: `(role-matrix 'Blog)` and `(access-view 'Blog)` on 2026-12-24. Cross-user refusals are in the journey: B-3, G-4, J-6, K-8, L-2, L-3, L-4, L-9.

## Change log

Feedback and change requests, one row each, written BEFORE any edit (`skills/change-intake.md`). Status: open → refined → agreed → applied → proven, or rejected (reason); Closed-by cites the commit, journey or test. Escape a `|` inside the ask as `\|`.

| CR | Date | Source | Verbatim ask | Class | Size | Entry artifact | Status | Closed-by |
|---|---|---|---|---|---|---|---|---|

## Open questions

| # | Question | Raised at | Status |
|---|---|---|---|

## Assumptions (ASSUMED, unresolved)

All decisions marked ASSUMED above wait for the person who asked for this app.
