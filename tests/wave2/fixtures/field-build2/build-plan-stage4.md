# Build plan — Requisitions (greenfield, one module)

Source of requirements: the run brief (no BRD; Stages 0-3 adopted, PROJECT.md). Row size: one use case per BUILD row
where the brief has use cases; grants co-located with the element they protect. Script per row: `scripts/<row>.scm`.

## Pending decisions (promoted)

- Roles: Requester and Approver module roles mapped 1:1 to user roles Requester and Approver. ASSUMED (unattended field run).
- Environment: local HSQLDB via `(start-app! 'keep-data)` only; no DTAP. ASSUMED (unattended field run).
- Acceptance per module: T-01..T-04 of docs/progress/TEST-PLAN.md PASS on the final build, plus the app-rule rows. ASSUMED.

## Role-to-access table

| Element | Requester | Approver | Admin |
|---|---|---|---|
| Department | read Name | read Name | — (seeded by microflow) |
| Requisition (owner = acting user) | create; read/write Title, Amount, Department only while Status = Draft and owner; read all attributes of own | read Submitted (and those it decided); Title/Amount/Department read-only; no create | — |
| SUB_Requisition_Submit / ACT_Requisition_New / ACT_Requisition_Save | execute | — | — |
| ACT_Requisition_Approve / ACT_Requisition_Reject | — | execute | — |
| Requester_Home, Requisition_Edit | view | — | — |
| Approver_Home | — | view | — |

## Rows

| # | Kind | Script / command | What | Depends on |
|---|---|---|---|---|
| 1 | BRIEF | architecture/modules/Requisitions/module-brief.md | Module brief for Requisitions (check-then-create) | — |
| 2 | BUILD | scripts/02-skeleton.scm | Walking skeleton: rename MyFirstModule to Requisitions, module roles Requester/Approver, user roles, Department entity + access, Department list page, nav item; skeleton proof | 1 |
| 3 | BUILD | scripts/03-domain.scm | Requisition entity, Status enum, assoc to Department, owner (System.owner), LockVersion, indexes, access rules per role | 2 |
| 4 | BUILD | scripts/04-mf-requester.scm | UC Requester creates, saves, submits: ACT_Requisition_New, ACT_Requisition_Save, ACT_Requisition_Submit (only from Draft, sets SubmittedOn) + execute grants | 3 |
| 5 | BUILD | scripts/05-mf-decide.scm | UC Approver approves / rejects: ACT_Requisition_Approve, ACT_Requisition_Reject (only from Submitted, lock, DecidedBy from $currentUser) + grants | 3 |
| 6 | BUILD | scripts/06-mf-seed.scm | Seed 3 departments (idempotent) + assert microflow (fixture-seeding) | 3 |
| 7 | BUILD | scripts/07-page-requester.scm | Requester_Home (own requisitions, New), Requisition_Edit (Department picker, Save, Submit) + view grants | 4 |
| 8 | BUILD | scripts/08-page-approver.scm | Approver_Home (Submitted list, Approve / Reject) + view grants | 5 |
| 9 | BUILD | scripts/09-navigation.scm | Role-based home pages, menu | 7, 8 |
| 10 | BUILD | scripts/10-demomode.scm | Demo users Requester x2 / Approver x1 behind DemoMode (app rule 8) | 9 |
| 11 | HARNESS | `bin/mendix-gate.sh build Requisitions` | Module close: MxBuild, then LOOK + journeys (module-review.md) | 10 |
| 12 | PROVE | tests/T-01..T-04, tests/race | Stage 6 journeys and unhappy paths on the final build | 11 |
| 13 | RUN | `gate-check.sh <project> 5` | Stage 5 gate | 12 |
