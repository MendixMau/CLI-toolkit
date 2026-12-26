# SafePlate: architecture blueprint

One Mendix 11.18 app, one module `FoodSafety`, one external service (LabLink over HTTP). No Marketplace import beyond the blank app.

## Layer diagram

```mermaid
flowchart TD
  subgraph UI
    P1[Pages per role] --> P2[Popup forms on form objects]
  end
  subgraph Logic[Microflows]
    L1[ACT_ actions: lock, fresh read, check, write, audit]
    L2[SUB_ shared: working days, score, amount, close]
    L3[SE_ scheduled: 02:00 daily, 10 minutes laboratory]
  end
  subgraph Data
    D1[(20 entities, row rules per role and conflict)]
  end
  LAB[LabLink REST]
  P2 --> L1 --> L2 --> D1
  L3 --> L2
  L2 -. HTTP, 5 s limit .-> LAB
```

## Wiring diagram

```mermaid
flowchart LR
  Start --> Domain --> Shared[Lock, dates, audit] --> Establishments --> Inspections --> Samples --> Approval --> Actions --> Penalties --> Daily --> Dashboard
```

Only one module, so there is no cross-module association. Build order is the arrow order.

## Entity diagram

```mermaid
erDiagram
  Profile }o--|| District : Profile_District
  Establishment }o--|| District : Establishment_District
  ContactLink }o--|| Profile : ContactLink_Contact
  ContactLink }o--|| Establishment : ContactLink_Establishment
  Conflict }o--|| Profile : Conflict_User
  Conflict }o--|| Establishment : Conflict_Establishment
  ChecklistQuestion }o--|| ChecklistVersion : ChecklistQuestion_ChecklistVersion
  Inspection }o--|| Establishment : Inspection_Establishment
  Inspection }o--|| Profile : Inspection_Inspector
  Inspection }o--|| ChecklistVersion : Inspection_ChecklistVersion
  Inspection }o--|| Profile : Inspection_Approver
  Answer }o--|| Inspection : Answer_Inspection
  Answer }o--|| ChecklistQuestion : Answer_ChecklistQuestion
  Sample }o--|| Inspection : Sample_Inspection
  LabLogLine }o--|| Sample : LabLogLine_Sample
  CorrectiveAction }o--|| Inspection : CorrectiveAction_Inspection
  ExtensionRequest }o--|| CorrectiveAction : ExtensionRequest_CorrectiveAction
  Penalty }o--|| Inspection : Penalty_Inspection
  Penalty }o--|| Profile : Penalty_Proposer
  Penalty }o--|| Profile : Penalty_FirstApprover
  Penalty }o--|| Profile : Penalty_SecondApprover
```

| Entity | Why an entity |
|---|---|
| District | own life and referenced (SPEC.md section 3) |
| Profile | own life and referenced (SPEC.md section 3) |
| Establishment | own life and referenced (SPEC.md section 3) |
| ContactLink | own life and referenced (SPEC.md section 3) |
| Conflict | own life and referenced (SPEC.md section 3) |
| ChecklistVersion | own life and referenced (SPEC.md section 3) |
| ChecklistQuestion | own life and referenced (SPEC.md section 3) |
| Holiday | own life and referenced (SPEC.md section 3) |
| Settings | own life and referenced (SPEC.md section 3) |
| AuditLine | own life and referenced (SPEC.md section 3) |
| AppState | one row: the lock all changes take first, the counters for numbers, the last laboratory sequence |
| Inspection | own life and referenced (SPEC.md section 3) |
| Answer | own life and referenced (SPEC.md section 3) |
| Sample | own life and referenced (SPEC.md section 3) |
| LabLogLine | own life and referenced (SPEC.md section 3) |
| LabEvent | ids of laboratory events already received (BR-33) |
| CorrectiveAction | own life and referenced (SPEC.md section 3) |
| ExtensionRequest | own life and referenced (SPEC.md section 3) |
| Penalty | own life and referenced (SPEC.md section 3) |
| ExportFile | the CSV as a file the browser can download |

States, severities, kinds and outcomes are enumerations: fixed values without data of their own.

## State diagrams (status enumeration plus microflows, no native workflow)

```mermaid
stateDiagram-v2
  [*] --> Planned : Planned by lead, daily run or app
  Planned --> Planned : Assigned, Rescheduled by lead
  Planned --> InProgress : Started by assigned inspector
  InProgress --> Submitted : Submitted by assigned inspector
  Submitted --> InProgress : Returned by lead
  Submitted --> Approved : Approved by lead
  Approved --> Closed : Closed by app
  Planned --> Cancelled : Cancelled by lead
  InProgress --> Cancelled : Cancelled by lead
  Submitted --> Cancelled : Cancelled by lead
```

```mermaid
stateDiagram-v2
  [*] --> New : Taken
  New --> Sent : 200 or 202
  New --> Retry : technical failure
  New --> Rejected : other 4xx
  Retry --> Sent : synchronisation
  Retry --> Failed : 4th failure
  Retry --> Rejected : other 4xx
  Failed --> Sent : handed in again
  Rejected --> Sent : handed in again, new id
  Sent --> Completed : result
  Retry --> Completed : result
  Failed --> Completed : result
  New --> Cancelled : reason
  Retry --> Cancelled : reason
  Failed --> Cancelled : reason
  Rejected --> Cancelled : reason
```

