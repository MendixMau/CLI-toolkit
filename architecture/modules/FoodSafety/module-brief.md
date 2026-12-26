# Module Brief — FoodSafety

- **Dependency order:** 1 (depends on: none) · **Build status:** in progress
- **Pointers:** BRDs F001 to F004 · plan rows 2–26 · access: plan "Role-to-access table" · screens: design/interaction-model.md (homes Start, Contact_Home, Dashboard, Admin_Home) · tests: TEST-PLAN.md T-01 to T-39
- **Write route:** none — every element goes through `apply`; Java bodies and theme files are files

## Field-level validation & edge cases
| Field / action | Rule | Error path the user sees |
|---|---|---|
| every text field | trimmed; mandatory means not only spaces; names, addresses, texts ≤ 200, product name ≤ 100, reasons, remarks, notes ≤ 2000 (BR-52) | message at the field, nothing saved, typed values stay |
| planned date | working day, today to +60 days, today always allowed (BR-11) | message at the field |
| inspector | district, no active conflict, rotation, at most 3 that day (BR-12) | not offered; refused with the reason |
| remark | mandatory with Non-compliant when submitting (BR-16) | message naming the question |
| time taken | not in the future (BR-15) | message at the field |
| adjustment | -20 to 20, reason when not 0 (BR-36) | message at the field |
| requested deadline | working day, later than the deadline, at most 10 working days (BR-25) | message at the field |
| settlement date | from final approval date to today (BR-39) | message at the field |
| any state change | fresh record, state and role checked under the lock (BR-51) | sentence saying what happened, no change |
| any edit form | revision compared (BR-50) | "Somebody else has changed ..." |
| LabLink hand-in | 202 Sent; 400/422/other 4xx Rejected with message; 5xx, timeout 5 s, no connection, unreadable body: Retry, Failed at the 4th | outcome on the sample |
| LabLink fetch | 5xx, timeout, empty or unreadable body: nothing recorded, sequence unchanged; 401/404 as failure | message, one log line |
| LabLink event | duplicate, unknown sample, malformed: skipped and logged, the next one is processed | counted as duplicate or ignored |

## Golden-path data effects
| Action | Creates/changes | Associations that MUST be set |
|---|---|---|
| Save new establishment | Establishment, code E-nnn | Establishment_District |
| Plan inspection | Inspection I-nnnn Planned | Inspection_Establishment, Inspection_Inspector when chosen |
| Start inspection | one Answer per question | Inspection_ChecklistVersion, Answer_Inspection, Answer_ChecklistQuestion |
| Save sample | Sample S-nnnn New | Sample_Inspection |
| Hand in, synchronise | LabLogLine, LabEvent | LabLogLine_Sample when known |
| Approve inspection | CorrectiveAction A-nnnn, follow-up Inspection, rating and due date | CorrectiveAction_Inspection, Inspection_Approver, Inspection_Establishment |
| Ask for extension | ExtensionRequest Pending | ExtensionRequest_CorrectiveAction |
| Create penalty | Penalty P-nnnn Draft | Penalty_Inspection, Penalty_Proposer |
| Approve penalty | dates, amount due | Penalty_FirstApprover, Penalty_SecondApprover |
| Declare conflict | Conflict; planned inspections lose the inspector | Conflict_User, Conflict_Establishment |
| every event | exactly one AuditLine | none, numbers as text |

## Open business questions
- [x] none open: Q1 to Q9 answered with ASSUMED defaults in the BRDs

## Document folder plan
- **Feature groups:** Establishments, Checklist, Inspections, Laboratory, Actions, Penalties, Operations, Administration, Shared

| Document | Folder |
|---|---|
| Establishment_*, Conflict_*, ACT_Establishment_*, ACT_Conflict_* | `Establishments` |
| Checklist_*, Question_*, ACT_Checklist_*, ACT_Question_* | `Checklist` |
| Inspection_*, ACT_Inspection_*, ACT_Answer_*, SUB_Inspection_* | `Inspections` |
| Sample_*, LabLog_*, Sync_Result, ACT_Sample_*, ACT_Lab_*, SUB_Lab_* | `Laboratory` |
| Action_*, Extension_*, Contact_*, ACT_Action_*, ACT_Extension_* | `Actions` |
| Penalty_*, ACT_Penalty_*, SUB_Penalty_* | `Penalties` |
| Dashboard, Daily_Run, Export_Csv, SUB_Daily_*, SE_* | `Operations` |
| Admin_Home, Holiday_*, Settings_*, ContactLink_*, Audit_* | `Administration` |
| Start, Reason_Edit, App_TopBar, SUB_Lock, SUB_Date_*, SUB_Audit_*, ASU_*, SUB_DemoData_*, JA_*, enumerations | `Shared` |

## Build steps
| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| rows 2–26 | the plan's rows, written by the lead | the entities the row names | the first ACT_ flow of row 7 | the use cases of the row |

## Ready-check
- [x] Every pointer resolves
- [x] Every attribute and action has a validation row, every integration call its error rows
- [x] Every create/change action has a golden-path row
- [x] No open business question blocks the build
- [x] Write route stated
- [x] Folder plan covers every document
- [x] Build steps cover every document
