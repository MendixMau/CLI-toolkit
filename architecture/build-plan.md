# Build plan — SafePlate

One module, `FoodSafety`. 17 BUILD rows for 25 use cases (0.7 per use case). Marketplace imports: none.

**Pending decisions:** none. Q1 to Q9 are answered as ASSUMED defaults in the BRDs and in `RUN.md`; blockedBy: none.

**Standing answers.** Dependency graph: one module, rows in order. Integration LabLink: real call, the supplied mock is the test double. Scope boundary: all of `sources/SPEC.md`; not built: what its section 1 leaves out. StyleGallery module: no, `design/design-system.html` is the showcase. Pipeline mode: balanced.

| Module | Unit | Trace | Base set |
|---|---|---|---|
| FoodSafety | yes, for the calculations (testflows `TEST_*`) | no, not available on Mendix CLI | rows 2 to 26 |

## Phase 1 — Foundation

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 1 | BRIEF | Check `architecture/modules/FoodSafety/module-brief.md` covers rows 2 to 5; extend it | module brief | none | `module-brief` | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 2 | BUILD | `scripts/01-domain.scm` — shared foundation, app scaffold | module roles, 6 user roles, 20 entities, 15 form objects, 18 enumerations, indexes, access rules, security level production | 1 | `security-is-not-a-later-script`, server `mendix-domain-model`, `mendix-security` | not built |
claims:
  F001/domainEntities/0/* (7)
  F001/domainEntities/1/* (14)
  F001/domainEntities/2/* (40)
  F001/domainEntities/3/* (9)
  F001/domainEntities/4/* (23)
  F001/domainEntities/5/* (21)
  F001/domainEntities/6/* (27)
  F001/domainEntities/7/* (10)
  F001/domainEntities/8/* (25)
  F001/domainEntities/9/* (34)
  F001/domainEntities/10/* (24)
  F001/businessRules/0/* (4)
  F001/businessRules/1/* (4)
  F001/businessRules/2/* (4)
  F001/enumerations/0/* (8)
  F001/enumerations/1/* (7)
  F001/enumerations/2/* (5)
  F001/enumerations/3/* (5)
  F001/enumerations/4/* (6)
  F001/enumerations/5/* (5)
  F001/enumerations/6/* (5)
  F001/enumerations/7/* (16)
  F002/domainEntities/0/* (57)
  F002/domainEntities/1/* (17)
  F002/domainEntities/2/* (64)
  F002/domainEntities/3/* (31)
  F002/domainEntities/4/* (7)
  F002/enumerations/0/* (4)
  F002/enumerations/1/* (8)
  F002/enumerations/2/* (5)
  F002/enumerations/3/* (5)
  F002/enumerations/4/* (9)
  F002/enumerations/5/* (4)
  F002/enumerations/6/* (4)
  F002/enumerations/7/* (8)
  F003/domainEntities/0/* (33)
  F003/domainEntities/1/* (25)
  F003/domainEntities/2/* (68)
  F003/enumerations/0/* (6)
  F003/enumerations/1/* (6)
  F003/enumerations/2/* (9)
  F004/domainEntities/0/* (3)

acceptance: 0 errors in `bin/warm-app.sh check 2`, and the journeys that name its use cases pass.

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 3 | BUILD | `scripts/02-shared.scm` — shared foundation, app scaffold | dates, lock, audit, Java actions, theme `themesource/foodsafety`, layout App_TopBar, navigation shell; SUB_Audit_Write, SUB_Date_AddWorkingDays, SUB_Date_IsWorkingDay, SUB_Date_MoveToWorkingDay, SUB_Lock, SUB_User_HasConflict | 2 | `mendixcli-app-rules`, server `mendix-microflows`, `mendix-java-actions`, `mendix-ui-design` | not built |
claims:
  F001/microflows/14/* (3)
  F001/microflows/15/* (3)
  F001/microflows/16/* (3)
  F001/microflows/17/* (3)
  F001/microflows/18/* (3)
  F001/microflows/19/* (3)
  F001/businessRules/3/* (4)
  F001/businessRules/7/* (4)
  F001/businessRules/8/* (4)
  F001/businessRules/10/* (4)
  F001/businessRules/11/* (4)
  F001/businessRules/13/* (4)

acceptance: 0 errors in `bin/warm-app.sh check 3`, and the journeys that name its use cases pass.

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 4 | BUILD | `scripts/03-demo-data.scm` — shared foundation, app scaffold | demo users, districts, checklist, demo inspections, relative to today; ASU_Startup, SUB_DemoData_Load | 3 | server `mendix-microflows`, `mendix-resources` | not built |
claims:
  F001/microflows/20/* (3)
  F001/microflows/21/* (3)

acceptance: 0 errors in `bin/warm-app.sh check 4`, and the journeys that name its use cases pass.

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 5 | RUN | Walking skeleton: start the app, sign in as each role, 7 of 7 steps in `docs/skeleton-proof.md` | the frame runs | 4 | `walking-skeleton` | not built |

## Phase 2 — Establishments and administration

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 6 | BRIEF | Check the brief covers rows 7 to 11; extend it | module brief | 5 | `module-brief` | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 7 | BUILD | `scripts/04-establishments.scm` — UC-02 | ACT_Establishment_Edit, ACT_Establishment_New, ACT_Establishment_Save; Establishment_Detail, Establishment_Edit, Establishment_Overview | 6 | `design-spacing`, `ui-loop` | not built |
claims:
  F001/useCases/0/* (20)
  F001/useCases/0/acceptanceCriteria/0
  F001/useCases/0/acceptanceCriteria/1 (guard: FoodSafety.ACT_Establishment_Edit and FoodSafety.ACT_Establishment_Save checks it on the fresh record under SUB_Lock)
  F001/useCases/0/acceptanceCriteria/2 (guard: FoodSafety.ACT_Establishment_Edit and FoodSafety.ACT_Establishment_Save checks it on the fresh record under SUB_Lock)
  F001/useCases/0/acceptanceCriteria/3
  F001/useCases/0/acceptanceCriteria/4 (guard: FoodSafety.ACT_Establishment_Edit and FoodSafety.ACT_Establishment_Save checks it on the fresh record under SUB_Lock)
  F001/microflows/0/* (3)
  F001/microflows/1/* (3)
  F001/microflows/2/* (3)
  F001/pages/0/* (4)
  F001/pages/1/* (4)
  F001/pages/2/* (4)
  F001/businessRules/4/* (4)
  F001/businessRules/12/* (4)
  F001/businessRules/14/* (4)

acceptance: 0 errors in `bin/warm-app.sh check 7`, and the journeys that name its use cases pass (T-02).

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 8 | BUILD | `scripts/05-links-conflicts.scm` — UC-03, UC-06, UC-07 | ACT_Conflict_Declare, ACT_ContactLink_Delete, ACT_ContactLink_Save; Conflict_New, Conflict_Overview, ContactLink_New, ContactLink_Overview | 7 | none | not built |
claims:
  F001/useCases/1/* (13)
  F001/useCases/1/acceptanceCriteria/0 (guard: FoodSafety.ACT_ContactLink_Save and FoodSafety.ACT_ContactLink_Delete checks it on the fresh record under SUB_Lock)
  F001/useCases/1/acceptanceCriteria/1 (guard: FoodSafety.ACT_ContactLink_Save and FoodSafety.ACT_ContactLink_Delete checks it on the fresh record under SUB_Lock)
  F001/useCases/2/* (18)
  F001/useCases/2/acceptanceCriteria/0 (guard: FoodSafety.ACT_Conflict_Declare checks it on the fresh record under SUB_Lock)
  F001/useCases/2/acceptanceCriteria/1
  F001/useCases/2/acceptanceCriteria/2 (guard: FoodSafety.ACT_Conflict_Declare checks it on the fresh record under SUB_Lock)
  F001/useCases/2/acceptanceCriteria/3 (guard: FoodSafety.ACT_Conflict_Declare checks it on the fresh record under SUB_Lock)
  F001/useCases/3/* (13)
  F001/useCases/3/acceptanceCriteria/0 (guard: FoodSafety.ACT_Reason_Submit checks it on the fresh record under SUB_Lock)
  F001/useCases/3/acceptanceCriteria/1
  F001/microflows/3/* (3)
  F001/microflows/4/* (3)
  F001/microflows/5/* (3)
  F001/pages/3/* (4)
  F001/pages/4/* (4)
  F001/pages/5/* (4)
  F001/pages/6/* (4)
  F001/businessRules/5/* (4)
  F001/businessRules/6/* (4)
  F001/businessInvariants/0/* (8)

acceptance: 0 errors in `bin/warm-app.sh check 8`, and the journeys that name its use cases pass (T-03, T-06, T-07).

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 9 | BUILD | `scripts/06-checklist.scm` — UC-21 | ACT_Checklist_Activate, ACT_Checklist_NewDraft, ACT_Question_Delete, ACT_Question_Save; Checklist_Detail, Checklist_Overview, Question_Edit | 6 | none | not built |
claims:
  F001/useCases/4/* (19)
  F001/useCases/4/acceptanceCriteria/0 (guard: FoodSafety.ACT_Question_Delete and FoodSafety.ACT_Checklist_Activate checks it on the fresh record under SUB_Lock)
  F001/useCases/4/acceptanceCriteria/1 (guard: FoodSafety.ACT_Question_Delete and FoodSafety.ACT_Checklist_Activate checks it on the fresh record under SUB_Lock)
  F001/useCases/4/acceptanceCriteria/2
  F001/useCases/4/acceptanceCriteria/3 (guard: FoodSafety.ACT_Question_Delete and FoodSafety.ACT_Checklist_Activate checks it on the fresh record under SUB_Lock)
  F001/microflows/7/* (3)
  F001/microflows/8/* (3)
  F001/microflows/9/* (3)
  F001/microflows/10/* (3)
  F001/pages/8/* (4)
  F001/pages/9/* (4)
  F001/pages/10/* (4)
  F001/businessRules/9/* (4)

acceptance: 0 errors in `bin/warm-app.sh check 9`, and the journeys that name its use cases pass (T-21).

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 10 | BUILD | `scripts/07-administration.scm` — UC-22, UC-24 | ACT_Holiday_Delete, ACT_Holiday_Save, ACT_Settings_Save; Admin_Home, Audit_Overview, Holiday_New, Holiday_Overview, Settings_Edit | 6 | none | not built |
claims:
  F001/useCases/5/* (18)
  F001/useCases/5/acceptanceCriteria/0 (guard: FoodSafety.ACT_Holiday_Delete and FoodSafety.ACT_Settings_Save checks it on the fresh record under SUB_Lock)
  F001/useCases/5/acceptanceCriteria/1
  F001/useCases/5/acceptanceCriteria/2 (guard: FoodSafety.ACT_Holiday_Delete and FoodSafety.ACT_Settings_Save checks it on the fresh record under SUB_Lock)
  F001/useCases/6/* (13)
  F001/useCases/6/acceptanceCriteria/0 (guard: FoodSafety.SUB_Audit_Write checks it on the fresh record under SUB_Lock)
  F001/useCases/6/acceptanceCriteria/1
  F001/useCases/6/acceptanceCriteria/2
  F001/useCases/6/acceptanceCriteria/3 (guard: FoodSafety.SUB_Audit_Write checks it on the fresh record under SUB_Lock)
  F001/microflows/11/* (3)
  F001/microflows/12/* (3)
  F001/microflows/13/* (3)
  F001/pages/11/* (4)
  F001/pages/12/* (4)
  F001/pages/13/* (4)
  F001/pages/14/* (4)
  F001/pages/15/* (4)

acceptance: 0 errors in `bin/warm-app.sh check 10`, and the journeys that name its use cases pass (T-22, T-24).

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 11 | PROVE | `bin/warm-app.sh test FoodSafety` and the journeys of UC 2, 3, 6, 7, 21, 22, 24 | working days, dates and administration behave | 7, 8, 9, 10 | `testing-shape` | not built |

## Phase 3 — Inspections

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 12 | BRIEF | Check the brief covers rows 13 to 17; extend it | module brief | 11 | `module-brief` | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 13 | BUILD | `scripts/08-planning.scm` — UC-04, UC-05 | ACT_Inspection_Assign, ACT_Inspection_Plan, ACT_Inspection_PlanOpen, ACT_Inspection_Reschedule, ACT_Reason_Submit, DS_AssignableInspectors, SUB_Inspection_CheckAssignable; Inspection_Detail, Inspection_Overview, Inspection_Plan, Reason_Edit | 12 | none | not built |
claims:
  F001/microflows/6/* (3)
  F001/pages/7/* (4)
  F002/useCases/0/* (17)
  F002/useCases/0/acceptanceCriteria/0
  F002/useCases/0/acceptanceCriteria/1 (guard: FoodSafety.ACT_Inspection_Plan checks it on the fresh record under SUB_Lock, concurrent)
  F002/useCases/0/acceptanceCriteria/2 (guard: FoodSafety.ACT_Inspection_Plan checks it on the fresh record under SUB_Lock, concurrent)
  F002/useCases/0/acceptanceCriteria/3 (guard: FoodSafety.ACT_Inspection_Plan checks it on the fresh record under SUB_Lock, concurrent)
  F002/useCases/1/* (16)
  F002/useCases/1/acceptanceCriteria/0
  F002/useCases/1/acceptanceCriteria/1
  F002/useCases/1/acceptanceCriteria/2
  F002/microflows/0/* (3)
  F002/microflows/1/* (3)
  F002/microflows/2/* (3)
  F002/microflows/3/* (3)
  F002/microflows/4/* (3)
  F002/microflows/17/* (3)
  F002/pages/0/* (4)
  F002/pages/1/* (4)
  F002/pages/2/* (4)
  F002/businessRules/0/* (4)
  F002/businessRules/1/* (4)
  F002/businessRules/2/* (4)
  F002/businessInvariants/0/* (12)

acceptance: 0 errors in `bin/warm-app.sh check 13`, and the journeys that name its use cases pass (T-04, T-05).

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 14 | BUILD | `scripts/09-inspection.scm` — UC-08, UC-11 | ACT_Answer_SaveRemark, ACT_Answer_Set, ACT_Inspection_Start, ACT_Inspection_Submit, SUB_Inspection_Score | 13 | `ui-loop` | not built |
claims:
  F002/useCases/2/* (12)
  F002/useCases/2/acceptanceCriteria/0 (guard: FoodSafety.ACT_Answer_Set and FoodSafety.ACT_Answer_SaveRemark checks it on the fresh record under SUB_Lock)
  F002/useCases/2/acceptanceCriteria/1 (guard: FoodSafety.ACT_Answer_Set and FoodSafety.ACT_Answer_SaveRemark checks it on the fresh record under SUB_Lock)
  F002/useCases/2/acceptanceCriteria/2
  F002/useCases/5/* (12)
  F002/useCases/5/acceptanceCriteria/0 (guard: FoodSafety.ACT_Inspection_Submit and FoodSafety.SUB_Inspection_Score checks it on the fresh record under SUB_Lock)
  F002/useCases/5/acceptanceCriteria/1
  F002/useCases/5/acceptanceCriteria/2 (guard: FoodSafety.ACT_Inspection_Submit and FoodSafety.SUB_Inspection_Score checks it on the fresh record under SUB_Lock)
  F002/microflows/5/* (3)
  F002/microflows/6/* (3)
  F002/microflows/7/* (3)
  F002/microflows/13/* (3)
  F002/microflows/14/* (3)
  F002/businessRules/3/* (4)
  F002/businessRules/4/* (4)
  F002/businessRules/5/* (4)
  F002/businessRules/7/* (4)
  F002/businessRules/8/* (4)

acceptance: 0 errors in `bin/warm-app.sh check 14`, and the journeys that name its use cases pass (T-08, T-11).

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 15 | BUILD | `scripts/10-laboratory.scm` — UC-09, UC-10 | ACT_Lab_Synchronise, ACT_Sample_HandIn, ACT_Sample_Save, SE_Lab_Synchronise, SUB_Lab_CallHandIn, SUB_Lab_FetchResults; LabLog_Overview, Sample_Detail, Sample_Edit, Sync_Result | 14 | `mendixcli-app-rules` rules 6 and 7 | not built |
claims:
  F002/useCases/3/* (17)
  F002/useCases/3/acceptanceCriteria/0
  F002/useCases/3/acceptanceCriteria/1
  F002/useCases/3/acceptanceCriteria/2 (guard: FoodSafety.ACT_Sample_Save and FoodSafety.ACT_Sample_HandIn checks it on the fresh record under SUB_Lock, concurrent)
  F002/useCases/4/* (23)
  F002/useCases/4/acceptanceCriteria/0
  F002/useCases/4/acceptanceCriteria/1
  F002/useCases/4/acceptanceCriteria/2
  F002/useCases/4/acceptanceCriteria/3
  F002/useCases/4/acceptanceCriteria/4
  F002/useCases/4/acceptanceCriteria/5
  F002/useCases/4/acceptanceCriteria/6 (guard: FoodSafety.SUB_Lab_FetchResults and FoodSafety.SE_Lab_Synchronise checks it on the fresh record under SUB_Lock)
  F002/microflows/8/* (3)
  F002/microflows/9/* (3)
  F002/microflows/10/* (3)
  F002/microflows/11/* (3)
  F002/microflows/12/* (3)
  F002/microflows/18/* (3)
  F002/pages/3/* (4)
  F002/pages/4/* (4)
  F002/pages/5/* (4)
  F002/pages/6/* (4)
  F002/businessRules/6/* (4)
  F002/businessRules/12/* (4)
  F002/businessRules/13/* (4)
  F002/businessRules/14/* (4)
  F002/businessRules/15/* (4)
  F002/businessRules/16/* (4)
  F002/businessRules/17/* (4)
  F002/businessRules/18/* (4)
  F002/businessRules/19/* (4)
  F002/businessInvariants/1/* (11)
  F002/integrations/0/* (4)

acceptance: 0 errors in `bin/warm-app.sh check 15`, and the journeys that name its use cases pass (T-09, T-10).

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 16 | BUILD | `scripts/11-approval.scm` — UC-12 | ACT_Inspection_Approve, SUB_Inspection_CloseIfDone | 15 | `mendixcli-app-rules` rule 1 | not built |
claims:
  F002/useCases/6/* (18)
  F002/useCases/6/acceptanceCriteria/0 (guard: FoodSafety.ACT_Reason_Submit and FoodSafety.SUB_Inspection_CloseIfDone checks it on the fresh record under SUB_Lock, concurrent)
  F002/useCases/6/acceptanceCriteria/1
  F002/useCases/6/acceptanceCriteria/2
  F002/useCases/6/acceptanceCriteria/3
  F002/useCases/6/acceptanceCriteria/4 (guard: FoodSafety.ACT_Reason_Submit and FoodSafety.SUB_Inspection_CloseIfDone checks it on the fresh record under SUB_Lock, concurrent)
  F002/useCases/6/acceptanceCriteria/5
  F002/useCases/6/acceptanceCriteria/6 (guard: FoodSafety.ACT_Reason_Submit and FoodSafety.SUB_Inspection_CloseIfDone checks it on the fresh record under SUB_Lock, concurrent)
  F002/microflows/15/* (3)
  F002/microflows/16/* (3)
  F002/businessRules/9/* (4)
  F002/businessRules/10/* (4)
  F002/businessRules/11/* (4)
  F003/businessRules/0/* (4)

acceptance: 0 errors in `bin/warm-app.sh check 16`, and the journeys that name its use cases pass (T-12).

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 17 | HARNESS | `node bin/journeys-run.js` for UC 4, 5, 8 to 12, mock in each mode | inspection chain and laboratory failures | 16 | `journey-proof` | not built |

## Phase 4 — Enforcement

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 18 | BRIEF | Check the brief covers rows 19 to 22; extend it | module brief | 17 | `module-brief` | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 19 | BUILD | `scripts/12-actions.scm` — UC-14, UC-15, UC-16, UC-17 | ACT_Action_Report, ACT_Action_Verify, ACT_Extension_Grant, ACT_Extension_Request; Action_Detail, Action_Overview, Action_Report, Extension_New | 18 | none | not built |
claims:
  F003/useCases/1/* (13)
  F003/useCases/1/acceptanceCriteria/0
  F003/useCases/1/acceptanceCriteria/1
  F003/useCases/2/* (17)
  F003/useCases/2/acceptanceCriteria/0 (guard: FoodSafety.ACT_Action_Verify and FoodSafety.ACT_Reason_Submit checks it on the fresh record under SUB_Lock, concurrent)
  F003/useCases/2/acceptanceCriteria/1
  F003/useCases/2/acceptanceCriteria/2
  F003/useCases/3/* (12)
  F003/useCases/3/acceptanceCriteria/0 (guard: FoodSafety.ACT_Extension_Request checks it on the fresh record under SUB_Lock)
  F003/useCases/3/acceptanceCriteria/1
  F003/useCases/4/* (14)
  F003/useCases/4/acceptanceCriteria/0
  F003/useCases/4/acceptanceCriteria/1
  F003/useCases/4/acceptanceCriteria/2 (guard: FoodSafety.ACT_Extension_Grant and FoodSafety.ACT_Reason_Submit checks it on the fresh record under SUB_Lock, concurrent)
  F003/microflows/1/* (3)
  F003/microflows/2/* (3)
  F003/microflows/3/* (3)
  F003/microflows/4/* (3)
  F003/pages/2/* (4)
  F003/pages/3/* (4)
  F003/pages/4/* (4)
  F003/pages/5/* (4)
  F003/businessRules/1/* (4)
  F003/businessRules/2/* (4)
  F003/businessRules/3/* (4)

acceptance: 0 errors in `bin/warm-app.sh check 19`, and the journeys that name its use cases pass (T-14, T-15, T-16, T-17).

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 20 | BUILD | `scripts/13-penalties.scm` — UC-18, UC-19, UC-20 | ACT_Penalty_ApproveFirst, ACT_Penalty_ApproveSecond, ACT_Penalty_Create, ACT_Penalty_Propose, ACT_Penalty_Save, ACT_Penalty_Settle, SUB_Penalty_Calculate; Penalty_Detail, Penalty_Edit, Penalty_Overview, Penalty_Settle | 19 | none | not built |
claims:
  F003/useCases/5/* (20)
  F003/useCases/5/acceptanceCriteria/0
  F003/useCases/5/acceptanceCriteria/1 (guard: FoodSafety.ACT_Penalty_Propose and FoodSafety.SUB_Penalty_Calculate checks it on the fresh record under SUB_Lock, concurrent)
  F003/useCases/5/acceptanceCriteria/2 (guard: FoodSafety.ACT_Penalty_Propose and FoodSafety.SUB_Penalty_Calculate checks it on the fresh record under SUB_Lock, concurrent)
  F003/useCases/5/acceptanceCriteria/3
  F003/useCases/5/acceptanceCriteria/4 (guard: FoodSafety.ACT_Penalty_Propose and FoodSafety.SUB_Penalty_Calculate checks it on the fresh record under SUB_Lock, concurrent)
  F003/useCases/6/* (15)
  F003/useCases/6/acceptanceCriteria/0 (guard: FoodSafety.ACT_Penalty_ApproveSecond and FoodSafety.ACT_Reason_Submit checks it on the fresh record under SUB_Lock, concurrent)
  F003/useCases/6/acceptanceCriteria/1 (guard: FoodSafety.ACT_Penalty_ApproveSecond and FoodSafety.ACT_Reason_Submit checks it on the fresh record under SUB_Lock, concurrent)
  F003/useCases/6/acceptanceCriteria/2 (guard: FoodSafety.ACT_Penalty_ApproveSecond and FoodSafety.ACT_Reason_Submit checks it on the fresh record under SUB_Lock, concurrent)
  F003/useCases/7/* (12)
  F003/useCases/7/acceptanceCriteria/0 (guard: FoodSafety.ACT_Penalty_Settle checks it on the fresh record under SUB_Lock)
  F003/useCases/7/acceptanceCriteria/1
  F003/microflows/5/* (3)
  F003/microflows/6/* (3)
  F003/microflows/7/* (3)
  F003/microflows/8/* (3)
  F003/microflows/9/* (3)
  F003/microflows/10/* (3)
  F003/microflows/11/* (3)
  F003/pages/6/* (4)
  F003/pages/7/* (4)
  F003/pages/8/* (4)
  F003/pages/9/* (4)
  F003/businessRules/4/* (4)
  F003/businessRules/5/* (4)
  F003/businessRules/6/* (4)
  F003/businessRules/7/* (4)
  F003/businessRules/8/* (4)
  F003/businessInvariants/0/* (8)
  F003/businessInvariants/1/* (9)

acceptance: 0 errors in `bin/warm-app.sh check 20`, and the journeys that name its use cases pass (T-18, T-19, T-20).

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 21 | BUILD | `scripts/14-contact.scm` — UC-13 | DS_Contact_Establishments; Contact_Home, Contact_Inspection | 20 | `ui-loop` | not built |
claims:
  F003/useCases/0/* (14)
  F003/useCases/0/acceptanceCriteria/0 (guard: FoodSafety.DS_Contact_Establishments checks it on the fresh record under SUB_Lock)
  F003/useCases/0/acceptanceCriteria/1 (guard: FoodSafety.DS_Contact_Establishments checks it on the fresh record under SUB_Lock)
  F003/useCases/0/acceptanceCriteria/2
  F003/microflows/0/* (3)
  F003/pages/0/* (4)
  F003/pages/1/* (4)

acceptance: 0 errors in `bin/warm-app.sh check 21`, and the journeys that name its use cases pass (T-13).

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 22 | HARNESS | `node bin/journeys-run.js` for UC 13 to 20 | actions, extensions and penalties per role | 21 | `journey-proof` | not built |

## Phase 5 — Operations and close

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 23 | BRIEF | Check the brief covers rows 24 to 28; extend it | module brief | 22 | `module-brief` | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 24 | BUILD | `scripts/15-daily.scm` — UC-23 | ACT_Daily_Run, SE_Daily_Process, SUB_Daily_Process; Daily_Run | 23 | none | not built |
claims:
  F004/useCases/1/* (13)
  F004/useCases/1/acceptanceCriteria/0
  F004/useCases/1/acceptanceCriteria/1 (guard: FoodSafety.SUB_Daily_Process and FoodSafety.SE_Daily_Process checks it on the fresh record under SUB_Lock)
  F004/useCases/1/acceptanceCriteria/2 (guard: FoodSafety.SUB_Daily_Process and FoodSafety.SE_Daily_Process checks it on the fresh record under SUB_Lock)
  F004/useCases/1/acceptanceCriteria/3
  F004/microflows/1/* (3)
  F004/microflows/2/* (3)
  F004/microflows/3/* (3)
  F004/pages/1/* (4)
  F004/businessRules/0/* (4)
  F004/businessRules/1/* (4)
  F004/businessRules/2/* (4)
  F004/businessRules/3/* (4)
  F004/businessRules/4/* (4)
  F004/businessInvariants/0/* (9)

acceptance: 0 errors in `bin/warm-app.sh check 24`, and the journeys that name its use cases pass (T-23).

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 25 | BUILD | `scripts/16-dashboard-export.scm` — UC-01, UC-25 | ACT_Export_Csv, DS_Dashboard; Dashboard, Export_Csv | 24 | none | not built |
claims:
  F004/useCases/0/* (16)
  F004/useCases/0/acceptanceCriteria/0
  F004/useCases/0/acceptanceCriteria/1 (guard: FoodSafety.DS_Dashboard checks it on the fresh record under SUB_Lock)
  F004/useCases/0/acceptanceCriteria/2
  F004/useCases/0/acceptanceCriteria/3
  F004/useCases/2/* (13)
  F004/useCases/2/acceptanceCriteria/0
  F004/useCases/2/acceptanceCriteria/1
  F004/useCases/2/acceptanceCriteria/2
  F004/microflows/0/* (3)
  F004/microflows/4/* (3)
  F004/pages/0/* (4)
  F004/pages/2/* (4)
  F004/businessRules/5/* (4)
  F004/businessRules/6/* (4)
  F004/businessRules/7/* (4)

acceptance: 0 errors in `bin/warm-app.sh check 25`, and the journeys that name its use cases pass (T-01, T-25).

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 26 | BUILD | `scripts/17-start-run.scm` — shared foundation, app scaffold | home per role, `run/start.sh`, `run/stop.sh`, `RUN.md`; Start | 25 | `build-judge` (run contract), server `mendix-app-run` | not built |
claims:
  F001/pages/16/* (4)

acceptance: 0 errors in `bin/warm-app.sh check 26`, and the journeys that name its use cases pass.

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 27 | RUN | Copy `app/`, `bin/`, `run/`, `RUN.md`, the mock; `run/start.sh`, sign in, `run/stop.sh`, `run/start.sh --keep-data` | the run contract holds from a clean copy | 26 | none | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 28 | PROVE | `node tests/race/race.js` and `bash tests/restart.sh` | BR-51 with two sessions; data survives a restart | 27 | `mendixcli-app-rules` | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 29 | HARNESS | `bin/mendix-gate.sh build FoodSafety`, then LOOK + CONFIRM per `module-review.md`, lint, full `node bin/journeys-run.js --module FoodSafety` | no FAULT, `N of N pages reviewed`, N of N planned proofs ran | 28 | `module-review`, `testing-shape` | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 30 | HARNESS | `build-judge.md` § "The pre-judge gate" | its `pre-judge:` line in `STAGE6-CLOSE.md`, N of N each | 29 | `build-judge` | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 31 | HARNESS | the judge: fresh `judge-agent` on the release commit | verdict DEMO-READY | 30 | `build-judge` | not built |

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 32 | RUN | `gate-check.sh . 5` | every Stage 5 obligation discharged: 0 PENDING | 31 | none | not built |

## Role-to-access table

No role writes a stored entity: every change goes through an `ACT_` flow that takes the user from the session.

| Element | Type | Module role(s) | Access level |
|---|---|---|---|
| `District` | entity | all six | read |
| `Profile` | entity | Inspector, TeamLead, LegalOfficer, Auditor, Administrator | read FullName, RoleKind (own district for Inspector and TeamLead); Contact: own row only |
| `Establishment` | entity | Inspector, TeamLead: own district; LegalOfficer, Auditor, Administrator: all; Contact: linked | read |
| `ContactLink` | entity | TeamLead: own district; Administrator, Auditor: all; Contact: own | read |
| `Conflict` | entity | Inspector, TeamLead, LegalOfficer: own rows; Auditor, Administrator: all | read |
| `ChecklistVersion, ChecklistQuestion` | entity | all but Contact; Contact: ChecklistQuestion of visible answers | read |
| `Holiday, Settings` | entity | Administrator | read |
| `AuditLine` | entity | Auditor: all; Administrator: without inspections, samples, actions, requests, penalties | read |
| `AppState, LabEvent` | entity | none | none |
| `Inspection, Answer` | entity | Inspector, TeamLead: own district, no active conflict; LegalOfficer: no active conflict; Auditor: all; Contact: Approved and Closed of linked establishments, limited members | read |
| `Sample` | entity | Inspector, TeamLead: own district, no active conflict; LegalOfficer: no active conflict; Auditor: all | read |
| `LabLogLine` | entity | Administrator, Auditor: all; Inspector, TeamLead, LegalOfficer: of visible samples | read |
| `CorrectiveAction, ExtensionRequest` | entity | as Inspection; Contact: of linked establishments | read |
| `Penalty` | entity | TeamLead: own district; LegalOfficer: no active conflict; Auditor: all; Contact: Approved, Late, Settled of linked, limited members | read |
| `ExportFile` | entity | TeamLead, Auditor: own file | read |
| `Form objects (15)` | entity | the roles of their popup | create through the flow, write the input fields only |
| `ACT_Action_Report` | microflow | Contact | execute |
| `ACT_Action_Verify` | microflow | Inspector, TeamLead | execute |
| `ACT_Answer_SaveRemark` | microflow | Inspector | execute |
| `ACT_Answer_Set` | microflow | Inspector | execute |
| `ACT_Checklist_Activate` | microflow | Administrator | execute |
| `ACT_Checklist_NewDraft` | microflow | Administrator | execute |
| `ACT_Conflict_Declare` | microflow | Inspector, LegalOfficer, TeamLead | execute |
| `ACT_ContactLink_Delete` | microflow | Administrator | execute |
| `ACT_ContactLink_Save` | microflow | Administrator | execute |
| `ACT_Daily_Run` | microflow | Administrator | execute |
| `ACT_Establishment_Edit` | microflow | TeamLead | execute |
| `ACT_Establishment_New` | microflow | TeamLead | execute |
| `ACT_Establishment_Save` | microflow | TeamLead | execute |
| `ACT_Export_Csv` | microflow | Auditor, TeamLead | execute |
| `ACT_Extension_Grant` | microflow | TeamLead | execute |
| `ACT_Extension_Request` | microflow | Contact | execute |
| `ACT_Holiday_Delete` | microflow | Administrator | execute |
| `ACT_Holiday_Save` | microflow | Administrator | execute |
| `ACT_Inspection_Approve` | microflow | TeamLead | execute |
| `ACT_Inspection_Assign` | microflow | TeamLead | execute |
| `ACT_Inspection_Plan` | microflow | TeamLead | execute |
| `ACT_Inspection_PlanOpen` | microflow | TeamLead | execute |
| `ACT_Inspection_Reschedule` | microflow | TeamLead | execute |
| `ACT_Inspection_Start` | microflow | Inspector | execute |
| `ACT_Inspection_Submit` | microflow | Inspector | execute |
| `ACT_Lab_Synchronise` | microflow | Administrator, Inspector, TeamLead | execute |
| `ACT_Penalty_ApproveFirst` | microflow | LegalOfficer, TeamLead | execute |
| `ACT_Penalty_ApproveSecond` | microflow | LegalOfficer, TeamLead | execute |
| `ACT_Penalty_Create` | microflow | LegalOfficer | execute |
| `ACT_Penalty_Propose` | microflow | LegalOfficer | execute |
| `ACT_Penalty_Save` | microflow | LegalOfficer | execute |
| `ACT_Penalty_Settle` | microflow | LegalOfficer | execute |
| `ACT_Question_Delete` | microflow | Administrator | execute |
| `ACT_Question_Save` | microflow | Administrator | execute |
| `ACT_Reason_Submit` | microflow | Administrator, Inspector, LegalOfficer, TeamLead | execute |
| `ACT_Sample_HandIn` | microflow | Inspector | execute |
| `ACT_Sample_Save` | microflow | Inspector | execute |
| `ACT_Settings_Save` | microflow | Administrator | execute |
| `DS_AssignableInspectors` | microflow | TeamLead | execute |
| `DS_Contact_Establishments` | microflow | Contact | execute |
| `DS_Dashboard` | microflow | Auditor, TeamLead | execute |
| `SUB_*`, `SE_*`, `ASU_*` | microflow | none | called by the server only |
| `Action_Detail` | page | Inspector, TeamLead, LegalOfficer, Auditor, Contact | view |
| `Action_Overview` | page | Inspector, TeamLead, LegalOfficer, Auditor | view |
| `Action_Report` | page | Contact | view |
| `Admin_Home` | page | Administrator | view |
| `Audit_Overview` | page | Auditor, Administrator | view |
| `Checklist_Detail` | page | Administrator, Auditor | view |
| `Checklist_Overview` | page | Administrator, Auditor | view |
| `Conflict_New` | page | Inspector, LegalOfficer, TeamLead | view |
| `Conflict_Overview` | page | all but Contact | view |
| `ContactLink_New` | page | Administrator | view |
| `ContactLink_Overview` | page | Administrator | view |
| `Contact_Home` | page | Contact | view |
| `Contact_Inspection` | page | Contact | view |
| `Daily_Run` | page | Administrator | view |
| `Dashboard` | page | TeamLead, Auditor | view |
| `Establishment_Detail` | page | all but Contact | view |
| `Establishment_Edit` | page | TeamLead | view |
| `Establishment_Overview` | page | all but Contact | view |
| `Export_Csv` | page | Auditor, TeamLead | view |
| `Extension_New` | page | Contact | view |
| `Holiday_New` | page | Administrator | view |
| `Holiday_Overview` | page | Administrator | view |
| `Inspection_Detail` | page | Inspector, TeamLead, LegalOfficer, Auditor | view |
| `Inspection_Overview` | page | Inspector, TeamLead, LegalOfficer, Auditor | view |
| `Inspection_Plan` | page | TeamLead | view |
| `LabLog_Overview` | page | Administrator, Auditor | view |
| `Penalty_Detail` | page | TeamLead, LegalOfficer, Auditor | view |
| `Penalty_Edit` | page | LegalOfficer | view |
| `Penalty_Overview` | page | TeamLead, LegalOfficer, Auditor | view |
| `Penalty_Settle` | page | LegalOfficer | view |
| `Question_Edit` | page | Administrator | view |
| `Reason_Edit` | page | Administrator, Inspector, LegalOfficer, TeamLead | view |
| `Sample_Detail` | page | Inspector, TeamLead, LegalOfficer, Auditor | view |
| `Sample_Edit` | page | Inspector | view |
| `Settings_Edit` | page | Administrator | view |
| `Start` | page | Inspector, TeamLead, LegalOfficer | view |
| `Sync_Result` | page | Administrator, Inspector, TeamLead | view |

**Roll-up:** 6 of 6 user roles hold exactly one module role of the same name plus `System.User`; every page and flow above names its roles.

## Demo users

| Demo user | User role | Used for |
|---|---|---|
| `inspector.*` | Inspector | happy path of UC 6, 8 to 11, 15 |
| `lead.*` | TeamLead | UC 1, 2, 4, 5, 12, 17, 19 (second) |
| `legal.*` | LegalOfficer | UC 18 to 20 |
| `contact.*` | Contact | UC 13, 14, 16 |
| `auditor.*` | Auditor | UC 1, 24, 25 |
| `admin.*` | Administrator | UC 3, 7, 21 to 23 |

Names as in `sources/README.md`; the password comes from the variable `DEMO_PW` at the start, never from the model. MxAdmin is not used for tests.

## Navigation wiring

| Page | Module | Wire point | Prototype route |
|---|---|---|---|
| `Action_Detail` | FoodSafety | opened from its callers, see interaction-model.md | `#/action-detail` |
| `Action_Overview` | FoodSafety | menu | `#/action-overview` |
| `Action_Report` | FoodSafety | opened from its callers, see interaction-model.md | `#/action-report` |
| `Admin_Home` | FoodSafety | home of Administrator | `#/admin-home` |
| `Audit_Overview` | FoodSafety | menu | `#/audit-overview` |
| `Checklist_Detail` | FoodSafety | opened from its callers, see interaction-model.md | `#/checklist-detail` |
| `Checklist_Overview` | FoodSafety | menu | `#/checklist-overview` |
| `Conflict_New` | FoodSafety | opened from its callers, see interaction-model.md | `#/conflict-new` |
| `Conflict_Overview` | FoodSafety | menu | `#/conflict-overview` |
| `ContactLink_New` | FoodSafety | opened from its callers, see interaction-model.md | `#/contactlink-new` |
| `ContactLink_Overview` | FoodSafety | menu | `#/contactlink-overview` |
| `Contact_Home` | FoodSafety | home of Contact | `#/contact-home` |
| `Contact_Inspection` | FoodSafety | opened from its callers, see interaction-model.md | `#/contact-inspection` |
| `Daily_Run` | FoodSafety | link of Admin_Home | `#/daily-run` |
| `Dashboard` | FoodSafety | menu; home of Auditor | `#/dashboard` |
| `Establishment_Detail` | FoodSafety | opened from its callers, see interaction-model.md | `#/establishment-detail` |
| `Establishment_Edit` | FoodSafety | opened from its callers, see interaction-model.md | `#/establishment-edit` |
| `Establishment_Overview` | FoodSafety | menu | `#/establishment-overview` |
| `Export_Csv` | FoodSafety | opened from its callers, see interaction-model.md | `#/export-csv` |
| `Extension_New` | FoodSafety | opened from its callers, see interaction-model.md | `#/extension-new` |
| `Holiday_New` | FoodSafety | opened from its callers, see interaction-model.md | `#/holiday-new` |
| `Holiday_Overview` | FoodSafety | link of Admin_Home | `#/holiday-overview` |
| `Inspection_Detail` | FoodSafety | opened from its callers, see interaction-model.md | `#/inspection-detail` |
| `Inspection_Overview` | FoodSafety | menu | `#/inspection-overview` |
| `Inspection_Plan` | FoodSafety | opened from its callers, see interaction-model.md | `#/inspection-plan` |
| `LabLog_Overview` | FoodSafety | menu | `#/lablog-overview` |
| `Penalty_Detail` | FoodSafety | opened from its callers, see interaction-model.md | `#/penalty-detail` |
| `Penalty_Edit` | FoodSafety | opened from its callers, see interaction-model.md | `#/penalty-edit` |
| `Penalty_Overview` | FoodSafety | menu | `#/penalty-overview` |
| `Penalty_Settle` | FoodSafety | opened from its callers, see interaction-model.md | `#/penalty-settle` |
| `Question_Edit` | FoodSafety | opened from its callers, see interaction-model.md | `#/question-edit` |
| `Reason_Edit` | FoodSafety | opened from its callers, see interaction-model.md | `#/reason-edit` |
| `Sample_Detail` | FoodSafety | opened from its callers, see interaction-model.md | `#/sample-detail` |
| `Sample_Edit` | FoodSafety | opened from its callers, see interaction-model.md | `#/sample-edit` |
| `Settings_Edit` | FoodSafety | link of Admin_Home | `#/settings-edit` |
| `Start` | FoodSafety | home of Inspector, TeamLead, LegalOfficer | `#/start` |
| `Sync_Result` | FoodSafety | opened from its callers, see interaction-model.md | `#/sync-result` |

## Confirmed and assumed decisions, where they land

| Decision | Row |
|---|---|
| Scope: the whole specification in one app | rows 2 to 26 |
| Dependency: LabLink as supplied mock | 15 |
| One module FoodSafety | 2 |
| Nothing from the Marketplace, few Java actions | 3 |
| Six user roles, no anonymous access, rules on the entity | 2 |
| Volumes: indexes and paging | 2, and every overview page |
| LabLink over HTTP at the base URL of the settings | 15 |
| Calm enterprise design, own tokens | 3 |
| Top bar with one menu per role | 3 |
| One lock row for all changes | 3 |
| Sample busy while a call runs | 15 |
| Popup forms on form objects | 7 |

## Definition of done per module

FoodSafety: 88 of 88 acceptance criteria named by a test, every planned proof green on one commit, `N of N pages reviewed` at 390 and 1280 without a P1, race proof 3 of 3 rounds, restart proof, run contract proven from a clean copy.
