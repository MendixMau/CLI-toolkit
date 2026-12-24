# writes scripts/02 and 03: modules, roles, enumerations, entities, access rules
ROLES=['Inspector','Lead','Legal','Contact','Auditor','Admin']
S='String'; D='(DateTime)'
def a(n,t):
    if t=='date': return f'({n} DateTime (localize #f))'
    if t=='int0': return f'({n} Integer (default "0"))'
    if t=='bool': return f'({n} Boolean (default "false"))'
    if t.startswith('E:'): return f'({n} Enumeration {t[2:]})'
    return f'({n} {t})'
def ent(n,attrs,np=False,gen=None):
    return f'  ({n} (attributes {" ".join(a(*x) for x in attrs)}){" (persistable #f)" if np else ""}{f" (generalization {gen})" if gen else ""})'
def dom(m,ents,ass,enums):
    return f'''(add-domain! '(domain {m}
 (entities
{chr(10).join(ents)})
 (associations {" ".join(ass)})
 (enumerations
{chr(10).join("  ("+n+" "+" ".join(f'({k} "{c}")' if c else k for k,c in v)+")" for n,v in enums)})))
'''
e=lambda *x:[(i,None) if isinstance(i,str) else i for i in x]
t200='String 200'; L='String 2000'
CU="'[%CurrentUser%]'"
out='(import (scheme base) (mendix))\n'
for m in('Core','Inspections','Enforcement'): out+=f"(create-module! '{m})\n"+''.join(f"(add-module-role! '{m}.{r})\n" for r in ROLES)
UR={'Inspector':'Inspector','Lead':'TeamLead','Legal':'LegalOfficer','Contact':'BusinessContact','Auditor':'Auditor','Admin':'FoodAdministrator'}
for r,u in UR.items(): out+=f"(add-user-role! '{u} '(System.User Atlas_Core.User Administration.User FeedbackModule.User Core.{r} Inspections.{r} Enforcement.{r}))\n"
core_enums=[('ENUM_Role',e(('Inspector','Inspector'),('Lead','Team lead'),('Legal','Legal officer'),('Contact','Business contact'),('Auditor','Auditor'),('Admin','Administrator'))),
('ENUM_EstablishmentType',e('Restaurant','Shop','Bakery',('InstitutionKitchen','Institution kitchen'),'Hotel')),
('ENUM_RiskClass',e('High','Normal','Low')),('ENUM_Size',e('Small','Medium','Large')),('ENUM_Rating',e('A','B','C','D')),
('ENUM_RecordKind',e('Establishment',('ContactLink','Contact link'),('Conflict','Conflict of interest'),'Inspection','Sample',('CorrectiveAction','Corrective action'),('ExtensionRequest','Extension request'),'Penalty',('ChecklistVersion','Checklist version'),'Holiday','Settings',('DailyRun','Daily processing'),('Export','CSV export'),('DemoData','Demo data')))]
out+=dom('Core',[
 ent('District',[('Name',t200)]),
 ent('UserProfile',[('UserName',t200),('FullName',t200),('Role','E:Core.ENUM_Role')]),
 ent('Establishment',[('Code','String 20'),('Name',t200),('Address',t200),('EstType','E:Core.ENUM_EstablishmentType'),('RiskClass','E:Core.ENUM_RiskClass'),('Size','E:Core.ENUM_Size'),('CurrentRating','E:Core.ENUM_Rating'),('NextDueDate','date'),('Label','String 230'),('Version','int0')]),
 ent('ContactLink',[('ContactUserName',t200),('ContactFullName',t200)]),
 ent('Conflict',[('UserName',t200),('UserFullName',t200),('Reason',L),('StartDate','date'),('EndDate','date'),('EndReason',L),('IsActive','bool')]),
 ent('Holiday',[('Day','date'),('Name',t200)]),
 ent('Settings',[('BaseUrl',t200),('AutoSync','bool'),('RateCritical','int0'),('RateMajor','int0'),('RateMinor','int0'),('Threshold','int0'),('LastSequence','Long'),('Version','int0')]),
 ent('AuditLine',[('Seq','AutoNumber (default "1")'),('At','date'),('UserName',t200),('RecordKind','E:Core.ENUM_RecordKind'),('RecordNumber',t200),('EventName',t200),('OldState',t200),('NewState',t200),('Detail','String unlimited')]),
 ent('Counter',[('Kind','String 50'),('LastNumber','int0')]),
 ent('Mutex',[('Tick','int0')]),
 ent('EstablishmentForm',[('Title',t200),('Name','String unlimited'),('Address','String unlimited'),('EstType','E:Core.ENUM_EstablishmentType'),('RiskClass','E:Core.ENUM_RiskClass'),('Size','E:Core.ENUM_Size'),('BaseVersion','int0')],1),
 ent('ContactLinkForm',[('EstablishmentLabel','String 230')],1),
 ent('ConflictForm',[('EstablishmentLabel','String 500'),('Reason','String unlimited')],1),
 ent('HolidayForm',[('Day','date'),('Name','String unlimited')],1),
 ent('SettingsForm',[('BaseUrl','String unlimited'),('AutoSync','bool'),('RateCritical','Integer'),('RateMajor','Integer'),('RateMinor','Integer'),('Threshold','Integer'),('BaseVersion','int0')],1),
 ent('PageFlags',[('IsLead','bool'),('MayChange','bool'),('IsAdmin','bool'),('ShowContacts','bool'),('ShowInspections','bool'),('Note',L)],1),
],['(UserProfile_Account Core.UserProfile System.User)','(UserProfile_District Core.UserProfile Core.District)','(Establishment_District Core.Establishment Core.District)','(ContactLink_Contact Core.ContactLink Core.UserProfile)','(ContactLink_Establishment Core.ContactLink Core.Establishment)','(Conflict_User Core.Conflict Core.UserProfile)','(Conflict_Establishment Core.Conflict Core.Establishment)','(EstablishmentForm_Establishment Core.EstablishmentForm Core.Establishment)','(ContactLinkForm_Establishment Core.ContactLinkForm Core.Establishment)','(ContactLinkForm_Contact Core.ContactLinkForm Core.UserProfile)','(ConflictForm_Establishment Core.ConflictForm Core.Establishment)','(ConflictForm_Conflict Core.ConflictForm Core.Conflict)','(PageFlags_Establishment Core.PageFlags Core.Establishment)'],core_enums)
def idx(en,*cols): return ''.join(f"(add-index! '{en} {c})\n" for c in cols)
out+=idx('Core.UserProfile',"'UserName","'Role","'FullName")+idx('Core.Establishment',"'Code","'Name","'NextDueDate","'CurrentRating")+idx('Core.Conflict',"'IsActive","'StartDate")+idx('Core.Holiday',"'Day")+idx('Core.AuditLine',"'(Seq descending)","'RecordKind","'RecordNumber","'UserName")+idx('Core.Counter',"'Kind")+idx('Core.ContactLink',"'ContactFullName")
def g(en,roles,xp=None,members=None,rights="'read-only"):
    m=en.split('.')[0]; r=' '.join(f'{m}.{x}' for x in roles)
    o=f"(grant! '{en} '({r}) {rights}"
    if xp: o+=f' \'(xpath "{xp}")'
    if members: o+=" '(members "+' '.join(f'({k} {v})' for k,v in members)+')'
    return o+')\n'
