# PROJECT.md — ham-toolkit Decision Register

Every gate decision lands here as `CONFIRMED` or `ASSUMED`, never silently decided. See
`conversion-runbook.md` §1 for the interview protocol this file supports.

## Current stage

**Stage 5 — Build**, in progress (manual gate: its verdict is a Decisions row, not a file) — gates passed: P, 0, 1, 2, 3, 4 · manual: 5 (derived by gate-check on 2026-12-24; re-run it rather than editing this line).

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
Wireframes frozen: a726f3b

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
| 1 | Extraction scope: exactly MIGRATION-SCOPE.md sections 3 to 7; section 4.4 is out | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:52:14Z; rejected: extract the whole server. Cost if wrong: low |
| 2 | Blank inner lines in a banned words list: follow the source, they match every comment (scope 1.2); the save message counts the rules | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:52:14Z; rejected: ignore blank lines. Cost if wrong: a user who types a blank line gets every comment marked as spam, as in the source |
| 2 | Invalid regex in the site's banned words list: the save is accepted, a comment is then refused with a message that names the list | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:52:15Z; rejected: refuse the save. Cost if wrong: low |
| 2 | Comment of only spaces is accepted; only the empty text is refused; a line break counts as 2 characters towards 1000 | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:52:15Z; rejected: refuse blanks. Cost if wrong: low |
| 2 | Entry title is stored plain and escaped only to make the anchor (Fish & chips gives fish-amp-chips) | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:52:15Z; rejected: store escaped text. Cost if wrong: none visible |
| 2 | Entries list keeps its category filter on page 2 and lists an entry once when two tags match | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:52:15Z; rejected: copy the two source defects. Cost if wrong: low |
| 2 | Removing the weblog's default category or one in use needs a target; the last category cannot be removed | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:52:15Z; rejected: allow removal without a target. Cost if wrong: low |
| 2 | Search removes HTML tags before it looks for words | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:52:15Z; rejected: tag names are words. Cost if wrong: low |
| 2 | Time zone or locale longer than 20 characters is refused on create weblog, profile and user admin, accepted on register and settings, as in the source | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:52:15Z; rejected: accept everywhere. Cost if wrong: low |
| 2 | Usernames, weblog handles compare without case for uniqueness | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:52:15Z; rejected: exact compare. Cost if wrong: none, scope 7 |
| 2 | Media search has previous and next pages of 10; replacing a file's content is not offered (no control in the source); content types up to 255 characters | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:52:15Z; rejected: first 10 only, 50 characters. Cost if wrong: low |
| 2 | Blogroll URLs must pass the stricter rule of the source's screen; the OPML import link is offered | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:52:15Z; rejected: server rule only. Cost if wrong: low |
| 2 | Adding a template refuses a duplicate name or link; an import overwrites a record with the same name | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:52:15Z; rejected: allow duplicates. Cost if wrong: low |
| 2 | Creating a planet group with an existing handle updates that group's title, as in the source; handle all is refused; 32 characters at most | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:52:15Z; rejected: refuse duplicates. Cost if wrong: low |
| 2 | A comment's web address links whatever stands in the place of the name (scope 5.1) | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:52:15Z; rejected: link only a given name. Cost if wrong: low |
| 2 | Accept and decline work on a pending invitation only; resign counts only other enabled confirmed Admins | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:52:15Z; rejected: as the source, any permission. Cost if wrong: low |
| 3 | ✋ Module boundaries: Platform, Weblogs, Entries, Reader, Planet, DemoData in one app | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:59:45Z; rejected: one module per screen group (11). Cost if wrong: moving documents between modules later |
| 3 | ✋ Marketplace: nothing beyond the app template; each Build row in fit-gap.md names the component and the reason | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:59:45Z; rejected: Rich Text and Community Commons from the Marketplace (needs an account). Cost if wrong: a plainer editor; reversible |
| 3 | ✋ Role model: user roles Guest, Editor, Administrator; weblog roles Admin, Author, Limited in Membership; every write goes through a microflow with one permission check | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:59:45Z; rejected: entity write rights per role. Cost if wrong: low |
| 3 | ✋ Volumes and NFR: architecture/nfr.md, assumed small, lists paged | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:59:46Z; rejected: load target of a large platform. Cost if wrong: indexes and paging are there |
| 3 | ✋ Integrations: none; mail and pings become would-be-sent rows | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:59:46Z; rejected: real mail with a test server. Cost if wrong: none, scope 5.3 |
| 3 | ✋ Design direction: calm enterprise per README.md; own light design system design/ds.css, no dark mode, no brand guideline supplied | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:59:46Z; rejected: Atlas defaults. Cost if wrong: low, tokens only |
| 3 | Accessibility target: WCAG AA contrast, labels and focus; nobody supplied a standard | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T17:59:46Z; rejected: no target. Cost if wrong: low |
| 4 | ✋ Build plan: 28 BUILD rows for 50 use cases, order Platform, Weblogs, Entries, Reader, Planet; done = every acceptance criterion tested and LOOK without P1 or P2; target run/start.sh with the built-in database | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T18:03:21Z; rejected: one row per page (47). Cost if wrong: low |
| 5 | Unlicensed runtime, six sessions: sessions of closed browsers end after 13 seconds and the longest waiting visitor makes room when a seventh person comes; a signed-in user with an open page is never ended | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T20:56:21Z; rejected: the default of ten minutes, which locks people out. Cost if wrong: low, a licence removes the limit |
| 5 | No warning on leaving the editor with unsaved text; no tag suggestions while typing | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T20:56:21Z; rejected: a script around the client. Cost if wrong: medium for the warning, low for the suggestions; both are named in the final report |
| 5 | Preview of an entry is not built: it belongs to the public rendering that scope section 4.4 leaves out | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T20:56:21Z; rejected: a draft view for editors. Cost if wrong: medium |
| 4 | Judge rubric against the spec, three conflicts: (1) the rubric calls anonymous access to business entities a P1, the spec asks for a public site: visitors read only published entries and approved comments; (2) the rubric wants a package without demo accounts, run/start.sh must give an app with demo data: the accounts come from the first start and the package itself has no built-in password; (3) the rubric looks at 390 pixels on every page, sources/README.md sets the management pages at 1280: they must work at 390 without loss, not look the same | ASSUMED | consentBy: auto-mode, consentAt: 2026-12-24T20:56:21Z; rejected: following the rubric over the sources. Cost if wrong: low |

