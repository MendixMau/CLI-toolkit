# PROJECT.md — ham-toolkit Decision Register

Every gate decision lands here as `CONFIRMED` or `ASSUMED`, never silently decided. See
`conversion-runbook.md` §1 for the interview protocol this file supports.

## Current stage

**Stage 1 — Analysis**, in progress — gates passed: P, 0 (derived by gate-check on 2026-12-24; re-run it rather than editing this line).

Toolkit commit: 7c642598
Build type: full
Entry mode: migration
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
| P | Entry mode: migration | CONFIRMED | kickoff (bin/kickoff.sh) — consentBy: coordinator-prepared · consentAt: 2026-12-24 |
| P | Build type: full | CONFIRMED | kickoff (bin/kickoff.sh) — consentBy: coordinator-prepared · consentAt: 2026-12-24 |
| P | Interview mode: auto | CONFIRMED | kickoff (bin/kickoff.sh) — consentBy: coordinator-prepared · consentAt: 2026-12-24 |
| 0 | ✋ Scope: the whole of MIGRATION-SCOPE.md in one build, ordered accounts/admin, weblogs, entries, comments+reader, blogroll/media/themes/pings, planet; section 4.4 is out | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:46:14Z; rejected: a first slice only. Cost if wrong: nothing dropped, order only |
| 0 | ✋ Extraction: build a small new extractor (analysis/roller/extract.py) plus rule digests per area read from the source | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:46:14Z; rejected: reuse a shipped pipeline (none reads Struts 2 + JPA ORM). Cost if wrong: low, reversible |
| 0 | One Mendix app | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:46:14Z; rejected: several apps. Cost if wrong: low |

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

