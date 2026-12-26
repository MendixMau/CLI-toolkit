from pg import *
import pg,os
LAB=os.path.exists('scripts/gen/laboratory.mf'); PEN=os.path.exists('scripts/gen/penalties.mf'); OVR=os.path.exists('scripts/gen/oversight.mf')
STAFF='Inspector TeamLead LegalOfficer Auditor'
D="formatDateTime(%s,'dd MMM yyyy')"
def opt(e,none='none yet'): return "=if %s = empty or %s = '' then '%s' else %s"%(e,e,none,e)
def optd(e,none): return "=if %s = empty then '%s' else %s"%(e,none,D%e)
p=PAGE('Inspections.Inspection_Overview','Inspections',STAFF,url='inspections',nav='inspections')
p(HEAD('Inspections',ACTS(BTN('Plan inspection','mf:Inspections.ACT_Inspection_PlanNew','primary',n='planInspection',roles='Inspections.TeamLead'),*([BTN('Export as CSV','page:Oversight.Export',n='exportInspections',roles='Inspections.TeamLead Inspections.Auditor')] if OVR else []))),
  GRID('inspectionGrid','Inspection','sort InspectionNumber desc',[('number','Number',[LINK('Inspection.InspectionNumber','page:Inspections.Inspection_Detail',n='openInspection')],'fit'),
    ('estab','Establishment','Inspection_Establishment>Name'),('type','Type','InspectionType'),('state','State','State:badge'),('planned','Planned','PlannedDate:date','nowrap'),('inspector','Inspector','Inspection_Inspector>FullName'),
    ('score','Final score','FinalScore:n1','right'),('rating','Rating','Rating:badge')],'No inspections match these filters.',
    filters=[('text','InspectionNumber','Search number'),('text','Inspection_Establishment>Name','Search establishment'),('drop','State','State: any'),('ref','Inspection_Inspector>FullName','Inspector: any')]))
p=PAGE('Inspections.Inspection_Detail','Inspection',STAFF,params={'Inspection':'Inspection'},nav='inspections')
def ans(cap,mf,val,sel): return BTN(cap,'mf:Inspections.ACT_Answer_'+mf,n='answer'+mf,dyn="if $currentObject/AnswerValue = #AnswerValue.%s then '%s' else ''"%(val,sel))
def QHF(): return [T('{1}, {2} points','Answer.Code','Answer.Points',cls='sp-label',mode='text'),BADGE('Answer.Severity'),T('{1}','Answer.QuestionText',cls='sp-qtext')]
AS='[@Answer_Inspection = $Inspection] sort SortOrder, Code'
CARDS=[CARD('Checklist',
   B(T('The checklist appears when the assigned inspector starts the inspection.',cls='sp-empty',vis='$currentObject/State = #InspectionState.Planned')),
   B(LV(AS,'Answer',B(*QHF(),B(ans('Compliant','Compliant','Compliant','sel-good'),ans('Non-compliant','NonCompliant','NonCompliant','sel-bad'),ans('Not applicable','NotApplicable','NotApplicable','sel-na'),cls='sp-answers'),
      B(IN('area','Answer.Remark','Remark *'),vis='$currentObject/AnswerValue = #AnswerValue.NonCompliant'),cls='sp-question'),n='answerList',cls='sp-questions'),
     B(T('{1}','InspectionRights.Progress',cls='sp-label',n='progressText'),BTN('Submit inspection','mf:Inspections.ACT_Inspection_Submit(Inspection=$Inspection)','primary',n='submitInspection'),cls='sp-pagehead'),n='answerBox',vis='$currentObject/CanAnswer'),
   B(LV(AS,'Answer',B(*QHF(),T('{1}',"Answer.AnswerValue",cls='sp-strong',vis='$currentObject/AnswerValue != empty'),T('Not answered yet',cls='sp-label',vis='$currentObject/AnswerValue = empty'),
      T('Remark: {1}','Answer.Remark',cls='sp-prewrap',vis="$currentObject/Remark != empty and $currentObject/Remark != ''"),cls='sp-question'),n='answerReadList',cls='sp-questions'),n='answerReadBox',vis='not($currentObject/CanAnswer)'),n='checklistCard')]
