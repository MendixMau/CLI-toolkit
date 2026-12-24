import sys; sys.path.insert(0,'tools'); from pg import *
o=''; I='Inspections.'; IE=I+'Inspection'; X='Enforcement.'
# daily
p=Page(X+'DailyProcessing','DailyProcessing','Daily processing',roles=['Admin'],url='daily-processing')
def tile(lab,e): return p.c('sp-tile',p.t(lab,cls='sp-lab'),p.t('{1}',e,cls='sp-num',name=p.nm('num '+lab)))
o+=p.out(p.c('sp-head',p.c('sp-titles',p.t('Daily processing',mode='h1',name='heading'),p.t('It runs by itself every day at 02:00 UTC. Running it by hand takes the date below as today, for this run only.',cls='sp-sub'))),
 p.dv(mfs(X+'DS_DailyRun'),p.c('sp-card',p.c('sp-filters',f'(date-picker processingBox {X}DailyRun.ProcessingDate "Processing date")',p.btn('Run daily processing',mf(X+'ACT_Daily_Run'),'primary'))),
  p.c('',p.t('Result of this run',mode='h2'),p.c('sp-tiles',tile('Actions became overdue',N('OverdueCount')),tile('Extension requests lapsed',N('LapsedCount')),tile('Penalties became late',N('LateCount')),tile('Inspections planned',N('PlannedCount'))),vis='$currentObject/HasRun',name='resultPart'),name='runView'))
# dashboard
p=Page(X+'Dashboard','Oversight','Dashboard',roles=['Lead','Auditor'],url='dashboard')
o+=p.out(p.dv(mfs(X+'DS_Dashboard'),
 p.c('sp-head',p.c('sp-titles',p.t('Dashboard',mode='h1',name='heading'),p.t('{1}',TX('Scope'),cls='sp-sub')),p.c('sp-filters',f'(combo-box districtBox {X}DashboardView_District Core.District.Name (label "District"))',vis='$currentObject/MayFilter',to=['Auditor'],name='filterPart')),
 p.c('sp-tiles',tile('Overdue actions',N('OverdueActions')),tile('Average final score, last 90 days',TX('AverageScore')),tile('Establishments past their due date',N('PastDue')),tile('Samples sent over 5 days ago',N('WaitingSamples')),tile('Penalties to be paid (EUR)',"formatDecimal(toDecimal($currentObject/AmountDue), '#,##0')" if False else N('AmountDue'))),
 p.t('Inspections per state',mode='h2'),p.c('sp-tiles',tile('Planned',N('NPlanned')),tile('In progress',N('NInProgress')),tile('Submitted',N('NSubmitted')),tile('Approved',N('NApproved')),tile('Closed',N('NClosed')),tile('Cancelled',N('NCancelled'))),
 p.t('Establishments per rating',mode='h2'),p.c('sp-tiles',tile('A',N('RatedA')),tile('B',N('RatedB')),tile('C',N('RatedC')),tile('D',N('RatedD')),tile('Not rated',N('NotRated'))),name='dashboardView'))
