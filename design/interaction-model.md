# Interaction model

## Role homes

| Role | Home page | Comes to do |
|---|---|---|
| Inspector | `Home_Inspector` | Work through own inspections and reported actions |
| Team lead | `Home_Lead` | Approve, assign, decide |
| Legal officer | `Home_Legal` | Finish drafts, approve penalties |
| Business contact | `MyEstablishments` | See rating, deadlines and penalties |
| Auditor | `Dashboard` | Read the figures |
| Administrator | `Home_Admin` | Reach the own tasks |

6 of 6 roles have a home.

## Inboxes

| Task | Role | Inbox | A row opens |
|---|---|---|---|
| Carry out an inspection | Inspector | `Home_Inspector`, My inspections | `Inspection_Detail` |
| Verify a reported action (UC-15) | Inspector | `Home_Inspector`, Actions to verify | `Action_Detail` |
| Approve an inspection (UC-12) | Team lead | `Home_Lead`, To approve | `Inspection_Detail` |
| Assign an inspector | Team lead | `Home_Lead`, Planned without inspector | `Inspection_Detail` |
| Decide on an extension | Team lead | `Home_Lead`, Extension requests | `Action_Detail` |
| Second approval (UC-19) | Team lead | `Home_Lead`, Second approvals | `Penalty_Detail` |
| Finish or approve a penalty (UC-18, UC-19) | Legal officer | `Home_Legal` | `Penalty_Detail` |
| Act on a corrective action | Business contact | `MyEstablishments` | `Action_Detail` |

Hubs: `Inspection_Detail`, `Establishment_Detail`, `Action_Detail`, `Penalty_Detail`, `Sample_Detail`.

## Pages

