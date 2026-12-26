# Interaction model

## Role homes

| Role | Home page | Comes to do |
|---|---|---|
| Inspector | `Start` | Own Planned and In progress inspections, Reported actions to check |
| TeamLead | `Start` | Submitted inspections, inspections without inspector, extension requests, second approvals |
| LegalOfficer | `Start` | Own Draft penalties and Proposed penalties |
| Contact | `Contact_Home` | Own establishments, open actions, penalties |
| Auditor | `Dashboard` | Figures of all districts |
| Administrator | `Admin_Home` | Links to the own tasks |

`Start` is one page whose parts are shown per role: Inspector, Team lead and Legal officer never see the same part.

## Inboxes and hubs

| Task | Role | Inbox | A row opens |
|---|---|---|---|
| UC-12 Approve or return a submitted inspection | Team lead | `Start` | `Inspection_Detail` with the inspection |
| UC-04 Assign an inspector | Team lead | `Start` | `Inspection_Detail` |
| UC-17 Decide on an extension | Team lead | `Start` | `Action_Detail` with the action |
| UC-19 Second approval of a penalty | Team lead | `Start` | `Penalty_Detail` |
| UC-08 Carry out an inspection | Inspector | `Start` | `Inspection_Detail` |
| UC-15 Verify or reject a reported action | Inspector | `Start` | `Action_Detail` |
| UC-19 Approve or return a penalty, first approval | Legal officer | `Start` | `Penalty_Detail` |
| UC-14, UC-16 Report an action or ask for time | Business contact | `Contact_Home` | `Action_Detail` |

Hub pages: `Inspection_Detail` (checklist, samples, actions, penalty), `Establishment_Detail`, `Action_Detail`, `Penalty_Detail`.

## Per-page table

