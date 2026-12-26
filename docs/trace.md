# Trace table

Made by `analysis/trace_src.py` from the BRDs, the test plan, the last test runs and git. Each acceptance criterion with its test: `docs/progress/TEST-PLAN.md`.

| Requirement | Screens and microflows | Test step ids | Commit | Status |
|---|---|---|---|---|
| UC-01 See the dashboard | `Dashboard`, `ACT_Dashboard_Refresh`, `SUB_Dashboard_Fill` | T-702, T-812, T-814 | `7f852e9` | known limit: no green run of T-702, T-812 |
| UC-02 Add and change establishments | `Establishment_Overview`, `Establishment_Detail`, `Establishment_Edit`, `ACT_Establishment_Save` | T-201, T-202, T-203, T-801, T-803, T-814 | `7f852e9` | known limit: no green run of T-201, T-202, T-203, T-801, T-803 |
| UC-03 Link business contacts | `Establishment_Detail`, `ACT_ContactLink_Save`, `ACT_ContactLink_Remove` | T-204 | `7f852e9` | known limit: no green run of T-204 |
| UC-04 Plan an inspection and assign an inspector | `Inspection_Plan`, `Inspection_Assign`, `ACT_Inspection_Plan`, `ACT_Inspection_Assign` | T-401, T-402, T-801, T-811, T-814 | `2e48734` | known limit: no green run of T-801 |
| UC-05 Reschedule, reassign or cancel an inspection | `Inspection_Reschedule`, `Inspection_Reason`, `ACT_Inspection_Reschedule`, `ACT_Inspection_Cancel` | T-103, T-402, T-404, T-506, T-814 | `2e48734` | known limit: no green run of T-103 |
| UC-06 Declare a conflict of interest | `Conflict_Overview`, `Conflict_New`, `ACT_Conflict_Save` | T-205, T-206, T-801, T-803 | `7f852e9` | known limit: no green run of T-205, T-206, T-801, T-803 |
| UC-07 End a conflict of interest | `Conflict_End`, `ACT_Conflict_End` | T-207 | `7f852e9` | known limit: no green run of T-207 |
| UC-08 Start an inspection and answer the checklist | `Inspection_Detail`, `ACT_Inspection_Start`, `ACT_Answer_Compliant`, `ACT_Answer_NonCompliant`, `ACT_Answer_NotApplicable`, `ACT_Answer_Remark` | T-303, T-405, T-803 | `2e48734` | known limit: no green run of T-303, T-803 |
| UC-09 Take a sample and hand it in | `Sample_Edit`, `Sample_Detail`, `ACT_Sample_Save`, `ACT_Sample_HandIn`, `SUB_Sample_Attempt` | T-501, T-503, T-506, T-507, T-805, T-811 | `7f852e9` | done |
| UC-10 Synchronise with the laboratory | `LabLog_Overview`, `SUB_Lab_Synchronise`, `SUB_Event_Process`, `SE_Lab_Synchronise` | T-503, T-504, T-505, T-507, T-808, T-814 | `7f852e9` | known limit: no green run of T-808 |
| UC-11 Submit an inspection | `Inspection_Detail`, `ACT_Inspection_Submit`, `SUB_Submit_Problem` | T-406, T-407, T-408, T-504, T-506 | `2e48734` | done |
| UC-12 Approve or return an inspection | `Inspection_Detail`, `ACT_Inspection_Approve`, `ACT_Inspection_Return`, `SUB_Inspection_Score` | T-409, T-410, T-411, T-504, T-811 | `2e48734` | done |
| UC-13 See the own establishments, results and penalties | `MyEstablishments`, `MyInspection` | T-415 | `2e48734` | done |
| UC-14 Report a corrective action as done | `Action_Report`, `ACT_Action_Report` | T-412, T-803 | `2e48734` | known limit: no green run of T-803 |
| UC-15 Verify or reject a reported action | `Action_Detail`, `Action_Reason`, `ACT_Action_Verify`, `ACT_Action_Reject` | T-412, T-413, T-803 | `2e48734` | known limit: no green run of T-803 |
| UC-16 Ask for an extension | `Action_Detail`, `ACT_Extension_Request` | T-414 | `2e48734` | done |
| UC-17 Decide on an extension | `Action_Detail`, `ACT_Extension_Grant`, `ACT_Extension_Refuse` | T-414, T-814 | `2e48734` | done |
| UC-18 Create and propose a penalty | `Penalty_Edit`, `ACT_Penalty_Create`, `ACT_Penalty_Save`, `ACT_Penalty_Propose`, `SUB_Penalty_Calculate` | T-601, T-602, T-603, T-607, T-811, T-814 | `2e48734` | known limit: no green run of T-607 |
| UC-19 Approve or return a penalty | `Penalty_Detail`, `ACT_Penalty_FirstApprove`, `ACT_Penalty_SecondApprove` | T-603, T-604 | `2e48734` | done |
| UC-20 Settle a penalty | `Penalty_Settle`, `ACT_Penalty_Settle` | T-606, T-801, T-808, T-814 | `2e48734` | known limit: no green run of T-801, T-808 |
| UC-21 Prepare and activate a checklist version | `Checklist_Detail`, `Question_Edit`, `ACT_Draft_Start`, `ACT_Question_Save`, `ACT_Version_Activate` | T-301, T-302, T-303, T-814 | `7f852e9` | known limit: no green run of T-301, T-302, T-303 |
| UC-22 Manage holidays and settings | `Administration`, `Settings_Edit`, `ACT_Holiday_Save`, `ACT_Settings_Save` | T-101, T-102, T-814 | `7f852e9` | known limit: no green run of T-101, T-102 |
| UC-23 Run daily processing | `DailyProcessing`, `ACT_DailyRun`, `SUB_Daily_Process`, `SE_Daily_Process` | T-701, T-814 | `7f852e9` | known limit: no green run of T-701 |
| UC-24 Read the audit trail | `AuditTrail`, `SUB_Audit_Write` | T-103, T-803, T-808 | `7f852e9` | known limit: no green run of T-103, T-803, T-808 |
| UC-25 Export inspections as CSV | `Export`, `ACT_Export` | T-704, T-808 | `7f852e9` | known limit: no green run of T-704, T-808 |

25 of 25 requirements
