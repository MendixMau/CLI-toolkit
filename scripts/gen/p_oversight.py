# Rows 44-48: dashboard, export, daily processing and the start page per role (SC-01, SC-02).
from pg import *
import pg
import re
TA='Oversight.TeamLead Oversight.Auditor'
def TILE(label,attr,cls=''): return B(T(label,cls='sp-label'),T('{1}',attr,cls='sp-value'),cls='sp-card sp-tile '+cls)
p=PAGE('Oversight.Dashboard','Dashboard','TeamLead Auditor',url='dashboard',nav='dashboard')
p(DVM('Oversight.DS_Dashboard',HEAD('Dashboard'),
  B(PICK('DashboardData_District','Name','District','sort Name',n='pickDistrict',ph='All districts'),cls='sp-filter',vis='$currentObject/IsAuditor',n='districtFilter'),
  B(TILE('Overdue actions','DashboardData.OverdueActions:n0'),TILE('Average final score, last 90 days','DashboardData.AverageScore'),
    TILE('Establishments past their due date','DashboardData.PastDue:n0'),TILE('Samples waiting more than 5 days','DashboardData.WaitingSamples:n0'),
    TILE('Penalties to be paid (EUR)','DashboardData.OutstandingAmount:n0'),cls='sp-tiles',n='keyFigures'),
  H2('Inspections per state'),
  B(*[TILE(c,'DashboardData.%s:n0'%a) for c,a in [('Planned','Planned'),('In progress','InProgress'),('Submitted','Submitted'),('Approved','Approved'),('Closed','Closed'),('Cancelled','Cancelled')]],cls='sp-tiles sp-tiles-small',n='stateFigures'),
  H2('Establishments per rating'),
  B(*[TILE('Rating '+c,'DashboardData.Rating%s:n0'%c) for c in 'ABCD'],TILE('Not rated','DashboardData.NotRated:n0'),cls='sp-tiles sp-tiles-small',n='ratingFigures'),n='dvDashboard',cls='sp-stack'))
pg.OUT.append("(set-widget-value! (widget 'Oversight.Dashboard 'pickDistrict) \"onChangeEvent\" (microflow-action 'Oversight.ACT_Dashboard_Refresh))")
p=PAGE('Oversight.Export','Export inspections','TeamLead Auditor',url='export',nav='export')
p(HEAD('Export inspections'),CARD('',DVM('Oversight.DS_ExportForm',FORM(T('One line for each inspection you may see, sorted by number. Leave the dates empty for all.'),
  IN('date','ExportForm.FromDate','Planned from'),IN('date','ExportForm.ToDate','Planned to'),
  ACTS(BTN('Download CSV','mf:Oversight.ACT_Export','primary',n='downloadCsv'))),n='dvExport'),cls='sp-form'))
p=PAGE('Oversight.DailyRun','Daily processing','Administrator',url='daily-processing',nav='daily')
p(HEAD('Daily processing'),DVM('Oversight.DS_DailyRunForm',
  CARD('',FORM(T('Runs by itself every day at 02:00 UTC. By hand you may choose a later processing date, to see what that day brings.'),
    IN('date','DailyRunForm.ProcessingDate','Processing date *','Today or at most 60 days ahead.'),
    ACTS(BTN('Run daily processing','mf:Oversight.ACT_DailyRun','primary',n='runDaily'))),cls='sp-form'),
  CARD('(dynamic-text resultTitle "Result for {1}" %s h2)'%A('DailyRunForm.DoneFor'),FACTS(FACT('Actions became overdue','{1}','DailyRunForm.ActionsOverdue:n0'),FACT('Extension requests lapsed','{1}','DailyRunForm.RequestsLapsed:n0'),
    FACT('Penalties became late','{1}','DailyRunForm.PenaltiesLate:n0'),FACT('Inspections planned','{1}','DailyRunForm.InspectionsPlanned:n0')),vis='$currentObject/Done',n='resultCard'),n='dvDaily',cls='sp-stack'))
