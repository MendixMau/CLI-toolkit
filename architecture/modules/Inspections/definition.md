# Inspections

**Purpose.** Planning, answers, scoring, approval, corrective actions and extensions.

**Why a module.** One chain of decisions on one inspection; splitting actions off would make approval and closing cross-module transactions.

**BRDs.** F004, F005, F007. **Uses.** Core, Establishments, Checklists, Laboratory, Penalties.

## Entities

| Entity | Stored | Attributes |
|---|---|---|
| Inspection | yes | InspectionNumber, InspectionType, PlannedDate, State, ChecklistNumber, InspectionDate, ChecklistScore, FinalScore, Rating, SubmittedAt, ApprovalDate, LastReturnReason, CancellationReason |
| Answer | yes | Code, QuestionText, Severity, Points, SortOrder, AnswerValue, Remark |
| CorrectiveAction | yes | ActionNumber, Description, Severity, Deadline, State, CompletionNote, LastRejectionReason |
| ExtensionRequest | yes | RequestedDeadline, Reason, State, DecisionReason |

## Associations

- `Inspections.Inspection` to `Establishments.Establishment` (n:1): Every access rule on an inspection runs through this link.
- `Inspections.Inspection` to `Core.Profile` (n:1): Two links: the inspector and the lead who approved.
- `Inspections.Inspection` to `Checklists.ChecklistVersion` (n:1): Fixed at the start (BR-13).
- `Inspections.Answer` to `Inspections.Inspection` (n:1): A snapshot of the question plus the answer, so checklists need not be readable to inspectors.
- `Inspections.CorrectiveAction` to `Inspections.Inspection` (n:1): Made at approval (BR-21).
- `Inspections.ExtensionRequest` to `Inspections.CorrectiveAction` (n:1): At most one ever per action (BR-25); a list link keeps the history readable.
- `Inspections.ExtensionRequest` to `Core.Profile` (n:1): The lead who decided.

## Pages

| Page | Purpose |
|---|---|
| Inspection_Overview | Find an inspection |
| Inspection_Plan | Plan an inspection |
| Inspection_Assign | Set the inspector |
| Inspection_Reschedule | Set the date |
| Inspection_Reason | Reason for cancel or return |
| Inspection_Detail | The inspection in one place |
| MyEstablishments | The contact's start page |
| MyInspection | A result for the contact |
| Action_Overview | Corrective actions |
| Action_Detail | One action |
| Action_Report | Report as done |
| Action_Reason | Reason for reject or refuse |
| Extension_New | Ask for more time |

## Microflows

- `ACT_Inspection_Plan`: Plan
- `ACT_Inspection_Assign`: Set, change or empty the inspector
- `ACT_Inspection_Reschedule`: New planned date
- `ACT_Inspection_Cancel`: Cancel with a reason
- `SUB_Inspector_Check`: BR-12 a to d, returns the refusal text
- `SUB_PlannedDate_Check`: BR-11, returns the refusal text
- `ACT_Inspection_Start`: Start
- `ACT_Answer_Save`: Save one answer
- `ACT_Inspection_Submit`: Submit
- `ACT_Inspection_Return`: Return with a reason
- `ACT_Inspection_Approve`: Approve
- `SUB_Inspection_Score`: BR-17 and BR-18
- `SUB_Inspection_CloseIfDone`: BR-24
- `SUB_Inspection_Rights`: What the user may do now
- `ACT_Action_Report`: Report as done
- `ACT_Action_Verify`: Verify
- `ACT_Action_Reject`: Reject with a reason
- `ACT_Extension_Request`: Ask for an extension
- `ACT_Extension_Grant`: Grant
- `ACT_Extension_Refuse`: Refuse with a reason
- `SUB_Action_Rights`: What the user may do now
