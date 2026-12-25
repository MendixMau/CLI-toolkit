# Module Brief — Core
- **Dependency order:** 1 (depends on: none) · **Build status:** in progress
- **Pointers:** BRD F001 · plan rows 01-08 · access: the plan's role-to-access table · screens: design/interaction-model.md (Establishment_Overview, Conflict_Overview, Administration, AuditTrail_Overview) · tests: TEST-PLAN.md T-01 to T-05
- **Write route:** none — every element goes through `apply`

## Field-level validation & edge cases
| Field / action | Rule | Error path the user sees |
|---|---|---|
| Establishment name, address | required, not only spaces, at most 200 (BR-08) | message in the form, nothing saved |
| Establishment type, risk class, size | required | message in the form |
| Establishment save | EditNo in the form equals the stored one (BR-50) | "Somebody else has changed this establishment. Open it again to see the change." |
| Contact link | pair exists once (BR-09) | "This contact is already linked." |
| Conflict reason | required, at most 2000; own district for inspector and lead; no second active one; no own inspection In progress or Submitted (BR-05) | message in the form |
| End conflict | administrator, reason required, still active (BR-07) | message in the dialog |
| Holiday | date required and unique, name required | message in the form |
| Settings | URL starts with http:// or https://; rates and threshold whole, 0 to 5000; EditNo check | message on the page, typed values stay |

## Golden-path data effects
| Action | Creates or changes | Associations that MUST be set |
|---|---|---|
| Save establishment | Establishment, code by counter, next due date today + 30 moved to a working day, audit line | Establishment_District |
| Link contact | ContactLink, audit line | ContactLink_AppUser, ContactLink_Establishment |
| Declare conflict | Conflict active from today, own Planned inspections lose the inspector, audit lines | Conflict_AppUser, Conflict_Establishment |
| End conflict | end date, end reason, audit line | — |
| Save settings, add or remove holiday | record and audit line | — |

## Open business questions
None.

## Document folder plan
| Document | Folder |
|---|---|
| Establishment_*, ContactLink_* | Establishments |
| Conflict_* | Conflicts |
| Settings, Holiday_* | Administration |
| AuditTrail_* | Audit |
| SUB_* shared rules | Common |

## Build steps
| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| r01-scaffold | the plan row of r01-scaffold | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |
| r02-core-domain | the plan row of r02-core-domain | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |
| r03-core-rules | the plan row of r03-core-rules | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |
| r04-establishments | the plan row of r04-establishments | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |
| r05-administration-audit | the plan row of r05-administration-audit | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |
| r07-conflicts | the plan row of r07-conflicts | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |

## Ready-check
- [x] Every pointer resolves
- [x] Every attribute and action has a validation row, every integration call its error-path rows
- [x] Every create or change action has a golden-path row naming its associations
- [x] No open business question blocks this module
- [x] Write route stated
- [x] Folder plan names the feature groups
- [x] Build steps cover every document
