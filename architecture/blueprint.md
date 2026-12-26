# SafePlate: architecture blueprint

Date 2026-12-26. Status ASSUMED (consentBy: auto-mode). Source: `sources/SPEC.md` 1.0 and the BRDs F001 to F009. `blueprint.html` is generated from this file.

## 1. The shape in one paragraph

One Mendix app, seven business modules and the generated AppShell. All changes go through microflows that take one lock, read the record again, check state and rights, write the change and exactly one audit line. Roles have read access only; what a user may see is decided by entity access, never by a page. One outside service, LabLink, is called from the Laboratory module alone.

## 2. Layers

```mermaid
flowchart TB
  subgraph Experience
    Oversight
    AppShell
  end
  subgraph Process
    Inspections
    Laboratory
    Penalties
  end
  subgraph Foundation
    Establishments
    Checklists
    Core
  end
  Experience --> Process --> Foundation
  Laboratory -->|REST, 5 s limit| LabLink[(LabLink)]
```

## 3. Modules

| Module | Purpose | BRDs | Uses | Why it is a module |
|---|---|---|---|---|
| Core | Users and districts, working days, settings, numbering, the write lock and the audit trail | F001 | none | Everything other modules lean on and nothing that knows an inspection. |
| Establishments | Establishments, contact links and conflicts of interest | F002 | Core | Who may see which business is decided here; every other module follows this link for its access rules. |
| Checklists | Checklist versions and their questions | F003 | Core | Own life cycle (draft, active, retired) and own users (administrators). |
| Inspections | Planning, answers, scoring, approval, corrective actions and extensions | F004, F005, F007 | Core, Establishments, Checklists, Laboratory, Penalties | One chain of decisions on one inspection; splitting actions off would make approval and closing cross-module transactions. |
| Laboratory | Samples, the LabLink calls, the synchronisation and the laboratory log | F006 | Core, Establishments, Inspections | The only module that talks to the outside; a failing laboratory stays in here. |
| Penalties | Penalties: calculation, two approvals, settlement | F008 | Core, Establishments, Inspections | Own roles, own life cycle, own money rules. |
| Oversight | Dashboard, CSV export and daily processing | F009 | Core, Establishments, Inspections, Laboratory, Penalties | Reads and drives all modules; nothing depends on it. |

The Inspections and Laboratory modules depend on each other on purpose: approval needs the samples, a result needs the score. Each side calls the other only through a `SUB_` microflow (`SUB_Inspection_Score`, `SUB_Samples_CancelForInspection`).

## 4. Wiring

Solid: microflow call. Dotted: association across modules.

```mermaid
flowchart LR
  Establishments --> Core
  Checklists --> Core
  Inspections --> Core
  Inspections --> Establishments
  Inspections --> Checklists
  Inspections --> Laboratory
  Inspections --> Penalties
  Laboratory --> Core
  Laboratory --> Establishments
  Laboratory --> Inspections
  Penalties --> Core
  Penalties --> Establishments
  Penalties --> Inspections
  Oversight --> Core
  Oversight --> Establishments
  Oversight --> Inspections
  Oversight --> Laboratory
  Oversight --> Penalties
  Establishments -.->|Establishment to District| Core
  Checklists -.->|ChecklistVersion to Profile| Core
  Inspections -.->|Inspection to Establishment| Establishments
  Inspections -.->|Inspection to Profile| Core
  Inspections -.->|Inspection to ChecklistVersion| Checklists
  Laboratory -.->|Sample to Inspection| Inspections
  Penalties -.->|Penalty to Inspection| Inspections
  Penalties -.->|Penalty to Profile| Core
```

## 5. Entity relations per module

### Core

```mermaid
erDiagram
  District ||--o{ Profile : "n:1"
  District {
    string key
  }
  Profile {
    string key
  }
  Holiday {
    string key
  }
  AppSettings {
    string key
  }
  AuditLine {
    string key
  }
  NumberSeries {
    string key
  }
  WriteLock {
    string key
  }
```

- `Core.Profile` to `Core.District` (n:1): Inspectors and team leads belong to one district; the other roles have none.

### Establishments

