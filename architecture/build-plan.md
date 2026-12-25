# Build plan: SafePlate

## Pending decisions

None: every question carries an answer in the BRDs or a row in PROJECT.md.

## Module order and test shape

| Module | Dep. order | Test shape | Calls out? |
|---|---|---|---|
| Core | 1 | UI + Data | no |
| Inspections | 2 | UI + Data + Trace | yes: LabLink, traced through the laboratory log and the mock's request list |
| Oversight | 3 | UI + Data | no |

Row size: one or two use cases a BUILD row, 19 BUILD rows for 25 use cases = 0.76. StyleGallery: no separate module; `design/design-system.html` is the reference and the classes live in the theme.

Smoke set: T-01, T-09, T-10, T-15

## Scope

In scope, real: everything in SPEC, the laboratory link included. Stubbed: nothing. Out of scope: SPEC section 1 "Not in scope".

## Rows

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 00 | BRIEF | Check the Core brief | — | — | none | built |
| 01 | BUILD | r01-scaffold.scm | module roles, user roles, theme, layout, navigation profile, security level Production | 00 | mendixcli-idioms.md, design-artifacts.md | built |
| 02 | BUILD | r02-core-domain.scm | 8 entities, enumerations, access rules, indexes | 01 | security-is-not-a-later-script.md | built |
| 03 | BUILD | r03-core-rules.scm | SUB_Lock, SUB_NextNumber, SUB_Audit, SUB_AddWorkingDays, SUB_MoveToWorkingDay, SUB_CanLead, SUB_HasConflict | 02 | mendixcli-app-rules.md, microflow-preflight.md | built |
| 04 | BUILD | UC-02, UC-03: r04-establishments.scm | Establishment_Overview, Establishment_Detail, Establishment_Edit, ContactLink_Add and their flows | 03 | ui-preflight-pages.md | built |
| 05 | BUILD | UC-22, UC-24: r05-administration-audit.scm | Administration, Settings_View, Holiday_Add, AuditTrail_Overview and their flows | 03 | ui-preflight-pages.md | built |
| 06 | BUILD | r06-inspections-domain.scm | 9 entities, enumerations, access rules, indexes | 02 | security-is-not-a-later-script.md | built |
| 07 | BUILD | UC-06, UC-07: r07-conflicts.scm | Conflict_Overview, Conflict_Declare, Reason_Dialog and their flows | 06 | mendixcli-app-rules.md | built |
| 08 | HARNESS | Close Core: journeys, LOOK, mendix-gate.sh build | module close | 07 | module-review.md, must-haves.md | not built |
| 09 | BRIEF | Check the Inspections brief | — | 08 | none | built |
| 10 | BUILD | UC-21: r10-checklists.scm | Checklist_Overview, Checklist_Detail, Question_Edit and their flows | 06 | ui-preflight-pages.md | built |
| 11 | BUILD | UC-04, UC-05: r11-planning.scm | Inspection_Overview, Inspection_Plan, Inspection_Reschedule, Inspection_Assign and their flows | 10 | mendixcli-app-rules.md | built |
| 12 | BUILD | UC-08, UC-11: r12-carry-out.scm | Inspection_Detail, answer flows, score, submit | 11 | ui-preflight-pages.md | built |
| 13 | BUILD | UC-12: r13-approve.scm | Inspection_Result, approve, return, actions, follow-up, closing | 12 | mendixcli-app-rules.md | built |
| 14 | BUILD | UC-09: r14-samples.scm | Sample_Detail, Sample_Edit, hand-in, JSON structures and mappings | 12 | rest-integration-first-time-right.md | built |
| 15 | BUILD | UC-10: r15-synchronise.scm | LabLog_Overview, ACT_Lab_Synchronise, 10-minute event | 14 | rest-integration-first-time-right.md | built |
| 16 | BUILD | UC-14, UC-15: r16-actions.scm | Action_Overview, Action_Detail, Action_Contact and their flows | 13 | ui-preflight-pages.md | built |
| 17 | BUILD | UC-16, UC-17: r17-extensions.scm | Extension_Request and its flows | 16 | mendixcli-app-rules.md | built |
| 18 | BUILD | UC-18, UC-19, UC-20: r18-penalties.scm | Penalty_Overview, Penalty_Detail, Penalty_Contact, Penalty_Edit, Penalty_Settle and their flows | 13 | mendixcli-app-rules.md | built |
| 19 | HARNESS | Close Inspections: journeys, LOOK, mendix-gate.sh build | module close | 18 | module-review.md, must-haves.md | not built |
| 20 | BRIEF | Check the Oversight brief | — | 19 | none | built |
| 21 | BUILD | r21-demo-data.scm | ASU_Startup, demo users and records, run/start.sh, run/stop.sh | 06 | fixture-seeding.md | built |
| 22 | BUILD | UC-23: r22-daily.scm | DailyProcessing, ACT_Daily_Run, 02:00 event | 18 | mendixcli-app-rules.md | built |
| 23 | BUILD | UC-01: r23-dashboard.scm | Dashboard, DS_Dashboard | 18 | ui-preflight-pages.md | built |
| 24 | BUILD | UC-13: r24-start-pages.scm | Home_Inspector, Home_Lead, Home_Legal, Home_Admin, MyEstablishments, role home pages | 18 | ui-preflight-pages.md | built |
| 25 | BUILD | UC-25: r25-export.scm | Inspections_Export, ACT_Inspections_Export | 11 | mendixcli-app-rules.md | built |
| 26 | HARNESS | Close Oversight: journeys, LOOK, mendix-gate.sh build | module close | 25 | module-review.md, must-haves.md | not built |
| 27 | PROVE | Full run of every journey on a fresh start | N of N journeys | 26 | journey-proof.md, build-judge.md | not built |
| 28 | RUN | gate-check.sh <project> 5 | every Stage 5 obligation is discharged or waived with a reason: 0 PENDING | 27 | none | not built |

