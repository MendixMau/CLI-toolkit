# SafePlate build plan

Scope: everything in `sources/SPEC.md`, real; nothing stubbed. Out: what SPEC §1 leaves out. 23 BUILD rows for 28 use cases (0.8 per use case). Scripts split per row.
Module order: Core → Inspections → Enforcement. Test shape: Core UI + Data + Unit (working days); Inspections UI + Data + Unit (score, due date) + Trace (laboratory calls); Enforcement UI + Data + Unit (penalty amount).

## Pending decisions

None open. Answered: row size is one or two use cases; cross-module associations live in the module that holds the many side; no stub; six user roles map one to one to module roles; done = the acceptance criteria of the row pass in the running app; one environment, `run/start.sh` on Linux, built-in database. UI module: the kit's AppShell plus one theme partial, `design/design-system.html` is the gallery (no StyleGallery module: one app, three modules, one look).

## Steps


### Phase 1 — Scaffold and domain

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 01 | BRIEF | architecture/modules/Core/module-brief.md | the brief of Core covers rows 02 to 10 | - | none | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 02 | BUILD | scripts/02-roles-core-domain.scm | modules, 6 module roles each, 6 user roles, Core entities with access rules | 01 | security-is-not-a-later-script.md | not built |

claims:
  F001/domainEntities/0/* (5)
  F001/domainEntities/1/* (5)
  F001/domainEntities/2/* (5)
  F001/domainEntities/3/* (5)
  F001/domainEntities/4/* (5)
  F001/domainEntities/5/* (5)
  F001/domainEntities/6/* (5)
  F001/domainEntities/7/* (5)
  F001/domainEntities/8/* (5)
  F001/domainEntities/9/* (5)

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 03 | BUILD | scripts/03-inspections-domain.scm | Inspections and Enforcement entities, indexes, access rules | 02 | security-is-not-a-later-script.md | not built |

claims:
  F002/domainEntities/0/* (5)
  F002/domainEntities/1/* (5)
  F002/domainEntities/2/* (5)
  F002/domainEntities/3/* (5)
  F003/domainEntities/0/* (5)
  F003/domainEntities/1/* (5)
  F003/domainEntities/2/* (5)
  F004/domainEntities/0/* (5)
  F004/domainEntities/1/* (5)
  F005/domainEntities/0/* (5)
  F006/domainEntities/0/* (5)
  F006/domainEntities/1/* (5)
  F006/domainEntities/2/* (5)
  F006/domainEntities/3/* (5)

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 04 | BUILD | scripts/04-theme.scm and theme/web/safeplate | theme from design/ds.css, layout AppShell.App_Layout (UI scaffold) | 03 | learned-stylegallery.md | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 05 | PROVE | docs/skeleton-proof.md | walking skeleton 7 of 7 | 04 | walking-skeleton.md | not built |

### Phase 2 — Core

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 06 | BUILD | scripts/06-core-foundation.scm | lock, audit, numbering, working days, access helpers, demo users | 05 | microflow-preflight.md | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 07 | BUILD | scripts/07-establishments.scm | establishment list, view, form; contact links (F001:UC-00, F001:UC-02, F001:UC-03) | 06 | ui-preflight-pages.md | not built |

claims:
  F001/useCases/0/title
  F001/useCases/0/mainFlow/* (3)
  F001/useCases/0/screens/* (1)
  F001/useCases/0/actors/* (6)
  F001/useCases/0/acceptanceCriteria/0
  F001/useCases/0/acceptanceCriteria/1
  F001/useCases/1/title
  F001/useCases/1/mainFlow/* (3)
  F001/useCases/1/screens/* (3)
  F001/useCases/1/actors/* (1)
  F001/useCases/1/acceptanceCriteria/0
  F001/useCases/1/acceptanceCriteria/1
  F001/useCases/1/acceptanceCriteria/2
  F001/useCases/2/title
  F001/useCases/2/mainFlow/* (3)
  F001/useCases/2/screens/* (2)
  F001/useCases/2/actors/* (1)
  F001/useCases/2/acceptanceCriteria/0
  F001/useCases/2/acceptanceCriteria/1

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 08 | BUILD | scripts/08-conflicts.scm | declare and end a conflict (F001:UC-06, F001:UC-07) | 07 | ui-preflight-pages.md | not built |

claims:
  F001/useCases/3/title
  F001/useCases/3/mainFlow/* (3)
  F001/useCases/3/screens/* (2)
  F001/useCases/3/actors/* (3)
  F001/useCases/3/acceptanceCriteria/0
  F001/useCases/3/acceptanceCriteria/1
  F001/useCases/3/acceptanceCriteria/2
  F001/useCases/4/title
  F001/useCases/4/mainFlow/* (3)
  F001/useCases/4/screens/* (2)
  F001/useCases/4/actors/* (1)
  F001/useCases/4/acceptanceCriteria/0

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 09 | BUILD | scripts/09-administration.scm | holidays, settings (F001:UC-22) | 06 | ui-preflight-pages.md | not built |

claims:
  F001/useCases/5/title
  F001/useCases/5/mainFlow/* (3)
  F001/useCases/5/screens/* (2)
  F001/useCases/5/actors/* (1)
  F001/useCases/5/acceptanceCriteria/0
  F001/useCases/5/acceptanceCriteria/1

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 10 | BUILD | scripts/10-audit.scm | audit trail page (F001:UC-24) | 06 | ui-preflight-pages.md | not built |

claims:
  F001/useCases/6/title
  F001/useCases/6/mainFlow/* (3)
  F001/useCases/6/screens/* (1)
  F001/useCases/6/actors/* (2)
  F001/useCases/6/acceptanceCriteria/0
  F001/useCases/6/acceptanceCriteria/1

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 11 | HARNESS | `bin/mendix-gate.sh build Core`, then LOOK + CONFIRM (module-review.md) | no FAULT; N of N pages reviewed | 07, 08, 09, 10 | module-review.md | not built |

### Phase 3 — Inspections

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 12 | BRIEF | architecture/modules/Inspections/module-brief.md | the brief covers rows 13 to 21 | 11 | none | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 13 | BUILD | scripts/13-checklists.scm | checklist versions, questions, activation (F002:UC-21) | 12 | ui-preflight-pages.md | not built |

claims:
  F002/useCases/5/title
  F002/useCases/5/mainFlow/* (3)
  F002/useCases/5/screens/* (3)
  F002/useCases/5/actors/* (1)
  F002/useCases/5/acceptanceCriteria/0
  F002/useCases/5/acceptanceCriteria/1

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 14 | BUILD | scripts/14-planning.scm | plan, assign, reschedule, cancel; inspection list (F002:UC-04, F002:UC-05) | 12 | microflow-preflight.md | not built |

claims:
  F002/useCases/0/title
  F002/useCases/0/mainFlow/* (3)
  F002/useCases/0/screens/* (2)
  F002/useCases/0/actors/* (1)
  F002/useCases/0/acceptanceCriteria/0
  F002/useCases/0/acceptanceCriteria/1
  F002/useCases/0/acceptanceCriteria/2
  F002/useCases/1/title
  F002/useCases/1/mainFlow/* (3)
  F002/useCases/1/screens/* (3)
  F002/useCases/1/actors/* (1)
  F002/useCases/1/acceptanceCriteria/0
  F002/useCases/1/acceptanceCriteria/1

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 15 | BUILD | scripts/15-inspecting.scm | start, answer, submit, score; the inspection page (F002:UC-08, F002:UC-11) | 14 | ui-preflight-pages.md | not built |

claims:
  F002/useCases/2/title
  F002/useCases/2/mainFlow/* (3)
  F002/useCases/2/screens/* (1)
  F002/useCases/2/actors/* (1)
  F002/useCases/2/acceptanceCriteria/0
  F002/useCases/2/acceptanceCriteria/1
  F002/useCases/3/title
  F002/useCases/3/mainFlow/* (3)
  F002/useCases/3/screens/* (1)
  F002/useCases/3/actors/* (1)
  F002/useCases/3/acceptanceCriteria/0
  F002/useCases/3/acceptanceCriteria/1
  F002/useCases/3/acceptanceCriteria/2

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 16 | BUILD | scripts/16-approval.scm | approve, return, actions, follow-up, closing (F002:UC-12) | 15 | microflow-preflight.md | not built |

claims:
  F002/useCases/4/title
  F002/useCases/4/mainFlow/* (3)
  F002/useCases/4/screens/* (2)
  F002/useCases/4/actors/* (1)
  F002/useCases/4/acceptanceCriteria/0
  F002/useCases/4/acceptanceCriteria/1
  F002/useCases/4/acceptanceCriteria/2
  F002/useCases/4/acceptanceCriteria/3
  F002/useCases/4/acceptanceCriteria/4
  F002/useCases/4/acceptanceCriteria/5

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 17 | BUILD | scripts/17-laboratory.scm | Java laboratory call, hand in, sample pages (F003:UC-09) | 15 | rest-integration-first-time-right.md | not built |

claims:
  F003/useCases/0/title
  F003/useCases/0/mainFlow/* (3)
  F003/useCases/0/screens/* (2)
  F003/useCases/0/actors/* (1)
  F003/useCases/0/acceptanceCriteria/0
  F003/useCases/0/acceptanceCriteria/1
  F003/useCases/0/acceptanceCriteria/2
  F003/integrations/0/* (4)

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 18 | BUILD | scripts/18-synchronise.scm | synchronisation, results, laboratory log (F003:UC-10) | 17 | rest-integration-first-time-right.md | not built |

claims:
  F003/useCases/1/title
  F003/useCases/1/mainFlow/* (3)
  F003/useCases/1/screens/* (3)
  F003/useCases/1/actors/* (3)
  F003/useCases/1/acceptanceCriteria/0
  F003/useCases/1/acceptanceCriteria/1
  F003/useCases/1/acceptanceCriteria/2
  F003/useCases/1/acceptanceCriteria/3
  F003/useCases/1/acceptanceCriteria/4
  F003/useCases/1/acceptanceCriteria/5

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 19 | BUILD | scripts/19-actions.scm | action list and page, report, verify, reject (F004:UC-14, F004:UC-15) | 16 | ui-preflight-pages.md | not built |

claims:
  F004/useCases/1/title
  F004/useCases/1/mainFlow/* (3)
  F004/useCases/1/screens/* (2)
  F004/useCases/1/actors/* (1)
  F004/useCases/1/acceptanceCriteria/0
  F004/useCases/2/title
  F004/useCases/2/mainFlow/* (3)
  F004/useCases/2/screens/* (3)
  F004/useCases/2/actors/* (2)
  F004/useCases/2/acceptanceCriteria/0

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 20 | BUILD | scripts/20-extensions.scm | ask, grant, refuse (F004:UC-16, F004:UC-17) | 19 | ui-preflight-pages.md | not built |

claims:
  F004/useCases/3/title
  F004/useCases/3/mainFlow/* (3)
  F004/useCases/3/screens/* (2)
  F004/useCases/3/actors/* (1)
  F004/useCases/3/acceptanceCriteria/0
  F004/useCases/4/title
  F004/useCases/4/mainFlow/* (3)
  F004/useCases/4/screens/* (2)
  F004/useCases/4/actors/* (1)
  F004/useCases/4/acceptanceCriteria/0

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 21 | BUILD | scripts/21-my-establishments.scm | the contact page (F004:UC-13) | 19 | ui-preflight-pages.md | not built |

claims:
  F004/useCases/0/title
  F004/useCases/0/mainFlow/* (3)
  F004/useCases/0/screens/* (2)
  F004/useCases/0/actors/* (1)
  F004/useCases/0/acceptanceCriteria/0

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 22 | HARNESS | `bin/mendix-gate.sh build Inspections`, then LOOK + CONFIRM (module-review.md) | no FAULT; N of N pages reviewed | 13, 18, 20, 21 | module-review.md | not built |

### Phase 4 — Enforcement

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 23 | BRIEF | architecture/modules/Enforcement/module-brief.md | the brief covers rows 24 to 30 | 22 | none | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 24 | BUILD | scripts/24-penalties.scm | create, calculate, change, propose, cancel, withdraw (F005:UC-18) | 23 | microflow-preflight.md | not built |

claims:
  F005/useCases/0/title
  F005/useCases/0/mainFlow/* (3)
  F005/useCases/0/screens/* (3)
  F005/useCases/0/actors/* (1)
  F005/useCases/0/acceptanceCriteria/0
  F005/useCases/0/acceptanceCriteria/1
  F005/useCases/0/acceptanceCriteria/2

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 25 | BUILD | scripts/25-penalty-approval.scm | first and second approval, return, settle (F005:UC-19, F005:UC-20) | 24 | microflow-preflight.md | not built |

claims:
  F005/useCases/1/title
  F005/useCases/1/mainFlow/* (3)
  F005/useCases/1/screens/* (2)
  F005/useCases/1/actors/* (2)
  F005/useCases/1/acceptanceCriteria/0
  F005/useCases/1/acceptanceCriteria/1
  F005/useCases/1/acceptanceCriteria/2
  F005/useCases/2/title
  F005/useCases/2/mainFlow/* (3)
  F005/useCases/2/screens/* (2)
  F005/useCases/2/actors/* (1)
  F005/useCases/2/acceptanceCriteria/0

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 26 | BUILD | scripts/26-daily.scm | daily processing, scheduled events (F006:UC-23) | 25 | ui-preflight-pages.md | not built |

claims:
  F006/useCases/1/title
  F006/useCases/1/mainFlow/* (3)
  F006/useCases/1/screens/* (1)
  F006/useCases/1/actors/* (1)
  F006/useCases/1/acceptanceCriteria/0
  F006/useCases/1/acceptanceCriteria/1
  F006/useCases/1/acceptanceCriteria/2
  F006/useCases/1/acceptanceCriteria/3

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 27 | BUILD | scripts/27-dashboard.scm | dashboard (F006:UC-01) | 25 | ui-preflight-pages.md | not built |

claims:
  F006/useCases/0/title
  F006/useCases/0/mainFlow/* (3)
  F006/useCases/0/screens/* (1)
  F006/useCases/0/actors/* (2)
  F006/useCases/0/acceptanceCriteria/0

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 28 | BUILD | scripts/28-export.scm | CSV export (F006:UC-25) | 14 | microflow-preflight.md | not built |

claims:
  F006/useCases/2/title
  F006/useCases/2/mainFlow/* (3)
  F006/useCases/2/screens/* (1)
  F006/useCases/2/actors/* (2)
  F006/useCases/2/acceptanceCriteria/0
  F006/useCases/2/acceptanceCriteria/1

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 29 | BUILD | scripts/29-home-navigation.scm | start page, menus, home per role (F006:UC-26) | 25 | ui-preflight-pages.md | not built |

claims:
  F006/useCases/3/title
  F006/useCases/3/mainFlow/* (3)
  F006/useCases/3/screens/* (1)
  F006/useCases/3/actors/* (6)
  F006/useCases/3/acceptanceCriteria/0

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 30 | BUILD | scripts/30-demo-data.scm, run/start.sh, run/stop.sh, RUN.md | demo data and run contract (F006:UC-27) | 29 | fixture-seeding.md | not built |

claims:
  F006/useCases/4/title
  F006/useCases/4/mainFlow/* (3)
  F006/useCases/4/actors/* (1)
  F006/useCases/4/acceptanceCriteria/0
  F006/useCases/4/acceptanceCriteria/1
  F006/useCases/4/acceptanceCriteria/2

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 31 | HARNESS | `bin/mendix-gate.sh build Enforcement`, then LOOK + CONFIRM (module-review.md) | no FAULT; N of N pages reviewed | 26, 27, 28, 30 | module-review.md | not built |

### Phase 5 — Prove the whole

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 32 | HARNESS | process-coherence-pass.md over Core, Inspections, Enforcement | the chains J1 to J3 hold | 31 | process-coherence-pass.md | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 33 | HARNESS | `node bin/journeys-run.js --module all` | every planned proof ran, 0 FAIL | 32 | journey-proof.md | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 34 | HARNESS | build-judge.md § "The pre-judge gate" | its line in STAGE6-CLOSE.md, N of N each | 33 | build-judge.md | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 35 | HARNESS | the build judge (`skills/build-judge.md`), a fresh agent | verdict DEMO-READY | 34 | build-judge.md | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 36 | RUN | `gate-check.sh . 5` | 0 PENDING | 35 | none | not built |

## Role-to-access table

Entities: the matrix in `architecture/blueprint.md` "Roles and access" is applied as read rules with XPath; no role creates, changes or deletes a persistent object from the client, except Inspector: write `Answer.Remark` on own In progress inspections. Forms are non-persistent and writable by the roles of their page.

| Element | Type | Module role(s) | Access level |
|---|---|---|---|
| `Enforcement.Home` | page | Enforcement.Inspector, Enforcement.Lead, Enforcement.Legal, Enforcement.Admin | view |
| `Enforcement.Dashboard` | page | Enforcement.Lead, Enforcement.Auditor | view |
| `Enforcement.DailyProcessing` | page | Enforcement.Admin | view |
| `Core.Establishment_Overview` | page | Core.Inspector, Core.Lead, Core.Legal, Core.Auditor, Core.Admin | view |
| `Core.Establishment_View` | page | Core.Inspector, Core.Lead, Core.Legal, Core.Contact, Core.Auditor, Core.Admin | view |
| `Core.Establishment_Edit` | page | Core.Lead | view |
| `Core.ContactLink_Edit` | page | Core.Admin | view |
| `Core.Conflict_Overview` | page | Core.Inspector, Core.Lead, Core.Legal, Core.Auditor, Core.Admin | view |
| `Core.Conflict_Declare` | page | Core.Inspector, Core.Lead, Core.Legal | view |
| `Core.Conflict_End` | page | Core.Admin | view |
| `Core.Admin_Settings` | page | Core.Auditor, Core.Admin | view |
| `Core.Holiday_Overview` | page | Core.Auditor, Core.Admin | view |
| `Core.Audit_Overview` | page | Core.Auditor, Core.Admin | view |
| `Inspections.Inspection_Overview` | page | Inspections.Inspector, Inspections.Lead, Inspections.Legal, Inspections.Auditor | view |
| `Inspections.Inspection_Plan` | page | Inspections.Lead | view |
| `Inspections.Inspection_View` | page | Inspections.Inspector, Inspections.Lead, Inspections.Legal, Inspections.Contact, Inspections.Auditor | view |
| `Inspections.Reason_Popup` | page | Inspections.Inspector, Inspections.Lead, Inspections.Legal, Inspections.Contact, Inspections.Admin | view |
| `Inspections.Checklist_Overview` | page | Inspections.Auditor, Inspections.Admin | view |
| `Inspections.Checklist_View` | page | Inspections.Auditor, Inspections.Admin | view |
| `Inspections.Question_Edit` | page | Inspections.Admin | view |
| `Inspections.Sample_Edit` | page | Inspections.Inspector | view |
| `Inspections.Sample_View` | page | Inspections.Inspector, Inspections.Lead, Inspections.Legal, Inspections.Auditor | view |
| `Inspections.LabLog_Overview` | page | Inspections.Inspector, Inspections.Lead, Inspections.Auditor, Inspections.Admin | view |
| `Inspections.MyEstablishments` | page | Inspections.Contact | view |
| `Inspections.Action_Overview` | page | Inspections.Inspector, Inspections.Lead, Inspections.Legal, Inspections.Contact, Inspections.Auditor | view |
| `Inspections.Action_View` | page | Inspections.Inspector, Inspections.Lead, Inspections.Legal, Inspections.Contact, Inspections.Auditor | view |
| `Inspections.Extension_Ask` | page | Inspections.Contact | view |
| `Enforcement.Penalty_Overview` | page | Enforcement.Lead, Enforcement.Legal, Enforcement.Contact, Enforcement.Auditor | view |
| `Enforcement.Penalty_View` | page | Enforcement.Lead, Enforcement.Legal, Enforcement.Contact, Enforcement.Auditor | view |
| `Enforcement.Penalty_Edit` | page | Enforcement.Legal | view |
| `Enforcement.Penalty_Settle` | page | Enforcement.Legal | view |
| `*.ACT_*`, `*.DS_*` of a page | microflow | the roles that act on that page (state tables, SPEC §5) | execute |
| `*.SUB_*` | microflow | none | called by microflows only |

## Demo users

17 accounts of `sources/README.md`, made by the after-startup flow with the password in `DEMO_PW`; no password in the model.

## Navigation

Menu per role as drawn in `design/wireframes/`; home per role in `design/interaction-model.md`.

## CONFIRMED and ASSUMED decisions

| Decision | Row |
|---|---|
| Whole specification in one app, three modules | 02, 03 |
| Read-only entities, forms on non-persistent objects | 02 to 30 |
| One lock row for all state changes | 06 |
| Java for the laboratory call and the CSV file | 17, 28 |
| Demo users from the environment | 06, 30 |