CARDS[0]=CARDS[0].replace(macros('$currentObject/State = #InspectionState.Planned'),"$currentObject/Progress = 'planned'")
ACTION=B(B(T('{1} {2}','CorrectiveAction.ActionNumber','CorrectiveAction.Description',cls='sp-strong'),T('Deadline {1}','CorrectiveAction.Deadline:date',cls='sp-label')),BADGE('CorrectiveAction.Severity'),BADGE('CorrectiveAction.State'),BTN('Open','page:Inspections.Action_Detail',n='openAction'),cls='sp-item')
RIGHT=[]
RIGHT.append(CARD('Corrective actions',T('Actions are made when a team lead approves the inspection.',cls='sp-label'),LV('[@CorrectiveAction_Inspection = $Inspection] sort ActionNumber','CorrectiveAction',ACTION,n='actionList'),n='actionCard'))
if LAB:
  RIGHT.append(CARD('Samples',T('Take a sample while the inspection is In progress. The result can lower the final score.',cls='sp-label',vis='$currentObject/CanTakeSample'),T('The assigned inspector takes samples while the inspection is In progress.',cls='sp-label',vis='not($currentObject/CanTakeSample)'),
    LV('[@Sample_Inspection = $Inspection] sort SampleNumber','Sample',B(B(T('{1} {2}','Sample.SampleNumber','Sample.ProductName',cls='sp-strong'),T('{1}, taken {2} (UTC)','Sample.TestType','Sample.TakenAt:dt',cls='sp-label')),BADGE('Sample.State'),BADGE('Sample.Result',vis='$currentObject/Result != empty'),BTN('Open','page:Laboratory.Sample_Detail',n='openSample'),cls='sp-item'),n='sampleList'),
    ACTS(BTN('Take sample','mf:Laboratory.ACT_Sample_New(Inspection=$Inspection)',n='takeSample',vis='$currentObject/CanTakeSample')),n='sampleCard'))
if PEN:
  RIGHT.append(CARD('Penalty',LV('[@Penalty_Inspection = $Inspection] sort PenaltyNumber','Penalty',B(B(T('{1}','Penalty.PenaltyNumber',cls='sp-strong'),T('EUR {1}','Penalty.Amount:n0',cls='sp-label',vis='$currentObject/AmountDue = empty'),T('EUR {1} due','Penalty.AmountDue:n0',cls='sp-label',vis='$currentObject/AmountDue != empty')),BADGE('Penalty.State'),BTN('Open','page:Penalties.Penalty_Detail',n='openPenalty'),cls='sp-item'),n='penaltyList'),
    T('No penalty was made for this inspection.',cls='sp-label',vis='not($currentObject/HasPenalty)'),
    ACTS(BTN('Create penalty','mf:Penalties.ACT_Penalty_Create(Inspection=$Inspection)',n='createPenalty',vis='$currentObject/CanCreatePenalty')),n='penaltyCard',vis='$currentObject/ShowPenalty',roles='Inspections.TeamLead Inspections.LegalOfficer Inspections.Auditor'))
def onI(t,*w): return CARD(t,DV('Inspection','Inspection',FACTS(*w),n=nm('dvI')))
O_='$currentObject/'
RIGHT.append(onI('Score and rating',FACT('Checklist score','{1}','Inspection.ChecklistScore:n1',vis='$currentObject/ChecklistScore != empty'),FACT('Checklist score','after submitting',vis='$currentObject/ChecklistScore = empty'),FACT('Final score','{1}','Inspection.FinalScore:n1',vis='$currentObject/FinalScore != empty'),FACT('Final score','after submitting',vis='$currentObject/FinalScore = empty'),FACT('Rating','',badge='Inspection.Rating')))
RIGHT.append(onI('Data',FACT('Establishment','{1} {2}','Inspection|Inspection_Establishment>Code','Inspection|Inspection_Establishment>Name'),FACT('Planned date','{1}','Inspection.PlannedDate:date'),FACT('Inspection date','{1}',optd(O_+'InspectionDate','not started')),
  FACT('Inspector','{1}',opt(O_+'@Inspection_Inspector/Core.Profile/FullName','nobody yet')),FACT('Type','{1}','Inspection.InspectionType'),FACT('Checklist version','{1}',"=if $currentObject/ChecklistNumber = empty then 'fixed at the start' else toString($currentObject/ChecklistNumber)"),
  FACT('Approval date','{1}',optd(O_+'ApprovalDate','not approved'))))