```mermaid
erDiagram
  District ||--o{ Establishment : "n:1"
  Profile ||--o{ ContactLink : "n:1"
  Establishment ||--o{ ContactLink : "n:1"
  Profile ||--o{ Conflict : "n:1"
  Establishment ||--o{ Conflict : "n:1"
  Establishment {
    string key
  }
  ContactLink {
    string key
  }
  Conflict {
    string key
  }
```

- `Establishments.Establishment` to `Core.District` (n:1): The district decides who sees the establishment (BR-03).
- `Establishments.ContactLink` to `Core.Profile` (n:1): The business contact; a link entity because each pair exists once and is audited.
- `Establishments.ContactLink` to `Establishments.Establishment` (n:1): The linked establishment.
- `Establishments.Conflict` to `Core.Profile` (n:1): The person who declared it.
- `Establishments.Conflict` to `Establishments.Establishment` (n:1): What the person must stay out of (BR-06).

### Checklists

```mermaid
erDiagram
  ChecklistVersion ||--o{ Question : "n:1"
  Profile ||--o{ ChecklistVersion : "n:1"
  ChecklistVersion {
    string key
  }
  Question {
    string key
  }
```

- `Checklists.Question` to `Checklists.ChecklistVersion` (n:1): Questions live and die with their version.
- `Checklists.ChecklistVersion` to `Core.Profile` (n:1): Last edited by and activated by: two people by rule BR-19.

### Inspections

```mermaid
erDiagram
  Establishment ||--o{ Inspection : "n:1"
  Profile ||--o{ Inspection : "n:1"
  ChecklistVersion ||--o{ Inspection : "n:1"
  Inspection ||--o{ Answer : "n:1"
  Inspection ||--o{ CorrectiveAction : "n:1"
  CorrectiveAction ||--o{ ExtensionRequest : "n:1"
  Profile ||--o{ ExtensionRequest : "n:1"
  Inspection {
    string key
  }
  Answer {
    string key
  }
  CorrectiveAction {
    string key
  }
  ExtensionRequest {
    string key
  }
```

- `Inspections.Inspection` to `Establishments.Establishment` (n:1): Every access rule on an inspection runs through this link.
- `Inspections.Inspection` to `Core.Profile` (n:1): Two links: the inspector and the lead who approved.
- `Inspections.Inspection` to `Checklists.ChecklistVersion` (n:1): Fixed at the start (BR-13).
- `Inspections.Answer` to `Inspections.Inspection` (n:1): A snapshot of the question plus the answer, so checklists need not be readable to inspectors.
- `Inspections.CorrectiveAction` to `Inspections.Inspection` (n:1): Made at approval (BR-21).
- `Inspections.ExtensionRequest` to `Inspections.CorrectiveAction` (n:1): At most one ever per action (BR-25); a list link keeps the history readable.
- `Inspections.ExtensionRequest` to `Core.Profile` (n:1): The lead who decided.

### Laboratory

```mermaid
erDiagram
  Inspection ||--o{ Sample : "n:1"
  Sample ||--o{ LabLogLine : "n:1"
  Sample {
    string key
  }
  LabLogLine {
    string key
  }
  LabEvent {
    string key
  }
  LabState {
    string key
  }
```

- `Laboratory.Sample` to `Inspections.Inspection` (n:1): A sample follows the visibility of its inspection.
- `Laboratory.LabLogLine` to `Laboratory.Sample` (n:1): Empty for a fetch and for an unknown request id.

### Penalties

```mermaid
erDiagram
  Inspection ||--o{ Penalty : "n:1"
  Profile ||--o{ Penalty : "n:1"
  Penalty {
    string key
  }
```

- `Penalties.Penalty` to `Inspections.Inspection` (n:1): At most one penalty that is not cancelled (BR-35).
- `Penalties.Penalty` to `Core.Profile` (n:1): Three links: proposed by, first approver, second approver.

### Oversight

```mermaid
erDiagram
  CsvExport {
    string key
  }
```


## 6. Life cycles

What is not drawn is not possible (SPEC §5). The name before the bracket is the audit event.

### Inspection (Inspections)

