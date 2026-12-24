# Module: Inspections

**Layer:** Domain+Logic
**Responsibility:** the inspection from planning to closing, with its samples, actions and extensions.

## Entities

ChecklistVersion, Question, Inspection, Answer, Sample, LabLogLine, LabEvent, CorrectiveAction, ExtensionRequest, Penalty

## Key microflows

ACT_Plan_Save, ACT_Inspection_Start, ACT_Answer_Set, ACT_Inspection_Submit, ACT_Inspection_Approve, SUB_CloseIfDone, ACT_Sample_HandIn, SUB_Sync, ACT_Action_Verify, ACT_Extension_Send, ACT_Reason_Confirm

## Pages / snippets

Inspection_Overview, Inspection_Plan, Inspection_View, Reason_Popup, Checklist_Overview, Checklist_View, Question_Edit, Sample_Edit, Sample_View, LabLog_Overview, MyEstablishments, Action_Overview, Action_View, Extension_Ask

## Security

Six module roles: Inspector, Lead, Legal, Contact, Auditor, Admin. Rules per entity: `architecture/blueprint.md`, "Roles and access".

## Dependencies

Core