# Start page. Entity access decides which rows each user sees; the constraint only picks the state.
p=PAGE('Core.Home','Home','Inspector TeamLead LegalOfficer Auditor Administrator',url='home',nav='home')
ME="'[%CurrentUser%]'"
def ITEM(*w): return B(*w,cls='sp-item')
def PART(title,src,entity,item,empty,role,n): return CARD(title,B(T(empty,cls='sp-label sp-none'),LV(src,entity,item,n=n),cls='sp-part'),roles=role,n=n+'Card')
def INS(line,n): return ITEM(B(T('{1} {2}','Inspection.InspectionNumber','Inspection|Inspection_Establishment>Name',cls='sp-strong'),line),BADGE('Inspection.State'),BTN('Open','page:Inspections.Inspection_Detail',n=n))
def PEN(n): return ITEM(B(T('{1} {2}','Penalty.PenaltyNumber','Penalty|Penalty_Inspection>Inspection_Establishment>Name',cls='sp-strong'),T('EUR {1}','Penalty.Amount:n0',cls='sp-label')),BADGE('Penalty.State'),BTN('Open','page:Penalties.Penalty_Detail',n=n))
PLANNED=lambda: T('Planned for {1}','Inspection.PlannedDate:date',cls='sp-label')
p(B(H1('Waiting for you'),cls='sp-pagehead',roles='Core.Inspector Core.TeamLead Core.LegalOfficer',n='headWaiting'),B(H1('Home'),cls='sp-pagehead',roles='Core.Auditor Core.Administrator',n='headHome'),B(
  PART('Submitted inspections',"[State = 'Submitted'] sort InspectionNumber",'Inspection',INS(T('Submitted {1}, final score {2}','Inspection.SubmittedAt:date','Inspection.FinalScore:n1',cls='sp-label'),'openSubmitted'),'No inspection waits for approval.','Core.TeamLead','homeSubmitted'),
  PART('Planned without inspector',"[State = 'Planned' and not(@>Inspection_Inspector)] sort PlannedDate, InspectionNumber",'Inspection',INS(PLANNED(),'openUnassigned'),'Every planned inspection has an inspector.','Core.TeamLead','homeUnassigned'),
  PART('Extension requests',"[State = 'Pending'] sort RequestedDeadline",'ExtensionRequest',ITEM(B(T('{1} {2}','ExtensionRequest|ExtensionRequest_CorrectiveAction>ActionNumber','ExtensionRequest|ExtensionRequest_CorrectiveAction>CorrectiveAction_Inspection>Inspection_Establishment>Name',cls='sp-strong'),
     T('Asks for {1}, now {2}','ExtensionRequest.RequestedDeadline:date','ExtensionRequest|ExtensionRequest_CorrectiveAction>Deadline:date',cls='sp-label')),BADGE('ExtensionRequest.State'),BTN('Open','mf:Oversight.ACT_Request_Open',n='openRequest')),'No request waits for a decision.','Core.TeamLead','homeRequests'),
  PART('Penalties for second approval',"[State = 'AwaitingSecondApproval'] sort PenaltyNumber",'Penalty',PEN('openSecond'),'No penalty waits for second approval.','Core.TeamLead','homeSecond'),
  PART('My inspections',"[@Inspection_Inspector = %s and (State = 'Planned' or State = 'InProgress')] sort PlannedDate, InspectionNumber"%ME,'Inspection',INS(PLANNED(),'openMine'),'No inspection is assigned to you.','Core.Inspector','homeMine'),
  PART('Reported actions',"[State = 'Reported' and @>CorrectiveAction_Inspection/@Inspection_Inspector = %s] sort ActionNumber"%ME,'CorrectiveAction',ITEM(B(T('{1} {2}','CorrectiveAction.ActionNumber','CorrectiveAction|CorrectiveAction_Inspection>Inspection_Establishment>Name',cls='sp-strong'),T('{1}','CorrectiveAction.Description',cls='sp-label')),BADGE('CorrectiveAction.State'),BTN('Open','page:Inspections.Action_Detail',n='openReported')),'No reported action waits for your check.','Core.Inspector','homeReported'),
  PART('My draft penalties',"[State = 'Draft' and @Penalty_Creator = %s] sort PenaltyNumber"%ME,'Penalty',PEN('openDraft'),'You have no draft penalty.','Core.LegalOfficer','homeDrafts'),
  PART('Proposed penalties',"[State = 'Proposed'] sort PenaltyNumber",'Penalty',PEN('openProposed'),'No penalty waits for approval.','Core.LegalOfficer','homeProposed'),
  CARD('Figures',T('Inspections, overdue actions and penalties of all districts.'),ACTS(BTN('Open the dashboard','page:Oversight.Dashboard','primary',n='openDashboard')),roles='Core.Auditor',n='homeDashboard'),
  CARD('Your tasks',ACTS(BTN('Administration','page:Core.Administration','primary',n='goAdministration'),BTN('Checklists','page:Checklists.Checklist_Overview',n='goChecklists'),BTN('Audit trail','page:Core.AuditTrail',n='goAudit'),BTN('Daily processing','page:Oversight.DailyRun',n='goDaily'),BTN('Conflicts of interest','page:Establishments.Conflict_Overview',n='goConflicts')),roles='Core.Administrator',n='homeTasks'),
  cls='sp-stack'))
write('scripts/gen/p_oversight.py',pg.ROOT+'/8-oversight/21-oversight-pages.scm')
