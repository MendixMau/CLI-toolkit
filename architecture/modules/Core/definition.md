# Module: Core
**Layer:** Common
**Responsibility:** Keeps districts, users, establishments, contacts, conflicts, holidays, settings and the audit trail, and the shared rules (working days, numbers, lock, who may act).

## Entities
| Entity | Persistent? | Key attributes | Notes |
|---|---|---|---|
| District | yes | Name | — |
| AppUser | yes | RoleName, UserName, FullName | to District |
| Establishment | yes | Code, Name, Address, Kind, RiskClass, Size, CurrentRating, NextDueDate, EditNo | to District |
| ContactLink | yes | LinkKey | to AppUser, to Establishment |
| Conflict | yes | Reason, StartDate, EndDate, EndReason, IsActive | to AppUser, to Establishment |
| Holiday | yes | HolidayDate, Name | — |
| Settings | yes | LabBaseUrl, AutoSync, RateCritical, RateMajor, RateMinor, SecondApprovalThreshold, EditNo | — |
| AuditLine | yes | LoggedAt, UserName, RecordKind, RecordNumber, Event, OldState, NewState, Detail | — |

Form objects (non-persistent) carry every input; no persistent entity is writable by a client, except the remark of an answer.

## Key microflows
- ACT_Establishment_Save
- ACT_ContactLink_Save
- ACT_ContactLink_Remove
- ACT_Conflict_Declare (in Inspections, it also empties assignments)
- ACT_Settings_Save
- ACT_Holiday_Save
- ACT_Holiday_Remove
- SUB_Lock
- SUB_NextNumber
- SUB_Audit
- SUB_AddWorkingDays
- SUB_MoveToWorkingDay
- SUB_CanLead
- SUB_HasConflict

## Pages / snippets
| Page | Type | Source screen |
|---|---|---|
| Establishment_Overview | page | SC-03 |
| Establishment_Edit | popup | SC-04 |
| ContactLink_Add | popup | SC-14 |
| Conflict_Overview | page | SC-07 |
| Conflict_Declare | popup | SC-07 |
| Administration | page | SC-14 |
| Holiday_Add | popup | SC-14 |
| AuditTrail_Overview | page | SC-15 |

## Security
Module roles Inspector, TeamLead, LegalOfficer, Contact, Auditor, Administrator; one user role maps to each.

## Dependencies
- **Imports (calls into):** none
- **Exposes (called by):** `SUB_Lock`, `SUB_NextNumber`, `SUB_Audit`, `SUB_AddWorkingDays`, `SUB_MoveToWorkingDay`, `SUB_CanLead`, `SUB_HasConflict`; entities Establishment, AppUser, Settings
- **Cross-module associations:** none owned here
