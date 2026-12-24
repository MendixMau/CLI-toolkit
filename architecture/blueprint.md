# SafePlate blueprint

One Mendix 11.18 app, one runtime, built-in database (run contract: no database server).

## Modules

| Module | Holds | Depends on |
|---|---|---|
| Core | districts, user profiles, establishments, contact links, conflicts, holidays, settings, audit, numbering, working days | nothing |
| Inspections | checklists, inspections, answers, samples and laboratory, corrective actions, extensions, the Penalty entity, closing | Core |
| Enforcement | penalty flows and pages, daily processing, dashboard, export, start page, demo data | Core, Inspections |

The Penalty entity stands in the Inspections domain model because closing an inspection (BR-24) reads it; its flows and pages stand in Enforcement. `Inspection_View` opens `Penalty_View`: the one link upward, a page call only.

## Layers

```mermaid
flowchart TB
  UI[Pages: grids and views on readable entities, forms on non-persistent objects] --> ACT[ACT_ microflows: lock, read again, check role, state and rule]
  ACT --> SUB[SUB_ microflows: rules, numbering, audit]
  SUB --> DB[(Entities, read-only for every role)]
  ACT --> LAB[Java: laboratory call, 5 s] --> EXT[LabLink]
  SE[Scheduled events 02:00 and 10 min] --> SUB
```

## Wiring

```mermaid
flowchart LR
  Core --> Inspections --> Enforcement
  Inspections -. show page Penalty_View .-> Enforcement
```

## How a rule is enforced

1. Every persistent entity is read-only for every client role; row access is XPath (district, own, linked, state, no active conflict). The one writable member is the remark of an answer.
2. A form is a non-persistent object. Its microflow checks, marks the field, and writes. Refused: nothing is written, the form stays.
3. Every action starts with `Core.SUB_Lock`: it updates the one Mutex row, so all state changes run one after the other in the database, then reads the record again (BR-50, BR-51).
4. Laboratory calls hold only a lock on their sample, never the Mutex, so a slow laboratory does not stop others.
5. The audit line is written in the same transaction as the change (BR-48).

## Roles and access

| Entity | Inspector | Lead | Legal | Contact | Auditor | Admin |
|---|---|---|---|---|---|---|
| Establishment | own district | own district | all | linked | all | all |
| Inspection, Answer | own; Approved and Closed in district | district | Approved and Closed | linked, Approved and Closed; Non-compliant answers | all | none |
| Sample, LabLogLine | with the inspection | with the inspection | with the inspection | none | all | log only |
| CorrectiveAction, ExtensionRequest | with the inspection | with the inspection | with the inspection | linked | all | none |
| Penalty | none | district | all | linked, Approved, Late, Settled, no names | all | none |
| Conflict | own | own | own | none | all | all |
| ContactLink | none | district | none | own | all | all |
| Checklist | none | none | none | none | all | all |
| Settings, Holiday | none | none | none | none | read | all |
| AuditLine | none | none | none | none | all | without inspection, sample, action, extension and penalty lines |

An active conflict takes away inspections, answers, samples, actions, requests and penalties for that user.

## Volumes and NFR

Hundreds of establishments, thousands of inspections, tens of users (assumed). Grids page at 20 on the server. Indexes on state, dates and numbers. All dates UTC. The laboratory may be down: only the link stops.

## Integration

LabLink, `POST /samples` and `GET /results?since=n`, base URL in Settings, no credentials, tested against the supplied mock.

## Journeys

| Journey | Personas | Modules |
|---|---|---|
| J1 plan → inspect → sample → submit → approve → actions → verify → close | Lead, Inspector, Contact | all |
| J2 overdue → penalty → approvals → settle → close | Admin, Legal, Lead | Inspections, Enforcement |
| J3 conflict declared → hidden → ended | Inspector, Admin | Core, Inspections |

```mermaid
sequenceDiagram
  Lead->>SafePlate: plan and assign
  Inspector->>SafePlate: start, answer, sample, submit
  SafePlate->>LabLink: hand in, fetch results
  Lead->>SafePlate: approve
  Contact->>SafePlate: report done
  Inspector->>SafePlate: verify
  SafePlate-->>SafePlate: close
```

No workflow and no agent is part of this app.
