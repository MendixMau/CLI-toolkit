# Module: Enforcement

**Layer:** Domain+Logic, UI
**Responsibility:** penalties, daily processing, oversight, the start page and the demo data.

## Entities

PenaltyForm, DashboardView, DailyRun, ExportFile

## Key microflows

ACT_Penalty_Create, SUB_Penalty_Calculate, ACT_Penalty_Approve, ACT_Penalty_Settle, SUB_Daily, DS_Dashboard, ACT_Export, ASU_Start

## Pages / snippets

Home, Dashboard, DailyProcessing, Penalty_Overview, Penalty_View, Penalty_Edit, Penalty_Settle

## Security

Six module roles: Inspector, Lead, Legal, Contact, Auditor, Admin. Rules per entity: `architecture/blueprint.md`, "Roles and access".

## Dependencies

Core, Inspections
