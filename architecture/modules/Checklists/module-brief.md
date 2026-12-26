# Module Brief — Checklists

- **Dependency order:** 3 (depends on: Core) · **Build status:** built, checked against the model 2026-12-26
- **Pointers:** BRD F003 · plan rows 09, 21–23 · access: plan "Role to access" table · screens: design/interaction-model.md (Checklist_Overview, Checklist_Detail, Question_Edit) · tests: TEST-PLAN.md T-301..T-304, T-809
- **Write route:** none — every element goes through `apply`
- **Demo:** v1 Retired (Q1–Q6, 75 points), v2 Active (Q1–Q8, 83), v3 Draft (Q1–Q9, 93, last changed by admin.wanda). Started inspections keep their version.

## Field-level validation & edge cases
| Field / action | Rule | Error path the user sees |
|---|---|---|
| Code | required, not only spaces, ≤ 200, unique in the version | "This code is already used in this version." |
| Text | required, not only spaces, ≤ 200 | message on the field |
| Severity | required: Critical, Major, Minor | message on the field |
| Points | whole number 1 to 25 | "Enter a whole number from 1 to 25." |
| Order | whole number; new question goes to the end (Q-05) | message on the field |
| Start Draft | only when no Draft exists (INV-06), also with two admins at once | "There is already a draft." |
| Save / remove question | only in a Draft; Revision equals the one read at opening (BR-50) | "The record has changed. Refresh the page and try again." |
| Activate | Draft only; not by the administrator who last changed or made it; at least one question (BR-19) | "Another administrator must activate this draft." / "Add at least one question first." |
| Active and Retired versions | read only for everyone | no edit buttons |
| Any write microflow | Administrator checked again in the flow; Auditor reads only | "You may not do this." |

## Golden-path data effects
| Action | Creates/changes | Associations that MUST be set |
|---|---|---|
| Start Draft | new ChecklistVersion (next number), copies of the Active questions; LastEditedBy; audit `Draft made` | Question to version, LastEditedBy |
| Add / change / remove question | Question; LastEditedBy = current user; audit `Draft changed`, one per question, number = version | Question to version, LastEditedBy |
| Activate | Draft becomes Active, previous Active Retired, ActivatedOn; audit `Activated` | ActivatedBy |

## Open business questions
- [x] none

## Document folder plan
- **Feature groups:** Versions

| Document | Folder |
|---|---|
| Checklist_*, ACT_Draft_Start, ACT_Version_Activate | `Versions` |
| Question_Edit, ACT_Question_* | `Versions` |

## Build steps
| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| 22 | ACT_Draft_Start, ACT_Question_Save/Remove, ACT_Version_Activate, Revision check | F003, BR-19 | mendix-microflows skill | UC-21 |
| 23 | 3 pages, module gate and LOOK | access table | mendix-pages skill | UC-21 |

## Ready-check
- [x] every field has its rule and error path
- [x] every action lists its data effects
- [x] no open business question
- [x] every document has a folder
