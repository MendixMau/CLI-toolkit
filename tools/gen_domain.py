#!/usr/bin/env python3
"""Writes scripts/src/01-domain.scm: enumerations, entities, associations, indexes, roles and access rules in one row."""
CU="'[%CurrentUser%]'"
E='Food.Establishment'
def dist(p): return f"{p}Food.Establishment_District/Food.District/Food.UserProfile_District/Food.UserProfile/Food.UserProfile_User={CU}"
def noconf(p): return f"not({p}Food.Conflict_Establishment/Food.Conflict[EndDate=empty]/Food.Conflict_User/Food.UserProfile/Food.UserProfile_User={CU})"
def link(p): return f"{p}Food.ContactLink_Establishment/Food.ContactLink/Food.ContactLink_Contact/Food.UserProfile/Food.UserProfile_User={CU}"
DECIDED="(%sState='Approved' or %sState='Closed')"
def insp(p): # p: path to the inspection ('' on the entity itself)
    e=p+"Food.Inspection_Establishment/Food.Establishment/"; d=DECIDED%(p,p)
    return {'Inspector':f"[{p}Food.Inspection_Inspector/Food.UserProfile/Food.UserProfile_User={CU} or ({d} and {dist(e)})][{noconf(e)}]",
            'TeamLead':f"[{dist(e)}][{noconf(e)}]",'LegalOfficer':f"[{d}][{noconf(e)}]",
            'BusinessContact':f"[{d}][{link(e)}]",'Auditor':''}
ROLES=['Inspector','TeamLead','LegalOfficer','BusinessContact','Auditor','Administrator']
enums='''(Role Inspector (TeamLead "Team lead") (LegalOfficer "Legal officer") (BusinessContact "Business contact") Auditor Administrator)
(EstablishmentKind Restaurant Shop Bakery (InstitutionKitchen "Institution kitchen") Hotel)
(RiskClass High Normal Low) (SizeClass Small Medium Large) (Rating A B C D)
(VersionState Draft Active Retired) (Severity Critical Major Minor)
(InspectionKind Routine (FollowUp "Follow-up"))
(InspectionState Planned (InProgress "In progress") Submitted Approved Closed Cancelled)
(AnswerValue Compliant (NonCompliant "Non-compliant") (NotApplicable "Not applicable"))
(TestKind SALMONELLA LISTERIA HISTAMINE) (LabResult PASS FAIL)
(SampleState (NewSample "New") Sent Retry Failed Rejected Completed Cancelled)
(LabCall (HandIn "Hand in sample") (FetchResults "Fetch results"))
(LabOutcome Accepted Rejected (TechnicalFailure "Technical failure") Processed Duplicate Ignored)
(ActionState Open Overdue Reported Verified) (RequestState Pending Granted Refused Lapsed)
(PenaltyState Draft Proposed (AwaitingSecondApproval "Awaiting second approval") Approved Late Settled Cancelled)
(RecordKind Establishment (ContactLink "Contact link") (Conflict "Conflict of interest") (ChecklistVersion "Checklist version") Inspection Sample
  (CorrectiveAction "Corrective action") (ExtensionRequest "Extension request") Penalty Holiday Settings (DailyProcessing "Daily processing") (CsvExport "CSV export") (DemoData "Demo data"))
(ReasonKind InspectionReturn InspectionCancel SampleCancel ActionReport ActionReject RequestRefuse PenaltyReturn PenaltyWithdraw ConflictEnd)'''
import re
# prefix every enumeration ENUM_
names=re.findall(r'^\((\w+) |\) \((\w+) ',enums,re.M)
EN=['Role','EstablishmentKind','RiskClass','SizeClass','Rating','VersionState','Severity','InspectionKind','InspectionState','AnswerValue','TestKind','LabResult','SampleState','LabCall','LabOutcome','ActionState','RequestState','PenaltyState','RecordKind','ReasonKind']
for n in EN: enums=re.sub(r'(^|\) )\(%s '%n,lambda m:m.group(1)+f'(ENUM_{n} ',enums,count=1,flags=re.M)
for n in EN: assert f'(ENUM_{n} ' in enums,n
def T(t):
    return {'S':'String 200','L':'String 2000','I':'Integer','G':'Long','D':'DateTime (localize #f)','DT':'DateTime','B':'Boolean','N':'Decimal','U':'String unlimited'}.get(t) or f'Enumeration Food.ENUM_{t}'