## Row details

### Row 01: r01-scaffold (Core)

- builds: module roles, user roles, theme, layout, navigation profile, security level Production
- acceptance: the gate reads 0 errors and `(access-view)` shows the grants of the table below

claims:


### Row 02: r02-core-domain (Core)

- builds: 8 entities, enumerations, access rules, indexes
- acceptance: the gate reads 0 errors and `(access-view)` shows the grants of the table below

claims:
  F001/businessRules/2/* (3)
  F001/businessRules/3/* (3)
  F001/domainEntities/0/* (6)
  F001/domainEntities/1/* (14)
  F001/domainEntities/2/* (32)
  F001/domainEntities/3/* (10)
  F001/domainEntities/4/* (22)
  F001/domainEntities/5/* (9)
  F001/domainEntities/6/* (24)
  F001/domainEntities/7/* (27)

### Row 03: r03-core-rules (Core)

- builds: SUB_Lock, SUB_NextNumber, SUB_Audit, SUB_AddWorkingDays, SUB_MoveToWorkingDay, SUB_CanLead, SUB_HasConflict
- acceptance: the gate reads 0 errors and `(access-view)` shows the grants of the table below

claims:
  F001/businessRules/0/* (3)
  F001/businessRules/1/* (3)
  F001/businessRules/9/* (3)
  F001/businessRules/11/* (3)
  F001/businessRules/12/* (3)
  F001/businessRules/13/* (3)

### Row 04: r04-establishments (Core)

- builds: Establishment_Overview, Establishment_Detail, Establishment_Edit, ContactLink_Add and their flows
- acceptance: The establishment is stored in the own district with the next E number and one audit line; a stale save is refused; The link exists once, works at once, and has one audit line

claims:
  F001/useCases/0/postconditions/0
  F001/useCases/0/* (15)
  F001/useCases/1/postconditions/0 (guard: Core.SUB_ContactLink_Save refuses a second link)
  F001/useCases/1/* (12)
  F001/businessRules/7/* (3)
  F001/businessRules/8/* (3)
  F001/pages/0/* (4)
  F001/pages/1/* (4)
  F001/pages/2/* (4)
  F001/pages/3/* (4)

### Row 05: r05-administration-audit (Core)

- builds: Administration, Settings_View, Holiday_Add, AuditTrail_Overview and their flows
- acceptance: The change is stored with one audit line; a stale save of the settings is refused; Lines are shown newest first, without the inspection chain for administrators, and cannot be changed

claims:
  F001/useCases/4/postconditions/0
  F001/useCases/4/* (14)
  F001/useCases/5/postconditions/0
  F001/useCases/5/* (11)
  F001/businessRules/10/* (3)
  F001/pages/6/* (4)
  F001/pages/7/* (4)
  F001/pages/8/* (4)
  F001/pages/9/* (4)

### Row 06: r06-inspections-domain (Inspections)

- builds: 9 entities, enumerations, access rules, indexes
- acceptance: the gate reads 0 errors and `(access-view)` shows the grants of the table below

claims:
  F002/domainEntities/0/* (18)
  F002/domainEntities/1/* (23)
  F002/domainEntities/2/* (48)
  F002/domainEntities/3/* (13)
  F003/domainEntities/0/* (50)
  F003/domainEntities/1/* (26)
  F004/domainEntities/0/* (26)
  F004/domainEntities/1/* (20)
  F005/domainEntities/0/* (62)

### Row 07: r07-conflicts (Core)

- builds: Conflict_Overview, Conflict_Declare, Reason_Dialog and their flows
- acceptance: The conflict is active at once, the data of the establishment is out of sight, and own Planned inspections lost their inspector; The conflict has an end date and end reason, and BR-03 applies again
- guard: `Core.SUB_Lock` and a fresh read in every flow of this row; concurrent

claims:
  F001/useCases/2/postconditions/0
  F001/useCases/2/* (16)
  F001/useCases/3/postconditions/0
  F001/useCases/3/* (12)
  F001/businessRules/4/* (3)
  F001/businessRules/5/* (3)
  F001/businessRules/6/* (3)
  F001/pages/4/* (4)
  F001/pages/5/* (4)
  F002/pages/5/* (4)

### Row 10: r10-checklists (Inspections)

- builds: Checklist_Overview, Checklist_Detail, Question_Edit and their flows
- acceptance: Exactly one version is Active, activated by another administrator than the last editor

claims:
  F002/useCases/5/postconditions/0
  F002/useCases/5/* (15)
  F002/businessRules/9/* (3)
  F002/pages/6/* (4)
  F002/pages/7/* (4)
  F002/pages/8/* (4)

### Row 11: r11-planning (Inspections)

- builds: Inspection_Overview, Inspection_Plan, Inspection_Reschedule, Inspection_Assign and their flows
- acceptance: One Routine inspection in state Planned exists for the establishment, with an allowed inspector or none; The change follows table 5.1 and leaves one audit line; cancelling also cancels unfinished samples
- guard: `Core.SUB_Lock` and a fresh read in every flow of this row; concurrent

claims:
  F002/useCases/0/postconditions/0
  F002/useCases/0/* (14)
  F002/useCases/1/postconditions/0
  F002/useCases/1/* (17)
  F002/businessRules/0/* (3)
  F002/businessRules/1/* (3)
  F002/businessRules/2/* (3)
  F002/businessRules/4/* (3)
  F002/pages/0/* (4)
  F002/pages/2/* (4)
  F002/pages/3/* (4)
  F002/pages/4/* (4)

### Row 12: r12-carry-out (Inspections)

- builds: Inspection_Detail, answer flows, score, submit
- acceptance: The inspection is In progress with the Active checklist version, and each answer is stored as given; The inspection is Submitted with checklist score, final score and rating calculated
- guard: `Core.SUB_Lock` and a fresh read in every flow of this row; concurrent

claims:
  F002/useCases/2/postconditions/0
  F002/useCases/2/* (12)
  F002/useCases/3/postconditions/0 (guard: Inspections.SUB_Inspection_Submit locks and refuses a state other than In progress)
  F002/useCases/3/* (10)
  F002/businessRules/3/* (3)
  F002/businessRules/5/* (3)
  F002/businessRules/6/* (3)
  F002/businessRules/7/* (3)
  F002/businessRules/8/* (3)
  F002/pages/1/* (4)

### Row 13: r13-approve (Inspections)

- builds: Inspection_Result, approve, return, actions, follow-up, closing
- acceptance: Approval made the actions, the rating, the next due date and, where due, one follow-up; a return emptied the scores
- guard: `Core.SUB_Lock` and a fresh read in every flow of this row; concurrent

claims:
  F002/useCases/4/postconditions/0
  F002/useCases/4/* (12)
  F002/businessRules/10/* (3)
  F002/businessRules/11/* (3)
  F002/businessRules/12/* (3)
  F002/businessRules/13/* (3)
  F002/businessRules/14/* (3)
  F002/pages/9/* (4)

### Row 14: r14-samples (Inspections)

- builds: Sample_Detail, Sample_Edit, hand-in, JSON structures and mappings
- acceptance: The sample is Sent, Retry or Rejected after one attempt, with one laboratory log line
- guard: `Core.SUB_Lock` and a fresh read in every flow of this row; concurrent

claims:
  F003/useCases/0/postconditions/0
  F003/useCases/0/* (16)
  F003/businessRules/0/* (3)
  F003/businessRules/1/* (3)
  F003/businessRules/2/* (3)
  F003/businessRules/3/* (3)
  F003/pages/0/* (4)
  F003/pages/1/* (4)
  F003/integrations/0/* (4)

### Row 15: r15-synchronise (Inspections)

- builds: LabLog_Overview, ACT_Lab_Synchronise, 10-minute event
- acceptance: Each Retry sample had one attempt, new results are processed once, and the user sees only numbers
- guard: `Core.SUB_Lock` and a fresh read in every flow of this row; concurrent

claims:
  F003/useCases/1/postconditions/0 (guard: Inspections.SUB_Lab_ProcessEvent keeps every event id and refuses a second result)
  F003/useCases/1/* (16)
  F003/businessRules/4/* (3)
  F003/businessRules/5/* (3)
  F003/businessRules/6/* (3)
  F003/businessRules/7/* (3)
  F003/pages/2/* (4)

### Row 16: r16-actions (Inspections)

- builds: Action_Overview, Action_Detail, Action_Contact and their flows
- acceptance: The action is Reported with its completion note, and a Pending extension request is Lapsed; The action is Verified, or back to Open or Overdue with the reason; the last verification may close the inspection
- guard: `Core.SUB_Lock` and a fresh read in every flow of this row; concurrent

claims:
  F004/useCases/0/postconditions/0
  F004/useCases/0/* (14)
  F004/useCases/1/postconditions/0
  F004/useCases/1/* (15)
  F004/pages/0/* (4)
  F004/pages/1/* (4)
  F004/pages/2/* (4)

### Row 17: r17-extensions (Inspections)

- builds: Extension_Request and its flows
- acceptance: One Pending request exists for the action; The request is Granted with the new deadline on the action, or Refused with a reason
- guard: `Core.SUB_Lock` and a fresh read in every flow of this row; concurrent

claims:
  F004/useCases/2/postconditions/0
  F004/useCases/2/* (12)
  F004/useCases/3/postconditions/0
  F004/useCases/3/* (12)
  F004/businessRules/0/* (3)
  F004/businessRules/1/* (3)
  F004/pages/3/* (4)

### Row 18: r18-penalties (Inspections)

- builds: Penalty_Overview, Penalty_Detail, Penalty_Contact, Penalty_Edit, Penalty_Settle and their flows
- acceptance: The penalty is Proposed with a fixed amount calculated by BR-36 and a motivation; The penalty is Approved with due date and amount due, awaits a second approval, or is a Draft again with a reason; The penalty is Settled on the date given, and the inspection may close
- guard: `Core.SUB_Lock` and a fresh read in every flow of this row; concurrent

claims:
  F005/useCases/0/postconditions/0
  F005/useCases/0/* (16)
  F005/useCases/1/postconditions/0
  F005/useCases/1/* (15)
  F005/useCases/2/postconditions/0
  F005/useCases/2/* (12)
  F005/businessRules/0/* (3)
  F005/businessRules/1/* (3)
  F005/businessRules/2/* (3)
  F005/businessRules/3/* (3)
  F005/businessRules/4/* (3)
  F005/pages/0/* (4)
  F005/pages/1/* (4)
  F005/pages/2/* (4)
  F005/pages/3/* (4)
  F005/pages/4/* (4)

### Row 21: r21-demo-data (Oversight)

- builds: ASU_Startup, demo users and records, run/start.sh, run/stop.sh
- acceptance: the gate reads 0 errors and `(access-view)` shows the grants of the table below

claims:


### Row 22: r22-daily (Oversight)

- builds: DailyProcessing, ACT_Daily_Run, 02:00 event
- acceptance: Overdue actions, lapsed requests, late penalties and new inspections are counted and shown; a second run changes nothing
- guard: `Core.SUB_Lock` and a fresh read in every flow of this row; concurrent

claims:
  F006/useCases/2/postconditions/0
  F006/useCases/2/* (12)
  F006/businessRules/0/* (3)
  F006/businessRules/1/* (3)
  F006/businessRules/2/* (3)
  F006/businessRules/3/* (3)
  F006/pages/6/* (4)

### Row 23: r23-dashboard (Oversight)

- builds: Dashboard, DS_Dashboard
- acceptance: The seven figures of BR-45 are shown for exactly the rows the user may see

claims:
  F006/useCases/0/postconditions/0
  F006/useCases/0/* (12)
  F006/businessRules/4/* (3)
  F006/businessRules/5/* (3)
  F006/pages/5/* (4)

### Row 24: r24-start-pages (Oversight)

- builds: Home_Inspector, Home_Lead, Home_Legal, Home_Admin, MyEstablishments, role home pages
- acceptance: Only linked establishments with Approved or Closed results and Approved, Late or Settled penalties are shown

claims:
  F006/useCases/1/postconditions/0 (guard: entity access rules of the business contact, by Core.ContactLink)
  F006/useCases/1/* (15)
  F006/pages/0/* (4)
  F006/pages/1/* (4)
  F006/pages/2/* (4)
  F006/pages/3/* (4)
  F006/pages/4/* (4)

### Row 25: r25-export (Oversight)

- builds: Inspections_Export, ACT_Inspections_Export
- acceptance: A UTF-8 file with the thirteen columns of BR-46 holds only the rows the user may see

claims:
  F006/useCases/3/postconditions/0 (guard: the export retrieves through the same access rules as the list)
  F006/useCases/3/* (14)
  F006/businessRules/6/* (3)
  F006/businessRules/7/* (3)
  F006/pages/7/* (4)

## Role-to-access table

| Element | Access |
|---|---|
| Core.District | read: Inspector, Team lead (own), Legal, Contact (linked), Auditor, Administrator |
| Core.AppUser | read names: all staff roles; Contact: self |
| Core.Establishment | read: Inspector and Team lead own district without own conflict; Legal without own conflict; Contact linked; Auditor and Administrator all |
| Core.ContactLink | read: Contact own; staff as Establishment |
| Core.Conflict | read: Inspector, Team lead, Legal own; Auditor, Administrator all |
| Core.Holiday | read: Administrator, Auditor |
| Core.Settings | read: Administrator, Auditor |
| Core.AuditLine | read: Auditor all; Administrator without inspection, sample, action, extension, penalty lines |
| Inspections.ChecklistVersion | read: Administrator, Auditor, and who sees inspections |
| Inspections.ChecklistQuestion | as ChecklistVersion |
| Inspections.Inspection | read: Inspector assigned to them, or Approved/Closed in own district; Team lead own district; Legal Approved/Closed; Contact Approved/Closed of linked, without approver, inspector and reasons; Auditor all; never with an own active conflict |
| Inspections.Answer | as Inspection; Contact only Non-compliant; Remark writable by the assigned Inspector while In progress |
| Inspections.Sample | as Inspection, not Contact |
| Inspections.LabLogLine | Auditor and Administrator all; lines of a sample: who sees the sample |
| Inspections.CorrectiveAction | as Inspection |
| Inspections.ExtensionRequest | as CorrectiveAction |
| Inspections.Penalty | read: Legal all; Team lead own district; Contact Approved, Late, Settled of linked: number, amount, due date, surcharge, amount due, state; Auditor all; never with an own active conflict |
| Oversight.Home_Inspector | open: Inspector |
| Oversight.Home_Lead | open: Team lead |
| Oversight.Home_Legal | open: Legal officer |
| Oversight.Home_Admin | open: Administrator |
| Oversight.MyEstablishments | open: Business contact |
| Oversight.Dashboard | open: Team lead, Auditor |
| Oversight.DailyProcessing | open: Administrator |
| Inspections.Establishment_Overview | open: Inspector, Team lead, Legal officer, Auditor, Administrator |
| Inspections.Establishment_Detail | open: Inspector, Team lead, Legal officer, Auditor, Administrator |
| Core.Establishment_Edit | open: Team lead |
| Core.ContactLink_Add | open: Administrator |
| Inspections.Conflict_Overview | open: Inspector, Team lead, Legal officer, Auditor, Administrator |
| Inspections.Conflict_Declare | open: Inspector, Team lead, Legal officer |
| Core.Administration | open: Administrator |
| Core.Settings_View | open: Auditor |
| Core.Holiday_Add | open: Administrator |
| Core.AuditTrail_Overview | open: Auditor, Administrator |
| Inspections.Inspection_Overview | open: Inspector, Team lead, Legal officer, Auditor |
| Inspections.Inspection_Detail | open: Inspector, Team lead, Legal officer, Auditor |
| Inspections.Inspection_Plan | open: Team lead |
| Inspections.Inspection_Reschedule | open: Team lead |
| Inspections.Inspection_Assign | open: Team lead |
| Inspections.Reason_Dialog | open: Inspector, Team lead, Legal officer, Business contact, Administrator |
| Inspections.Checklist_Overview | open: Administrator, Auditor |
| Inspections.Checklist_Detail | open: Administrator, Auditor |
| Inspections.Question_Edit | open: Administrator |
| Inspections.Sample_Detail | open: Inspector, Team lead, Legal officer, Auditor |
| Inspections.Sample_Edit | open: Inspector |
| Inspections.Inspection_Result | open: Business contact |
| Inspections.Action_Contact | open: Business contact |
| Inspections.Penalty_Contact | open: Business contact |
| Oversight.Inspections_Export | open: Team lead, Auditor |
| Inspections.LabLog_Overview | open: Auditor, Administrator |
| Inspections.Action_Overview | open: Inspector, Team lead, Legal officer, Business contact, Auditor |
| Inspections.Action_Detail | open: Inspector, Team lead, Legal officer, Auditor |
| Inspections.Extension_Request | open: Business contact |
| Inspections.Penalty_Overview | open: Team lead, Legal officer, Auditor |
| Inspections.Penalty_Detail | open: Team lead, Legal officer, Auditor |
| Inspections.Penalty_Edit | open: Legal officer |
| Inspections.Penalty_Settle | open: Legal officer |
| Microflows `ACT_*`, `DS_*` | execute: the roles in the Who column of SPEC section 5 and section 7; `SUB_*`, `SE_*`, `ASU_*`: nobody |

## Demo users and roles

The 17 users of `sources/README.md`, one user role each; password from `DEMO_PW`.

## Navigation

| Page | Wire point | Prototype route |
|---|---|---|
| Home_Inspector | home for Inspector; menu | #/home-inspector |
| Home_Lead | home for Team lead; menu | #/home-lead |
| Home_Legal | home for Legal officer; menu | #/home-legal |
| Home_Admin | home for Administrator; menu | #/home-admin |
| MyEstablishments | home for Business contact; menu | #/myestablishments |
| Dashboard | home for Auditor; menu | #/dashboard |
| DailyProcessing | menu; link on Home_Admin | #/dailyprocessing |
| Establishment_Overview | menu | #/establishment-overview |
| Establishment_Detail | row of Establishment_Overview; link on Inspection_Detail | #/establishment-detail |
| Establishment_Edit | button Add on Establishment_Overview; button Change on Establishment_Detail | #/establishment-edit |
| ContactLink_Add | button on Establishment_Detail | #/contactlink-add |
| Conflict_Overview | menu | #/conflict-overview |
| Conflict_Declare | button on Conflict_Overview | #/conflict-declare |
| Administration | menu; link on Home_Admin | #/administration |
| Settings_View | menu | #/settings-view |
| Holiday_Add | button on Administration | #/holiday-add |
| AuditTrail_Overview | menu | #/audittrail-overview |
| Inspection_Overview | menu | #/inspection-overview |
| Inspection_Detail | row of Inspection_Overview, Home_Inspector, Home_Lead, Establishment_Detail | #/inspection-detail |
| Inspection_Plan | button on Inspection_Overview and Establishment_Detail | #/inspection-plan |
| Inspection_Reschedule | button on Inspection_Detail | #/inspection-reschedule |
| Inspection_Assign | button on Inspection_Detail | #/inspection-assign |
| Reason_Dialog | buttons that need a reason on Inspection_Detail, Sample_Detail, Action_Detail, Penalty_Detail, Conflict_Overview | #/reason-dialog |
| Checklist_Overview | menu; link on Home_Admin | #/checklist-overview |
| Checklist_Detail | row of Checklist_Overview | #/checklist-detail |
| Question_Edit | buttons on Checklist_Detail | #/question-edit |
| Sample_Detail | row of the samples on Inspection_Detail | #/sample-detail |
| Sample_Edit | button on Inspection_Detail and Sample_Detail | #/sample-edit |
| Inspection_Result | row of MyEstablishments | #/inspection-result |
| Action_Contact | row of Action_Overview, MyEstablishments, Inspection_Result | #/action-contact |
| Penalty_Contact | row of MyEstablishments | #/penalty-contact |
| Inspections_Export | button on Dashboard | #/inspections-export |
| LabLog_Overview | menu; link on Home_Admin | #/lablog-overview |
| Action_Overview | menu | #/action-overview |
| Action_Detail | row of Action_Overview, Inspection_Detail, Home_Inspector, Home_Lead | #/action-detail |
| Extension_Request | button on Action_Contact | #/extension-request |
| Penalty_Overview | menu | #/penalty-overview |
| Penalty_Detail | row of Penalty_Overview, Home_Legal, Home_Lead; link on Inspection_Detail | #/penalty-detail |
| Penalty_Edit | button on Penalty_Detail | #/penalty-edit |
| Penalty_Settle | button on Penalty_Detail | #/penalty-settle |

## Decision reconciliation

| Decision | Disposition |
|---|---|
| Entry mode requirements-driven, full, auto | this plan |
| Full scope in one pass | rows 01 to 28 |
| One app, three modules | rows 02, 06, 21 |
| Roles and row access | rows 01, 02, 06 |
| Real laboratory link | rows 14, 15 |
| Look: calm enterprise | row 01 |
| Built-in database | row 21 |
