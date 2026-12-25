# Module: Inspections
**Layer:** Domain+Logic
**Responsibility:** Runs the chain from checklist and planning to samples, approval, corrective actions, extensions and penalties.

## Entities
| Entity | Persistent? | Key attributes | Notes |
|---|---|---|---|
| ChecklistVersion | yes | VersionNo, State, LastEditedBy, ActivatedBy, ActivatedOn | — |
| ChecklistQuestion | yes | Code, QuestionText, Severity, Points, SortOrder, EditNo | to ChecklistVersion |
| Inspection | yes | Number, Kind, PlannedDate, State, InspectionDate, ChecklistScore, FinalScore, Rating, SubmittedAt, ApprovedBy, ApprovalDate, ReturnReason, CancelReason | to Establishment, to AppUser, to ChecklistVersion |
| Answer | yes | Value, Remark | to Inspection, to ChecklistQuestion |
| Sample | yes | Number, ProductName, TestType, TakenAt, State, RequestId, LabReference, Attempts, HandedInAt, Result, MeasuredValue, LimitValue, Unit, LastError, CancelReason | to Inspection |
| LabLogLine | yes | LoggedAt, Call, SampleNumber, Attempt, Outcome, HttpStatus, Detail | to Sample |
| CorrectiveAction | yes | Number, Description, Severity, Deadline, State, CompletionNote, RejectReason | to Inspection |
| ExtensionRequest | yes | RequestedDeadline, Reason, State, DecidedBy, DecisionReason | to CorrectiveAction |
| Penalty | yes | Number, State, BaseAmount, SizeFactor, IsRepeat, DaysOverdue, AdjustmentPct, AdjustmentReason, Motivation, Amount, ProposedBy, FirstApprover, SecondApprover, FinalApprovalDate, DueDate, LateSurcharge, AmountDue, ReturnReason, SettledOn | to Inspection |

Form objects (non-persistent) carry every input; no persistent entity is writable by a client, except the remark of an answer.

## Key microflows
- ACT_Inspection_Plan / Reschedule / Assign / Start / Submit / Approve
- ACT_Answer_Set
- ACT_Sample_Save / HandIn
- ACT_Lab_Synchronise
- ACT_Reason_Confirm (every event that needs a reason)
- ACT_Action_Verify
- ACT_Extension_Request / Grant
- ACT_Penalty_Create / Save / Propose / Approve / Settle / Cancel
- ACT_Checklist_StartDraft / Activate
- ACT_Question_Save / Remove
- SUB_Inspection_Score
- SUB_Penalty_Calculate
- SUB_Inspection_TryClose

## Pages / snippets
| Page | Type | Source screen |
|---|---|---|
| Establishment_Overview | page | SC-03 |
| Establishment_Detail | page | SC-04 |
| Conflict_Overview | page | SC-07 |
| Conflict_Declare | popup | SC-07 |
| Inspection_Overview | page | SC-05 |
| Inspection_Detail | page | SC-06 |
| Inspection_Plan | popup | SC-05 |
| Inspection_Reschedule | popup | SC-06 |
| Inspection_Assign | popup | SC-06 |
| Reason_Dialog | popup | SC-06 |
| Checklist_Overview | page | SC-13 |
| Checklist_Detail | page | SC-13 |
| Question_Edit | popup | SC-13 |
| Sample_Detail | page | SC-08 |
| Sample_Edit | popup | SC-08 |
| Inspection_Result | page | SC-06 |
| Action_Contact | page | SC-11 |
| Penalty_Contact | page | SC-12 |
| LabLog_Overview | page | SC-09 |
| Action_Overview | page | SC-11 |
| Action_Detail | page | SC-11 |
| Extension_Request | popup | SC-11 |
| Penalty_Overview | page | SC-12 |
| Penalty_Detail | page | SC-12 |
| Penalty_Edit | popup | SC-12 |
| Penalty_Settle | popup | SC-12 |

## Security
Module roles Inspector, TeamLead, LegalOfficer, Contact, Auditor, Administrator; one user role maps to each.

## Dependencies
- **Imports (calls into):** Core
- **Exposes (called by):** `SUB_Inspection_PlanByApp`, `SUB_Inspection_TryClose`, all entities read by Oversight
- **Cross-module associations:** Inspection to Establishment and AppUser, owned here