```mermaid
stateDiagram-v2
  [*] --> Open : approval
  Open --> Overdue : daily run
  Open --> Reported : contact
  Overdue --> Reported : contact
  Reported --> Verified : inspector or lead
  Reported --> Open : rejected, in time
  Reported --> Overdue : rejected, too late
```

```mermaid
stateDiagram-v2
  [*] --> Draft : legal officer
  Draft --> Proposed : creator
  Draft --> Cancelled : creator
  Proposed --> Draft : withdrawn or returned
  Proposed --> Approved : other officer, below threshold
  Proposed --> AwaitingSecond : other officer, threshold or more
  AwaitingSecond --> Approved : lead who did not approve the inspection
  AwaitingSecond --> Draft : withdrawn or returned
  Approved --> Late : daily run
  Approved --> Settled : legal officer
  Late --> Settled : legal officer
```

Why no native workflow: every step is one person pressing one button on one record, the specification gives closed state tables, and the audit line must carry its own event words.

## Cross-persona journeys

```mermaid
sequenceDiagram
  participant Lead as Team lead
  participant Insp as Inspector
  participant Lab as LabLink
  participant Biz as Business contact
  participant Legal as Legal officer
  Lead->>Insp: plan and assign
  Insp->>Lab: hand in sample
  Lab-->>Insp: result at synchronisation
  Insp->>Lead: submit
  Lead->>Biz: approve, actions with deadlines
  Biz->>Insp: report done
  Insp->>Insp: verify, inspection closes
  Legal->>Legal: propose penalty when overdue, other officer approves
  Legal->>Lead: second approval from the threshold
```

| Journey id | Name | Personas involved | Modules touched |
|---|---|---|---|
| J-01 | Plan, inspect, submit, approve | Team lead, Inspector | FoodSafety |
| J-02 | Sample to result, with every laboratory failure | Inspector, Administrator | FoodSafety |
| J-03 | Report, verify, close | Business contact, Inspector | FoodSafety |
| J-04 | Extension asked and decided | Business contact, Team lead | FoodSafety |
| J-05 | Penalty proposed, approved twice, settled | Legal officers, Team lead | FoodSafety |
| J-06 | Conflict declared and ended | Inspector, Administrator | FoodSafety |
| J-07 | Daily run, dashboard, export, audit | Administrator, Auditor | FoodSafety |

## Decisions that shape the build

1. **One lock.** Every change first updates the one `AppState` row in the database and so waits for any other change. It holds over two runtime nodes, gives numbers without gaps and makes BR-51 true in one place. No HTTP call runs while the lock is held.
2. **A hand-in is three steps:** mark the sample busy and fix its request id (commit), call the laboratory (at most 5 seconds, no lock), lock again and record the outcome.
3. **No client writes on stored data.** Forms work on form objects; the acting user is always the signed-in user.
4. **Row rules in entity access**, so lists, searches, counts, exports and addresses follow BR-03 and BR-06 by themselves.
5. **Dates are UTC** (attributes not localised); a calendar date is stored as 00:00 UTC.
6. **Demo users** are created at the first start from a constant that only the start script fills from `DEMO_PW`.

## Security and role model

Inspector, TeamLead, LegalOfficer, Contact, Auditor, Administrator (one module role per user role). No anonymous access. A user has one role.

| Entity | Who reads which rows |
|---|---|
| District | all roles read Name |
| Profile | every internal role reads name and full name; a contact only the own profile |
| Establishment | Lead, Inspector own district (Inspector and Lead also conflicts stay visible); Legal, Auditor, Administrator all; Contact linked |
| ContactLink | Lead own district; Administrator, Auditor all; Contact own |
| Conflict | own rows for Inspector, Lead, Legal; Administrator, Auditor all |
| ChecklistVersion | Administrator, Auditor all; others through an inspection they see |
| ChecklistQuestion | as ChecklistVersion |
| Holiday | all internal roles read |
| Settings | Administrator, Auditor read |
| AuditLine | Auditor all; Administrator without inspection, sample, action, request, penalty lines |
| AppState | nobody |
| Inspection | BR-03 per role and never with an active conflict (BR-06); Contact without approver, reasons |
| Answer | as Inspection; Contact only Non-compliant |
| Sample | as Inspection; not Contact |
| LabLogLine | Administrator, Auditor all; others lines of samples they see |
| LabEvent | nobody |
| CorrectiveAction | as Inspection (Approved and Closed) |
| ExtensionRequest | as CorrectiveAction |
| Penalty | Legal all, Lead own district, Auditor all, Contact Approved, Late, Settled with limited members; never with an active conflict |
| ExportFile | only the user who made it |

## Volumes and other quality needs

Hundreds of establishments, thousands of inspections, tens of thousands of audit lines, tens of users at the same time (assumed). Lists page by 20 on the database, with an index on every filter and sort attribute. Laboratory answer limit 5 seconds, outcome on screen within 10 (BR-29).

## Integration contract: LabLink

| Call | Time limit | Outcome |
|---|---|---|
| POST /samples | 5 s in total | 200, 202 Sent; other 4xx Rejected; everything else technical failure |
| GET /results?since=n | 5 s in total | 200 with readable JSON Accepted; everything else technical failure, nothing recorded |

No authentication. The base URL is the setting. Test double: the supplied mock.
