# Module Brief — Inspections

- **Dependency order:** 4 (depends on: Core, Establishments, Checklists (sample and penalty checks arrive with Laboratory and Penalties)) · **Build status:** built, checked against the model 2026-12-26
- **Pointers:** BRD F004, F005, F007 · plan rows 10, 24–34 · access: plan "Role to access" table · screens: design/interaction-model.md (Inspection_*, MyEstablishments, MyInspection, Action_*, Extension_New) · tests: TEST-PLAN.md T-401, T-402, T-404..T-415, T-805..T-807, T-811
- **Write route:** none — every element goes through `apply`

## Field-level validation & edge cases
| Field / action | Rule | Error path the user sees |
|---|---|---|
| Planned date (plan, reschedule) | today, or a working day up to today + 60 (BR-11) | "Choose today or a working day in the next 60 days." |
| Plan | no other Planned, In progress or Submitted one (BR-10) | "This establishment already has an open inspection." |
| Inspector | own district, no conflict, not both of the last two, at most 3 per date (BR-12); may be empty | refusal names the reason |
| Start | assigned inspector, on or after the planned date | button hidden; flow: "You may not do this." |
| Answers | value Compliant / Non-compliant / Not applicable; In progress only; remark ≤ 2000 | "The record has changed. Refresh the page and try again." |
| Submit | all answered, remark on each Non-compliant, not all Not applicable, no sample New (BR-15) | message names what is missing, answers stay |
| Return / cancel / reject / refuse reason | required, not only spaces, ≤ 2000 | "Enter a reason." |
| Approve | Submitted and every sample Completed or Cancelled (BR-20) | "A sample is not finished yet." |
| Completion note | required, not only spaces, ≤ 2000; Open or Overdue only | "Enter what was done." |
| Extension request | Open Major/Minor, deadline not passed, never asked before; working day later than the deadline and ≤ 10 working days after it; reason (BR-25) | message on the field |
| Grant | Pending, requested date not before today (BR-26) | "The record has changed. Refresh the page and try again." |
| Any action | state read again under the write lock; conflict blocks; once only (BR-50, 51) | "The record has changed. Refresh the page and try again." / "You may not do this." |

## Golden-path data effects
| Action | Creates/changes | Associations that MUST be set |
|---|---|---|
| Plan / assign / reschedule | Inspection (number, Routine, Planned); audit `Planned` / `Assigned` / `Rescheduled` | Establishment, Inspector (optional) |
| Start | InProgress, InspectionDate, ChecklistNumber, Answer snapshot per question | ChecklistVersion, Answers |
| Submit | ChecklistScore, FinalScore, Rating, SubmittedAt (BR-17, 18) | none new |
| Return / cancel | scores and time emptied / CancellationReason, New, Retry, Failed, Rejected samples cancelled | none new |
| Approve | Approved (or Closed without actions); actions (deadline 2/10/20 working days); establishment rating and next due date; Follow-up if D or Critical action | CorrectiveAction_Inspection, approver |
| Report / verify / reject | action state and note; Pending request Lapsed; may close inspection (BR-24) | none new |
| Extension ask / grant / refuse | request Pending / Granted (new deadline) / Refused; audit lines | ExtensionRequest_CorrectiveAction, decider |

## Open business questions
- [x] none

## Document folder plan
- **Feature groups:** Planning, Execution, Actions, Contact

| Document | Folder |
|---|---|
| Inspection_Overview, _Plan, _Assign, _Reschedule, _Reason, their flows | `Planning` |
| Inspection_Detail, ACT_Answer_Save, Start, Submit, Approve, SUB_Inspection_* | `Execution` |
| Action_*, Extension_New, ACT_Action_*, ACT_Extension_* | `Actions` |
| MyEstablishments, MyInspection | `Contact` |

## Build steps
| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| 25–26 | plan, assign, reschedule, cancel | F004 | mendix-microflows skill | UC-04, UC-05 |
| 27–29 | checklist, submit, approve and return | F005, BR-13 to 24 | unit tests for score and dates | UC-08, 11, 12 |
| 30–32 | contact pages, report/verify, extension | F007 | mendix-security skill | UC-13 to 17 |
| 33 | score proof 100.0 A, 79.6 C, 75.9 C, 92.6 A | T-407, T-408 | inputs in TEST-PLAN | proof |
| 34 | module gate and LOOK (13 pages) | access table | module-review.md | proof |

## Ready-check
- [x] every field has its rule and error path
- [x] every action lists its data effects
- [x] no open business question
- [x] every document has a folder
