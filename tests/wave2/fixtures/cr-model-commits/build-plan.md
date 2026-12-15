# Build plan — PurchaseRequests

Dependency-ordered; grants co-located with the element they protect. One custom module (Purchasing), so the module brief
is `architecture/modules/Purchasing/module-brief.md` and there are no coherence rows (owed from two modules up).
Granularity: 12 use cases, 7 BUILD rows (0.58 rows per use case, inside 0.5–1.5). Marketplace imports: none (fit-gap).

## Pending decisions

None open. Every Stage 0–3 decision is recorded in PROJECT.md (ASSUMED, auto-mode) and maps to a row below:
scope/goal → rows 02–08; pipeline N/A → no extraction row; native workflow → row 05; role model → rows 02–03;
volumes (indexes, paging) → rows 02, 07; branding Atlas → row 00/07; EmployeeProfile → rows 02, 08; finance threshold → row 05;
reject terminal → row 05; received by requester or Finance → row 06; no Marketplace → row 00.

## Environment

DTAP: local dev only (HSQLDB, `mendix run-app` / `start-app!`); release = portable package from `bin/mendix-gate.sh build release`.
Acceptance per module: Purchasing is done when journeys T-* pass on the final build, MxBuild 0 errors, LOOK N of N pages,
role matrix matches the access table, and the Stage 6 proofs (journey-proof, unhappy pass, security) hold.

## Workflow constructs (workflow-structure-rules.md §11)