Rubric vs spec: 6 of 6 aspects compared, 3 conflicts

Skeleton proven 2026-12-24: 7 of 7 steps, docs/skeleton-proof.md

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

## Toolkit position

Waived source roller/app/src/main/java/*/package-info.java: Package documentation without rules

## Toolkit position

Waived source roller/CONTRIBUTING.md: Build, server, tag library and logging configuration, or planetConfig (out of scope, MIGRATION-SCOPE.md 4.4)

## Toolkit position

Waived source roller/Dockerfile: Build, server, tag library and logging configuration, or planetConfig (out of scope, MIGRATION-SCOPE.md 4.4)

## Toolkit position

Waived source roller/LICENSE.txt: Build, server, tag library and logging configuration, or planetConfig (out of scope, MIGRATION-SCOPE.md 4.4)

## Toolkit position

Waived source roller/NOTICE.txt: Build, server, tag library and logging configuration, or planetConfig (out of scope, MIGRATION-SCOPE.md 4.4)

## Toolkit position

Waived source roller/doap_roller.rdf: Build, server, tag library and logging configuration, or planetConfig (out of scope, MIGRATION-SCOPE.md 4.4)

## Toolkit position

Waived source roller/docker-compose.yml: Build, server, tag library and logging configuration, or planetConfig (out of scope, MIGRATION-SCOPE.md 4.4)

## Toolkit position

Waived source roller/nbactions.xml: Build, server, tag library and logging configuration, or planetConfig (out of scope, MIGRATION-SCOPE.md 4.4)

## Toolkit position

Waived source roller/pom.xml: Build, server, tag library and logging configuration, or planetConfig (out of scope, MIGRATION-SCOPE.md 4.4)

## Toolkit position

Waived source roller/version-rules.xml: Build, server, tag library and logging configuration, or planetConfig (out of scope, MIGRATION-SCOPE.md 4.4)

## Toolkit position

Waived source roller/app/*.xml: Build, server, tag library and logging configuration, or planetConfig (out of scope, MIGRATION-SCOPE.md 4.4)

## Toolkit position

Waived source roller/app/src/main/resources/log4j2.xml: Build, server, tag library and logging configuration, or planetConfig (out of scope, MIGRATION-SCOPE.md 4.4)

## Toolkit position

Waived source roller/app/src/main/resources/propono.properties: Build, server, tag library and logging configuration, or planetConfig (out of scope, MIGRATION-SCOPE.md 4.4)

## Toolkit position

Waived source roller/app/src/main/resources/rome.properties: Build, server, tag library and logging configuration, or planetConfig (out of scope, MIGRATION-SCOPE.md 4.4)

## Toolkit position

Waived source roller/app/src/main/resources/org/apache/roller/planet/config/*: Build, server, tag library and logging configuration, or planetConfig (out of scope, MIGRATION-SCOPE.md 4.4)

## Toolkit position

Waived source roller/app/src/main/webapp/favicon.ico: Build, server, tag library and logging configuration, or planetConfig (out of scope, MIGRATION-SCOPE.md 4.4)

## Toolkit position

Waived source roller/app/src/main/webapp/index.jsp: Build, server, tag library and logging configuration, or planetConfig (out of scope, MIGRATION-SCOPE.md 4.4)

## Toolkit position

Waived source roller/app/src/main/webapp/robots.txt: Build, server, tag library and logging configuration, or planetConfig (out of scope, MIGRATION-SCOPE.md 4.4)

## Toolkit position

Waived source roller/app/src/main/webapp/WEB-INF/*: Build, server, tag library and logging configuration, or planetConfig (out of scope, MIGRATION-SCOPE.md 4.4)

## Toolkit position

Waived source roller/app/src/main/resources/org/apache/roller/weblogger/business/plugins/entry/smileys.properties: Text plugins, sample page, theme images and scripts, the parts of the frontpage theme that scope 5.1 does not name: out of scope

## Toolkit position

Waived source roller/app/src/main/resources/themes/*: Text plugins, sample page, theme images and scripts, the parts of the frontpage theme that scope 5.1 does not name: out of scope

## Toolkit position

Waived source roller/app/src/main/webapp/themes/*: Text plugins, sample page, theme images and scripts, the parts of the frontpage theme that scope 5.1 does not name: out of scope

## Toolkit position

Waived obligation look/DemoData: the module has no page: it only loads the demo data

## Rulings (unattended)

Written on 2026-12-25, after the build: this ledger was owed from Stage 0 on and was missing. The decisions, rejected
alternatives and times are those of the register above; the basis is from the sources and the stage documents. Every
ruling is made by auto-mode and stays ASSUMED until a person confirms or overturns it (interview-protocol.md, auto mode).

Ruling: Stage 0, whole of MIGRATION-SCOPE.md in one build, 4.4 out — the scope file fixes what is in and what is out, and the task asked for a full build — cost if wrong: order of work only, nothing dropped
Ruling: Stage 0, own small extractor plus rule digests — no pipeline of the toolkit reads Struts 2 actions, JPA mappings and JSP (triage.md); extraction quality 100 against a threshold of 95 — cost if wrong: low, reversible
Ruling: Stage 0, one Mendix app — one server, one team, one database; neither trigger for a split fired (triage.md) — cost if wrong: low
Ruling: Stage 0, sign-off of triage.md — follows from the three rulings above; no source is left undecided — cost if wrong: same as those three
Ruling: Stage 3, six modules in one app — the capabilities of triage.md grouped by the data they share — cost if wrong: documents move between modules later
Ruling: Stage 3, nothing from the Marketplace beyond the app template — a download needs an account that an unattended build does not have; reasons per component in architecture/fit-gap.md — cost if wrong: a plainer editor, reversible
Ruling: Stage 3, three user roles, three weblog roles as data, one permission check in every write flow — the source has site roles and permissions per weblog (sources/README.md, demo users) — cost if wrong: low by plan; in fact the read side had a gap, found by the independent review and closed in row 51 (T-137)
Ruling: Stage 3, small volumes, paged lists (architecture/nfr.md) — the sources name no volumes; page sizes and indexes are there — cost if wrong: a load test and tuning; no load test was run
Ruling: Stage 3, no integrations, mail and pings become rows — MIGRATION-SCOPE.md 5.3 demands it — cost if wrong: none
Ruling: Stage 3, calm enterprise look, own light design system, no dark mode — sources/README.md, design answers; no brand guideline was supplied — cost if wrong: low, design tokens only
Ruling: Stage 3, WCAG AA for contrast, labels and focus — no standard was supplied, AA is the usual default — cost if wrong: low
Ruling: Stage 4, 28 BUILD rows, done = every acceptance criterion tested and LOOK without P1 or P2 — the source's behaviour is the requirement, and run/start.sh is the start the task names — cost if wrong: low
Ruling: Stage 4, where the judge rubric and the sources differ, the sources win (public reader, demo accounts at first start, management pages from 1280 pixels) — sources/README.md and MIGRATION-SCOPE.md state all three — cost if wrong: low
