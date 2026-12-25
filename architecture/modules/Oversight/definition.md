# Module: Oversight
**Layer:** UI
**Responsibility:** Start pages, establishment hub, dashboard, daily processing, CSV export and the demo data.

## Entities
| Entity | Persistent? | Key attributes | Notes |
|---|---|---|---|
| none of its own | — | — | helper objects only |

Form objects (non-persistent) carry every input; no persistent entity is writable by a client, except the remark of an answer.

## Key microflows
- DS_Dashboard
- ACT_Daily_Run
- SE_DailyProcessing
- ACT_Inspections_Export
- ASU_Startup (demo data and users)

## Pages / snippets
| Page | Type | Source screen |
|---|---|---|
| Home_Inspector | page | SC-01 |
| Home_Lead | page | SC-01 |
| Home_Legal | page | SC-01 |
| Home_Admin | page | SC-01 |
| MyEstablishments | page | SC-10 |
| Dashboard | page | SC-02 |
| DailyProcessing | page | SC-14 |
| Establishment_Detail | page | SC-04 |

## Security
Module roles Inspector, TeamLead, LegalOfficer, Contact, Auditor, Administrator; one user role maps to each.

## Dependencies
- **Imports (calls into):** Core, Inspections
- **Exposes (called by):** none
- **Cross-module associations:** none owned here
