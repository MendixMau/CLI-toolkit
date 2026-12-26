# Interaction model

## Role homes

| Role | Home page | Comes to do |
|---|---|---|
| Inspector | Core.Home | do the own inspections, check reported actions |
| Team lead | Core.Home | approve inspections, decide on extensions, give second approval |
| Legal officer | Core.Home | propose and approve penalties |
| Business contact | Inspections.MyEstablishments | see results, report actions, ask for more time |
| Auditor | Core.Home | read everything, start from the figures |
| Administrator | Core.Home | keep settings, holidays, checklists and links |

## Inbox: decisions that wait for a person

| Decision | Role | Where it waits | Object opened | Decided on |
|---|---|---|---|---|
| UC-12 Approve or return an inspection | Team lead | Core.Home, Submitted inspections | Inspections.Inspection | Inspections.Inspection_Detail |
| UC-15 Verify or reject a reported action | Inspector | Core.Home, Reported actions | Inspections.CorrectiveAction | Inspections.Action_Detail |
| UC-17 Decide on an extension | Team lead | Core.Home, Extension requests | Inspections.CorrectiveAction | Inspections.Action_Detail |
| UC-19 Approve or return a penalty | Legal officer, Team lead | Core.Home, Proposed penalties and Penalties for second approval | Penalties.Penalty | Penalties.Penalty_Detail |

## Pages

