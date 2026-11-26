# Build plan — Requisitions

Single-module app, built on Mendix CLI 11.16.1 (route A: the lead applies every row). Requirements come from the
field-run brief (no BRD JSON: Stages P-3 adopted, see PROJECT.md). Scripts live in `scripts/<row>.scm`; the gate label
of a row is its script name without `.scm` (`bin/mendix-gate.sh check 04-domain`).

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 01 | BRIEF | Check `## Module brief — Requisitions` below exists and covers rows 02-16; create/extend it | the brief | — | skills/brd-to-build-plan.md | built |
| 02 | BUILD | scripts/02-scaffold.scm | MyFirstModule renamed to Requisitions; security level CheckEverything read back; demo users on | 01 | skills/mendixcli-idioms.md, server mendix-new-app | built |
| 03 | BUILD | scripts/03-roles.scm | module roles Requisitions.Requester, Requisitions.Approver; user roles Requester, Approver; demo users req_alice, req_bob (Requester), appr_carol (Approver) | 02 | skills/security-is-not-a-later-script.md, server mendix-security | built |
| 04 | BUILD | scripts/04-domain.scm | Department, Requisition (owner on), RequisitionStatus enum, Requisition_Department; indexes on Status; access rules per role in the same apply | 03 | skills/security-is-not-a-later-script.md, server mendix-domain-model | built |
| 05 | BUILD | scripts/05-mf-submit.scm | ACT_Requisition_Submit (fresh read, only from Draft, sets SubmittedOn) + execute grant Requester | 04 | skills/mendixcli-app-rules.md, server mendix-microflows | built |
| 06 | BUILD | scripts/06-mf-decide.scm | ACT_Requisition_Approve, ACT_Requisition_Reject (fresh read, only from Submitted, DecidedBy from $currentUser) + execute grant Approver | 04 | skills/mendixcli-app-rules.md, server mendix-microflows | built |
| 07 | BUILD | scripts/07-mf-seed.scm | ADM_Seed_Departments (3 departments, idempotent), ADM_Assert_Departments (fails when fewer than 3) | 04 | skills/fixture-seeding.md | built |
| 08 | BUILD | scripts/08-mf-new.scm | ACT_Requisition_New (create Draft, open edit page) + execute grant Requester | 05 | server mendix-microflows | built |
| 09 | BUILD | scripts/09-page-edit.scm | page Requisition_NewEdit: Title, Amount, Department combo, Save, Submit, Cancel; access Requester | 05, 08 | skills/ui-preflight-pages.md, server mendix-pages | built |
| 10 | BUILD | scripts/10-page-requester.scm | page Requester_Home: own requisitions list + New; access Requester | 08, 09 | server mendix-pages | built |
| 10a | BUILD | scripts/10a-requester-list.scm | list views newest first, 50 per page (found by T-03/T-04: the 11th requisition was invisible, pageSize 10); hasCreatedDate on | 10 | server mendix-pages ("Passes the checks, but is wrong": pageSize 10) | built |
| 10b | BUILD | scripts/10b-indexes.scm | app rule 9: index on SubmittedOn (Approver_Home sort); createdDate sort cannot be indexed by add-index! (recorded) | 10a | skills/mendixcli-app-rules.md (rule 9) | built |
| 10c | BUILD | scripts/10c-index-created.scm | app rule 9: index on createdDate (Requester_Home sort), appended to the indexes Part | 10b | skills/mendixcli-app-rules.md (rule 9), server mendix (references/writing.md) | built |
| 11 | BUILD | scripts/11-page-approver.scm | page Approver_Home: Submitted list with Approve / Reject; access Approver | 06 | server mendix-pages | built |
| 12 | BUILD | scripts/12-navigation.scm | role home pages (Requester → Requester_Home, Approver → Approver_Home), menu | 10, 11 | server mendix-app | built |
| 12a | BUILD | scripts/12a-demomode.scm | app rule 8: constants DemoMode (false) and DemoPassword (empty) in the committed config; after-startup ASU_DemoUsers creates/activates demo users only when on, deactivates them when off | 03 | skills/mendixcli-app-rules.md (rule 8), skills/learned-constants-and-secrets.md | built |
| 12b | BUILD | scripts/12b-security.scm | app rule 8: platform demo users off and removed (passwords no longer in the model), template MxAdmin password "1" replaced by a discarded random value | 12a | skills/mendixcli-app-rules.md (rule 8), server mendix-security | built |
| 13 | PROVE | `(role-matrix 'Requisitions)`, `(access-view 'Requisitions)` read back | every role reaches exactly the grants of the brief's access table | 12 | skills/security-is-not-a-later-script.md | built |
| 14 | RUN | `(start-app! 'keep-data)`, `(run-microflow! 'Requisitions.ADM_Assert_Departments)` fail → seed → assert finished; one screenshot per page, opened | app runs, pages render as each role | 13 | skills/fixture-seeding.md, skills/ui-loop.md | built |
| 15 | HARNESS | `node tests/t01.js` … `tests/t04.js` (tests/lib.js, plan() per test) | T-01, T-02, T-03, T-04 PASS | 14 | skills/journey-proof.md, skills/journey-examples.md | built |
| 16 | HARNESS | `bin/mendix-gate.sh build Requisitions`, then LOOK + CONFIRM per module-review.md | module summary has no FAULT; review states `3 of 3 pages reviewed` | 15 | skills/module-review.md | built |
| 17 | RUN | `gate-check.sh <project> 5` | every Stage 5 obligation discharged or waived: 0 PENDING | 16 | none | not built |