| Construct (from the diagram) | §11 status | Where it gets built |
|---|---|---|
| user task ManagerApproval + outcomes Approve/Reject + microflow targeting | scriptable (create-workflow!, user-task, microflow-users) | row 05 |
| decision on TotalAmount > 5000 (Boolean) | scriptable (decision, #t/#f outcomes) | row 05 |
| user task FinanceApproval + microflow targeting | scriptable | row 05 |
| end events (approved, rejected ×2) | scriptable | row 05 |

4 constructs in the diagram, 4 rows above.

## Rows

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 00 | BUILD | scripts/00-scaffold.scm | Project frame: security production (CheckEverything), MyFirstModule removed, module Purchasing created, DemoMode constant, Atlas_Default layout, Responsive nav profile cleared, time zone | — | skills/mendixcli-idioms.md, skills/security-is-not-a-later-script.md | not built |
| 01 | BRIEF | architecture/modules/Purchasing/module-brief.md | check the brief exists and covers rows 02–08 | 00 | skills/module-brief.md | built |
| 02 | BUILD | scripts/02-domain.scm | Enums RequestStatus/ApprovalStep/DecisionOutcome; entities PurchaseRequest (hasOwner), LineItem, Supplier, ApprovalDecision, EmployeeProfile, RequestCounter, DashboardStats, DecisionInput; associations; indexes; module roles Requester/Manager/Finance/Admin; user roles; entity access co-located | 01 | skills/security-is-not-a-later-script.md, skills/mendixcli-gotchas.md | not built |
| 03 | PROVE | (role-matrix 'Purchasing) + (access-view 'Purchasing) + bin/mendix-gate.sh build 03 | grants match the brief's access table; MxBuild 0 errors (XPath access rules) | 02 | skills/security-is-not-a-later-script.md | not built |
| 04 | BUILD | scripts/04-capture.scm | ACT_PurchaseRequest_New/SaveDraft/Submit/Delete, VAL_PurchaseRequest_Submit, SUB_PurchaseRequest_RecalcTotal, ACT_LineItem_New/Delete; page PurchaseRequest_NewEdit (+ LineItem popup); allow-microflow/allow-page grants | 03 | skills/microflow-preflight.md, skills/ui-preflight-pages.md, skills/mendixcli-app-rules.md | not built |
| 05 | BUILD | scripts/05-workflow.scm | WF_PurchaseRequestApproval (ManagerApproval → decision TotalAmount > 5000 → FinanceApproval), WF_TargetLineManager, WF_TargetFinance, ACT_Task_Approve/Reject, Approval_TaskPage, MyApprovals; Submit calls the workflow | 04 | skills/workflow-structure-rules.md, server skill mendix-workflows, skills/mendixcli-app-rules.md | not built |
| 06 | BUILD | scripts/06-followup.scm | ACT_PurchaseRequest_MarkOrdered/MarkReceived; PurchaseRequest_View (lines, history, actions) + PurchaseRequest_MarkOrdered popup | 05 | skills/mendixcli-app-rules.md, skills/ui-preflight-pages.md | not built |
| 07 | BUILD | scripts/07-overview.scm | PurchaseRequest_Overview (Data Grid 2, filters, role-scoped XPath), Dashboard (DS_DashboardStats tiles, recent list), navigation + home pages per role | 06 | skills/ui-preflight-pages.md, skills/design-spacing.md | not built |
| 08 | BUILD | scripts/08-admin-seed.scm | Supplier_Overview/NewEdit + ACT_Supplier_Save; EmployeeProfile_Overview/NewEdit + ACT_EmployeeProfile_Save; ASU_Purchasing_Startup seed behind DemoMode; demo users (DEMO_PW, removed before commit) | 02 | skills/fixture-seeding.md, skills/learned-constants-and-secrets.md | not built |
| 09 | RUN | (start-app! 'keep-data); walk J1→J6 as requester, manager, finance | happy path end to end in the UI | 04,05,06,07,08 | none | not built |
| 10 | HARNESS | tests/e2e journeys T-01..T-n from docs/progress/TEST-PLAN.md (tests/lib.js) | every journey PASS in tests/results.jsonl | 09 | skills/journey-proof.md, skills/testing-shape.md | not built |
| 11 | HARNESS | bin/mendix-gate.sh build Purchasing, then LOOK + CONFIRM per module-review.md (review-agent) | module summary no FAULT; review states N of N pages reviewed | 10 | skills/module-review.md, skills/ui-loop.md | not built |
| CR-01 | BUILD | scripts/CR-01-cost-centre.scm | PurchaseRequest.CostCentre + submit rule (> 5,000) + form/view/task fields + member access; re-tests T-01, T-04, T-09 (new), U-12 | 04 | skills/change-intake.md, skills/mendixcli-idioms.md | built, gate check PASS |
| CR-02 | BUILD | scripts/CR-02-cfo-approval.scm | CFO role + third workflow step above 25,000 + targeting (SoD) + approve/reject step logic + access + demo user; re-tests T-02, T-04, T-10 (new), U-12, U-07 (wrong role) | 05 | skills/change-intake.md, skills/mendixcli-idioms.md, mendix-workflows changing.md | built, gate check PASS |
| CR-03 | BUILD | scripts/CR-03-team-requests.scm | PurchaseRequest_TeamOverview page + menu + access; re-tests T-07 (scope), T-11 (new), U-15 (wrong role) | 07 | skills/change-intake.md, skills/mendixcli-idioms.md | built, gate check PASS |
| 12 | RUN | /home/user/ham-toolkit/bin/gate-check.sh <project> 5 | every Stage 5 obligation discharged or waived: 0 PENDING | 11 | none | not built |

## Claims per row

### Row 02

claims:
  F001/actors/0
  F001/actors/1
  F001/actors/2
  F001/domainEntities/0/* (71)
  F001/domainEntities/1/* (25)
  F002/actors/0
  F002/actors/1
  F002/domainEntities/0/* (35)
  F003/actors/0
  F003/actors/1
  F004/actors/0
  F004/actors/1
  F004/actors/2
  F004/actors/3
  F005/actors/0
  F005/actors/1
  F005/domainEntities/0/* (19)
  F005/domainEntities/1/* (13)

### Row 04

claims:
  F001/useCases/0/* (14)
  F001/useCases/1/* (13)
  F001/useCases/2/* (12)
  F001/microflows/0/* (5)
  F001/microflows/1/* (7)
  F001/microflows/2/* (4)
  F001/microflows/3/* (4)
  F001/microflows/4/* (3)
  F001/microflows/5/* (3)
  F001/pages/0/* (8)
  F001/businessRules/0/* (2)
  F001/businessRules/1/* (2)
  F001/businessRules/2/* (2)

### Row 05

claims:
  F002/useCases/0/* (13)
  F002/useCases/1/* (11)
  F002/useCases/2/* (14)
  F002/microflows/0/* (4)
  F002/microflows/1/* (3)
  F002/microflows/2/* (3)
  F002/pages/0/* (4)
  F002/pages/1/* (3)
  F002/businessRules/0/* (2)
  F002/businessRules/1/* (2)
  F002/businessRules/2/* (2)
  F002/businessRules/3/* (2)

### Row 06

claims:
  F003/useCases/0/* (14)
  F003/useCases/1/* (12)
  F003/microflows/0/* (4)
  F003/microflows/1/* (3)
  F003/pages/0/* (4)
  F003/pages/1/* (4)
  F003/businessRules/0/* (2)
  F003/businessRules/1/* (2)

### Row 07

claims:
  F004/useCases/0/* (14)
  F004/useCases/1/* (13)
  F004/microflows/0/* (3)
  F004/pages/0/* (3)
  F004/pages/1/* (3)
  F004/businessRules/0/* (2)

### Row 08

claims:
  F005/useCases/0/* (14)
  F005/useCases/1/* (13)
  F005/microflows/0/* (3)
  F005/microflows/1/* (3)
  F005/pages/0/* (3)
  F005/pages/1/* (3)
  F005/businessRules/0/* (2)


## Role-to-access (roll-up; detail in the module brief's access table)

| Element | Requester | Manager | Finance | Admin |
|---|---|---|---|---|
| PurchaseRequest (own) | R/W form fields while Draft, delete Draft | same (own) | same (own) | R |
| PurchaseRequest (others) | — | R (team) | R (all) | R (all) |
| LineItem | as parent | as parent | as parent | R |
| ApprovalDecision | R (own requests) | R (team) | R | R |
| Supplier | R (active) | R | R/W | R/W |
| EmployeeProfile | R (own) | R | R | R/W |
| ACT_PurchaseRequest_* capture flows | X | X | X | — |
| ACT_Task_Approve/Reject | — | X | X | — |
| ACT_PurchaseRequest_MarkOrdered | — | — | X | — |
| ACT_PurchaseRequest_MarkReceived | X (own) | X (own) | X | — |
| ACT_Supplier_Save | — | — | X | X |
| ACT_EmployeeProfile_Save | — | — | — | X |
| Pages Dashboard, Overview, NewEdit, View | X | X | X | Overview, View, Dashboard |
| MyApprovals, Approval_TaskPage | — | X | X | — |
| Supplier pages | — | — | X | X |
| EmployeeProfile pages | — | — | — | X |

## Demo users (row 08; passwords from $DEMO_PW, never committed)

| User | User role | Line manager |
|---|---|---|
| demo_requester | Requester | demo_manager |
| demo_manager | Manager | demo_finance (so a manager's own request has an approver) |
| demo_finance | Finance | demo_manager |
| demo_finance2 | Finance | demo_manager (second Finance user: R-09 needs someone else to take Finance tasks on Finance's own requests) |
| demo_admin | Administrator | — |

## Navigation

| Item | Page | Roles |
|---|---|---|
| Home | Dashboard | all |
| Requests | PurchaseRequest_Overview | all |
| New request | ACT_PurchaseRequest_New | Requester, Manager, Finance |
| My approvals | MyApprovals | Manager, Finance |
| Suppliers | Supplier_Overview | Finance, Admin |
| Line managers | EmployeeProfile_Overview | Admin |
| Users | Administration.Account_Overview | Admin |