p(DV('Inspection','Inspection',DVM('Inspections.SUB_Inspection_Rights(Inspection=$Inspection)',
  HEAD(B(DV('Inspection','Inspection',B(H1('{1} {2}','Inspection.InspectionNumber','Inspection|Inspection_Establishment>Name'),BADGE('Inspection.State'),cls='sp-title'),n='dvHead'),cls='sp-headwrap'),
   ACTS(BTN('Change date','mf:Inspections.ACT_Inspection_RescheduleOpen(Inspection=$Inspection)',n='rescheduleInspection',vis='$currentObject/CanReschedule'),
     BTN('Cancel inspection','mf:Inspections.ACT_Inspection_CancelOpen(Inspection=$Inspection)','danger',n='cancelInspection',vis='$currentObject/CanCancel'))),
  T('{1}','InspectionRights.Hint',cls='sp-warnbox sp-prewrap',vis="$currentObject/Hint != empty and $currentObject/Hint != ''",n='returnHint'),
  CARD('',T('Next step',cls='sp-label'),H2('{1}','InspectionRights.NextTitle',n='nextTitle'),T('{1}','InspectionRights.NextText',cls='sp-prewrap',n='nextText'),
   ACTS(BTN('Assign inspector','mf:Inspections.ACT_Inspection_AssignOpen(Inspection=$Inspection)','primary',n='assignInspector',vis='$currentObject/CanAssign'),
    BTN('Start inspection','mf:Inspections.ACT_Inspection_Start(Inspection=$Inspection)','primary',n='startInspection',vis='$currentObject/CanStart'),
    BTN('Go to the next open question','nf:Inspections.NF_NextQuestion','primary',n='nextQuestion',vis="$currentObject/CanAnswer and startsWith($currentObject/NextTitle,'Answer ')"),
    BTN('Approve','mf:Inspections.ACT_Inspection_Approve(Inspection=$Inspection)','primary',n='approveInspection',vis='$currentObject/CanApprove'),
    BTN('Return','mf:Inspections.ACT_Inspection_ReturnOpen(Inspection=$Inspection)',n='returnInspection',vis='$currentObject/CanReturn')),n='nextCard',cls='sp-next'),
  B(B(*CARDS,cls='sp-stack'),B(*RIGHT,cls='sp-stack'),cls='sp-two'),n='dvRights')))
pg.OUT.append("(ask! (widget 'Inspections.Inspection_Detail 'submitInspection) \"Submit this inspection? You can no longer change answers or samples.\" \"Submit\")")
pg.OUT.append("(ask! (widget 'Inspections.Inspection_Detail 'approveInspection) \"Approve this inspection? This makes the corrective actions and sets the rating of the establishment. It cannot be undone.\" \"Approve\")")
pg.OUT.append("(remark! (widget 'Inspections.Inspection_Detail 'inRemark))")
SAVE=lambda mf,cap='Save',st='primary',back='Cancel': ACTS(BTN(cap,'mf:Inspections.'+mf,st,n='saveButton'),BTN(back,'cancel',n='cancelButton'))
INSP="[RoleName = 'Inspector'] sort FullName"
p=PAGE('Inspections.Inspection_Plan','Plan inspection','TeamLead',params={'Form':'PlanForm'},popup=True)
p(DV('Form','PlanForm',FORM(PICK('PlanForm_Establishment','Name','Establishment *',"[@>Establishment_District/@<Profile_District/id = '[%CurrentUser%]'] sort Code"),IN('date','PlanForm.PlannedDate','Planned date *','A working day, at most 60 days ahead.'),
  PICK('PlanForm_Inspector','FullName','Inspector',INSP,hint='May stay empty for now.',ph='Nobody yet'),SAVE('ACT_Inspection_Plan','Plan'))))
