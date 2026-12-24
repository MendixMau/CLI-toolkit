# Module Brief — Core

- **Dependency order:** 1 (depends on: none) · **Build status:** not started
- **Pointers:** BRD F001 · plan rows 02–10 · access: plan Step 6 table and `architecture/blueprint.md` "Roles and access" · screens: `design/interaction-model.md` · tests: TEST-PLAN.md T-01 to T-06
- **Write route:** none — every element goes through `apply`; Java bodies and theme files are written on disk, the CLI has no form for them

## Field-level validation & edge cases
| Field / action | Rule | Error path the user sees |
|---|---|---|
| Establishment name, address, type, risk class, size | mandatory, texts trimmed, at most 200 (BR-08, BR-52) | message on the field, form stays, nothing saved |
| Establishment save | user is a lead of the district without an active conflict; version equals the stored one (BR-06, BR-50) | "This record has changed since you opened it…" |
| Contact link | both chosen, pair new, administrator (BR-09) | message on the field |
| Conflict declare | establishment and reason; no second active one; no own inspection In progress or Submitted (BR-05) | message on the field, form stays |
| Conflict end | active, reason (BR-07) | message on the field |
| Holiday | date and name; date new (BR-01) | message on the field |
| Settings | URL starts with http:// or https://, at most 200; rates and threshold whole, 0 to 5000; version (BR-27, BR-36, BR-50) | message on the field |

## Golden-path data effects
| Action | Creates/changes | Associations that MUST be set |
|---|---|---|
| New establishment | Establishment with next E-number, due date today + 30 moved to a working day, audit `Added` | Establishment_District = district of the lead |
| Link | ContactLink, audit `Added` | ContactLink_Contact, ContactLink_Establishment |
| Declare | Conflict active, own Planned inspections lose their inspector, audit `Declared` and `Assigned` | Conflict_User, Conflict_Establishment |
| End | Conflict end date, reason, audit `Ended` | none new |
| Any state change | Mutex row updated first; one AuditLine in the same transaction | none |

## Open business questions
- none

## Document folder plan
- **Feature groups:** Foundation, Establishments, Conflicts, Administration, Audit

| Document | Folder |
|---|---|
| SUB_Lock, SUB_Audit, SUB_NextNumber, SUB_Today, SUB_IsWorkingDay, SUB_AddWorkingDays, SUB_ToWorkingDay, SUB_Me, SUB_MayActAsLead, SUB_HasConflict, JA_*, TEST_* | `Foundation` |
| *_Establishment_*, *_ContactLink_* | `Establishments` |
| *_Conflict_* | `Conflicts` |
| *_Holiday_*, *_Settings_*, Admin_Settings | `Administration` |
| Audit_Overview, *_Audit_* | `Audit` |

## Build steps
| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| 02 | roles, enumerations, entities, rules | none | — | plan 02 |
| 06 | Foundation flows, testflow U-01 | Core.Mutex, Core.Counter, Core.Holiday, Core.AuditLine | — | plan 06 |
| 07 | Establishment pages and flows | Core.Establishment, Core.ContactLink | — | UC-02, UC-03 |
| 08 | Conflict pages and flows | Core.Conflict, Inspections.Inspection | Core.ACT_Establishment_Save | UC-06, UC-07 |
| 09 | Holiday and settings pages and flows | Core.Holiday, Core.Settings | Core.ACT_Establishment_Save | UC-22 |
| 10 | Audit page | Core.AuditLine | Core.Establishment_Overview | UC-24 |

## Ready-check
- [x] Every pointer resolves
- [x] Every attribute and action this phase builds has a validation row
- [x] Every create/change action this phase builds has a golden-path row naming its associations
- [x] No open business question blocks the elements in this build phase
- [x] Write route stated
- [x] Folder plan names the module's feature groups
- [x] Build steps has a row for every document
