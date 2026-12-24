# Interaction model

## Role homes

| Role | Home page | Comes to do |
|---|---|---|
| Inspector | `Home` | Start or continue own inspections, verify Reported actions |
| Lead | `Home` | Approve, assign, decide on extensions and high penalties |
| Legal | `Home` | Finish own Drafts, approve what colleagues proposed |
| Contact | `MyEstablishments` | See deadlines and report actions done |
| Auditor | `Dashboard` | Read the state of the service |
| Admin | `Home` | Links to the administration tasks |

## Inboxes and object hubs

| Task | Role | Inbox page | Grouped by | A row opens |
|---|---|---|---|---|
| Start or finish an inspection | Inspector | `Home` | state | `Inspection_View` with its inspection |
| Verify a Reported action | Inspector | `Home` | none | `Action_View` with its action |
| Approve a Submitted inspection | Lead | `Home` | none | `Inspection_View` |
| Assign an inspector | Lead | `Home` | none | `Inspection_View` |
| Decide on an extension | Lead | `Home` | none | `Action_View` |
| Second approval | Lead | `Home` | none | `Penalty_View` |
| First approval, own Drafts | Legal | `Home` | state | `Penalty_View` |
| Report an action done | Contact | `MyEstablishments` | establishment | `Action_View` |

UC-12 → `Home` of the Lead (Submitted inspections). UC-15 → `Home` of the Inspector (Reported actions). UC-19 → `Home` of Legal (Proposed) and Lead (second approval).

Hubs: `Establishment_View`, `Inspection_View`, `Action_View`, `Penalty_View`, `Sample_View`, `Checklist_View`; each takes its object as page parameter.

## Per-page table

| Page | How reached | Page parameter / context object | Data view source | Nav entry | Role(s) |
|---|---|---|---|---|---|
| `Home` | menu; after signing in | none — home | microflow (one row by design) | Home | Inspector, Lead, Legal, Admin |
| `Dashboard` | menu; home of the auditor | none — home | microflow (one row by design) | Dashboard | Lead, Auditor |
| `DailyProcessing` | menu | none — singleton | microflow (one row by design) | Daily processing | Admin |
| `Establishment_Overview` | menu | none — list page | grid: database | Establishments | Lead |
| `Establishment_View` | row of Establishment_Overview; row of MyEstablishments | `Core.Establishment` | page parameter | — | Lead |
| `Establishment_Edit` | New on Establishment_Overview; Change on Establishment_View | `Core.EstablishmentForm` | page parameter | — | Lead |
| `ContactLink_Edit` | Link a contact on Establishment_View | `Core.ContactLinkForm` | page parameter | — | Admin |
| `Conflict_Overview` | menu | none — list page | grid: database | Conflicts of interest | Inspector |
| `Conflict_Declare` | Declare a conflict on Conflict_Overview | `Core.ConflictForm` | page parameter | — | Inspector |
| `Conflict_End` | End on Conflict_Overview | `Core.ConflictForm` | page parameter | — | Admin |
| `Admin_Settings` | menu | none — singleton | microflow (one row by design) | Settings | Admin |
| `Holiday_Overview` | menu | none — list page | grid: database | Holidays | Admin |
| `Audit_Overview` | menu | none — list page | grid: database | Audit trail | Auditor |
| `Inspection_Overview` | menu | none — list page | grid: database | Inspections | Lead |
| `Inspection_Plan` | Plan inspection; Reschedule or Assign on Inspection_View | `Inspections.PlanForm` | page parameter | — | Lead |
| `Inspection_View` | row of Inspection_Overview; row of Home; row of Establishment_View; row of MyEstablishments | `Inspections.Inspection` | page parameter | — | Inspector |
| `Reason_Popup` | Return, Cancel, Reject, Refuse, Report done, Withdraw on the detail pages | `Inspections.ReasonForm` | page parameter | — | Lead |
| `Checklist_Overview` | menu | none — list page | grid: database | Checklists | Admin |
| `Checklist_View` | row of Checklist_Overview | `Inspections.ChecklistVersion` | page parameter | — | Admin |
| `Question_Edit` | Add question or a row of Checklist_View | `Inspections.QuestionForm` | page parameter | — | Admin |
| `Sample_Edit` | Add sample on Inspection_View; Correct on Sample_View | `Inspections.SampleForm` | page parameter | — | Inspector |
| `Sample_View` | row of samples on Inspection_View | `Inspections.Sample` | page parameter | — | Inspector |
| `LabLog_Overview` | menu | none — list page | grid: database | Laboratory log | Admin |
| `MyEstablishments` | menu; home of the contact | none — home | microflow (one row by design) | My establishments | Contact |
| `Action_Overview` | menu | none — list page | grid: database | Corrective actions | Inspector |
| `Action_View` | row of Action_Overview; row of MyEstablishments; row of Inspection_View; row of Home | `Inspections.CorrectiveAction` | page parameter | — | Contact |
| `Extension_Ask` | Ask for an extension on Action_View | `Inspections.ExtensionForm` | page parameter | — | Contact |
| `Penalty_Overview` | menu | none — list page | grid: database | Penalties | Legal |
| `Penalty_View` | row of Penalty_Overview; row of Home; row of MyEstablishments; penalty on Inspection_View | `Inspections.Penalty` | page parameter | — | Legal |
| `Penalty_Edit` | Change on Penalty_View | `Enforcement.PenaltyForm` | page parameter | — | Legal |
| `Penalty_Settle` | Settle on Penalty_View | `Enforcement.PenaltyForm` | page parameter | — | Legal |

## Walk with two objects and two roles

Paper walk over the wireframes, second object each time (Drawn 31 of 31 screens).

- Inspector: Home → second In progress inspection → `Inspection_View` (that one) → Add sample → Hand in → Submit.
- Lead: Home → second Submitted inspection → `Inspection_View` → Return with a reason.
- Legal: Home → second Proposed penalty → `Penalty_View` → Approve.
- Contact: `MyEstablishments` → second establishment, its action → `Action_View` → Report done.
- Auditor: Dashboard → Inspections → second row → `Inspection_View` (no buttons).
- Admin: Home → Checklists → Draft row → `Checklist_View` → Activate.

Role homes 6 of 6. Inboxes 8 of 8. Screens 31 of 31.