def np(en,roles): return g(en,roles,rights="'read-write")
PU='Core.UserProfile/Core.UserProfile_Account'
DU=f'Core.District/Core.UserProfile_District/{PU} = {CU}'
g_=g
out+=g('Core.District',ROLES)
out+=g('Core.UserProfile',ROLES,f'[Core.UserProfile_Account = {CU}]')
out+=g('Core.UserProfile',['Lead'],f"[Role = 'Inspector' and Core.UserProfile_District/{DU}]")
out+=g('Core.UserProfile',['Admin'],"[Role = 'Contact']")+g('Core.UserProfile',['Auditor'])
out+=g('Core.Establishment',['Inspector','Lead'],f'[Core.Establishment_District/{DU}]')
out+=g('Core.Establishment',['Legal','Auditor','Admin'])
CL=f'Core.ContactLink_Establishment/Core.ContactLink/Core.ContactLink_Contact/{PU} = {CU}'
out+=g('Core.Establishment',['Contact'],f'[{CL}]')
out+=g('Core.ContactLink',['Auditor','Admin'])+g('Core.ContactLink',['Lead'],f'[Core.ContactLink_Establishment/Core.Establishment/Core.Establishment_District/{DU}]')+g('Core.ContactLink',['Contact'],f'[Core.ContactLink_Contact/{PU} = {CU}]')
out+=g('Core.Conflict',['Auditor','Admin'])+g('Core.Conflict',['Inspector','Lead','Legal'],f'[Core.Conflict_User/{PU} = {CU}]')
out+=g('Core.Holiday',['Auditor','Admin'])+g('Core.Settings',['Auditor','Admin'])
HID=" and ".join(f"RecordKind != '{k}'" for k in('Inspection','Sample','CorrectiveAction','ExtensionRequest','Penalty'))
out+=g('Core.AuditLine',['Auditor'])+g('Core.AuditLine',['Admin'],f'[{HID}]')
out+=np('Core.EstablishmentForm',['Lead'])+np('Core.ContactLinkForm',['Admin'])+np('Core.ConflictForm',['Inspector','Lead','Legal','Admin'])+np('Core.HolidayForm',['Admin'])+np('Core.SettingsForm',['Admin','Auditor'])+g('Core.PageFlags',ROLES)
out+="(set-password-policy! 12 'digit 'symbol 'mixed-case)\n(layout-domain-model! 'Core)\n(list 'errors (length (diagnostics 'Core 'error)) (role-matrix 'Core))\n"
if __name__=="__main__": open('scripts/02-roles-core-domain.scm','w').write(out)
# ---- Inspections
o='(import (scheme base) (mendix))\n'
en=[('ENUM_ChecklistState',e('Draft','Active','Retired')),('ENUM_Severity',e('Critical','Major','Minor')),('ENUM_InspectionType',e('Routine',('FollowUp','Follow-up'))),
('ENUM_InspectionState',e('Planned',('InProgress','In progress'),'Submitted','Approved','Closed','Cancelled')),
('ENUM_AnswerValue',e('Compliant',('NonCompliant','Non-compliant'),('NotApplicable','Not applicable'))),
('ENUM_TestType',e('SALMONELLA','LISTERIA','HISTAMINE')),('ENUM_SampleState',e(('NewSample','New'),'Sent','Retry','Failed','Rejected','Completed','Cancelled')),('ENUM_SampleResult',e('PASS','FAIL')),
('ENUM_LabCall',e(('HandIn','Hand in sample'),('Fetch','Fetch results'))),('ENUM_LabOutcome',e('Accepted','Rejected',('TechnicalFailure','Technical failure'),'Processed','Duplicate','Ignored')),
('ENUM_ActionState',e('Open','Overdue','Reported','Verified')),('ENUM_ExtensionState',e('Pending','Granted','Refused','Lapsed')),
('ENUM_PenaltyState',e('Draft','Proposed',('AwaitingSecond','Awaiting second approval'),'Approved','Late','Settled','Cancelled')),
('ENUM_ReasonKind',e(('ReturnInspection','Return inspection'),('CancelInspection','Cancel inspection'),('CancelSample','Cancel sample'),('ReportAction','Report action done'),('RejectAction','Reject action'),('RefuseExtension','Refuse extension'),('WithdrawPenalty','Withdraw penalty'),('ReturnPenalty','Return penalty')))]
I='Inspections.'
ents=[
 ent('ChecklistVersion',[('VersionNo','int0'),('State','E:'+I+'ENUM_ChecklistState'),('LastEditedBy',t200),('ActivatedBy',t200),('ActivatedOn','date')]),
 ent('Question',[('Code','String 20'),('QuestionText',t200),('Severity','E:'+I+'ENUM_Severity'),('Points','int0'),('SortOrder','int0'),('Version','int0')]),
 ent('Inspection',[('Number','String 20'),('InspectionType','E:'+I+'ENUM_InspectionType'),('PlannedDate','date'),('State','E:'+I+'ENUM_InspectionState'),('InspectionDate','date'),('ChecklistScore','Decimal'),('FinalScore','Decimal'),('ScoreText','String 10'),('Rating','E:Core.ENUM_Rating'),('SubmittedAt','date'),('InspectorUserName',t200),('InspectorName',t200),('ApprovedByUserName',t200),('ApprovedByName',t200),('ApprovalDate','date'),('LastReturnReason',L),('CancelReason',L),('VersionNo','Integer')]),
 ent('Answer',[('Code','String 20'),('QuestionText',t200),('Severity','E:'+I+'ENUM_Severity'),('Points','int0'),('SortOrder','int0'),('Value','E:'+I+'ENUM_AnswerValue'),('Remark',L)]),
 ent('Sample',[('Number','String 20'),('ProductName','String 100'),('TestType','E:'+I+'ENUM_TestType'),('TakenAt','date'),('State','E:'+I+'ENUM_SampleState'),('RequestId','String 64'),('LabReference',t200),('Attempts','int0'),('HandedInAt','date'),('Result','E:'+I+'ENUM_SampleResult'),('MeasuredValue','Decimal'),('LimitValue','Decimal'),('Unit',t200),('LastError',L),('CancelReason',L),('LockTick','int0')]),
 ent('LabLogLine',[('Seq','AutoNumber (default "1")'),('At','date'),('Call','E:'+I+'ENUM_LabCall'),('SampleNumber','String 20'),('Attempt','Integer'),('Outcome','E:'+I+'ENUM_LabOutcome'),('HttpStatus','Integer'),('Detail','String unlimited')]),
 ent('LabEvent',[('EventId',t200)]),
 ent('CorrectiveAction',[('Number','String 20'),('Description',L),('Severity','E:'+I+'ENUM_Severity'),('Deadline','date'),('State','E:'+I+'ENUM_ActionState'),('CompletionNote',L),('LastRejectionReason',L)]),
 ent('ExtensionRequest',[('RequestedDeadline','date'),('Reason',L),('State','E:'+I+'ENUM_ExtensionState'),('DecidedByUserName',t200),('DecidedByName',t200),('DecisionReason',L)]),
 ent('Penalty',[('Number','String 20'),('State','E:'+I+'ENUM_PenaltyState'),('BaseAmount','int0'),('SizeFactor','Decimal'),('RepeatSurcharge','bool'),('WorkingDaysOverdue','int0'),('AdjustmentPct','int0'),('AdjustmentReason',L),('Motivation',L),('Amount','int0'),('ProposedByUserName',t200),('ProposedByName',t200),('FirstApproverUserName',t200),('FirstApproverName',t200),('SecondApproverUserName',t200),('SecondApproverName',t200),('FinalApprovalDate','date'),('DueDate','date'),('LateSurcharge','Integer'),('AmountDue','Integer'),('AmountShown','int0'),('LastReturnReason',L),('SettledOn','date')]),
 ent('PlanForm',[('Title',t200),('IsNew','bool'),('PlannedDate','date'),('BasePlannedDate','date'),('BaseInspectorUserName',t200),('EstablishmentLabel','String 230')],1),
 ent('ReasonForm',[('Kind','E:'+I+'ENUM_ReasonKind'),('Title',t200),('Prompt',L),('Reason','String unlimited'),('ForPenalty','bool')],1),
 ent('QuestionForm',[('Title',t200),('Code','String unlimited'),('QuestionText','String unlimited'),('Severity','E:'+I+'ENUM_Severity'),('Points','Integer'),('SortOrder','Integer'),('BaseVersion','int0')],1),
 ent('SampleForm',[('Title',t200),('ProductName','String unlimited'),('TestType','E:'+I+'ENUM_TestType'),('TakenAt','date')],1),
 ent('ExtensionForm',[('RequestedDeadline','date'),('Reason','String unlimited'),('Hint',L)],1),
 ent('InspectionView',[('Title','String 500'),('Subtitle','String 500'),('NextTitle',L),('NextDetail',L),('AnsweredCount','int0'),('QuestionCount','int0'),('ScoreLabel',t200),('ScoreText',t200),('RatingText',t200),('ScoreNote',L)]+[(x,'bool') for x in('CanStart','CanSubmit','CanApprove','CanReturn','CanCancel','CanPlan','CanSample','CanAnswer','CanPenalty','ShowScore','ShowSamples','ShowPenalty','ShowPeople','ShowActions','ShowChecklist','ForContact')],1),
 ent('SampleView',[('NextTitle',L),('NextDetail',L)]+[(x,'bool') for x in('CanHandIn','CanCorrect','CanCancel')]+[('HandInCaption',t200),('Seen',t200)],1),
 ent('ActionView',[('NextTitle',L),('NextDetail',L)]+[(x,'bool') for x in('CanReport','CanVerify','CanAsk','CanDecide','HasRequest','ShowDecider')],1),
 ent('ChecklistView',[('NextTitle',L),('NextDetail',L),('CanEdit','bool'),('CanActivate','bool'),('CanStartDraft','bool')],1),
 ent('LabAnswer',[('HttpStatus','Integer'),('Outcome','E:'+I+'ENUM_LabOutcome'),('LabReference',t200),('Detail','String unlimited'),('LastSequence','Long')],1),
 ent('LabResult',[('Position','int0'),('EventId',L),('RequestId',L),('Result','E:'+I+'ENUM_SampleResult'),('MeasuredValue','Decimal'),('LimitValue','Decimal'),('Unit',L),('IsReadable','bool'),('Detail',L)],1),
 ent('SyncSummary',[('Attempted','int0'),('Sent','int0'),('StillWaiting','int0'),('RejectedCount','int0'),('FailedCount','int0'),('Processed','int0'),('Duplicates','int0'),('Ignored','int0'),('FetchFailed','bool')],1),
]
A=lambda n,p,c:f'({n} {p} {c})'
ass=[A(*x) for x in [('Question_ChecklistVersion',I+'Question',I+'ChecklistVersion'),('Inspection_Establishment',I+'Inspection','Core.Establishment'),('Inspection_Inspector',I+'Inspection','Core.UserProfile'),('Inspection_Approver',I+'Inspection','Core.UserProfile'),('Inspection_ChecklistVersion',I+'Inspection',I+'ChecklistVersion'),('Answer_Inspection',I+'Answer',I+'Inspection'),('Sample_Inspection',I+'Sample',I+'Inspection'),('LabLogLine_Sample',I+'LabLogLine',I+'Sample'),('CorrectiveAction_Inspection',I+'CorrectiveAction',I+'Inspection'),('ExtensionRequest_CorrectiveAction',I+'ExtensionRequest',I+'CorrectiveAction'),('Penalty_Inspection',I+'Penalty',I+'Inspection'),('Penalty_Creator',I+'Penalty','Core.UserProfile'),
('PlanForm_Establishment',I+'PlanForm','Core.Establishment'),('PlanForm_Inspector',I+'PlanForm','Core.UserProfile'),('PlanForm_Inspection',I+'PlanForm',I+'Inspection'),('ReasonForm_Inspection',I+'ReasonForm',I+'Inspection'),('ReasonForm_Sample',I+'ReasonForm',I+'Sample'),('ReasonForm_CorrectiveAction',I+'ReasonForm',I+'CorrectiveAction'),('ReasonForm_ExtensionRequest',I+'ReasonForm',I+'ExtensionRequest'),('ReasonForm_Penalty',I+'ReasonForm',I+'Penalty'),('QuestionForm_ChecklistVersion',I+'QuestionForm',I+'ChecklistVersion'),('QuestionForm_Question',I+'QuestionForm',I+'Question'),('SampleForm_Inspection',I+'SampleForm',I+'Inspection'),('SampleForm_Sample',I+'SampleForm',I+'Sample'),('ExtensionForm_CorrectiveAction',I+'ExtensionForm',I+'CorrectiveAction'),('InspectionView_Inspection',I+'InspectionView',I+'Inspection'),('SampleView_Sample',I+'SampleView',I+'Sample'),('ActionView_CorrectiveAction',I+'ActionView',I+'CorrectiveAction'),('ActionView_ExtensionRequest',I+'ActionView',I+'ExtensionRequest'),('ChecklistView_ChecklistVersion',I+'ChecklistView',I+'ChecklistVersion'),('LabResult_LabAnswer',I+'LabResult',I+'LabAnswer')]]
o+=dom('Inspections',ents,ass,en)
E2='Enforcement.'
o+=dom('Enforcement',[
 ent('PenaltyForm',[('AdjustmentPct','Integer'),('AdjustmentReason','String unlimited'),('Motivation','String unlimited'),('SettledOn','date'),('Title',t200)],1),
 ent('PenaltyView',[('NextTitle',L),('NextDetail',L),('Formula',L),('AmountLabel',t200)]+[(x,'bool') for x in('CanChange','CanPropose','CanCancel','CanWithdraw','CanApprove','CanReturn','CanSettle','ShowPeople','ShowDue')],1),
 ent('DashboardView',[(x,'int0') for x in('NPlanned','NInProgress','NSubmitted','NApproved','NClosed','NCancelled','OverdueActions','RatedA','RatedB','RatedC','RatedD','NotRated','PastDue','WaitingSamples','AmountDue')]+[('AverageScore',t200),('MayFilter','bool'),('Scope',t200)],1),
 ent('DailyRun',[('ProcessingDate','date'),('HasRun','bool')]+[(x,'int0') for x in('OverdueCount','LapsedCount','LateCount','PlannedCount')],1),
 ent('ExportFilter',[('FromDate','date'),('ToDate','date')],1),
 ent('CsvFile',[],gen='System.FileDocument'),
 ent('HomeView',[('Greeting',t200),('Subtitle',t200)]+[(x,'bool') for x in('IsInspector','IsLead','IsLegal','IsAdmin')]+[(x,'int0') for x in('CountA','CountB','CountC','CountD')],1),
],['(PenaltyForm_Penalty Enforcement.PenaltyForm Inspections.Penalty)','(PenaltyView_Penalty Enforcement.PenaltyView Inspections.Penalty)','(DashboardView_District Enforcement.DashboardView Core.District)'],[('ENUM_Placeholder',e('None'))]).replace("\n (enumerations\n  (ENUM_Placeholder None))",'')
o+=idx(I+'Inspection',"'(Number descending)","'State","'PlannedDate","'InspectionDate","'ApprovalDate","'InspectorName")+idx(I+'Question',"'SortOrder")+idx(I+'Answer',"'SortOrder","'Value")+idx(I+'Sample',"'Number","'State","'RequestId")+idx(I+'LabLogLine',"'(Seq descending)")+idx(I+'LabEvent',"'EventId")+idx(I+'CorrectiveAction',"'Number","'State","'Deadline")+idx(I+'ExtensionRequest',"'State")+idx(I+'Penalty',"'(Number descending)","'State","'DueDate","'FinalApprovalDate")+idx(I+'ChecklistVersion',"'(VersionNo descending)","'State")
# access
EST='Inspections.Inspection_Establishment/Core.Establishment'
def rules(prefix):
    """xpath bodies for something that reaches the inspection over prefix ('' = the inspection itself)"""
    E=f'{prefix}{EST}'; nc=f"not({E}/Core.Conflict_Establishment/Core.Conflict[IsActive = true()]/Core.Conflict_User/{PU} = {CU})"
    own=f'{prefix}Inspections.Inspection_Inspector/{PU} = {CU}'; dist=f'{E}/Core.Establishment_District/{DU}'
    ins=prefix[:-1] if prefix else ''
    done=f"({prefix}State = 'Approved' or {prefix}State = 'Closed')"
    link=f'{E}/{CL}'
    return dict(insp=f'[({own}) or ({done} and {dist})][{nc}]',lead=f'[{dist}][{nc}]',legal=f'[{done}][{nc}]',contact=f'[{done}][{link}]')
