# Module Brief — Inspections

- **Dependency order:** 2 (depends on: Core) · **Build status:** built
- **Written late:** on 2026-12-24 after rows 13–22 were applied; the rows were written from SPEC §5 and §6 directly. It records what was built.
- **Pointers:** BRD F002, F003, F004 · plan rows 13–22 · access: plan Step 6 · screens: `design/interaction-model.md` · tests: T-10 to T-20
- **Write route:** none — every element goes through `apply`; four Java bodies are written on disk

## Field-level validation & edge cases
| Field / action | Rule | Error path the user sees |
|---|---|---|
| Planned date | today or a working day, up to 60 days ahead (BR-11) | message on the field |
| Establishment, inspector of a plan | one open inspection; district, conflict, rotation, workload (BR-10, BR-12) | message on the field, form stays |
| Start | assigned inspector, planned day or later (BR-13) | button not offered; refused on the server |
| Submit | answers, remarks, one counted answer, no new sample (BR-15) | one message naming every open question |
| Sample | product up to 100, test, time not in the future | message on the field |
| Hand in, no answer in 5 s / 5xx / unreadable | Retry, Failed at the fourth (BR-30, BR-31) | message, last error, log line |
| Hand in, 4xx | Rejected with the laboratory's text | message, last error, log line |
| Fetch fails | last sequence stays, nothing recorded (BR-32) | message "Fetching results failed" |
| Result with a missing or wrong field | Ignored, the others go on (BR-33) | log line |
| Question | code unique, points 1 to 25, version (BR-19, BR-50) | message on the field, or "has changed" |
| Extension | once, Open, not Critical, not late, working day, at most 10 later (BR-25) | message on the field; button not offered |

## Golden-path data effects
| Action | Creates/changes | Associations that MUST be set |
|---|---|---|
| Plan | Inspection Planned | Inspection_Establishment, Inspection_Inspector when chosen |
| Start | InProgress, one Answer per question | Inspection_ChecklistVersion, Answer_Inspection |
| Add sample | Sample New with a request id | Sample_Inspection |
| Approve | actions, rating, due date, follow-up, maybe Closed | CorrectiveAction_Inspection, Inspection_Approver |
| Ask for an extension | ExtensionRequest Pending | ExtensionRequest_CorrectiveAction |

## Open business questions
- none

## Document folder plan
- **Feature groups:** Checklists, Planning, Inspecting, Approval, Laboratory, Actions, Extensions, Contacts

| Document | Folder |
|---|---|
| each `flow` file under `flows/` names its folder in its first line | that folder |

## Build steps
| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| 13–21 | the scripts of the plan rows | Core.Establishment, Core.UserProfile, Core.SUB_* | Core.ACT_Establishment_Save | F002, F003, F004 |

## Ready-check
- [x] Every pointer resolves
- [x] Every attribute and action has a validation row, every integration call its error rows
- [x] Every create/change action has a golden-path row
- [x] No open business question
- [x] Write route stated