o+=f'''(set-widget-value! (widget '{X}Dashboard 'districtBox) "emptyOptionText" "All districts")
(set-widget-value! (widget '{X}Dashboard 'districtBox) "filterType" "none")
(set-widget-value! (widget '{X}Dashboard 'districtBox) "onChangeEvent" (microflow-action '{X}ACT_Dashboard_Filter))
'''
# home
p=Page(X+'Home','Start','Start',roles=['Inspector','Lead','Legal','Admin'],url='start')
CU="'[%CurrentUser%]'"
own=f'{I}Inspection_Inspector/Core.UserProfile/Core.UserProfile_Account = {CU}'
EN_=(I+'Inspection_Establishment','Core.Establishment','Core.Establishment.Name')
AN=(I+'CorrectiveAction_Inspection',IE,I+'Inspection_Establishment','Core.Establishment','Core.Establishment.Name')
PN=(I+'Penalty_Inspection',IE,I+'Inspection_Establishment','Core.Establishment','Core.Establishment.Name')
XA=(I+'ExtensionRequest_CorrectiveAction',I+'CorrectiveAction')
oi=click(I+'Inspection_View',Inspection='@ROW'); oa=click(I+'Action_View',CorrectiveAction='@ROW'); op=click(X+'Penalty_View',Penalty='@ROW')
def part(title,role,*k): return p.c('sp-card',p.t(title,mode='h2'),*k,to=[role],name=p.nm('part '+title))
def link(cap,page): return p.btn(cap,f'(show-page-action {page})',name=p.nm('go '+cap))
o+=p.out(p.dv(mfs(X+'DS_HomeView'),p.c('sp-head',p.c('sp-titles',p.t('{1}',TX('Greeting'),mode='h1',name='heading'),p.t('{1}',TX('Subtitle'),cls='sp-sub'))),name='homeView'),
 part('My inspections','Inspector',p.grid(IE,[('Planned','PlannedDate','date'),('Number','Number'),('Establishment',EN_,'w2'),('Type','InspectionType'),('State','State','badge')],xpath=f"[{own}][State = 'Planned' or State = 'InProgress']",sort=['PlannedDate','Number'],click=oi,empty='No inspection waits for you.',name='myInspections')),
 part('Actions reported done, to verify','Inspector',p.grid(I+'CorrectiveAction',[('Deadline','Deadline','date'),('Number','Number'),('Establishment',AN,'w2'),('Description','Description','w2'),('Severity','Severity','badge')],xpath=f"[State = 'Reported'][{I}CorrectiveAction_Inspection/{IE}/{own}]",sort=['Deadline'],click=oa,empty='No reported action waits for you.',name='myActions')),
 part('Submitted inspections, to approve','Lead',p.grid(IE,[('Submitted (UTC)','SubmittedAt','datetime'),('Number','Number'),('Establishment',EN_,'w2'),('Inspector','InspectorName'),('Final score','ScoreText','right'),('Rating','Rating','badge')],xpath="[State = 'Submitted']",sort=['SubmittedAt','Number'],click=oi,empty='No inspection waits for approval.',name='submitted')),
 part('Planned inspections without inspector','Lead',p.grid(IE,[('Planned','PlannedDate','date'),('Number','Number'),('Establishment',EN_,'w2'),('Type','InspectionType')],xpath="[State = 'Planned' and InspectorUserName = empty]",sort=['PlannedDate','Number'],click=oi,empty='Every planned inspection has an inspector.',name='unassigned')),
 part('Extension requests, to decide','Lead',p.grid(I+'ExtensionRequest',[('Requested deadline','RequestedDeadline','date'),('Action',XA+(I+'CorrectiveAction.Number',)),('Establishment',XA+(I+'CorrectiveAction_Inspection',I+'Inspection',I+'Inspection_Establishment','Core.Establishment','Core.Establishment.Name'),'w2'),('Description',XA+(I+'CorrectiveAction.Description',),'w2'),('Reason','Reason','w2')],xpath="[State = 'Pending']",sort=['RequestedDeadline'],click=f"(microflow-action '{X}ACT_Request_Open '(ExtensionRequest @ROW))",empty='No extension request waits for you.',name='requests')),
 part('Penalties awaiting second approval','Lead',p.grid(I+'Penalty',[('Number','Number'),('Establishment',PN,'w2'),('Amount (EUR)','AmountShown','right')],xpath="[State = 'AwaitingSecond']",sort=['Number'],click=op,empty='No penalty waits for a second approval.',name='toSecond')),
 part('My drafts','Legal',p.grid(I+'Penalty',[('Number','Number'),('Establishment',PN,'w2'),('Amount (EUR)','AmountShown','right'),('Returned because','LastReturnReason','w2')],xpath=f"[State = 'Draft'][{I}Penalty_Creator/Core.UserProfile/Core.UserProfile_Account = {CU}]",sort=['Number'],click=op,empty='You have no draft.',name='drafts')),
 part('Proposed penalties','Legal',p.grid(I+'Penalty',[('Number','Number'),('Establishment',PN,'w2'),('Amount (EUR)','AmountShown','right'),('Proposed by','ProposedByName')],xpath="[State = 'Proposed']",sort=['Number'],click=op,empty='No penalty waits for a first approval.',name='proposed')),
 part('Tasks','Admin',p.c('sp-bar',link('Checklists',I+'Checklist_Overview'),link('Link business contacts','Core.Establishment_Overview'),link('Conflicts of interest','Core.Conflict_Overview'),link('Holidays','Core.Holiday_Overview'),link('Settings','Core.Admin_Settings'),link('Daily processing',X+'DailyProcessing'),link('Laboratory',I+'LabLog_Overview'),link('Audit trail','Core.Audit_Overview'))))
