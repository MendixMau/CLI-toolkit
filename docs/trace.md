# Where each requirement lives

| Requirement | Screens and microflows | Test ids | Commit | Status |
|---|---|---|---|---|
| UC-01 See the dashboard | ACT_Export_Csv, DS_Dashboard; Dashboard, Export_Csv | T-01 | `3a26cf0` | done |
| UC-02 Add and change establishments | ACT_Establishment_Edit, ACT_Establishment_New, ACT_Establishment_Save; Establishment_Detail, Establishment_Edit, Establishment_Overview | T-02, T-26, T-28 | `7d2aa6b` | done |
| UC-03 Link business contacts | ACT_Conflict_Declare, ACT_ContactLink_Delete, ACT_ContactLink_Save; Conflict_New, Conflict_Overview, ContactLink_New, ContactLink_Overview | T-03 | `7d2aa6b` | done |
| UC-04 Plan an inspection and assign an inspector | ACT_Inspection_Assign, ACT_Inspection_Plan, ACT_Inspection_PlanOpen, ACT_Inspection_Reschedule, ACT_Reason_Submit, DS_AssignableInspectors, SUB_Inspection_CheckAssignable; Inspection_Detail, Inspection_Overview, Inspection_Plan, Reason_Edit | T-04, T-33 | `7d2aa6b` | known limit: no green run of T-33 |
| UC-05 Reschedule, reassign or cancel an inspection | ACT_Inspection_Assign, ACT_Inspection_Plan, ACT_Inspection_PlanOpen, ACT_Inspection_Reschedule, ACT_Reason_Submit, DS_AssignableInspectors, SUB_Inspection_CheckAssignable; Inspection_Detail, Inspection_Overview, Inspection_Plan, Reason_Edit | T-05 | `7d2aa6b` | done |
| UC-06 Declare a conflict of interest | ACT_Conflict_Declare, ACT_ContactLink_Delete, ACT_ContactLink_Save; Conflict_New, Conflict_Overview, ContactLink_New, ContactLink_Overview | T-06 | `7d2aa6b` | done |
| UC-07 End a conflict of interest | ACT_Conflict_Declare, ACT_ContactLink_Delete, ACT_ContactLink_Save; Conflict_New, Conflict_Overview, ContactLink_New, ContactLink_Overview | T-07 | `7d2aa6b` | done |
| UC-08 Start an inspection and answer the checklist | ACT_Answer_SaveRemark, ACT_Answer_Set, ACT_Inspection_Start, ACT_Inspection_Submit, SUB_Inspection_Score | T-08 | `7d2aa6b` | done |
| UC-09 Take a sample and hand it in | ACT_Lab_Synchronise, ACT_Sample_HandIn, ACT_Sample_Save, SE_Lab_Synchronise, SUB_Lab_CallHandIn, SUB_Lab_FetchResults; LabLog_Overview, Sample_Detail, Sample_Edit, Sync_Result | T-09, T-26, T-33 | `7d2aa6b` | known limit: no green run of T-33 |
| UC-10 Synchronise with the laboratory and handle failed or rejected samples | ACT_Lab_Synchronise, ACT_Sample_HandIn, ACT_Sample_Save, SE_Lab_Synchronise, SUB_Lab_CallHandIn, SUB_Lab_FetchResults; LabLog_Overview, Sample_Detail, Sample_Edit, Sync_Result | T-10, T-35 | `7d2aa6b` | done |
| UC-11 Submit an inspection | ACT_Answer_SaveRemark, ACT_Answer_Set, ACT_Inspection_Start, ACT_Inspection_Submit, SUB_Inspection_Score | T-11, T-29 | `7d2aa6b` | done |
| UC-12 Approve or return an inspection | ACT_Inspection_Approve, SUB_Inspection_CloseIfDone | T-12, T-33 | `7d2aa6b` | known limit: no green run of T-33 |
| UC-13 See the own establishments, results and penalties | DS_Contact_Establishments; Contact_Home, Contact_Inspection | T-13 | `5272af1` | done |
| UC-14 Report a corrective action as done | ACT_Action_Report, ACT_Action_Verify, ACT_Extension_Grant, ACT_Extension_Request; Action_Detail, Action_Overview, Action_Report, Extension_New | T-14, T-33 | `5272af1` | known limit: no green run of T-33 |
| UC-15 Verify or reject a reported action | ACT_Action_Report, ACT_Action_Verify, ACT_Extension_Grant, ACT_Extension_Request; Action_Detail, Action_Overview, Action_Report, Extension_New | T-15, T-33 | `5272af1` | known limit: no green run of T-33 |
| UC-16 Ask for an extension | ACT_Action_Report, ACT_Action_Verify, ACT_Extension_Grant, ACT_Extension_Request; Action_Detail, Action_Overview, Action_Report, Extension_New | T-16 | `5272af1` | done |
| UC-17 Decide on an extension | ACT_Action_Report, ACT_Action_Verify, ACT_Extension_Grant, ACT_Extension_Request; Action_Detail, Action_Overview, Action_Report, Extension_New | T-17, T-33 | `5272af1` | known limit: no green run of T-33 |
| UC-18 Create and propose a penalty | ACT_Penalty_ApproveFirst, ACT_Penalty_ApproveSecond, ACT_Penalty_Create, ACT_Penalty_Propose, ACT_Penalty_Save, ACT_Penalty_Settle, SUB_Penalty_Calculate; Penalty_Detail, Penalty_Edit, Penalty_Overview, Penalty_Settle | T-18, T-33 | `5272af1` | known limit: no green run of T-33 |
| UC-19 Approve or return a penalty | ACT_Penalty_ApproveFirst, ACT_Penalty_ApproveSecond, ACT_Penalty_Create, ACT_Penalty_Propose, ACT_Penalty_Save, ACT_Penalty_Settle, SUB_Penalty_Calculate; Penalty_Detail, Penalty_Edit, Penalty_Overview, Penalty_Settle | T-19, T-32, T-33 | `5272af1` | known limit: no green run of T-33 |
| UC-20 Settle a penalty | ACT_Penalty_ApproveFirst, ACT_Penalty_ApproveSecond, ACT_Penalty_Create, ACT_Penalty_Propose, ACT_Penalty_Save, ACT_Penalty_Settle, SUB_Penalty_Calculate; Penalty_Detail, Penalty_Edit, Penalty_Overview, Penalty_Settle | T-20 | `5272af1` | done |
| UC-21 Prepare and activate a checklist version | ACT_Checklist_Activate, ACT_Checklist_NewDraft, ACT_Question_Delete, ACT_Question_Save; Checklist_Detail, Checklist_Overview, Question_Edit | T-21, T-31 | `7d2aa6b` | done |
| UC-22 Manage holidays and settings | ACT_Holiday_Delete, ACT_Holiday_Save, ACT_Settings_Save; Admin_Home, Audit_Overview, Holiday_New, Holiday_Overview, Settings_Edit | T-22, T-28 | `7d2aa6b` | done |
| UC-23 Run daily processing | ACT_Daily_Run, SE_Daily_Process, SUB_Daily_Process; Daily_Run | T-23, T-39 | `cee5a47` | done |
| UC-24 Read the audit trail | ACT_Holiday_Delete, ACT_Holiday_Save, ACT_Settings_Save; Admin_Home, Audit_Overview, Holiday_New, Holiday_Overview, Settings_Edit | T-24 | `7d2aa6b` | done |
| UC-25 Export inspections as CSV | ACT_Export_Csv, DS_Dashboard; Dashboard, Export_Csv | T-25 | `3a26cf0` | done |

25 of 25 requirements, 17 done.
