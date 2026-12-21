# Build plan — SampleAppA (Mendix 11.17, Mendix CLI 0.0.7-beta, Scheme over MCP)

Inputs: BRDs `analysis/sampleappa/knowledge-base/brd/F001..F009`, `architecture/blueprint.md`, `architecture/fit-gap.md`,
`design/interaction-model.md`, `design/wireframes/*.html`. Loop: `skills/mendixcli-build-loop.md` (one row: PACK → WRITE
`scripts/<row>.scm` → DRY `read` → APPLY → `(save!)` alone → `bin/mendix-gate.sh check <row>` → METRICS line).
Granularity: one BUILD row per use-case cluster of one module layer (domain / microflows / pages), grants in the same
script as the element they protect. Pipeline mode: high-speed (LOOK and journeys at module close).

## Pending decisions

None open: every Stage 0–3 question was answered ASSUMED by auto-mode (PROJECT.md, Decisions) and is listed for the
user's review before release. Acceptance criteria per module = the BRD use cases' `acceptanceCriteria` + `mendix check`
0 errors + `bin/mendix-gate.sh build <Module>` PASS + the module's journeys PASS. Environment: local dev only (HSQLDB,
`(start-app! 'keep-data)`); DTAP/deployment target: none in this run (Stage 7 writes the cutover plan only).

