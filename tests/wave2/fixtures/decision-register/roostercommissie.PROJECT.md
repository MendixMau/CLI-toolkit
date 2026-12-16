# PROJECT.md — ham-build-roostercommissie Decision Register

Every gate decision lands here as `CONFIRMED` or `ASSUMED`, never silently decided. See
`conversion-runbook.md` §1 for the interview protocol this file supports.

## Current stage

**Stage 6 — Test**, needs attention — gates passed: P, 0, 1, 2, 3, 4 · manual: 5 (derived by gate-check on 2026-12-09; re-run it rather than editing this line).

Toolkit commit: 5022879
Toolkit: <toolkit> (Mendix CLI fork, branch field/2026-12)
Model engine: Mendix CLI 0.0.7-beta (/root/.local/bin/mendix), app metamodel 11.12 (MENDIX_METAMODEL=11.12), MxBuild 11.12.8, JDK 21
Entry mode: requirements-driven
Build type: full
Environment: cloud container
App name: Roostercommissie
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
| P | Entry mode: requirements-driven | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: migration (no legacy code in scope) |
| P | Scope: slide-18 MVP + scheduler admin (AD-3) | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: full deck incl. fase 2-4 (AD-3 caps at ~60 rows) |
| P | Interview mode: auto | CONFIRMED | user asked for an unattended run (BUILD-BRIEF §0.4) |
| P | Pipeline mode: balanced | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: high-speed, high-quality |
| P | Unit tests default: no | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: yes |
| P | Database: HSQLDB only | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: PostgreSQL (needs Docker; deck slide 12 asks Postgres, waived) |
| P | Mock API: write a local mock of sources/openapi.yaml | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: building against no server |
| 0 | Triage signed off; slice order: sync+roster+access → profile → pre-check+swaps → scheduler admin → communication+alerts → offline | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: swaps first (they need roster and dossier data) |
| 1 | Extraction scope: IN = slide-18 MVP + scheduler admin (roster/DW, profile/dossier, swaps 1-op-1/combi/marketplace/give-away, pre-check, news, questions, alerts, offline roster); OUT = leave, waitlist, surveys, idea box, friendships, coffee planner, webcal, chain swap, admin of stations/roles beyond demo users | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: re-extract (the KB covers the whole deck; out-of-scope parts are kept in the KB, not built) |
| 1 | Path A: N/A (no legacy code). Path B: done (KB_RC_*.md). Path C: declared unavailable — no SME in an unattended run (lead agent, 2026-12-09) | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: waiting for an SME |
| 3 | One app, six modules: Core, Roster, Dossier, Swap, Committee, Integration (architecture/modules/*) | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: one module per BRD (9; F003/F005/F009 have no data of their own) |
| 3 | Fit-gap: no Marketplace buys; Encryption at rest = Gap; calendar = styled list view | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: Encryption/Calendar modules (no import route exercised on CLI 0.0.7-beta; calendar widget shows events not roster codes) |
| 3 | Role model: Medewerker, Roostercommissie, Dienstindeling, Admin; station isolation through Core.Member; security level Production | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: a SuperUser role separate from Admin |
| 3 | Volumes/NFR: 2 stations, ~30 crew, 8 weeks (~1,700 roster rows); no pagination; poll 60 s | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: sizing for production volumes (unknown, slide 14) |
| 3 | Integration: REST consume of sources/openapi.yaml against mock/mock.py on :8787, key dev-key in a constant | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: Java HTTP client |
| 3 | Branding: yellow/blue prototype look, Atlas + custom tokens, Dutch (nl_NL) | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: Atlas default look |
| 3 | Open issue: CAO consecutive limits 6 days / 3 nights assumed; give-away onto WR is a knelpunt | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: blocking on the CAO rule set |
| 4 | Build plan approved: 53 rows, 36 BUILD over 29 use cases, coverage 0 unclaimed/phantom/double on all 9 BRDs; acceptance per module = module brief; DTAP = local + portable package | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: finer rows (one per script) at 2x overhead |
| 3 | BRD screen names Swap_Home = Swap_OneOnOne (tabs 1 op 1 / Marktplaats / Voortgang) and Core_Home = the role home pages of interaction-model Step 1; Overig_Menu gets a Meldingen row | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: extra hub pages with no use case |
| 5 | Skeleton proven 2026-12-09: start-app! 35 s, page bundle 200, anna signs in, Meldingen opens (docs/skeleton-proof.md) | CONFIRMED | evidence-based, no decision needed |
| 5 | Offline roster (AD-2, row 43): PhoneOffline profile + Roster_Offline read-only page + PWA precaching built (check + MxBuild PASS, online sync PASS); offline reload NOT proven (blank page under Playwright setOffline with an active service worker, `mendix run-app` dev runtime) — recorded as known gap | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: a custom service worker outside the model |
| 5 | Role/home mapping change: Roostercommissie and Administrator user roles no longer hold Roster.User (their demo accounts have no employee; the counters on Roster_Month need Dossier access) | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-09T12:00Z; rejected: giving the committee Dossier access (BR-17 forbids restrictions for the committee) |
| 6 | T-16 offline reload proven on the release package after row 48 (offline entity sync for RosterDay); dev runtime cannot serve it | CONFIRMED | evidence: tests/results.jsonl newest T-16 run PASS on http://localhost:8180 (package); supersedes the row-43 'not proven' note |
| 6 | QA B1 phone navigation: keep the offline-first roster as the phone home (AD-2) and add a "Ruilen, dossier, nieuws en vragen" button that opens the full app (Responsive profile, mobile-first) with `?profile=Responsive`; a theme index.html drops the cached offline session for that URL (Mendix 11.12 reuses it over the requested profile) | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-10T06:00Z; rejected: dropping the offline profile (loses AD-2/T-16), making every page offline-capable (rebuild of all modules) |
| 6 | QA M5 rule settings: RuleConfig is global and edited by the functional administrator only (Beheer · Koppelingen); schedulers read it | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-10T06:00Z; rejected: per-station RuleConfig (every pre-check caller would need the station; ATW limits are national) |
| 6 | QA M6 account linking: an account is linked to an employee when its user name equals the employee id or personnel number (every sync and startup); the nine demo names are linked only when constant Core.DemoAccounts is true (default false; the dev configuration sets true) | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-10T06:00Z; rejected: an admin link page (more UI, same outcome for HR-numbered accounts) |
| 6 | QA minor demo password: not rotated — demo users keep their password in the model (committed), so removing it from committed files needs runtime seeding from an env-provided password; the release package has no demo users | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-10T06:00Z; rejected: rotating to a new value that would again be committed in the model |
| 6 | QA approve-with-reason: approving a borderline case now needs a reason, like rejecting | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-10T06:00Z; rejected: optional reason on approve |

## Change log

Feedback and change requests, one row each, written BEFORE any edit (`skills/change-intake.md`). Status: open → refined → agreed → applied → proven, or rejected (reason); Closed-by cites the commit, journey or test. Escape a `|` inside the ask as `\|`.

| CR | Date | Source | Verbatim ask | Class | Size | Entry artifact | Status | Closed-by |
|---|---|---|---|---|---|---|---|---|
| CR-01 | 2026-12-10 | QA review via orchestrator (owner's request) | "demo SHIP-WITH-FIXES, production NOT READY" — B1 phone navigation, B2 shift lost on two offers, M1–M7, minors, extra tests | defect + hardening | L | scripts/50–53, tests/t19-qa.js | applied | rows 50, 51, 51b, 52, 52b, 53; proof: docs/progress/STATUS.md "QA fix round" |

## Open questions

| # | Question | Raised at | Status |
|---|---|---|---|

## Assumptions (ASSUMED, unresolved)

Every `Assumed (auto-mode)` line in the Decisions table and intake.md is unresolved until the user reviews it.

Must-haves: bound