## Module brief — Requisitions

**Purpose.** Employees (Requester) raise purchase requisitions, approvers decide them.

**Domain.**

| Entity | Attributes | Notes |
|---|---|---|
| Department | Name String(200), required | seeded: 3 rows |
| Requisition | Title String(200) required, Amount Decimal, Status Enumeration RequisitionStatus (default Draft), SubmittedOn DateTime, DecidedBy String(200) | `hasOwner` on: the owner is the user who created it |
| RequisitionStatus | Draft, Submitted, Approved, Rejected | |
| Requisition_Department | Requisition → Department, one-to-many (Requisition is parent) | delete of a Department refused while referenced |

**Access table (CheckEverything).**

| Role | Department | Requisition read | Requisition write | Create / delete |
|---|---|---|---|---|
| Requester | read Name | own only (`[System.owner = '[%CurrentUser%]']`), all members | own AND Status = Draft: Title, Amount, Requisition_Department; Status, SubmittedOn, DecidedBy read-only | create yes, delete no |
| Approver | read Name | `[Status != 'Draft']`, all members read-only | none (decisions go through microflows) | none |

**Microflows.** ACT_Requisition_New (Requester), ACT_Requisition_Submit (Requester), ACT_Requisition_Approve and
ACT_Requisition_Reject (Approver), ADM_Seed_Departments and ADM_Assert_Departments (no role: run with
`run-microflow!` as system). Every state change re-reads the object from the database and checks the expected status
(app rule 1); the deciding user comes from `$currentUser` (app rule 10).

**Action matrix (app rule 3).**

| Actor \ Status | Draft | Submitted | Approved / Rejected |
|---|---|---|---|
| Requester (owner) | edit, Save, Submit | view | view |
| Requester (not owner) | hidden | hidden | hidden |
| Approver | hidden | Approve, Reject | hidden on home (list shows Submitted only) |

**Pages and screens per role.** No wireframes (Stage 3 adopted): layout Atlas_Core.Atlas_Default for homes,
Atlas_Core.PopupLayout for the edit form.

| Page | Role | Reached from |
|---|---|---|
| Requisitions.Requester_Home | Requester | role home page |
| Requisitions.Requisition_NewEdit | Requester | New button, row click on Requester_Home |
| Requisitions.Approver_Home | Approver | role home page |

**Field validation.** Title required; Amount > 0 checked in Submit.

**Document folder plan.** Module root (one-module app, 12 documents).

**Build skills to read first.** skills/mendixcli-lisp-rules.md, skills/mendixcli-idioms.md, skills/mendixcli-gotchas.md,
skills/mendixcli-app-rules.md, skills/security-is-not-a-later-script.md, skills/fixture-seeding.md,
skills/journey-proof.md; server skills mendix, mendix-domain-model, mendix-security, mendix-microflows, mendix-pages,
mendix-app, mendix-app-run.

**Test plan.** docs/progress/TEST-PLAN.md (T-01 .. T-04).