def attrs(s):
    r=[]
    for a in s.split():
        n,t=a.split(':'); 
        if t.startswith('S') and t[1:].isdigit(): r.append(f'({n} String {t[1:]})'); continue
        r.append(f'({n} {T(t)})')
    return ' '.join(r)
P={ # persistent
'District':'Name:S',
'UserProfile':'UserName:S FullName:S Role:Role',
'Establishment':'Code:S20 Name:S Address:S Kind:EstablishmentKind RiskClass:RiskClass SizeClass:SizeClass CurrentRating:Rating NextDueDate:D Revision:I',
'ContactLink':'LinkedOn:D',
'Conflict':'Reason:L StartDate:D EndDate:D EndReason:S',
'ChecklistVersion':'VersionNumber:I State:VersionState ActivatedOn:D Revision:I',
'ChecklistQuestion':'Code:S QuestionText:S Severity:Severity Points:I SortOrder:I Revision:I',
'Inspection':'Number:S20 Kind:InspectionKind State:InspectionState PlannedDate:D InspectionDate:D ChecklistScore:N FinalScore:N Rating:Rating SubmittedAt:DT ApprovalDate:D LastReturnReason:S CancellationReason:S',
'Answer':'Value:AnswerValue Remark:L',
'Sample':'Number:S20 ProductName:S100 TestKind:TestKind TakenAt:DT State:SampleState RequestId:S64 LabReference:S Attempts:I HandedInAt:DT Result:LabResult MeasuredValue:N LimitValue:N Unit:S LastError:L CancellationReason:S',
'LabLogLine':'LineNumber:AutoNumber LoggedAt:DT CallKind:LabCall SampleNumber:S20 Attempt:I Outcome:LabOutcome HttpStatus:I Detail:L',
'LabEvent':'EventId:S',
'CorrectiveAction':'Number:S20 Description:S Severity:Severity Deadline:D State:ActionState CompletionNote:L LastRejectionReason:S',
'ExtensionRequest':'RequestedDeadline:D Reason:L State:RequestState DecisionReason:S',
'Penalty':'Number:S20 State:PenaltyState BaseAmount:N SizeFactor:N IsRepeat:B WorkingDaysOverdue:I AdjustmentPercentage:I AdjustmentReason:S Motivation:L Amount:N FinalApprovalDate:D DueDate:D LateSurcharge:N AmountDue:N LastReturnReason:S SettledOn:D',
'Holiday':'HolidayDate:D Name:S',
'Setting':'LabBaseUrl:S AutoSync:B RateCritical:I RateMajor:I RateMinor:I SecondApprovalThreshold:I Revision:I',
'RecordLock':'LockKey:S Counter:G Flip:B',
'AuditLine':'LineNumber:AutoNumber LoggedAt:DT UserName:S Kind:RecordKind RecordNumber:S Event:S OldState:S NewState:S Detail:U',
}
N={ # non-persistent forms and panels
'EstablishmentForm':'Name:S Address:S Kind:EstablishmentKind RiskClass:RiskClass SizeClass:SizeClass Revision:I IsNew:B Message:L',
'PlanForm':'PlannedDate:D Mode:S Heading:S Message:L',
'ReasonForm':'Kind:ReasonKind Heading:S Explanation:L FieldLabel:S ButtonText:S Reason:U Message:L',
'SampleForm':'ProductName:S TestKind:TestKind TakenAt:DT Message:L',
'ConflictForm':'Reason:U Message:L',
'ExtensionForm':'RequestedDeadline:D Reason:U Message:L',
'PenaltyForm':'AdjustmentPercentage:S20 AdjustmentReason:U Motivation:U Message:L',
'SettleForm':'SettledOn:D Message:L',
'QuestionForm':'Code:S QuestionText:U Severity:Severity Points:S20 Revision:I IsNew:B Message:L',
'HolidayForm':'HolidayDate:D Name:S Message:L',
'SettingForm':'LabBaseUrl:S AutoSync:B RateCritical:S20 RateMajor:S20 RateMinor:S20 SecondApprovalThreshold:S20 Revision:I Message:L Saved:B',
'ContactLinkForm':'Message:L',
'ProcessingForm':'ProcessingDate:D Message:L HasRun:B OverdueCount:I LapsedCount:I LateCount:I PlannedCount:I',
'ExportForm':'DateFrom:D DateTo:D Message:L',
'SyncResult':'Message:L Failed:B',
'InspectionPanel':'NextStep:S MayPlan:B MayStart:B MaySubmit:B MayDecide:B MayCancel:B MayReschedule:B MayTakeSample:B MayCreatePenalty:B ShowChecklist:B ShowPenalty:B IsAnswering:B Progress:S SamplesText:S AuditorOnly:B',
'AnswerRow':'Code:S QuestionText:S Severity:Severity Points:I Value:AnswerValue Remark:U Message:L MayEdit:B',
'SamplePanel':'NextStep:S MayHandIn:B MayChange:B MayCancel:B MaySync:B',
'ActionPanel':'NextStep:S MayReport:B MayVerify:B MayAskExtension:B MayDecide:B HasRequest:B',
'PenaltyPanel':'NextStep:S MayChange:B MayPropose:B MayCancel:B MayWithdraw:B MayApprove:B MayApproveSecond:B MayReturn:B MaySettle:B RepeatFactor:N DelayFactor:N',
'Dashboard':'Planned:I InProgress:I Submitted:I Approved:I Closed:I Cancelled:I OverdueActions:I AverageScore:S RatedA:I RatedB:I RatedC:I RatedD:I NotRated:I PastDue:I WaitingSamples:I PenaltiesDue:I IsAuditor:B',
'VersionPanel':'NextStep:S MayEdit:B MayActivate:B',
'EstablishmentPanel':'MayChange:B MayPlan:B MayDeclare:B HasConflict:B',
'LabRequest':'requestId:S sampleNumber:S establishmentCode:S productName:S testType:S takenAt:S',
'LabReceipt':'labReference:S','LabErrorAnswer':'Marker:S','LabError':'Code:S ErrorText:U',
'LabResultPage':'LastSequence:G','LabResultRow':'EventId:S Sequence:G RequestId:S LabReference:S SampleNumber:S Result:S MeasuredValue:N LimitValue:N Unit:S CompletedAt:S',
}
A=[('UserProfile_District','UserProfile','District'),('UserProfile_User','UserProfile','System.User'),
('Establishment_District','Establishment','District'),('ContactLink_Contact','ContactLink','UserProfile'),('ContactLink_Establishment','ContactLink','Establishment'),
('Conflict_User','Conflict','UserProfile'),('Conflict_Establishment','Conflict','Establishment'),
('ChecklistVersion_LastEditedBy','ChecklistVersion','UserProfile'),('ChecklistVersion_ActivatedBy','ChecklistVersion','UserProfile'),
('ChecklistQuestion_Version','ChecklistQuestion','ChecklistVersion'),
('Inspection_Establishment','Inspection','Establishment'),('Inspection_Inspector','Inspection','UserProfile'),('Inspection_Version','Inspection','ChecklistVersion'),('Inspection_ApprovedBy','Inspection','UserProfile'),
('Answer_Inspection','Answer','Inspection'),('Answer_Question','Answer','ChecklistQuestion'),
('Sample_Inspection','Sample','Inspection'),('LabLogLine_Sample','LabLogLine','Sample'),
('CorrectiveAction_Inspection','CorrectiveAction','Inspection'),('ExtensionRequest_Action','ExtensionRequest','CorrectiveAction'),('ExtensionRequest_DecidedBy','ExtensionRequest','UserProfile'),
('Penalty_Inspection','Penalty','Inspection'),('Penalty_Creator','Penalty','UserProfile'),('Penalty_FirstApprover','Penalty','UserProfile'),('Penalty_SecondApprover','Penalty','UserProfile'),
('EstablishmentForm_Establishment','EstablishmentForm','Establishment'),
('PlanForm_Establishment','PlanForm','Establishment'),('PlanForm_Inspector','PlanForm','UserProfile'),('PlanForm_Inspection','PlanForm','Inspection'),
('ReasonForm_Inspection','ReasonForm','Inspection'),('ReasonForm_Sample','ReasonForm','Sample'),('ReasonForm_Action','ReasonForm','CorrectiveAction'),('ReasonForm_Request','ReasonForm','ExtensionRequest'),('ReasonForm_Penalty','ReasonForm','Penalty'),('ReasonForm_Conflict','ReasonForm','Conflict'),
('SampleForm_Inspection','SampleForm','Inspection'),('SampleForm_Sample','SampleForm','Sample'),
('ConflictForm_Establishment','ConflictForm','Establishment'),('ExtensionForm_Action','ExtensionForm','CorrectiveAction'),
('PenaltyForm_Penalty','PenaltyForm','Penalty'),('SettleForm_Penalty','SettleForm','Penalty'),
('QuestionForm_Question','QuestionForm','ChecklistQuestion'),('QuestionForm_Version','QuestionForm','ChecklistVersion'),
('ContactLinkForm_Contact','ContactLinkForm','UserProfile'),('ContactLinkForm_Establishment','ContactLinkForm','Establishment'),
('AnswerRow_Answer','AnswerRow','Answer'),('Dashboard_District','Dashboard','District'),
('ExportFile_User','ExportFile','UserProfile'),('LabErrorAnswer_Error','LabErrorAnswer','LabError'),('LabResultRow_Page','LabResultRow','LabResultPage')]
IDX={'UserProfile':['UserName'],'Establishment':['Code','Name','NextDueDate','CurrentRating'],'Inspection':['Number','State','PlannedDate','InspectionDate','ApprovalDate'],'Sample':['Number','State','RequestId'],'LabEvent':['EventId'],
'CorrectiveAction':['Number','State','Deadline'],'Penalty':['Number','State','DueDate'],'Holiday':['HolidayDate'],'AuditLine':['LineNumber','Kind','RecordNumber','UserName'],'LabLogLine':['LineNumber'],'RecordLock':['LockKey'],'Conflict':['EndDate'],'ChecklistQuestion':['SortOrder'],'ExtensionRequest':['State']}
def q(n): return n if '.' in n else 'Food.'+n
o=["(create-module! 'Food)",';; Row 01: domain model, roles and entity access. Written by tools/gen_domain.py; change that file, not this one.']
for r,d in zip(ROLES,['Carries out inspections in one district','Runs one district','Proposes and approves penalties','Outside user, sees the own establishments','Reads everything, changes nothing','Checklists, holidays, settings, links, processing']):
    o.append(f'(add-module-role! \'Food.{r} "{d}.")')