| Page | How reached | Page parameter / context object | Data view source | Nav entry | Role(s) |
|---|---|---|---|---|---|
| `Home_Inspector` | home for Inspector; menu | none — home | database Inspection (own, Planned or In progress); database CorrectiveAction (Reported) | Start | Inspector |
| `Home_Lead` | home for Team lead; menu | none — home | database Inspection, ExtensionRequest, Penalty (waiting for the lead) | Start | Team lead |
| `Home_Legal` | home for Legal officer; menu | none — home | database Penalty (own Draft, Proposed) | Start | Legal officer |
| `Home_Admin` | home for Administrator; menu | none — home | static links | Start | Administrator |
| `MyEstablishments` | home for Business contact; menu | none — home | database Establishment (linked) | My establishments | Business contact |
| `Dashboard` | home for Auditor; menu | none — figures | microflow DS_Dashboard (one object by design) | Dashboard | Team lead, Auditor |
| `DailyProcessing` | menu; link on Home_Admin | none — tool | microflow DS_ProcessingRun (one object by design) | Daily processing | Administrator |
| `Establishment_Overview` | menu | none — list page | database Core.Establishment | Establishments | Inspector, Team lead, Legal officer, Auditor, Administrator |
| `Establishment_Detail` | row of Establishment_Overview; link on Inspection_Detail | Core.Establishment | page parameter | — | Inspector, Team lead, Legal officer, Auditor, Administrator |
| `Establishment_Edit` | button Add on Establishment_Overview; button Change on Establishment_Detail | Core.EstablishmentForm | page parameter | — | Team lead |
| `ContactLink_Add` | button on Establishment_Detail | Core.ContactLinkForm | page parameter | — | Administrator |
| `Conflict_Overview` | menu | none — list page | database Core.Conflict | Conflicts of interest | Inspector, Team lead, Legal officer, Auditor, Administrator |
| `Conflict_Declare` | button on Conflict_Overview | Core.ConflictForm | page parameter | — | Inspector, Team lead, Legal officer |
| `Administration` | menu; link on Home_Admin | none — singleton | microflow DS_SettingsForm (one object by design); database Core.Holiday | Administration | Administrator |
| `Settings_View` | menu | none — singleton | database Core.Settings (one record by design); database Core.Holiday | Settings and holidays | Auditor |
| `Holiday_Add` | button on Administration | Core.HolidayForm | page parameter | — | Administrator |
| `AuditTrail_Overview` | menu | none — list page | database Core.AuditLine | Audit trail | Auditor, Administrator |
| `Inspection_Overview` | menu | none — list page | database Inspections.Inspection | Inspections | Inspector, Team lead, Legal officer, Auditor |
| `Inspection_Detail` | row of Inspection_Overview, Home_Inspector, Home_Lead, Establishment_Detail | Inspections.Inspection | page parameter | — | Inspector, Team lead, Legal officer, Auditor |
| `Inspection_Plan` | button on Inspection_Overview and Establishment_Detail | Inspections.PlanForm | page parameter | — | Team lead |
| `Inspection_Reschedule` | button on Inspection_Detail | Inspections.PlanForm | page parameter | — | Team lead |
| `Inspection_Assign` | button on Inspection_Detail | Inspections.PlanForm | page parameter | — | Team lead |
| `Reason_Dialog` | buttons that need a reason on Inspection_Detail, Sample_Detail, Action_Detail, Penalty_Detail, Conflict_Overview | Inspections.ReasonForm | page parameter | — | Inspector, Team lead, Legal officer, Business contact, Administrator |
| `Checklist_Overview` | menu; link on Home_Admin | none — list page | database Inspections.ChecklistVersion | Checklists | Administrator, Auditor |
| `Checklist_Detail` | row of Checklist_Overview | Inspections.ChecklistVersion | page parameter | — | Administrator, Auditor |
| `Question_Edit` | buttons on Checklist_Detail | Inspections.QuestionForm | page parameter | — | Administrator |
| `Sample_Detail` | row of the samples on Inspection_Detail | Inspections.Sample | page parameter | — | Inspector, Team lead, Legal officer, Auditor |
| `Sample_Edit` | button on Inspection_Detail and Sample_Detail | Inspections.SampleForm | page parameter | — | Inspector |
| `Inspection_Result` | row of MyEstablishments | Inspections.Inspection | page parameter | — | Business contact |
| `Action_Contact` | row of Action_Overview, MyEstablishments, Inspection_Result | Inspections.CorrectiveAction | page parameter | — | Business contact |
| `Penalty_Contact` | row of MyEstablishments | Inspections.Penalty | page parameter | — | Business contact |
| `Inspections_Export` | button on Dashboard | Oversight.ExportForm | page parameter | — | Team lead, Auditor |
| `LabLog_Overview` | menu; link on Home_Admin | none — list page | database Inspections.LabLogLine | Laboratory log | Auditor, Administrator |
| `Action_Overview` | menu | none — list page | database Inspections.CorrectiveAction | Corrective actions | Inspector, Team lead, Legal officer, Business contact, Auditor |
| `Action_Detail` | row of Action_Overview, Inspection_Detail, Home_Inspector, Home_Lead | Inspections.CorrectiveAction | page parameter | — | Inspector, Team lead, Legal officer, Auditor |
| `Extension_Request` | button on Action_Contact | Inspections.ExtensionForm | page parameter | — | Business contact |
| `Penalty_Overview` | menu | none — list page | database Inspections.Penalty | Penalties | Team lead, Legal officer, Auditor |
| `Penalty_Detail` | row of Penalty_Overview, Home_Legal, Home_Lead; link on Inspection_Detail | Inspections.Penalty | page parameter | — | Team lead, Legal officer, Auditor |
| `Penalty_Edit` | button on Penalty_Detail | Inspections.PenaltyForm | page parameter | — | Legal officer |
| `Penalty_Settle` | button on Penalty_Detail | Inspections.PenaltyForm | page parameter | — | Legal officer |

## Walk, second object per role

- **Inspector**: Home_Inspector -> second inspection I-0008 -> Inspection_Detail(I-0008) -> answer
- **Team lead**: Home_Lead -> To approve, I-0007 -> Inspection_Detail(I-0007) -> Approve
- **Legal officer**: Home_Legal -> P-0002 -> Penalty_Detail(P-0002) -> Approve
- **Business contact**: MyEstablishments -> second establishment -> Action_Contact(A-0005) -> Report as done
- **Auditor**: Dashboard -> Inspection_Overview -> second row -> Inspection_Detail
- **Administrator**: Home_Admin -> Checklist_Overview -> version 3 -> Checklist_Detail(3) -> Activate
