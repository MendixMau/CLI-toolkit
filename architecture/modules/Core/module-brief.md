# Module Brief — Core

- **Dependency order:** 1 (depends on: none) · **Build status:** built, checked against the model 2026-12-26
- **Pointers:** BRD F001 · plan rows 02–06, 15 · access: plan "Role to access" table · screens: design/interaction-model.md (Home, Administration, Holiday_New, Settings_Edit, AuditTrail) · tests: TEST-PLAN.md T-101, T-102
- **Write route:** none — every element goes through `apply`

## Field-level validation & edge cases
| Field / action | Rule | Error path the user sees |
|---|---|---|
| Holiday date | required, unique (F001 Holiday) | "Choose a date." / "This date is already in the list." on the field, form stays |
| Holiday name | required, not only spaces, ≤ 200 | message on the field |
| Remove holiday | asks first; dates set earlier do not change (BR-01) | already gone: "The record has changed. Refresh the page and try again." |
| Laboratory address | required, starts with http:// or https://, ≤ 200 | message on the field |
| Rates, threshold | whole number 0 to 5000, required | "Enter a whole number from 0 to 5000." on the field |
| Save settings | revision must equal the one read at opening (BR-50) | "Somebody else has changed the settings since you opened them.", typed values stay |
| Audit filters | record kind, record number (part), user (part) | no rows: "No lines match these filters." |
| Any write microflow | role checked again in the flow, not only by grants | "You may not do this." |

## Golden-path data effects
| Action | Creates/changes | Associations that MUST be set |
|---|---|---|
| Add holiday | Holiday; one AuditLine `Added`, kind Holiday, number = date | none |
| Remove holiday | Holiday deleted; one AuditLine `Removed` | none |
| Save settings | AppSettings values, Revision + 1; one AuditLine `Changed`, number empty | none |
| Write audit line | AuditLine, user name from the session, `system` for scheduled work | none (names are copied) |
| Next number | NumberSeries.LastNumber + 1 under the write lock | none |
| Take lock | WriteLock.Tick + 1, first commit of each changing flow | none |

## Open business questions
- [x] none

## Document folder plan
- **Feature groups:** Administration, Audit, Shared, Home

| Document | Folder |
|---|---|
| ACT_Holiday_*, ACT_Settings_* | `Administration` |
| AuditTrail, SUB_Audit_Write | `Audit` |
| SUB_TakeLock, SUB_NextNumber, SUB_WorkingDay* | `Shared` |
| Home | `Home` |

## Build steps
| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| 02 | layout, theme, roles, security level, navigation, sign-in page | design/ds.css, brand.md | bin/ui-starter.scm | scaffold |
| 03 | 7 entities, 4 enumerations, shared flows, Java helpers | F001 domainEntities | mendix-domain-model skill | domain |
| 04 | Administration, Holiday_New, Settings_Edit, 3 save flows | rows 03 | mendix-pages skill | UC-22 |
| 05 | AuditTrail with filters | AuditLine | mendix-pages skill | UC-24 |
| 06 | skeleton proof | tests/lib.js | skills/walking-skeleton.md | proof |

## Ready-check
- [x] every field has its rule and error path
- [x] every action lists its data effects
- [x] no open business question
- [x] every document has a folder