def attr2(s): return attrs(s.replace('LineNumber:AutoNumber','@')).replace('x','x') if '@' not in s else ''
def ent(n,s,per):
    parts=[]
    for a in s.split():
        if a.endswith(':AutoNumber'): parts.append(f'({a.split(":")[0]} AutoNumber)')
        else: parts.append(attrs(a))
    return f'({n} (attributes {" ".join(parts)}){"" if per else " (persistable #f)"})'
o.append("(add-domain! '(domain Food (entities\n  "+'\n  '.join(ent(n,s,True) for n,s in P.items())+'\n  '+'\n  '.join(ent(n,s,False) for n,s in N.items())+'\n  (ExportFile (attributes) (generalization System.FileDocument)))\n (associations\n  '+'\n  '.join(f'({n} {q(a)} {q(b)})' for n,a,b in A)+')\n (enumerations '+enums+')))')
def grant(e,r,x='',members=None,mode="'read-only"):
    xp=f" '(xpath \"{x}\")" if x else ''
    if members is None: o.append(f"(grant! 'Food.{e} 'Food.{r} {mode}{xp})")
    else: o.append(f"(grant! 'Food.{e} 'Food.{r} 'none '(members {' '.join('(%s read-only)'%m for m in members)}){xp})")
ALL=ROLES; STAFF=[r for r in ROLES if r!='BusinessContact']
for r in ALL: grant('District',r)
for r in STAFF: grant('UserProfile',r)
grant('UserProfile','BusinessContact',f"[Food.UserProfile_User={CU}]",['UserName','FullName','Role'])
grant('Establishment','Inspector','['+dist('')+']'); grant('Establishment','TeamLead','['+dist('')+']')
for r in ('LegalOfficer','Auditor','Administrator'): grant('Establishment',r)
grant('Establishment','BusinessContact','['+link('')+']',['Code','Name','Address','Kind','RiskClass','SizeClass','CurrentRating','NextDueDate','Establishment_District'])
e='Food.ContactLink_Establishment/Food.Establishment/'
for r in ('Inspector','TeamLead'): grant('ContactLink',r,'['+dist(e)+']')
for r in ('LegalOfficer','Auditor','Administrator'): grant('ContactLink',r)
grant('ContactLink','BusinessContact',f"[Food.ContactLink_Contact/Food.UserProfile/Food.UserProfile_User={CU}]")
for r in ('Inspector','TeamLead','LegalOfficer'): grant('Conflict',r,f"[Food.Conflict_User/Food.UserProfile/Food.UserProfile_User={CU}]")
for r in ('Auditor','Administrator'): grant('Conflict',r)
for ent_ in ('ChecklistVersion','ChecklistQuestion'):
    for r in ALL: grant(ent_,r) if r!='BusinessContact' else None