# export on the inspections list
v=Page(I+'Inspection_Overview','x','x')
o+=f'''(for-each remove-element! (select (widget '{I}Inspection_Overview 'exportHolder) (selector Pages$DivContainer (part widgets))))
(add-widget! (widget '{I}Inspection_Overview 'exportHolder) (data-view 'exportView (microflow-source '{X}DS_ExportFilter) (date-picker 'fromBox '{X}ExportFilter.FromDate "Planned from") (date-picker 'toBox '{X}ExportFilter.ToDate "Planned to") (action-button 'exportCsv "Export CSV" (microflow-action '{X}ACT_Export))))
(set-widget! (widget '{I}Inspection_Overview 'exportHolder) '(visible-to {I}Lead {I}Auditor))
(for-each (lambda (d) (transform! d (lambda (x) (with x 'labelWidth 0)))) (select '{I}Inspection_Overview (selector Pages$Page (descendant Pages$DataView))))
(for-each (lambda (d) (transform! d (lambda (x) (with x 'formattingInfo '(Pages$FormattingInfo (dateFormat Custom) (customDateFormat "yyyy-MM-dd")))))) (select '{I}Inspection_Overview (selector Pages$Page (descendant Pages$DatePicker))))
'''
print(o)
nav=[('Start',X+'Home'),('My establishments',I+'MyEstablishments'),('Dashboard',X+'Dashboard'),('Inspections',I+'Inspection_Overview'),('Corrective actions',I+'Action_Overview'),('Penalties',X+'Penalty_Overview'),('Establishments','Core.Establishment_Overview'),('Checklists',I+'Checklist_Overview'),('Conflicts of interest','Core.Conflict_Overview'),('Laboratory',I+'LabLog_Overview'),('Holidays','Core.Holiday_Overview'),('Settings','Core.Admin_Settings'),('Daily processing',X+'DailyProcessing'),('Audit trail','Core.Audit_Overview')]
print("(for-each remove-element! (select 'Responsive (selector Navigation$NavigationProfile (part menuItemCollection) (part items))))")
IC={'Start':'home','My establishments':'home','Dashboard':'dashboard','Inspections':'notes-checklist','Corrective actions':'wrench','Penalties':'cash-payment-bill','Establishments':'location-pin' ,'Checklists':'checkmark-square','Conflicts of interest':'user-neutral-group','Laboratory':'search','Holidays':'calendar','Settings':'cog','Daily processing':'task-list-multiple','Audit trail':'paper-list'}
for c,pg_ in nav: print(f"(add-menu-item! 'Responsive \"{c}\" '{pg_})")
print("(for-each (lambda (r) (set-home-page! 'Responsive 'Enforcement.Home r)) '(Inspector TeamLead LegalOfficer FoodAdministrator))\n(set-home-page! 'Responsive 'Enforcement.Dashboard 'Auditor)\n(set-home-page! 'Responsive 'Inspections.MyEstablishments 'BusinessContact)")