def full(en,prefix,contact_members=None,contact_extra='',contact=True):
    r=rules(prefix); s=g(en,['Inspector'],r['insp'])+g(en,['Lead'],r['lead'])+g(en,['Legal'],r['legal'])+g(en,['Auditor'])
    if contact:
        s+=(f"(grant! '{en} 'Inspections.Contact 'none '(xpath \"{r['contact']}{contact_extra}\") '(members {' '.join(f'({m} read-only)' for m in contact_members)}))\n")
    return s
pi='Inspections.{}_Inspection/Inspections.Inspection/'
o+=full(I+'Inspection','',['Number','InspectionType','State','InspectionDate','ChecklistScore','FinalScore','ScoreText','Rating','ApprovalDate','PlannedDate','VersionNo','Inspections.Inspection_Establishment'])
o+=full(I+'Answer',pi.format('Answer'),['Code','QuestionText','Severity','Points','SortOrder','Value','Remark','Inspections.Answer_Inspection'],"[Value = 'NonCompliant']")
P1=pi.format('Answer'); own=f'{P1}Inspections.Inspection_Inspector/{PU} = {CU}'
o+=f"(grant! 'Inspections.Answer 'Inspections.Inspector 'none '(xpath \"[{own}][{P1}State = 'InProgress'][{rules(P1)['lead'].split('][',1)[1]}\") '(members (Remark read-write)))\n"
o+=full(I+'Sample',pi.format('Sample'),contact=False)
o+=full(I+'LabLogLine','Inspections.LabLogLine_Sample/Inspections.Sample/Inspections.Sample_Inspection/Inspections.Inspection/',contact=False)
o+="(grant! 'Inspections.LabLogLine 'Inspections.Admin 'read-only '(members (Inspections.LabLogLine_Sample none)))\n"
o+=full(I+'CorrectiveAction',pi.format('CorrectiveAction'),['Number','Description','Severity','Deadline','State','CompletionNote','LastRejectionReason','Inspections.CorrectiveAction_Inspection'])
o+=full(I+'ExtensionRequest','Inspections.ExtensionRequest_CorrectiveAction/Inspections.CorrectiveAction/Inspections.CorrectiveAction_Inspection/Inspections.Inspection/',['RequestedDeadline','Reason','State','DecisionReason','Inspections.ExtensionRequest_CorrectiveAction'])
r=rules(pi.format('Penalty'))
o+=g(I+'Penalty',['Lead'],r['lead'])+g(I+'Penalty',['Legal'],'['+r['legal'].split('][',1)[1])+g(I+'Penalty',['Auditor'])
o+=f"(grant! 'Inspections.Penalty 'Inspections.Contact 'none '(xpath \"[State = 'Approved' or State = 'Late' or State = 'Settled']{r['contact']}\") '(members (Number read-only) (State read-only) (Amount read-only) (DueDate read-only) (LateSurcharge read-only) (AmountDue read-only) (AmountShown read-only) (Inspections.Penalty_Inspection read-only)))\n"
o+=g(I+'ChecklistVersion',['Auditor','Admin'])+g(I+'Question',['Auditor','Admin'])
o+=np(I+'PlanForm',['Lead'])+np(I+'ReasonForm',['Inspector','Lead','Legal','Contact'])+np(I+'QuestionForm',['Admin'])+np(I+'SampleForm',['Inspector'])+np(I+'ExtensionForm',['Contact'])
for n in('InspectionView','ActionView'): o+=g(I+n,['Inspector','Lead','Legal','Contact','Auditor'])
o+=g(I+'SampleView',['Inspector','Lead','Legal','Auditor'])+g(I+'ChecklistView',['Auditor','Admin'])
o+=np(E2+'PenaltyForm',['Legal'])+g(E2+'PenaltyView',['Lead','Legal','Contact','Auditor'])+np(E2+'DashboardView',['Lead','Auditor'])+np(E2+'DailyRun',['Admin'])+np(E2+'ExportFilter',['Lead','Auditor'])+g(E2+'HomeView',['Inspector','Lead','Legal','Admin'])
o+=f"(transform! (locate 'Enforcement.CsvFile (selector Entity (part generalization))) (lambda (r) r))\n(grant! 'Enforcement.CsvFile '(Enforcement.Lead Enforcement.Auditor) 'read-only '(xpath \"[System.owner = {CU}]\"))\n"
o+="(layout-domain-model! 'Inspections)\n(layout-domain-model! 'Enforcement)\n(list 'errors (length (diagnostics 'Inspections 'error)) (length (diagnostics 'Enforcement 'error)))\n"
if __name__=="__main__": open('scripts/03-inspections-domain.scm','w').write(o)
