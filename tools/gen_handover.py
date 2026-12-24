#!/usr/bin/env python3
"""Writes docs/handover/UC-nn.md and docs/handover/README.md."""
import os
os.makedirs('docs/handover',exist_ok=True)
R={'I':'Inspector','L':'Team lead','G':'Legal officer','C':'Business contact','U':'Auditor','A':'Administrator'}
UC=[(1,'See the dashboard','LU','Dashboard','Dashboard, Inspection, CorrectiveAction, Establishment, Sample, Penalty','SUB_Dashboard_Calculate','BR-44, BR-45','D01 D02','Trend over time','S'),
(2,'Add and change establishments','L','Establishment_Overview, Establishment_View, Establishment_Edit','Establishment, District','SUB_Establishment_Save','BR-08, BR-50','J01 J02','History of changes on the page','S'),
(3,'Link business contacts','A','ContactLink_Overview, ContactLink_Edit, Establishment_View','ContactLink, UserProfile','SUB_ContactLink_Add, SUB_ContactLink_Remove','BR-09','J03','Invite a new contact from the app','M'),
(4,'Plan an inspection and assign an inspector','L','Inspection_Overview, Inspection_Plan, Establishment_View','Inspection, UserProfile, Conflict','SUB_Inspection_Plan, SUB_Inspection_CheckInspector, SUB_Inspection_CheckDate','BR-10 to BR-12','J04 J05 J06 J07','Calendar view of the planning','M'),
(5,'Reschedule, reassign or cancel an inspection','L','Inspection_View, Inspection_Plan, Reason_Dialog','Inspection, Sample','SUB_Inspection_Reschedule, SUB_Inspection_Assign, SUB_Inspection_Cancel','BR-11, BR-12, BR-14','J41 J42 J43 A05','Reschedule several inspections at once','M'),
(6,'Declare a conflict of interest','ILG','Conflict_Overview, Conflict_Declare, Establishment_View','Conflict, Inspection','SUB_Conflict_Declare','BR-05, BR-06','J42','','S'),
(7,'End a conflict of interest','A','Conflict_Overview, Reason_Dialog','Conflict','SUB_Conflict_End','BR-07','J43','','S'),
(8,'Start an inspection and answer the checklist','I','Inspection_View','Inspection, Answer, ChecklistQuestion','SUB_Inspection_Start, SUB_Answer_Save','BR-13, BR-16','J09 J11 J12','Work without a network connection','L'),
(9,'Take a sample and hand it in','I','Inspection_View, Sample_Edit, Sample_View','Sample, LabLogLine','SUB_Sample_Save, SUB_Sample_HandIn, SUB_Sample_Attempt, SUB_Lab_Post','BR-28 to BR-30','J13 J15 J38 J39','Print a label for the sample','S'),
(10,'Synchronise with the laboratory and handle failed or rejected samples','ILA','Sample_View, LabLog_Overview, Home_Inspector, Home_TeamLead','Sample, LabEvent, LabLogLine','SUB_Lab_Synchronise, SUB_Lab_ProcessEvent','BR-30 to BR-34','J19 J37 J38 J39 J40 D04','Alert when the laboratory is down for long','M'),
(11,'Submit an inspection','I','Inspection_View','Inspection, Answer, Sample','SUB_Inspection_Submit, SUB_Inspection_Calculate','BR-15, BR-17, BR-18','J10 J11 J14 J16','','S'),
(12,'Approve or return an inspection','L','Inspection_View, Reason_Dialog','Inspection, CorrectiveAction, Establishment','SUB_Inspection_Approve, SUB_Inspection_Return, SUB_Inspection_CloseIfDone','BR-20 to BR-24','J17 J18 J20 J21 J22 D05','','S'),
(13,'See the own establishments, results and penalties','C','MyEstablishments, Contact_Inspection','Establishment, Inspection, Answer, Penalty','entity access of the role Business contact','BR-03','J23 J34 J50 D07','Tell the contact by e-mail','M'),
(14,'Report a corrective action as done','C','Action_View, Reason_Dialog','CorrectiveAction, ExtensionRequest','SUB_Action_Report','table 5.3','J27 J36','Attach a photo','M'),
(15,'Verify or reject a reported action','IL','Action_View, Reason_Dialog, Home_Inspector','CorrectiveAction','SUB_Action_Decide','table 5.3, BR-24','J27 J36','','S'),
(16,'Ask for an extension','C','Action_View, Extension_Request','ExtensionRequest','SUB_Request_Create','BR-25','J24 J25','','S'),
(17,'Decide on an extension','L','Home_TeamLead, Action_View, Reason_Dialog','ExtensionRequest, CorrectiveAction','SUB_Request_Decide','BR-26','J26 A17','','S'),
(18,'Create and propose a penalty','G','Inspection_View, Penalty_View, Penalty_Edit','Penalty, Setting','SUB_Penalty_Create, SUB_Penalty_Calculate, SUB_Penalty_Save, SUB_Penalty_Step','BR-35, BR-36','J30 J31 J32','Letter with the decision','M'),
(19,'Approve or return a penalty','GL','Penalty_View, Reason_Dialog, Home_Legal, Home_TeamLead','Penalty','SUB_Penalty_Step','BR-37 to BR-39','J32 J33 A19','','S'),
(20,'Settle a penalty','G','Penalty_View, Penalty_Settle','Penalty, Inspection','SUB_Penalty_Step','table 5.4, BR-24','J35 J36','Read payments from the finance system','L'),
(21,'Prepare and activate a checklist version','A','Checklist_Overview, Checklist_View, Question_Edit','ChecklistVersion, ChecklistQuestion','SUB_Checklist_StartDraft, SUB_Checklist_SaveQuestion, SUB_Checklist_Activate','BR-19','J44','Change the order of questions','S'),
(22,'Manage holidays and settings','A','Holiday_Overview, Holiday_Edit, Settings_Edit','Holiday, Setting','SUB_Holiday_Add, SUB_Holiday_Remove, SUB_Setting_Save','BR-01, BR-27, BR-36','J45 J46','','S'),
(23,'Run daily processing','A','DailyProcessing','CorrectiveAction, ExtensionRequest, Penalty, Inspection','SUB_Daily_Run, SE_Daily_Run','BR-40 to BR-43','J28 J29 D03','','S'),
(24,'Read the audit trail','UA','Audit_Overview','AuditLine','SUB_Audit','BR-48, BR-49','J47 J52','Filter on a period','S'),
(25,'Export inspections as CSV','LU','Inspection_Overview, Dashboard, Export_Form','Inspection, ExportFile','SUB_Export_Build, SUB_Csv_Value','BR-46, BR-47','J54','','S')]
idx=['# Hand-over: SafePlate POC','','One document for each use case. How to start: `RUN.md`. Journey: `tests/journey.js`.','','| Use case | Roles | Built | Journey steps |','|---|---|---|---|']
for n,t,ro,pg,en,fl,br,js,bl,sz in UC:
    pages=[p.strip() for p in pg.split(',')]
    m='| Page | '+' | '.join(R.values())+' |\n|---|'+'---|'*6+'\n'+'\n'.join('| '+p+' | '+' | '.join('does this' if k in ro else '-' for k in R)+' |' for p in pages)
    open(f'docs/handover/UC-{n:02d}.md','w').write(f'''# UC-{n:02d} {t}

## Data
| Entity (module Food) | Used for |
|---|---|
'''+'\n'.join(f'| {e.strip()} | {br} |' for e in en.split(','))+f'''

Logic: {fl}. Rows each role may read are in the entity access rules (BR-03, BR-06).

## Roles by page
{m}

"-" means: this role does not carry out this use case. Reading rights of a page are wider for some roles.

## Built and not built
- Sign-in: **stand-in with demo users**. Not built: real single sign-on; it needs a test tenant, a client id and a redirect URL.
- Built: the whole use case, rules {br}. Proven by journey steps {js}.
- Not built: {bl or 'nothing of this use case'}{' (not asked for)' if bl else ''}.

## Open questions
| Question | Owner |
|---|---|
| Is the behaviour on the pages what the service expects? | Product owner of the Harrowmere Food Safety Service |

## Backlog
| Item | Size |
|---|---|
| Real single sign-on | M |
{f"| {bl} | {sz} |" if bl else ""}
''')
    idx.append(f"| [UC-{n:02d}](UC-{n:02d}.md) {t} | {', '.join(R[k] for k in ro)} | yes | {js} |")
idx+=['','## Not built','','- Real single sign-on: the sign-in page is a stand-in with demo users.','- What the specification puts out of scope: payments, e-mail, photos, objections, printing, managing users and districts.','',
'## Skipped, as a POC build allows','','The project intake interview, a style gallery page, native microflow tests, the five-rung journey proof, the stage gates.','',
'## Remove or change before real use','','- The demo data and demo users (`SEED_*`, `ASU_Start`, folder Demo data). The demo reset is `run/start.sh`: it starts on an empty database.','- The trial licence (6 sessions, about 3 hours).','- The scheduled events `SE_DailyProcessing` and `SE_LabSynchronisation` must be switched on in each environment.','- Package for another machine with `bin/mendix-gate.sh build release --keep`, never with the development settings.','- A page a role may not open leads to the bare sign-in page (messageCode=403).','',
'## Open for approval by a person','','Access rights per role (`(role-matrix \'Food)`, `(access-view \'Food)`) and the security warnings in `docs/progress/SECURITY.md`. No person has approved them; an agent does not approve.']
open('docs/handover/README.md','w').write('\n'.join(idx)+'\n')
