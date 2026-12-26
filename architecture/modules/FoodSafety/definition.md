# Module: FoodSafety

**Layer:** Domain+Logic with its own UI (the one module of the app)
**Responsibility:** the whole chain from planning an inspection to closing it, with everything it needs.

## Entities

| Entity | Persistent? | Key attributes | Notes |
|---|---|---|---|
| District | yes | Name | F001 |
| Profile | yes | FullName, RoleKind | F001 |
| Establishment | yes | Code, Name, Address, EstablishmentType, RiskClass, SizeClass, CurrentRating | F001 |
| ContactLink | yes | file contents | F001 |
| Conflict | yes | Reason, StartDate, EndDate, EndReason | F001 |
| ChecklistVersion | yes | VersionNumber, State, LastEditedBy, ActivatedBy, ActivatedOn | F001 |
| ChecklistQuestion | yes | Code, Text, Severity, Points, SortOrder, Revision | F001 |
| Holiday | yes | HolidayDate, Name | F001 |
| Settings | yes | LabBaseUrl, AutoSync, RateCritical, RateMajor, RateMinor, SecondApprovalThreshold, Revision | F001 |
| AuditLine | yes | LoggedAt, UserName, RecordKind, RecordNumber, Event, OldState, NewState | F001 |
| AppState | yes | LockCounter, LastSequence, LastEstablishment, LastInspection, LastSample, LastAction, LastPenalty | F001 |
| Inspection | yes | InspectionNumber, InspectionType, PlannedDate, State, InspectionDate, ChecklistScore, FinalScore | F002 |
| Answer | yes | AnswerValue, Remark | F002 |
| Sample | yes | SampleNumber, ProductName, TestType, TakenAt, State, RequestId, LabReference | F002 |
| LabLogLine | yes | LoggedAt, LabCall, SampleNumber, Attempt, Outcome, HttpStatus, Detail | F002 |
| LabEvent | yes | EventId | F002 |
| CorrectiveAction | yes | ActionNumber, Description, Severity, Deadline, State, CompletionNote, RejectionReason | F003 |
| ExtensionRequest | yes | RequestedDeadline, Reason, State, DecidedBy, DecisionReason | F003 |
| Penalty | yes | PenaltyNumber, State, BaseAmount, SizeFactor, RepeatSurcharge, DaysOverdue, AdjustmentPct | F003 |
| ExportFile | yes | file contents | F004 |

Form objects (non-persistent): EstablishmentForm, PlanForm, ReasonForm, ConflictForm, SampleForm, ActionForm, PenaltyForm, QuestionForm, HolidayForm, SettingsForm, LinkForm, DailyForm, SyncResult, ExportForm, DashboardView.

## Key microflows

