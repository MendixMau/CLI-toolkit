# Module Brief — Establishments

- **Dependency order:** 2 (depends on: Core) · **Build status:** built, checked against the model 2026-12-26
- **Pointers:** BRD F002 · plan rows 08, 16–20 · access: plan "Role to access" table · screens: design/interaction-model.md (Establishment_Overview, _Detail, _Edit, ContactLink_New, Conflict_Overview, _New, _End) · tests: TEST-PLAN.md T-201..T-207
- **Write route:** none — every element goes through `apply`

## Field-level validation & edge cases
| Field / action | Rule | Error path the user sees |
|---|---|---|
| Name, address | required, not only spaces, ≤ 200 | "Enter a name." / "Enter an address." on the field, typed values stay |
| Type, risk class, size | required | message on the field |
| Code, district, rating, next due date | set by the app (E-008 next; lead's district; none; today + 30 moved to a working day, BR-08); no delete | shown read only |
| Save establishment | Revision equals the one read at opening (BR-50); own district; no active conflict (BR-06) | "The record has changed. Refresh the page and try again." |
| Contact link | contact required; same pair once (INV-03) | "This contact is already linked." |
| Conflict: establishment, reason | both required; reason ≤ 2000; inspector and lead: own district only; legal officer: any | message on the field |
| Declare conflict | no second active one (INV-04); refused while the user has an inspection there In progress or Submitted (BR-05) | "You already have an active conflict with this establishment." / "You have an open inspection here. A team lead must cancel or approve it first." |
| End conflict | Administrator, end reason required, only an active one (BR-07) | message on the field; already ended: "The record has changed. Refresh the page and try again." |
| List search and filters | part of code or name, any case; district, rating | no rows: "No establishments match." |
| Any write microflow | role and district checked again in the flow | "You may not do this." |

## Golden-path data effects
| Action | Creates/changes | Associations that MUST be set |
|---|---|---|
| Add establishment | Establishment with code, NextDueDate; audit `Added` | District |
| Change establishment | values, Revision + 1; audit `Changed` | none new |
| Add / remove contact link | ContactLink (LinkedOn) created or deleted; audit `Added` / `Removed`, number = establishment code | ContactLink_Profile, ContactLink_Establishment |
| Declare conflict | Conflict Active, StartDate today; audit `Declared`; own Planned inspections there lose the inspector, one `Assigned` line each (done by Inspections, plan row 26 or its sub flow) | Conflict_Profile, Conflict_Establishment |
| End conflict | Active false, EndDate today, EndReason; audit `Ended`; no inspector restored | none |

## Open business questions
- [x] none

## Document folder plan
- **Feature groups:** Establishment, Conflict

| Document | Folder |
|---|---|
| Establishment_*, ContactLink_New, ACT_Establishment_Save, ACT_ContactLink_* | `Establishment` |
| Conflict_*, ACT_Conflict_*, SUB_Conflict_Has | `Conflict` |

## Build steps
| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| 17 | overview, detail, edit, ACT_Establishment_Save | F002 UC-02 | mendix-microflows skill | UC-02 |
| 18 | ContactLink_New, add and remove flows | F002 UC-03 | mendix-pages skill | UC-03 |
| 19 | conflict pages and flows, SUB_Conflict_Has, row access | BR-03 to 07 | mendix-security skill | UC-06, UC-07 |
| 20 | module gate and LOOK (7 pages) | access table | module-review.md | proof |

## Ready-check
- [x] every field has its rule and error path
- [x] every action lists its data effects
- [x] no open business question
- [x] every document has a folder
