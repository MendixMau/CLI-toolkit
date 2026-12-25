# Module Brief — Inspections
- **Dependency order:** 2 (depends on: Core) · **Build status:** in progress
- **Pointers:** BRD F002, F003, F004, F005 · plan rows 06, 09-19 · access: the plan's role-to-access table · screens: design/interaction-model.md (Inspection_Overview, Action_Overview, Penalty_Overview, Checklist_Overview, LabLog_Overview) · tests: TEST-PLAN.md T-06 to T-17
- **Write route:** none — every element goes through `apply`

## Field-level validation & edge cases
| Field / action | Rule | Error path the user sees |
|---|---|---|
| Plan, reschedule date | working day or today, not before today, at most 60 days ahead (BR-11) | message in the form |
| Plan establishment | no open inspection (BR-10), own district, no conflict | message in the form |
| Inspector | district, no conflict, rotation, at most three on the date (BR-12) | message that names the rule; a conflict is only "cannot be assigned" |
| Submit | all answered, remarks, one that counts, no New sample (BR-15) | message listing the question codes |
| Sample product | required, at most 100; test required; taken at required, not in the future | message in the form |
| Hand in | 200/202 Sent; 4xx Rejected with the message; 5xx, no answer in 5 s, unreadable: Retry, fourth Failed (BR-30) | shown on the sample |
| Fetch results | anything but a readable 200: last sequence stays (BR-32) | "Fetching results failed" |
| Extension date | working day, later than the deadline, at most 10 working days later (BR-25) | message in the form |
| Penalty adjustment | whole, -20 to 20, reason if not 0; motivation to propose (BR-36) | message in the form |
| Settled on | not in the future, not before the final approval | message in the form |
| Question | code unique in the version, text required, points 1 to 25 (BR-19) | message in the form |
| Every reason | required, not only spaces | message in the dialog |

## Golden-path data effects
| Action | Creates or changes | Associations that MUST be set |
|---|---|---|
| Plan | Inspection, number, audit line | Inspection_Establishment, Inspection_Inspector if chosen |
| Start | state, date, one empty Answer for each question | Inspection_ChecklistVersion, Answer_Inspection, Answer_ChecklistQuestion |
| Approve | rating and next due date on the establishment, CorrectiveActions, follow-up, closing | CorrectiveAction_Inspection, Inspection_Establishment |
| Hand in | attempt, request id, log line, state | LabLogLine_Sample |
| Ask for an extension | ExtensionRequest | ExtensionRequest_CorrectiveAction |
| Create penalty | Penalty with B, F, R, n, amount | Penalty_Inspection |

## Open business questions
None.

## Document folder plan
| Document | Folder |
|---|---|
| Checklist_*, Question_* | Checklists |
| Inspection_*, Answer_* | Inspections |
| Sample_*, Lab* | Laboratory |
| Action_*, Extension_* | Actions |
| Penalty_* | Penalties |
| Reason_* | Common |

## Build steps
| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| r06-inspections-domain | the plan row of r06-inspections-domain | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |
| r10-checklists | the plan row of r10-checklists | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |
| r11-planning | the plan row of r11-planning | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |
| r12-carry-out | the plan row of r12-carry-out | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |
| r13-approve | the plan row of r13-approve | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |
| r14-samples | the plan row of r14-samples | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |
| r15-synchronise | the plan row of r15-synchronise | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |
| r16-actions | the plan row of r16-actions | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |
| r17-extensions | the plan row of r17-extensions | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |
| r18-penalties | the plan row of r18-penalties | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |

## Ready-check
- [x] Every pointer resolves
- [x] Every attribute and action has a validation row, every integration call its error-path rows
- [x] Every create or change action has a golden-path row naming its associations
- [x] No open business question blocks this module
- [x] Write route stated
- [x] Folder plan names the feature groups
- [x] Build steps cover every document