```mermaid
stateDiagram-v2
  [*] --> Planned: Planned (Lead, daily run, app)
  Planned --> Planned: Assigned, Rescheduled (Lead)
  Planned --> InProgress: Started (assigned inspector)
  InProgress --> Submitted: Submitted (assigned inspector)
  Submitted --> InProgress: Returned (Lead)
  Submitted --> Approved: Approved (Lead)
  Approved --> Closed: Closed (app)
  Planned --> Cancelled: Cancelled (Lead)
  InProgress --> Cancelled: Cancelled (Lead)
  Submitted --> Cancelled: Cancelled (Lead)
  Closed --> [*]
  Cancelled --> [*]
```

### Sample (Laboratory)

```mermaid
stateDiagram-v2
  [*] --> New: Taken (assigned inspector)
  New --> Sent: Handed in, accepted (inspector)
  New --> Retry: Handed in, technical failure
  New --> Rejected: Handed in, refused by the laboratory
  Retry --> Sent: Handed in (synchronisation)
  Retry --> Failed: fourth technical failure (synchronisation)
  Retry --> Rejected: refused (synchronisation)
  Failed --> Sent: Handed in (inspector or lead)
  Failed --> Retry: technical failure
  Failed --> Rejected: refused
  Rejected --> Sent: Handed in with a new request id (inspector)
  Rejected --> Retry: technical failure
  Sent --> Completed: Result received (synchronisation)
  Retry --> Completed: Result received
  Failed --> Completed: Result received
  New --> Cancelled: Cancelled (inspector, lead, app)
  Retry --> Cancelled: Cancelled
  Failed --> Cancelled: Cancelled
  Rejected --> Cancelled: Cancelled
  Completed --> [*]
  Cancelled --> [*]
```

### CorrectiveAction (Inspections)

```mermaid
stateDiagram-v2
  [*] --> Open: Created (app, at approval)
  Open --> Overdue: Became overdue (daily run)
  Open --> Open: Extension granted (Lead)
  Open --> Reported: Reported done (contact)
  Overdue --> Reported: Reported done (contact)
  Reported --> Verified: Verified (inspector or lead)
  Reported --> Open: Rejected, deadline not passed (inspector or lead)
  Reported --> Overdue: Rejected, deadline passed (inspector or lead)
  Verified --> [*]
```

### Penalty (Penalties)

```mermaid
stateDiagram-v2
  [*] --> Draft: Created (legal officer)
  Draft --> Draft: Changed (creator)
  Draft --> Proposed: Proposed (creator)
  Draft --> Cancelled: Cancelled (creator, or another officer when the creator has a conflict)
  Proposed --> Draft: Withdrawn (creator), Returned (other officer)
  Proposed --> Approved: First approval under the threshold (other officer)
  Proposed --> AwaitingSecondApproval: First approval, threshold or more
  AwaitingSecondApproval --> Approved: Second approval (Lead)
  AwaitingSecondApproval --> Draft: Returned (Lead), Withdrawn (creator)
  Approved --> Late: Became late (daily run)
  Approved --> Settled: Settled (any legal officer)
  Late --> Settled: Settled (any legal officer)
  Settled --> [*]
  Cancelled --> [*]
```

Native workflows designed: 0. The counts are in `workflow-count.md`.

## 7. Journeys across roles

| Journey id | Name | Personas involved | Modules touched |
|---|---|---|---|
| J-01 | A visit from planning to closing | Team lead, Inspector, Business contact | Inspections, Establishments, Checklists |
| J-02 | A sample from kitchen to rating | Inspector, Laboratory, Team lead | Laboratory, Inspections |
| J-03 | More time for a business | Business contact, Team lead | Inspections |
| J-04 | A penalty with four eyes, or six | Administrator, Legal officer, Team lead, Business contact | Oversight, Penalties, Inspections |
| J-05 | A conflict of interest | Inspector, Administrator, Team lead | Establishments, Inspections |
| J-06 | A new checklist version | Administrator (two people) | Checklists, Inspections |
| J-07 | Oversight | Auditor, Team lead | Oversight, Core |

### J-01 A visit from planning to closing

```mermaid
sequenceDiagram
  participant L as Team lead
  participant A as SafePlate
  participant I as Inspector
  participant C as Business contact
  L->>A: plan inspection, assign inspector
  I->>A: start, answer, submit
  L->>A: approve
  A-->>C: rating and corrective actions visible
  C->>A: report each action done
  I->>A: verify
  A-->>L: inspection Closed
```