grant('ChecklistQuestion','BusinessContact',"[Food.Answer_Question/Food.Answer[Value='NonCompliant']/Food.Answer_Inspection/Food.Inspection/"+link("Food.Inspection_Establishment/Food.Establishment/")+"]",['Code','QuestionText','Severity'])
for ent_,p in (('Inspection',''),('Answer','Food.Answer_Inspection/Food.Inspection/'),('Sample','Food.Sample_Inspection/Food.Inspection/'),('CorrectiveAction','Food.CorrectiveAction_Inspection/Food.Inspection/'),('ExtensionRequest','Food.ExtensionRequest_Action/Food.CorrectiveAction/Food.CorrectiveAction_Inspection/Food.Inspection/')):
    for r,x in insp(p).items():
        if r=='BusinessContact':
            if ent_=='Sample': continue
            m={'Inspection':['Number','Kind','State','InspectionDate','ChecklistScore','FinalScore','Rating','Inspection_Establishment'],'Answer':['Value','Remark','Answer_Inspection','Answer_Question'],
               'CorrectiveAction':['Number','Description','Severity','Deadline','State','CompletionNote','LastRejectionReason','CorrectiveAction_Inspection'],'ExtensionRequest':['RequestedDeadline','Reason','State','DecisionReason','ExtensionRequest_Action']}[ent_]
            if ent_=='Answer': x="[Value='NonCompliant']"+x
            grant(ent_,r,x,m)
        else: grant(ent_,r,x)