pg.OUT.append("(caption-exp! (widget 'Inspections.Inspection_Plan 'pickEstablishment) \"$currentObject/Code + ' ' + $currentObject/Name\")")
p=PAGE('Inspections.Inspection_Assign','Assign inspector','TeamLead',params={'Form':'PlanForm'},popup=True)
p(DV('Form','PlanForm',FORM(T('{1}','PlanForm.Subject',cls='sp-label'),PICK('PlanForm_Inspector','FullName','Inspector',INSP,hint='Leave empty to take the inspector off.',ph='Nobody'),SAVE('ACT_Inspection_Assign'))))
p=PAGE('Inspections.Inspection_Reschedule','Change the planned date','TeamLead',params={'Form':'PlanForm'},popup=True)
p(DV('Form','PlanForm',FORM(T('{1}','PlanForm.Subject',cls='sp-label'),IN('date','PlanForm.PlannedDate','New planned date *','A working day, at most 60 days ahead.'),SAVE('ACT_Inspection_Reschedule'))))
def REASON(name,title,roles,btns):
  p=PAGE(name,title,roles,params={'Form':'ReasonForm'},popup=True)
  p(DV('Form','ReasonForm',FORM(T('{1}','ReasonForm.Subject',cls='sp-prewrap'),IN('area','ReasonForm.Reason','Reason *'),
    ACTS(*[BTN(c,'mf:Inspections.'+m,'danger',n=n,vis='$currentObject/Purpose = #ReasonPurpose.'+pu) for c,m,n,pu in btns],BTN('Back','cancel',n='cancelButton')))))
REASON('Inspections.Inspection_Reason','Give a reason','TeamLead',[('Cancel inspection','ACT_Inspection_Cancel','confirmCancel','CancelInspection'),('Return to inspector','ACT_Inspection_Return','confirmReturn','ReturnInspection')])
REASON('Inspections.Action_Reason','Give a reason','Inspector TeamLead',[('Reject report','ACT_Action_Reject','confirmReject','RejectAction'),('Refuse more time','ACT_Extension_Refuse','confirmRefuse','RefuseExtension')])
# ---- the business contact
DUE="=(if $currentObject/Deadline < [%BeginOfCurrentDayUTC%] then 'Was due ' else 'Due ') + formatDateTime($currentObject/Deadline,'dd MMM yyyy')"
MYACT=B(B(T('{1} {2}','CorrectiveAction.ActionNumber','CorrectiveAction.Description',cls='sp-strong'),T('{1}',DUE,cls='sp-label')),BADGE('CorrectiveAction.State'),BTN('Open action','page:Inspections.Action_Detail','primary',n='openAction'),cls='sp-item')
MYINS=B(B(T('Inspection {1}','Inspection.InspectionNumber',cls='sp-strong'),T('{1}, score {2}','Inspection.InspectionDate:date','Inspection.FinalScore:n1',cls='sp-label')),BADGE('Inspection.Rating'),BTN('Open result','page:Inspections.MyInspection',n='openResult'),cls='sp-item')
CO="'[%CurrentObject%]'"
p=PAGE('Inspections.MyEstablishments','My establishments','BusinessContact',url='my-establishments',nav='mine')
MYPEN=[LV('[@>Penalty_Inspection/@Inspection_Establishment = %s] sort PenaltyNumber desc'%CO,'Penalty',B(B(T('Penalty {1}','Penalty.PenaltyNumber',cls='sp-strong'),
   T('{1}. Penalty EUR {2}.',"=(if $currentObject/State = #PenaltyState.Settled then 'Settled' else (if $currentObject/DueDate < [%BeginOfCurrentDayUTC%] then 'Was due ' else 'Due ') + formatDateTime($currentObject/DueDate,'dd MMM yyyy'))",'Penalty.Amount:n0',cls='sp-label'),
   T('Late surcharge EUR {1}.','Penalty.LateSurcharge:n0',vis='if $currentObject/LateSurcharge = empty then false else $currentObject/LateSurcharge > 0',cls='sp-label'),
   T('To pay now: EUR {1}','Penalty.AmountDue:n0',cls='sp-strong',vis='$currentObject/State != #PenaltyState.Settled')),BADGE('Penalty.State'),cls='sp-item'),n='myPenalties')] if PEN else []