### J-02 A sample from kitchen to rating

```mermaid
sequenceDiagram
  participant I as Inspector
  participant A as SafePlate
  participant X as LabLink
  participant L as Team lead
  I->>A: take a sample and hand it in
  A->>X: POST /samples
  L->>A: synchronise
  A->>X: GET /results
  A-->>L: result, final score and rating again
  L->>A: approve
```

### J-03 More time for a business

```mermaid
sequenceDiagram
  participant C as Business contact
  participant A as SafePlate
  participant L as Team lead
  C->>A: ask for an extension
  L->>A: grant or refuse
  A-->>C: new deadline or reason
```

### J-04 A penalty with four eyes, or six

```mermaid
sequenceDiagram
  participant D as Administrator
  participant A as SafePlate
  participant G as Legal officer
  participant H as Other legal officer
  participant L as Team lead
  participant C as Business contact
  D->>A: run daily processing
  G->>A: create and propose
  H->>A: first approval by another officer
  L->>A: second approval from the threshold
  A-->>C: penalty visible
  G->>A: settle
```

### J-05 A conflict of interest

```mermaid
sequenceDiagram
  participant I as Inspector
  participant A as SafePlate
  participant L as Team lead
  participant D as Administrator
  I->>A: declare
  A-->>L: planned inspections lose their inspector
  D->>A: end with a reason
  A-->>I: rows visible again
```

### J-06 A new checklist version

```mermaid
sequenceDiagram
  participant D as Administrator
  participant A as SafePlate
  participant E as Second administrator
  participant I as Inspector
  D->>A: draft, change questions
  E->>A: activate (somebody else)
  I->>A: start: gets the new version
```

### J-07 Oversight

```mermaid
sequenceDiagram
  participant U as Auditor
  participant A as SafePlate
  U->>A: dashboard, filter by district
  U->>A: export CSV
  U->>A: read the audit trail
```

## 8. Rules the whole app follows

| Concern | Decision | Rules |
|---|---|---|
| Changing state | One lock row (`Core.WriteLock`) is written first, then the record is read again and checked; a refusal writes nothing | BR-50, BR-51 |
| Rights | Entity access read only for every role; `SUB_..._Rights` decides which buttons show and is asked again after the lock | BR-03, BR-06 |
| District | XPath from the record to the establishment to the district to the signed-in profile | BR-03 |
| Conflict | XPath `not(... active conflict of this user ...)` on every record under an establishment | BR-06 |
| Forms | Pages edit a form object that is not stored; the save microflow checks it and writes | BR-52 |
| Stale forms | The form carries the revision of the record; a different revision refuses the save | BR-50 |
| Audit | `Core.SUB_Audit_Write`, one call per event, same transaction | BR-48 |
| Numbers | `Core.SUB_NextNumber`, under the lock | SPEC §3 |
| Time | UTC everywhere; dates stored without a time shift | README |
| Laboratory | The call runs outside the lock with a lease on the attempt; request id made when the sample is taken | BR-28 to BR-33 |
| Daily run | Scheduled event at 02:00 UTC and a button, one microflow with a date | BR-40 to BR-43 |

## 9. Integration

| Call | When | Limit | Good | Bad |
|---|---|---|---|---|
| `POST {base}/samples` | hand in by a user; one per Retry sample in a synchronisation | 5 s | 200 or 202: Sent | other 4xx: Rejected with the laboratory's message; everything else: Retry, the fourth time Failed |
| `GET {base}/results?since=n` | second step of a synchronisation | 5 s | events processed one by one, then the sequence moves | sequence stays, message to the user |

No sign-in and no secret: the contract has none.

## 10. Volumes and non-functional needs

Some thousands of inspections a year, tens of users at a time. Indexes on numbers, codes, states, planned date, deadline and logged-at. Lists show 20 rows a page.

## 11. Open issues

| Id | Issue | Owner | State |
|---|---|---|---|
| OI-1 | The trial licence of the runtime allows a small number of sessions and stops after some hours | build | known, in RUN.md |
| OI-2 | 25 decisions were assumed by auto-mode; a person confirms them before a release | coordinator | open by design |