p='Food.LabLogLine_Sample/Food.Sample/Food.Sample_Inspection/Food.Inspection/'
for r,x in insp(p).items():
    if r!='BusinessContact': grant('LabLogLine',r,x)
grant('LabLogLine','Administrator','',['LineNumber','LoggedAt','CallKind','SampleNumber','Attempt','Outcome','HttpStatus','Detail'])
pe='Food.Penalty_Inspection/Food.Inspection/Food.Inspection_Establishment/Food.Establishment/'
grant('Penalty','TeamLead',f'[{dist(pe)}][{noconf(pe)}]'); grant('Penalty','LegalOfficer',f'[{noconf(pe)}]'); grant('Penalty','Auditor')
grant('Penalty','BusinessContact',f"[State='Approved' or State='Late' or State='Settled'][{link(pe)}]",['Number','State','Amount','DueDate','LateSurcharge','AmountDue','Penalty_Inspection'])
for r in ('Auditor','Administrator','TeamLead','Inspector','LegalOfficer','BusinessContact'): grant('Holiday',r)
for r in ('Auditor','Administrator'): grant('Setting',r)
grant('AuditLine','Auditor'); grant('AuditLine','Administrator',"[Kind != 'Inspection' and Kind != 'Sample' and Kind != 'CorrectiveAction' and Kind != 'ExtensionRequest' and Kind != 'Penalty']")
W={'EstablishmentForm':['TeamLead'],'PlanForm':['TeamLead'],'ReasonForm':ROLES[:4]+['Administrator'],'SampleForm':['Inspector'],'ConflictForm':ROLES[:3],'ExtensionForm':['BusinessContact'],'PenaltyForm':['LegalOfficer'],'SettleForm':['LegalOfficer'],
'QuestionForm':['Administrator'],'HolidayForm':['Administrator'],'SettingForm':['Administrator'],'ContactLinkForm':['Administrator'],'ProcessingForm':['Administrator'],'ExportForm':['TeamLead','Auditor'],'AnswerRow':['Inspector'],'Dashboard':['TeamLead','Auditor']}
RO_FIELDS={'Kind','Heading','Explanation','FieldLabel','ButtonText','Message','Mode','Revision','IsNew','Saved','HasRun','OverdueCount','LapsedCount','LateCount','PlannedCount','MayEdit'}
AS={}
for n,a,b in A: AS.setdefault(a,[]).append(n)
CHOICE={'PlanForm_Establishment','PlanForm_Inspector','ConflictForm_Establishment','ContactLinkForm_Contact','ContactLinkForm_Establishment','Dashboard_District'}
for n,s in N.items():
    if n.startswith('Lab'): continue
    fields=[a.split(':')[0] for a in s.split()]
    writers=W.get(n,[])
    readers=[r for r in ROLES if r not in writers] if n in('InspectionPanel','AnswerRow','SamplePanel','ActionPanel','PenaltyPanel','VersionPanel','EstablishmentPanel','SyncResult') else []
    for r in writers:
        mem=[]
        for f in fields:
            w = f not in RO_FIELDS
            if n=='EstablishmentForm' and f=='Kind': w=True
            if n=='AnswerRow' and f!='Remark': w=False
            if n=='Dashboard': w=False
            mem.append(f'({f} {"read-write" if w else "read-only"})')
        for a in AS.get(n,[]): mem.append(f'({a} {"read-write" if a in CHOICE else "read-only"})')
        o.append(f"(grant! 'Food.{n} 'Food.{r} 'none{" 'create" if n=='Dashboard' else ""} '(members {' '.join(mem)}))")
    for r in readers: o.append(f"(grant! 'Food.{n} 'Food.{r} 'read-only)")
for r in ('TeamLead','Auditor'): o.append(f"(grant! 'Food.ExportFile 'Food.{r} 'read-only '(xpath \"[Food.ExportFile_User/Food.UserProfile/Food.UserProfile_User={CU}]\"))")
for en,l in IDX.items():
    for a in l: o.append(f"(add-index! 'Food.{en} '{a})")
for n in ('Answer_Inspection','Sample_Inspection','CorrectiveAction_Inspection'): pass
o.append("(layout-domain-model! 'Food)")
for r in ROLES: o.append(f"(add-user-role! '{r if r!='Administrator' else 'FoodAdministrator'} '(System.User Atlas_Core.User Food.{r}))")
o.append("(diagnostics 'Food 'error)")
open('scripts/src/01-domain.scm','w').write('\n'.join(o)+'\n')