p(HEAD('My establishments'),T('No establishment is linked to you yet. Ask the authority to link you.',cls='sp-empty sp-empty-mine',vis=None,n='emptyMine'),
  LV('sort Code','Establishment',CARD('(dynamic-text %s "{1} {2}" %s %s h2)'%('mineTitle',A('Establishment.Code'),A('Establishment.Name')),FACTS(FACT('Rating','',badge='Establishment.CurrentRating'),FACT('Address','{1}','Establishment.Address')),
   LV('[@>CorrectiveAction_Inspection/@Inspection_Establishment = %s and State != \'Verified\'] sort Deadline'%CO,'CorrectiveAction',MYACT,n='myActions'),*MYPEN,
   LV('[@Inspection_Establishment = %s] sort InspectionNumber desc'%CO,'Inspection',MYINS,n='myInspections')),n='mineList',cls='sp-plainlist sp-minelist'))
p=PAGE('Inspections.MyInspection','Inspection result','BusinessContact',params={'Inspection':'Inspection'},nav='mine')
p(DV('Inspection','Inspection',HEAD(B(H1('{1} {2}','Inspection.InspectionNumber','Inspection|Inspection_Establishment>Name'),BADGE('Inspection.Rating'),cls='sp-title')),
  CARD('Result',FACTS(FACT('Inspection date','{1}','Inspection.InspectionDate:date'),FACT('Final score','{1}','Inspection.FinalScore:n1'),FACT('Rating','',badge='Inspection.Rating'),FACT('State','',badge='Inspection.State'))),
  CARD('What was found',T('Only what was not compliant is listed here.',cls='sp-label'),LV(AS,'Answer',B(B(T('{1}','Answer.QuestionText',cls='sp-strong'),T('{1}','Answer.Remark',cls='sp-prewrap')),BADGE('Answer.Severity'),cls='sp-item'),n='findingList')),
  CARD('What you have to do',LV('[@CorrectiveAction_Inspection = $Inspection] sort Deadline','CorrectiveAction',MYACT.replace('primary',''),n='myActionList')),n='dvInspection'))
# ---- corrective actions
AR='Inspector TeamLead LegalOfficer BusinessContact Auditor'
p=PAGE('Inspections.Action_Overview','Corrective actions',AR,url='actions',nav='actions')
p(HEAD('Corrective actions'),GRID('actionGrid','CorrectiveAction','sort Deadline, ActionNumber',[('number','Number',[LINK('CorrectiveAction.ActionNumber','page:Inspections.Action_Detail',n='openAction')],'fit'),('estab','Establishment','CorrectiveAction_Inspection>Inspection_Establishment>Name'),('desc','Description','Description'),
  ('severity','Severity','Severity:badge'),('deadline','Deadline','Deadline:date','nowrap'),('state','State','State:badge')],'No corrective actions match this filter.',filters=[('text','ActionNumber','Search number'),('drop','State','State: any')]))