| Page | How reached | Page parameter / context object | Data view source | Nav entry | Role(s) |
|---|---|---|---|---|---|
| Core.Home | sign-in and the menu | none — start page, own profile from the session | microflow or list data source | yes: Team lead, Inspector, Legal officer, Auditor, Administrator | every role (one part per role) |
| Core.Administration | menu Administration | none — one settings record and the holiday list | microflow or list data source | yes: Administrator | Administrator |
| Core.Holiday_New | Administration, Add holiday | none — new form object | microflow or list data source | no | Administrator |
| Core.Settings_Edit | Administration, Change settings | Core.AppSettings | page parameter | no | Administrator |
| Core.AuditTrail | menu Audit trail | none — read-only list, newest first | microflow or list data source | yes: Auditor, Administrator | Auditor, Administrator (fewer kinds) |
| Establishments.Establishment_Overview | menu Establishments | none — list of what the role may see | microflow or list data source | yes: Team lead, Inspector, Legal officer, Auditor, Administrator | all but Business contact |
| Establishments.Establishment_Detail | list, home, inspection | Establishments.Establishment | page parameter | no | all but Business contact |
| Establishments.Establishment_Edit | establishment page, or the list for a new one | Establishments.Establishment | page parameter | no | Team lead |
| Establishments.ContactLink_New | establishment page, Add contact | Establishments.Establishment | page parameter | no | Administrator |
| Establishments.Conflict_Overview | menu Conflicts of interest | none — own declarations; all of them for Administrator and Auditor | microflow or list data source | yes: Team lead, Inspector, Legal officer, Auditor, Administrator | all but Business contact |
| Establishments.Conflict_New | conflict list or establishment page | none — new form object | microflow or list data source | no | Inspector, Team lead, Legal officer |
| Establishments.Conflict_End | conflict list, End conflict | Establishments.Conflict | page parameter | no | Administrator |
| Checklists.Checklist_Overview | menu Checklists | none — list of versions | microflow or list data source | yes: Auditor, Administrator | Administrator, Auditor |
| Checklists.Checklist_Detail | list of versions | Checklists.ChecklistVersion | page parameter | no | Administrator, Auditor |
| Checklists.Question_Edit | checklist version page | Checklists.Question | page parameter | no | Administrator |
| Inspections.Inspection_Overview | menu Inspections | none — list of what the role may see | microflow or list data source | yes: Team lead, Inspector, Legal officer, Auditor | Inspector, Team lead, Legal officer, Auditor |
| Inspections.Inspection_Plan | inspection list or establishment page | Establishments.Establishment | page parameter | no | Team lead |
| Inspections.Inspection_Assign | inspection page, Assign | Inspections.Inspection | page parameter | no | Team lead |
| Inspections.Inspection_Reschedule | inspection page, Reschedule | Inspections.Inspection | page parameter | no | Team lead |
| Inspections.Inspection_Reason | inspection page, Cancel or Return | Inspections.Inspection | page parameter | no | Team lead |
| Inspections.Inspection_Detail | home, inspection list, establishment page | Inspections.Inspection | page parameter | no | Inspector, Team lead, Legal officer, Auditor |
| Inspections.MyEstablishments | sign-in and menu, for contacts | none — the establishments linked to me | microflow or list data source | yes: Business contact | Business contact |
| Inspections.MyInspection | My establishments, Open result | Inspections.Inspection | page parameter | no | Business contact |
| Inspections.Action_Overview | menu Corrective actions | none — list of what the role may see | microflow or list data source | yes: Team lead, Inspector, Legal officer, Business contact, Auditor | all but Administrator |
| Inspections.Action_Detail | action list, home, My establishments, inspection page | Inspections.CorrectiveAction | page parameter | no | all but Administrator |
| Inspections.Action_Report | action page, Report as done | Inspections.CorrectiveAction | page parameter | no | Business contact |
| Inspections.Action_Reason | action page, Reject or Refuse extension | Inspections.CorrectiveAction | page parameter | no | Inspector, Team lead |
| Inspections.Extension_New | action page, Ask for more time | Inspections.CorrectiveAction | page parameter | no | Business contact |
| Laboratory.Sample_Detail | inspection page, laboratory log | Laboratory.Sample | page parameter | no | Inspector, Team lead, Legal officer, Auditor |
| Laboratory.Sample_Edit | inspection page, Take sample; sample page, Edit sample | Inspections.Inspection | page parameter | no | Inspector |
| Laboratory.Sample_Cancel | sample page, Cancel sample | Laboratory.Sample | page parameter | no | Inspector, Team lead |
| Laboratory.LabLog_Overview | menu Laboratory log | none — read-only list, newest first | microflow or list data source | yes: Auditor, Administrator | Administrator, Auditor |
| Penalties.Penalty_Overview | menu Penalties | none — list of what the role may see | microflow or list data source | yes: Team lead, Legal officer, Auditor | Legal officer, Team lead, Auditor |
| Penalties.Penalty_Detail | penalty list, home, inspection page | Penalties.Penalty | page parameter | no | Legal officer, Team lead, Auditor |
| Penalties.Penalty_Edit | penalty page; opens after Create penalty | Penalties.Penalty | page parameter | no | Legal officer (creator) |
| Penalties.Penalty_Reason | penalty page, Return or Withdraw | Penalties.Penalty | page parameter | no | Legal officer, Team lead |
| Penalties.Penalty_Settle | penalty page, Settle | Penalties.Penalty | page parameter | no | Legal officer |
| Oversight.Dashboard | menu Dashboard; start for auditors | none — figures calculated from what the role may see | microflow or list data source | yes: Team lead, Auditor | Team lead, Auditor |
| Oversight.Export | menu Export, inspection list | none — new form object | microflow or list data source | yes: Team lead, Auditor | Team lead, Auditor |
| Oversight.DailyRun | menu Daily processing | none — new form object | microflow or list data source | yes: Administrator | Administrator |

## Walk with two objects and two people per role

| Role | Person A opens | Person B opens | What must differ |
|---|---|---|---|
| Inspector | inspector.ravi: I-0001 | inspector.tomas: I-0008 | answers can only be changed in the own In progress inspection |
| Team lead | lead.amara (North): E-002 | lead.celia (South): E-006 | neither sees the other's district, by list or by address |
| Legal officer | legal.fenna: P-0002 (creator) | legal.hugo: P-0002 | only the second person gets Approve; only the first gets Withdraw |
| Business contact | contact.petra: E-002 | contact.quinn: own establishment | neither opens the other's establishment, action or penalty |
| Auditor | auditor.selma: I-0004 | auditor.viktor: I-0010 | both read everything, no buttons that change data |
| Administrator | admin.wanda: checklist draft she changed | admin.zeno: the same draft | only the other administrator gets Activate |