| Page | How reached | Page parameter / context object | Data view source | Nav entry | Role(s) |
|---|---|---|---|---|---|
| `Start` | menu; home for Team lead, Inspector and Legal officer | none — home | grid: database | Start | Inspector, Team lead, Legal officer |
| `Dashboard` | menu; home for Auditor | none — singleton | microflow DS_Dashboard (one row by design) | Dashboard | Team lead, Auditor |
| `Establishment_Overview` | menu | none — list page | grid: database | Establishments | all but Business contact |
| `Establishment_Detail` | row of Establishment_Overview | `FoodSafety.Establishment` | page parameter | — | all but Business contact |
| `Establishment_Edit` | button of Establishment_Overview and Establishment_Detail | `FoodSafety.EstablishmentForm (form object)` | page parameter | — | Team lead |
| `Inspection_Overview` | menu | none — list page | grid: database | Inspections | Inspector, Team lead, Legal officer, Auditor |
| `Inspection_Plan` | button of Inspection_Overview, Establishment_Detail and Inspection_Detail | `FoodSafety.PlanForm (form object)` | page parameter | — | Team lead |
| `Inspection_Detail` | row of Inspection_Overview, Start, Establishment_Detail and Action_Detail | `FoodSafety.Inspection` | page parameter | — | Inspector, Team lead, Legal officer, Auditor |
| `Reason_Edit` | every button that needs a reason: return, cancel, reject, refuse, withdraw, end | `FoodSafety.ReasonForm (form object)` | page parameter | — | Inspector, Team lead, Legal officer, Administrator |
| `Conflict_Overview` | menu | none — list page | grid: database | Conflicts | all but Business contact |
| `Conflict_New` | button of Conflict_Overview and Establishment_Detail | `FoodSafety.ConflictForm (form object)` | page parameter | — | Inspector, Team lead, Legal officer |
| `Sample_Edit` | button of Inspection_Detail and Sample_Detail | `FoodSafety.SampleForm (form object)` | page parameter | — | Inspector |
| `Sample_Detail` | row of Inspection_Detail and LabLog_Overview | `FoodSafety.Sample` | page parameter | — | Inspector, Team lead, Legal officer, Auditor |
| `LabLog_Overview` | menu | none — list page | grid: database | Laboratory log | Administrator, Auditor |
| `Sync_Result` | after Synchronise with laboratory | `FoodSafety.SyncResult (form object)` | page parameter | — | Inspector, Team lead, Administrator |
| `Contact_Home` | menu; home for Business contact | none — home | grid: database | My establishments | Business contact |
| `Contact_Inspection` | row of Contact_Home | `FoodSafety.Inspection` | page parameter | — | Business contact |
| `Action_Overview` | menu | none — list page | grid: database | Corrective actions | Inspector, Team lead, Legal officer, Auditor |
| `Action_Detail` | row of Action_Overview, Start, Inspection_Detail, Contact_Home and Contact_Inspection | `FoodSafety.CorrectiveAction` | page parameter | — | Inspector, Team lead, Legal officer, Auditor, Business contact |
| `Action_Report` | button of Action_Detail | `FoodSafety.ActionForm (form object)` | page parameter | — | Business contact |
| `Extension_New` | button of Action_Detail | `FoodSafety.ActionForm (form object)` | page parameter | — | Business contact |
| `Penalty_Overview` | menu | none — list page | grid: database | Penalties | Team lead, Legal officer, Auditor |
| `Penalty_Detail` | row of Penalty_Overview, Start and Inspection_Detail | `FoodSafety.Penalty` | page parameter | — | Team lead, Legal officer, Auditor |
| `Penalty_Edit` | button of Penalty_Detail and Inspection_Detail | `FoodSafety.PenaltyForm (form object)` | page parameter | — | Legal officer |
| `Penalty_Settle` | button of Penalty_Detail | `FoodSafety.PenaltyForm (form object)` | page parameter | — | Legal officer |
| `Checklist_Overview` | menu | none — list page | grid: database | Checklist | Administrator, Auditor |
| `Checklist_Detail` | row of Checklist_Overview | `FoodSafety.ChecklistVersion` | page parameter | — | Administrator, Auditor |
| `Question_Edit` | button and row of Checklist_Detail | `FoodSafety.QuestionForm (form object)` | page parameter | — | Administrator |
| `Admin_Home` | menu; home for Administrator | none — home | grid: database | Administration | Administrator |
| `Holiday_Overview` | link of Admin_Home | none — list page | grid: database | — | Administrator |
| `Holiday_New` | button of Holiday_Overview | `FoodSafety.HolidayForm (form object)` | page parameter | — | Administrator |
| `Settings_Edit` | link of Admin_Home | `FoodSafety.SettingsForm (form object)` | page parameter | — | Administrator |
| `Daily_Run` | link of Admin_Home | `FoodSafety.DailyForm (form object)` | page parameter | — | Administrator |
| `ContactLink_Overview` | menu and link of Admin_Home | none — list page | grid: database | Contact links | Administrator |
| `ContactLink_New` | button of ContactLink_Overview | `FoodSafety.LinkForm (form object)` | page parameter | — | Administrator |
| `Audit_Overview` | menu | none — list page | grid: database | Audit trail | Auditor, Administrator |
| `Export_Csv` | button of Dashboard and Inspection_Overview | `FoodSafety.ExportForm (form object)` | page parameter | — | Team lead, Auditor |

## Action matrix (who may act in which state)

The four state tables of the specification (5.1 to 5.4) are the matrix. Buttons use it for visibility and every microflow checks it again on the fresh record.

## Walk with two objects and two roles

- Team lead: `Start` -> second row of Submitted inspections -> `Inspection_Detail` of that inspection -> Approve.
- Inspector: `Start` -> second own inspection -> `Inspection_Detail` -> Start inspection -> answer.
- Legal officer: `Start` -> second Proposed penalty -> `Penalty_Detail` -> Approve.
- Business contact: `Contact_Home` -> second establishment -> its open action -> `Action_Detail` -> Report as done.
- Auditor: `Dashboard` -> Inspections -> second row -> `Inspection_Detail`, no action offered.
- Administrator: `Admin_Home` -> Checklist versions -> Draft row -> `Checklist_Detail` -> Activate.