p=PAGE('Inspections.Action_Detail','Corrective action',AR,params={'Action':'CorrectiveAction'},nav='actions')
OC='$currentObject/'
p(DV('Action','CorrectiveAction',DVM('Inspections.SUB_Action_Rights(Action=$Action)',
  HEAD(B(DV('Action','CorrectiveAction',B(H1('{1} {2}','CorrectiveAction.ActionNumber','CorrectiveAction.Description'),BADGE('CorrectiveAction.State'),cls='sp-title'),n='dvHead'),cls='sp-headwrap')),
  CARD('',T('Next step',cls='sp-label'),H2('{1}','ActionRights.NextTitle',n='nextTitle'),T('{1}','ActionRights.NextText',n='nextText'),
   ACTS(BTN('Report as done','mf:Inspections.ACT_Action_ReportOpen(Action=$Action)','primary',n='reportAction',vis='$currentObject/CanReport'),BTN('Ask for more time','mf:Inspections.ACT_Extension_New(Action=$Action)',n='askMoreTime',vis='$currentObject/CanRequest'),
    BTN('Verify','mf:Inspections.ACT_Action_Verify(Action=$Action)','primary',n='verifyAction',vis='$currentObject/CanVerify'),BTN('Reject','mf:Inspections.ACT_Action_RejectOpen(Action=$Action)','danger',n='rejectAction',vis='$currentObject/CanReject'),
    BTN('Grant more time','mf:Inspections.ACT_Extension_Grant(Action=$Action)','primary',n='grantTime',vis='$currentObject/CanDecide'),BTN('Refuse','mf:Inspections.ACT_Extension_RefuseOpen(Action=$Action)','danger',n='refuseTime',vis='$currentObject/CanDecide')),n='nextCard',cls='sp-next'),
  CARD('Data',DV('Action','CorrectiveAction',FACTS(FACT('Deadline','{1}','CorrectiveAction.Deadline:date'),FACT('Severity','',badge='CorrectiveAction.Severity'),FACT('Establishment','{1} {2}','CorrectiveAction|CorrectiveAction_Inspection>Inspection_Establishment>Code','CorrectiveAction|CorrectiveAction_Inspection>Inspection_Establishment>Name'),
    FACT('Inspection','{1}','CorrectiveAction|CorrectiveAction_Inspection>InspectionNumber'),FACT('Completion note','{1}',opt(OC+'CompletionNote')),FACT('Last rejection','{1}',opt(OC+'LastRejectionReason','none'))),n='dvData')),
  CARD('Extension request',T('More time can be asked once, for a Major or Minor action that is still Open.',cls='sp-label'),LV('[@ExtensionRequest_CorrectiveAction = $Action]','ExtensionRequest',FACTS(FACT('Requested deadline','{1}','ExtensionRequest.RequestedDeadline:date'),FACT('Request state','',badge='ExtensionRequest.State'),
    FACT('Reason','{1}','ExtensionRequest.Reason'),FACT('Decision reason','{1}',opt(OC+'DecisionReason','none'))),n='requestList')),n='dvRights')))
pg.OUT.append("(ask! (widget 'Inspections.Action_Detail 'verifyAction) \"Verify this action? The inspection closes when it was the last one and no penalty is open.\" \"Verify\")")
pg.OUT.append("(ask! (widget 'Inspections.Action_Detail 'grantTime) \"Grant the new deadline?\" \"Grant\")")
p=PAGE('Inspections.Action_Report','Report as done','BusinessContact',params={'Form':'ActionForm'},popup=True)
p(DV('Form','ActionForm',FORM(T('{1}','ActionForm.Subject',cls='sp-label'),IN('area','ActionForm.Note','What was done *'),SAVE('ACT_Action_Report','Report as done'))))
p=PAGE('Inspections.Extension_New','Ask for more time','BusinessContact',params={'Form':'ActionForm'},popup=True)
p(DV('Form','ActionForm',FORM(T('{1}','ActionForm.Subject',cls='sp-label'),IN('date','ActionForm.RequestedDeadline','New deadline *','A working day, at most 10 working days later.'),IN('area','ActionForm.Reason','Reason *'),SAVE('ACT_Extension_Request','Ask for more time'))))
write('scripts/gen/p_inspections.py',ROOT+'/5-inspections/21-inspections-pages.scm')