Waived source roller/docs/*: Documentation, build, packaging and test code of the source; MIGRATION-SCOPE.md section 2 names no rule in them

## Toolkit position

Waived source roller/it-selenium/*: Documentation, build, packaging and test code of the source; MIGRATION-SCOPE.md section 2 names no rule in them

## Toolkit position

Waived source roller/testing/*: Documentation, build, packaging and test code of the source; MIGRATION-SCOPE.md section 2 names no rule in them

## Toolkit position

Waived source roller/db-utils/*: Documentation, build, packaging and test code of the source; MIGRATION-SCOPE.md section 2 names no rule in them

## Toolkit position

Waived source roller/docker/*: Documentation, build, packaging and test code of the source; MIGRATION-SCOPE.md section 2 names no rule in them

## Toolkit position

Waived source roller/assembly-release/*: Documentation, build, packaging and test code of the source; MIGRATION-SCOPE.md section 2 names no rule in them

## Toolkit position

Waived source roller/binary-includes/*: Documentation, build, packaging and test code of the source; MIGRATION-SCOPE.md section 2 names no rule in them

## Toolkit position

Waived source roller/.github/*: Documentation, build, packaging and test code of the source; MIGRATION-SCOPE.md section 2 names no rule in them

## Toolkit position

Waived source roller/app/src/test/*: Documentation, build, packaging and test code of the source; MIGRATION-SCOPE.md section 2 names no rule in them

## Toolkit position

Waived source roller/app/src/main/java/org/apache/roller/weblogger/webservices/*: Out of scope: MIGRATION-SCOPE.md 4.4 (feeds, web services, Velocity engine, mobile renditions)

## Toolkit position

Waived source roller/app/src/main/java/org/apache/roller/planet/util/rome/*: Out of scope: MIGRATION-SCOPE.md 4.4 (feeds, web services, Velocity engine, mobile renditions)

## Toolkit position

Waived source roller/app/src/main/java/org/apache/roller/planet/tasks/*: Out of scope: MIGRATION-SCOPE.md 4.4 (feeds, web services, Velocity engine, mobile renditions)

## Toolkit position

Waived source roller/app/src/main/resources/org/apache/xmlrpc/*: Out of scope: MIGRATION-SCOPE.md 4.4 (feeds, web services, Velocity engine, mobile renditions)

## Toolkit position

Waived source roller/app/src/main/java/org/apache/roller/weblogger/ui/rendering/velocity/*: Out of scope: MIGRATION-SCOPE.md 4.4 (feeds, web services, Velocity engine, mobile renditions)

## Toolkit position

Waived source roller/app/src/main/java/org/apache/roller/weblogger/ui/rendering/mobile/*: Out of scope: MIGRATION-SCOPE.md 4.4 (feeds, web services, Velocity engine, mobile renditions)

## Toolkit position

Waived source roller/app/src/main/webapp/images/*: Look and assets of the source are not a requirement (README.md, Look and feel; MIGRATION-SCOPE.md 5.2, theme resources are not imported)

## Toolkit position

Waived source roller/app/src/main/webapp/roller-ui/*: Look and assets of the source are not a requirement (README.md, Look and feel; MIGRATION-SCOPE.md 5.2, theme resources are not imported)

## Toolkit position

Waived source roller/app/src/main/webapp/theme/*: Look and assets of the source are not a requirement (README.md, Look and feel; MIGRATION-SCOPE.md 5.2, theme resources are not imported)

## Toolkit position

Waived source roller/app/src/main/webapp/themes/basicmobile/*: Look and assets of the source are not a requirement (README.md, Look and feel; MIGRATION-SCOPE.md 5.2, theme resources are not imported)

## Toolkit position

Waived source roller/app/src/main/webapp/themes/fauxcoly/*: Look and assets of the source are not a requirement (README.md, Look and feel; MIGRATION-SCOPE.md 5.2, theme resources are not imported)

## Toolkit position

Waived source roller/app/src/main/webapp/themes/gaurav/icons/*: Look and assets of the source are not a requirement (README.md, Look and feel; MIGRATION-SCOPE.md 5.2, theme resources are not imported)

## Toolkit position

Waived source roller/app/src/main/webapp/themes/gaurav/font/*: Look and assets of the source are not a requirement (README.md, Look and feel; MIGRATION-SCOPE.md 5.2, theme resources are not imported)

## Toolkit position

Waived source roller/app/src/main/webapp/themes/gaurav/js/*: Look and assets of the source are not a requirement (README.md, Look and feel; MIGRATION-SCOPE.md 5.2, theme resources are not imported)

## Toolkit position

Waived source roller/app/src/main/webapp/META-INF/*: Look and assets of the source are not a requirement (README.md, Look and feel; MIGRATION-SCOPE.md 5.2, theme resources are not imported)

## Toolkit position

Waived source roller/app/src/main/resources/sql/*: Installer, upgrader, build metadata, other languages and feed templates: MIGRATION-SCOPE.md 4.4

## Toolkit position

Waived source roller/app/src/main/resources/template/*: Installer, upgrader, build metadata, other languages and feed templates: MIGRATION-SCOPE.md 4.4

## Toolkit position

Waived source roller/app/src/main/resources/META-INF/*: Installer, upgrader, build metadata, other languages and feed templates: MIGRATION-SCOPE.md 4.4

## Toolkit position

Waived source roller/app/src/main/resources-filtered/*: Installer, upgrader, build metadata, other languages and feed templates: MIGRATION-SCOPE.md 4.4

## Toolkit position

Waived source roller/app/src/main/java/META-INF/*: Installer, upgrader, build metadata, other languages and feed templates: MIGRATION-SCOPE.md 4.4

## Toolkit position

Waived source roller/app/src/main/resources/ApplicationResources_*: Installer, upgrader, build metadata, other languages and feed templates: MIGRATION-SCOPE.md 4.4

## Toolkit position

Waived source roller/app/src/main/webapp/WEB-INF/velocity/templates/*: Installer, upgrader, build metadata, other languages and feed templates: MIGRATION-SCOPE.md 4.4