## Rows

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 00 | BUILD | `scripts/00-scaffold.scm` (+ `init-project.sh --blank SampleAppA`) | app SampleAppA 11.17; modules Core, Packing, OperatorCheck, Approval, Maintenance, Dashboard; security Production; user roles Operator, Supervisor; anonymous off; navigation shell (sidebar menu); theme tokens `theme/web/custom-variables.scss` + `main.scss` from design/ds.css; login.html Thai | — | mendixcli-build-loop.md, mendixcli-idioms.md, mendixcli-gotchas.md, security-is-not-a-later-script.md | not built |
| 01 | BRIEF | check/create `architecture/modules/Core/module-brief.md` | Core brief | 00 | module-brief.md | not built |
| 02 | BUILD | `scripts/02-core-domain.scm` | enums ENUM_Shift, ENUM_Line, ENUM_Position; entities Employee (⊂ Administration.Account), Sku, Silo, LineShiftTarget, AuditEvent, RegistrationRequest (np), StaffChangeRequest (np), HomeSummary (np); module roles Core.Operator/Supervisor/Anonymous with entity grants | 01 | security-is-not-a-later-script.md, mendixcli-idioms.md | not built |
| 03 | BUILD | `scripts/03-core-microflows.scm` | SUB_Factory_Today, SUB_Audit_Write, ASU_Core_Seed (SKUs, silos, targets, demo employees), ACT_Register_Submit, ACT_Employee_StartChange, ACT_Employee_ApplyChange (self + last-supervisor guards), ACT_Sku_Save, ACT_Sku_Delete, ACT_Target_Save, DS_HomeSummary_Get; execute grants | 02 | microflow-preflight.md, learned-popup-feedback-pattern.md | not built |
| 04 | BUILD | `scripts/04-core-pages.scm` | pages Home, Register (anonymous), Staff_Overview, Staff_Edit, Sku_Overview, Target_Overview, Audit_Overview; view grants; menu items; role home pages | 03 | ui-preflight-pages.md, design-spacing.md | not built |
| 05 | PROVE | walking skeleton: `bin/mendix-gate.sh all skeleton`, `(start-app! 'keep-data)`, curl `dist/pages/Core.Home.js`, journey login as Operator → Home, screenshot | `docs/skeleton-proof.md` (N of N steps) | 04 | walking-skeleton.md | not built |
| 06 | HARNESS | `bin/mendix-gate.sh build Core`, then LOOK + CONFIRM per module-review.md | Core closed: build PASS, `N of N pages reviewed` | 05 | module-review.md | not built |
| 07 | BRIEF | check/create `architecture/modules/Packing/module-brief.md` | Packing brief | 06 | module-brief.md | not built |
| 08 | BUILD | `scripts/08-packing-domain.scm` | enums ENUM_PackingStatus, ENUM_MachineType, ENUM_ProductStatus, ENUM_PackageType, ENUM_BagSize, ENUM_Decision; entities PackingLog, PackItem, CleaningCheck, PackingLogRevision; owner-only XPath grants | 07 | security-is-not-a-later-script.md | not built |
| 09 | BUILD | `scripts/09-packing-microflows.scm` | ACT_PackingLog_New, ACT_PackItem_New, ACT_PackItem_Save, ACT_PackItem_Remove, SUB_PackItem_Recalculate, SUB_PackingLog_Recalculate, VAL_PackingLog_Confirm, SUB_PackingLog_CanEdit, SUB_PackingLog_DocumentNo, SUB_PackingLog_WriteRevision, ACT_PackingLog_SaveDraft, ACT_PackingLog_Confirm, ACT_PackingLog_DeleteDraft, ACT_PackingLog_Edit, DS_PackingLog_History | 08 | microflow-preflight.md, learned-popup-feedback-pattern.md | not built |
| 10 | BUILD | `scripts/10-packing-pages.scm` | pages PackingLog_Edit, PackItem_Edit, PackingLog_Detail (print), PackingLog_History (Data grid 2 + Export_To_Excel); menu items | 09 | ui-preflight-pages.md, design-spacing.md | not built |
| 11 | RUN | `tests/packing.spec.js` journeys T-01..T-06 as Operator A, Operator B, Supervisor | draft/confirm/owner rules/same-day edit/revision | 10 | journey-proof.md, unhappy-path-testing.md | not built |
| 12 | HARNESS | `bin/mendix-gate.sh build Packing`, then LOOK + CONFIRM per module-review.md | Packing closed | 11 | module-review.md | not built |
| 13 | BRIEF | check/create `architecture/modules/OperatorCheck/module-brief.md` | OperatorCheck brief | 12 | module-brief.md | not built |
| 14 | BUILD | `scripts/14-check-domain.scm` + generated `scripts/14b-check-seed.scm` (from assets/operator-check/data/*.json) | enums ENUM_CheckStatus, ENUM_CheckResult, ENUM_InputKind, ENUM_CheckPart; entities CheckSheet, CheckEntry, ChecklistItem; grants; ASU_OperatorCheck_Seed (421 checklist rows) | 13 | security-is-not-a-later-script.md, fixture-seeding.md | not built |
| 15 | BUILD | `scripts/15-check-microflows.scm` | ACT_CheckSheet_New, ACT_CheckSheet_SaveDraft, ACT_CheckSheet_Submit (one submitted per date+line+shift), ACT_CheckSheet_DeleteDraft, ACT_CheckSheet_Edit, SUB_CheckSheet_Progress, SUB_Shift_IsOpen | 14 | microflow-preflight.md | not built |
| 16 | BUILD | `scripts/16-check-pages.scm` | pages CheckSheet_Edit, CheckSheet_Detail, CheckSheet_History; menu items | 15 | ui-preflight-pages.md | not built |
| 17 | RUN | `tests/check.spec.js` journeys T-07..T-10 | draft/submit/duplicate refused | 16 | journey-proof.md, unhappy-path-testing.md | not built |
| 18 | HARNESS | `bin/mendix-gate.sh build OperatorCheck`, then LOOK + CONFIRM per module-review.md | OperatorCheck closed | 17 | module-review.md | not built |
| 19 | HARNESS | process-coherence-pass.md over Core, Packing, OperatorCheck | cross-module chains | 18 | process-coherence-pass.md | not built |
| 20 | BRIEF | check/create `architecture/modules/Approval/module-brief.md` | Approval brief | 19 | module-brief.md | not built |
| 21 | BUILD | `scripts/21-approval.scm` | ApprovalEvent (append-only grants), RejectRequest (np); ACT_PackingLog_Approve, ACT_CheckSheet_Approve, ACT_PackingLog_StartReject, ACT_CheckSheet_StartReject, ACT_RejectRequest_Confirm, SUB_ApprovalEvent_Create | 20 | security-is-not-a-later-script.md, microflow-preflight.md | not built |
| 22 | BUILD | `scripts/22-approval-pages.scm` | pages Approval_Inbox (two grids, tabs with counts), Approval_Reject; approval history panel on the two detail pages; Supervisor home | 21 | ui-preflight-pages.md | not built |
| 23 | RUN | `tests/approval.spec.js` journeys T-11..T-13 | approve, reject with reason ≥5, operator refused | 22 | journey-proof.md | not built |
| 24 | HARNESS | `bin/mendix-gate.sh build Approval`, then LOOK + CONFIRM per module-review.md | Approval closed | 23 | module-review.md | not built |
| 25 | BRIEF | check/create `architecture/modules/Maintenance/module-brief.md` | Maintenance brief | 24 | module-brief.md | not built |
| 26 | BUILD | `scripts/26-maintenance.scm` | enums; MaintenanceReport, MaintenanceUpdate; DS_MaintenanceReport_New, ACT_MaintenanceReport_Create, ACT_MaintenanceReport_Update (completed rule, downtime), SUB_MaintenanceUpdate_Add | 25 | security-is-not-a-later-script.md | not built |
| 27 | BUILD | `scripts/27-maintenance-pages.scm` | pages Maintenance_Overview, Maintenance_Update; menu | 26 | ui-preflight-pages.md | not built |
| 28 | RUN | `tests/maintenance.spec.js` journeys T-14..T-15 | report, supervisor completes | 27 | journey-proof.md | not built |
| 29 | HARNESS | `bin/mendix-gate.sh build Maintenance`, then LOOK + CONFIRM per module-review.md | Maintenance closed | 28 | module-review.md | not built |
| 30 | BRIEF | check/create `architecture/modules/Dashboard/module-brief.md` | Dashboard brief | 29 | module-brief.md | not built |
| 31 | BUILD | `scripts/31-dashboard.scm` | DashboardFilter, DashboardSummary, LineTotal, DailyTotal (np); DS_Dashboard_Get; page Dashboard; Home summary wired | 30 | microflow-preflight.md, ui-preflight-pages.md | not built |
| 32 | RUN | `tests/dashboard.spec.js` journey T-16 | totals match seeded logs | 31 | journey-proof.md | not built |
| 33 | HARNESS | `bin/mendix-gate.sh build Dashboard`, then LOOK + CONFIRM per module-review.md | Dashboard closed | 32 | module-review.md | not built |
| 34 | HARNESS | process-coherence-pass.md over Approval, Maintenance, Dashboard | cross-module chains | 33 | process-coherence-pass.md | not built |
| 35 | RUN | `gate-check.sh <project> 5` | every Stage 5 obligation discharged or waived: 0 PENDING | 34 | conversion-runbook.md | not built |

## Role-to-access (roll-up; per element in each module brief)

| Element | Operator | Supervisor | Anonymous |
|---|---|---|---|
| Core.Employee | read own (FullName, EmployeeCode) | read all, write Active/Position via ACT_Employee_ApplyChange | — |
| Core.RegistrationRequest (np) | — | — | create/read/write |
| Core.Sku, Core.Silo | read | read, create, write, delete | — |
| Core.LineShiftTarget | read | read, write | — |
| Core.AuditEvent | — (written by microflows) | read | — |
| Packing.PackingLog / PackItem / CleaningCheck | read `[Status='confirmed' or owner = me]`, create, write own drafts | read all, create, write own | — |
| Packing.PackingLogRevision | read of readable logs | read | — |
| OperatorCheck.CheckSheet / CheckEntry | read `[Status='submitted' or owner = me]`, create, write own drafts | read all, create, write own | — |
| OperatorCheck.ChecklistItem | read | read | — |
| Approval.ApprovalEvent | read | read, create (no write, no delete) | — |
| Maintenance.MaintenanceReport | read, create | read, create, write | — |
| Maintenance.MaintenanceUpdate | read | read, create | — |
| Pages Approval_*, Staff_*, Sku_*, Target_*, Audit_* | no | yes | — |
| Page Register | — | — | yes |
| All other pages | yes | yes | — |

## Demo users

`demo_operator` (Operator), `demo_operator2` (Operator), `demo_supervisor` (Supervisor) — created by `00-scaffold.scm`
with `add-demo-user!`; passwords (≥ 12 chars) live only in the project secrets route, never in this file. Seeded
`Core.Employee` rows link to them by user name in `ASU_Core_Seed`.

## Navigation wiring

| Menu item (Thai, verbatim) | Target | Roles | Prototype route |
|---|---|---|---|
| หน้าหลัก | Core.Home | Operator, Supervisor | #/home |
| Dashboard | Dashboard.Dashboard | Operator, Supervisor | #/dashboard |
| บันทึกรายการบรรจุ | microflow Packing.ACT_PackingLog_New → PackingLog_Edit | Operator, Supervisor | #/packing-log-edit |
| แจ้งงานซ่อมเครื่องจักร | Maintenance.Maintenance_Overview | Operator, Supervisor | #/maintenance-overview |
| Check Sheet | microflow OperatorCheck.ACT_CheckSheet_New → CheckSheet_Edit | Operator, Supervisor | #/check-sheet-edit |
| ประวัติ Check Sheet | OperatorCheck.CheckSheet_History | Operator, Supervisor | #/check-sheet-history |
| ประวัติการบรรจุ | Packing.PackingLog_History | Operator, Supervisor | #/packing-log-history |
| อนุมัติเอกสาร | Approval.Approval_Inbox | Supervisor | #/approval-inbox |
| เป้าหมายต่อกะ | Core.Target_Overview | Supervisor | #/target-overview |
| จัดการ Type SKU | Core.Sku_Overview | Supervisor | #/sku-overview |
| จัดการตำแหน่ง | Core.Staff_Overview | Supervisor | #/staff-overview |
| บันทึกตรวจสอบ | Core.Audit_Overview | Supervisor | #/audit-overview |
