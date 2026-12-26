# Core

**Purpose.** Users and districts, working days, settings, numbering, the write lock and the audit trail.

**Why a module.** Everything other modules lean on and nothing that knows an inspection.

**BRDs.** F001. **Uses.** none.

## Entities

| Entity | Stored | Attributes |
|---|---|---|
| District | yes | Name |
| Profile | yes | FullName, RoleName |
| Holiday | yes | HolidayDate, Name |
| AppSettings | yes | LabBaseUrl, AutoSync, RateCritical, RateMajor, RateMinor, SecondApprovalThreshold, Revision |
| AuditLine | yes | LoggedAt, UserName, RecordKind, RecordNumber, EventName, OldState, NewState, Detail |
| NumberSeries | yes | SeriesKey, LastNumber |
| WriteLock | yes | Tick |

## Associations

- `Core.Profile` to `Core.District` (n:1): Inspectors and team leads belong to one district; the other roles have none.

## Pages

| Page | Purpose |
|---|---|
| Home | What waits for this user |
| Administration | Holidays and settings |
| Holiday_New | Add a holiday |
| Settings_Edit | Edit the settings |
| AuditTrail | Read the audit trail |

## Microflows

- `ACT_Holiday_Save`: Add a holiday
- `ACT_Holiday_Remove`: Remove a holiday
- `ACT_Settings_Save`: Save the settings with a stale check
- `SUB_Audit_Write`: Write one audit line
- `SUB_NextNumber`: Next number of a kind
- `SUB_TakeLock`: Serialise state changes
- `SUB_WorkingDays_Add`: n working days after a date
- `SUB_WorkingDay_MoveTo`: Move a date to a working day