| Microflow | Purpose |
|---|---|
| DS_Dashboard | Used by UC-01 |
| ACT_Establishment_New | Used by UC-02 |
| ACT_Establishment_Edit | Used by UC-02 |
| ACT_Establishment_Save | Used by UC-02 |
| ACT_ContactLink_Save | Used by UC-03 |
| ACT_ContactLink_Delete | Used by UC-03 |
| ACT_Inspection_PlanOpen | Used by UC-04 |
| ACT_Inspection_Plan | Used by UC-04 |
| DS_AssignableInspectors | Used by UC-04 |
| ACT_Inspection_Reschedule | Used by UC-05 |
| ACT_Inspection_Assign | Used by UC-05 |
| ACT_Reason_Submit | Used by UC-05 |
| ACT_Conflict_Declare | Used by UC-06 |
| ACT_Inspection_Start | Used by UC-08 |
| ACT_Answer_Set | Used by UC-08 |
| ACT_Answer_SaveRemark | Used by UC-08 |
| ACT_Sample_Save | Used by UC-09 |
| ACT_Sample_HandIn | Used by UC-09 |
| ACT_Lab_Synchronise | Used by UC-10 |
| SUB_Lab_FetchResults | Used by UC-10 |
| SE_Lab_Synchronise | Used by UC-10 |
| ACT_Inspection_Submit | Used by UC-11 |
| SUB_Inspection_Score | Used by UC-11 |
| ACT_Inspection_Approve | Used by UC-12 |
| SUB_Inspection_CloseIfDone | Used by UC-12 |
| DS_Contact_Establishments | Used by UC-13 |
| ACT_Action_Report | Used by UC-14 |
| ACT_Action_Verify | Used by UC-15 |
| ACT_Extension_Request | Used by UC-16 |
| ACT_Extension_Grant | Used by UC-17 |
| ACT_Penalty_Create | Used by UC-18 |
| ACT_Penalty_Save | Used by UC-18 |
| ACT_Penalty_Propose | Used by UC-18 |
| SUB_Penalty_Calculate | Used by UC-18 |
| ACT_Penalty_ApproveFirst | Used by UC-19 |
| ACT_Penalty_ApproveSecond | Used by UC-19 |
| ACT_Penalty_Settle | Used by UC-20 |
| ACT_Checklist_NewDraft | Used by UC-21 |
| ACT_Question_Save | Used by UC-21 |
| ACT_Question_Delete | Used by UC-21 |
| ACT_Checklist_Activate | Used by UC-21 |
| ACT_Holiday_Save | Used by UC-22 |
| ACT_Holiday_Delete | Used by UC-22 |
| ACT_Settings_Save | Used by UC-22 |
| ACT_Daily_Run | Used by UC-23 |
| SUB_Daily_Process | Used by UC-23 |
| SE_Daily_Process | Used by UC-23 |
| SUB_Audit_Write | Used by UC-24 |
| ACT_Export_Csv | Used by UC-25 |
| SUB_Lock | Shared logic |
| SUB_Date_IsWorkingDay | Shared logic |
| SUB_Date_AddWorkingDays | Shared logic |
| SUB_Date_MoveToWorkingDay | Shared logic |
| SUB_User_HasConflict | Shared logic |
| ASU_Startup | Shared logic |
| SUB_DemoData_Load | Shared logic |
| SUB_Inspection_CheckAssignable | Shared logic |
| SUB_Lab_CallHandIn | Shared logic |

## Pages / snippets

| Page | Source screen |
|---|---|
| Dashboard | SC-02 |
| Establishment_Overview | SC-03 |
| Establishment_Detail | SC-04 |
| Establishment_Edit | SC-04 |
| ContactLink_Overview | SC-14 |
| ContactLink_New | SC-14 |
| Inspection_Overview | SC-05 |
| Inspection_Plan | SC-05 |
| Inspection_Detail | SC-06 |
| Reason_Edit | SC-06 |
| Conflict_Overview | SC-07 |
| Conflict_New | SC-07 |
| Sample_Edit | SC-08 |
| Sample_Detail | SC-08 |
| LabLog_Overview | SC-09 |
| Sync_Result | SC-09 |
| Contact_Home | SC-10 |
| Contact_Inspection | SC-10 |
| Action_Overview | SC-11 |
| Action_Detail | SC-11 |
| Action_Report | SC-11 |
| Extension_New | SC-11 |
| Penalty_Overview | SC-12 |
| Penalty_Detail | SC-12 |
| Penalty_Edit | SC-12 |
| Penalty_Settle | SC-12 |
| Checklist_Overview | SC-13 |
| Checklist_Detail | SC-13 |
| Question_Edit | SC-13 |
| Admin_Home | SC-14 |
| Holiday_Overview | SC-14 |
| Holiday_New | SC-14 |
| Settings_Edit | SC-14 |
| Daily_Run | SC-14 |
| Audit_Overview | SC-15 |
| Export_Csv | SC-02 |
| Start | SC-01 |

## Security

Inspector, TeamLead, LegalOfficer, Contact, Auditor, Administrator (one module role per user role). No client write access to any persistent entity: every change goes through a microflow that locks, reads the fresh record, checks and commits.

## Dependencies

- **Imports (calls into):** System (User, FileDocument), Atlas_Core (layout, tokens), Data Widgets (Data Grid 2, combo box).
- **Exposes (called by):** nothing; there is no other app module.
- **Cross-module associations:** none (Profile and ExportFile specialise System entities).
