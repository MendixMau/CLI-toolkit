# Trace: where each requirement lives

| Requirement | Screens and microflows | Test step ids | Commit | Status |
|---|---|---|---|---|
| UC-01 See the dashboard | `Dashboard`; `Oversight.SUB_Dashboard_Fill` | T-18 | `259e69c` | done |
| UC-02 Add and change establishments | `Establishment_Overview`, `Establishment_Detail`, `Establishment_Edit`; `Core.SUB_Establishment_Save` | T-01 | `259e69c` | done |
| UC-03 Link business contacts | `Establishment_Detail`, `ContactLink_Add`; `Core.SUB_ContactLink_Save` | T-02 | `aaf92b7` | done |
| UC-04 Plan an inspection and assign an inspector | `Inspection_Overview`, `Inspection_Plan`; `Inspections.SUB_Inspection_Plan` | T-07 | `259e69c` | done |
| UC-05 Reschedule, reassign or cancel an inspection | `Inspection_Detail`, `Inspection_Reschedule`, `Inspection_Assign`, `Reason_Dialog`; `Inspections.SUB_Inspection_Reschedule, SUB_Inspection_Assign, SUB_Inspection_Cancel` | T-08 | `34bdef6` | done |
| UC-06 Declare a conflict of interest | `Conflict_Overview`, `Conflict_Declare`; `Inspections.SUB_Conflict_Declare` | T-03 | `259e69c` | done |
| UC-07 End a conflict of interest | `Conflict_Overview`, `Reason_Dialog`; `Inspections.SUB_Conflict_End` | T-03 | `259e69c` | done |
| UC-08 Start an inspection and answer the checklist | `Home_Inspector`, `Inspection_Detail`; `Inspections.SUB_Inspection_Start, ACT_Answer_Set` | T-09 | `34bdef6` | done |
| UC-09 Take a sample and hand it in | `Inspection_Detail`, `Sample_Edit`, `Sample_Detail`; `Inspections.SUB_Sample_Save, SUB_Sample_Claim, SUB_Sample_Attempt` | T-11 | `34bdef6` | done |
| UC-10 Synchronise with the laboratory and handle failed or rejected samples | `LabLog_Overview`, `Sample_Detail`; `Inspections.SUB_Lab_Synchronise, SUB_Lab_ProcessEvent` | T-12 | `34bdef6` | done |
| UC-11 Submit an inspection | `Inspection_Detail`; `Inspections.SUB_Inspection_Submit` | T-09 | `34bdef6` | done |
| UC-12 Approve or return an inspection | `Inspection_Detail`, `Reason_Dialog`; `Inspections.SUB_Inspection_Approve, SUB_Inspection_Return` | T-10 | `34bdef6` | done |
| UC-13 See the own establishments, results and penalties | `MyEstablishments`, `Inspection_Result`, `Penalty_Contact`; `entity access of the contact role` | T-19 | `259e69c` | done |
| UC-14 Report a corrective action as done | `MyEstablishments`, `Action_Contact`, `Reason_Dialog`; `Inspections.SUB_Action_Report` | T-13 | `259e69c` | done |
| UC-15 Verify or reject a reported action | `Action_Overview`, `Action_Detail`, `Reason_Dialog`; `Inspections.SUB_Action_Verify, SUB_Action_Reject` | T-13 | `34bdef6` | done |
| UC-16 Ask for an extension | `Action_Contact`, `Extension_Request`; `Inspections.SUB_Extension_Request` | T-14 | `259e69c` | done |
| UC-17 Decide on an extension | `Action_Detail`, `Reason_Dialog`; `Inspections.SUB_Extension_Grant, SUB_Extension_Refuse` | T-14 | `34bdef6` | done |
| UC-18 Create and propose a penalty | `Inspection_Detail`, `Penalty_Detail`, `Penalty_Edit`; `Inspections.SUB_Penalty_Create, SUB_Penalty_Propose` | T-15 | `34bdef6` | done |
| UC-19 Approve or return a penalty | `Penalty_Overview`, `Penalty_Detail`, `Reason_Dialog`; `Inspections.SUB_Penalty_Approve, SUB_Penalty_Return` | T-15 | `34bdef6` | done |
| UC-20 Settle a penalty | `Penalty_Detail`, `Penalty_Settle`; `Inspections.SUB_Penalty_Settle` | T-15 | `34bdef6` | done |
| UC-21 Prepare and activate a checklist version | `Checklist_Overview`, `Checklist_Detail`, `Question_Edit`; `Inspections.ACT_Checklist_StartDraft, SUB_Checklist_Activate` | T-06 | `259e69c` | done |
| UC-22 Manage holidays and settings | `Administration`, `Holiday_Add`, `Settings_View`; `Core.SUB_Settings_Save, SUB_Holiday_Save` | T-04 | `259e69c` | done |
| UC-23 Run daily processing | `DailyProcessing`; `Oversight.SUB_Daily_Run` | T-20 | `259e69c` | done |
| UC-24 Read the audit trail | `AuditTrail_Overview`; `entity access of Core.AuditLine` | T-05 | `259e69c` | done |
| UC-25 Export inspections as CSV | `Dashboard`, `Inspections_Export`; `Oversight.ACT_Inspections_Export` | T-21 | `259e69c` | done |

25 of 25 requirements. Known limits that touch no requirement: docs/progress/FINDINGS.md.
