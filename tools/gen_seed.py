#!/usr/bin/env python3
"""Writes scripts/src/03-demo-data.scm from the tables of sources/README.md."""
def t(n): return f"addDaysUTC($Today, {n})" if n else "$Today"
o=[''';; Row 03: demo data and app start. Written by tools/gen_seed.py; change that file, not this one.
(deftext TODAY "trimToDaysUTC([%CurrentDateTime%])")''']
def flow(name,params,body,ret='Void'): o.append(f'(flow Food.{name} "Demo data" (params {params}) {ret} (roles)\n{body})')
flow('SEED_User','(UserName String) (FullName String) (Role (enum Food.ENUM_Role)) (UserRoleName String) (DistrictName String) (Password String)','''  (retrieve UserRole (from System.UserRole) (where "[Name = $UserRoleName]") (first))
  (retrieve Zone (from System.TimeZone) (where "[Code = 'Etc/UTC']") (first))
  (retrieve District (from Food.District) (where "[Name = $DistrictName]") (first))
  (create User System.User (set System.User.Name "$UserName") (set System.User.Password "$Password") (set System.User.Blocked "false") (set System.User.WebServiceUser "false") (set System.UserRoles "$UserRole") (set System.User_TimeZone "$Zone") (commit))
  (create Profile Food.UserProfile (set UserName "$UserName") (set FullName "$FullName") (set Role "$Role") (set Food.UserProfile_District "$District") (set Food.UserProfile_User "$User") (commit))
  (create Lock Food.RecordLock (set LockKey "'inspector-' + $UserName") (set Counter "0") (set Flip "false") (commit))''')
flow('SEED_Establishment','(Code String) (Name String) (Address String) (DistrictName String) (Kind (enum Food.ENUM_EstablishmentKind)) (RiskClass (enum Food.ENUM_RiskClass)) (SizeClass (enum Food.ENUM_SizeClass)) (Rating (enum Food.ENUM_Rating)) (NextDueDate DateTime)','''  (retrieve District (from Food.District) (where "[Name = $DistrictName]") (first))
  (create Establishment Food.Establishment (set Code "$Code") (set Name "$Name") (set Address "$Address") (set Food.Establishment_District "$District") (set Kind "$Kind") (set RiskClass "$RiskClass") (set SizeClass "$SizeClass") (set CurrentRating "$Rating") (set NextDueDate "$NextDueDate") (set Revision "1") (commit))
  (create Lock Food.RecordLock (set LockKey "$Code") (set Counter "0") (set Flip "false") (commit))''')
flow('SEED_ContactLink','(UserName String) (Code String)','''  (retrieve Contact (from Food.UserProfile) (where "[UserName = $UserName]") (first))
  (retrieve Establishment (from Food.Establishment) (where "[Code = $Code]") (first))
  (create Link Food.ContactLink (set LinkedOn "#TODAY#") (set Food.ContactLink_Contact "$Contact") (set Food.ContactLink_Establishment "$Establishment") (commit))''')
flow('SEED_Question','(VersionNumber Integer) (Code String) (QuestionText String) (Severity (enum Food.ENUM_Severity)) (Points Integer) (SortOrder Integer)','''  (retrieve Version (from Food.ChecklistVersion) (where "[VersionNumber = $VersionNumber]") (first))
  (if "$Version != empty" (then (create Question Food.ChecklistQuestion (set Code "$Code") (set QuestionText "$QuestionText") (set Severity "$Severity") (set Points "$Points") (set SortOrder "$SortOrder") (set Revision "1") (set Food.ChecklistQuestion_Version "$Version") (commit))))''')
flow('SEED_Inspection','(Number String) (Code String) (Kind (enum Food.ENUM_InspectionKind)) (VersionNumber Integer) (State (enum Food.ENUM_InspectionState)) (InspectorName String) (PlannedDate DateTime) (InspectionDate DateTime) (NonCompliant String) (Score Decimal) (Rating (enum Food.ENUM_Rating)) (ApproverName String) (ApprovalDate DateTime)','''  (retrieve Establishment (from Food.Establishment) (where "[Code = $Code]") (first))
  (retrieve Inspector (from Food.UserProfile) (where "[UserName = $InspectorName]") (first))
  (retrieve Approver (from Food.UserProfile) (where "[UserName = $ApproverName]") (first))
  (retrieve Version (from Food.ChecklistVersion) (where "[VersionNumber = $VersionNumber]") (first))
  (create Inspection Food.Inspection (set Number "$Number") (set Kind "$Kind") (set State "$State") (set PlannedDate "$PlannedDate") (set InspectionDate "$InspectionDate") (set ChecklistScore "$Score") (set FinalScore "$Score") (set Rating "$Rating") (set ApprovalDate "$ApprovalDate")
    (set Food.Inspection_Establishment "$Establishment") (set Food.Inspection_Inspector "$Inspector") (set Food.Inspection_Version "$Version") (set Food.Inspection_ApprovedBy "$Approver") (commit))
  (if "$Version = empty" (then (return)))
  (retrieve Questions (from Food.ChecklistQuestion) (where "[Food.ChecklistQuestion_Version = $Version]"))
  (create-list Answers Food.Answer)
  (loop Question (in Questions)
    (create Answer Food.Answer (set Food.Answer_Inspection "$Inspection") (set Food.Answer_Question "$Question")
      (set Value "if $Score = empty then empty else if contains($NonCompliant, $Question/Code) then Food.ENUM_AnswerValue.NonCompliant else Food.ENUM_AnswerValue.Compliant")
      (set Remark "if $Score != empty and contains($NonCompliant, $Question/Code) then 'Seen during the visit' else empty"))
    (change-list Answers add "$Answer"))
  (commit Answers)''')
flow('SEED_Action','(Number String) (InspectionNumber String) (QuestionCode String) (Deadline DateTime) (State (enum Food.ENUM_ActionState)) (Note String)','''  (retrieve Inspection (from Food.Inspection) (where "[Number = $InspectionNumber]") (first))
  (retrieve Question (from Food.ChecklistQuestion) (where "[Code = $QuestionCode and Food.Answer_Question/Food.Answer/Food.Answer_Inspection = $Inspection]") (first))
  (create Action Food.CorrectiveAction (set Number "$Number") (set Description "$Question/QuestionText") (set Severity "$Question/Severity") (set Deadline "$Deadline") (set State "$State") (set CompletionNote "$Note") (set Food.CorrectiveAction_Inspection "$Inspection") (commit))''')
flow('SEED_Penalty','(Number String) (InspectionNumber String) (State (enum Food.ENUM_PenaltyState)) (Amount Decimal) (Base Decimal) (Factor Decimal) (DaysOverdue Integer) (FirstApproverName String) (SecondApproverName String) (FinalApprovalDate DateTime) (DueDate DateTime) (SettledOn DateTime) (AmountDue Decimal)','''  (retrieve Inspection (from Food.Inspection) (where "[Number = $InspectionNumber]") (first))
  (retrieve Creator (from Food.UserProfile) (where "[UserName = 'legal.fenna']") (first))
  (retrieve First (from Food.UserProfile) (where "[UserName = $FirstApproverName]") (first))
  (retrieve Second (from Food.UserProfile) (where "[UserName = $SecondApproverName]") (first))
  (create Penalty Food.Penalty (set Number "$Number") (set State "$State") (set BaseAmount "$Base") (set SizeFactor "$Factor") (set IsRepeat "false") (set WorkingDaysOverdue "$DaysOverdue") (set AdjustmentPercentage "0") (set Motivation "'Actions were not carried out in time'") (set Amount "$Amount")
    (set FinalApprovalDate "$FinalApprovalDate") (set DueDate "$DueDate") (set SettledOn "$SettledOn") (set AmountDue "$AmountDue") (set Food.Penalty_Inspection "$Inspection") (set Food.Penalty_Creator "$Creator") (set Food.Penalty_FirstApprover "$First") (set Food.Penalty_SecondApprover "$Second") (commit))''')
flow('SEED_Conflict','(UserName String) (Code String) (Reason String) (StartDate DateTime)','''  (retrieve User (from Food.UserProfile) (where "[UserName = $UserName]") (first))
  (retrieve Establishment (from Food.Establishment) (where "[Code = $Code]") (first))
  (create Conflict Food.Conflict (set Reason "$Reason") (set StartDate "$StartDate") (set Food.Conflict_User "$User") (set Food.Conflict_Establishment "$Establishment") (commit))''')
def call(f,**k): return f'  (call Food.{f} '+' '.join(f'({a} "{v}")' for a,v in k.items())+')'
S=lambda x:"'"+x+"'"
b=[]
for d in ('North','South'): b.append(f'  (create District{d} Food.District (set Name "\'{d}\'") (commit))')
U='''inspector.ravi|Ravi Castellan|Inspector|North
inspector.elke|Elke Brandvold|Inspector|North
inspector.tomas|Tomas Iriarte|Inspector|South
inspector.yuna|Yuna Hale|Inspector|South
lead.amara|Amara Quist|TeamLead|North
lead.bjorn|Bjorn Selwyn|TeamLead|North
lead.celia|Celia Marchetti|TeamLead|South
lead.dario|Dario Penhale|TeamLead|South
legal.fenna|Fenna Oduya|LegalOfficer|
legal.hugo|Hugo Lanthier|LegalOfficer|
contact.oliver|Oliver Strand|BusinessContact|
contact.petra|Petra Yilmaz|BusinessContact|
contact.quinn|Quinn Abara|BusinessContact|
auditor.selma|Selma Roth|Auditor|
auditor.viktor|Viktor Lund|Auditor|
admin.wanda|Wanda Teague|Administrator|
admin.zeno|Zeno Falk|Administrator|'''
for l in U.split('\n'):
    u,f,r,d=l.split('|'); b.append(call('SEED_User',UserName=S(u),FullName=S(f),Role='Food.ENUM_Role.'+r,UserRoleName=S('FoodAdministrator' if r=='Administrator' else r),DistrictName=S(d),Password='$Password'))
b.append('''  (create ThisYear Food.Holiday (set HolidayDate "parseDateTimeUTC(formatDateTimeUTC($Today, 'yyyy') + '-07-15', 'yyyy-MM-dd')") (set Name "'Harrowmere Day'") (commit))
  (create NextYear Food.Holiday (set HolidayDate "addYearsUTC($ThisYear/HolidayDate, 1)") (set Name "'Harrowmere Day'") (commit))
  (create Setting Food.Setting (set LabBaseUrl "'http://localhost:9090'") (set AutoSync "false") (set RateCritical "400") (set RateMajor "150") (set RateMinor "45") (set SecondApprovalThreshold "1000") (set Revision "1") (commit))''')
R='Food.ENUM_Rating.'
for c,n,a,d,k,rk,sz,rt,due in [('E-001','Golden Ladle Bistro','1 Market Row, Harrowmere','North','Restaurant','High','Small','',-5),('E-002','Harbour Fish Market','12 Quay Street, Harrowmere','North','Shop','High','Medium','D',20),('E-003','Mill Lane Bakery','3 Mill Lane, Harrowmere','North','Bakery','Low','Small','A',240),('E-004','Sunny Days Nursery Kitchen','8 Orchard Road, Harrowmere','South','InstitutionKitchen','High','Medium','',2),('E-005','Station Kiosk','Platform 1, Harrowmere Station','South','Shop','Low','Small','B',60),('E-006','Grand Regent Hotel','40 Regent Square, Harrowmere','South','Hotel','High','Large','D',-30),('E-007','Corner Deli','27 North Gate, Harrowmere','North','Shop','Normal','Small','',10)]:
    b.append(call('SEED_Establishment',Code=S(c),Name=S(n),Address=S(a),DistrictName=S(d),Kind='Food.ENUM_EstablishmentKind.'+k,RiskClass='Food.ENUM_RiskClass.'+rk,SizeClass='Food.ENUM_SizeClass.'+sz,Rating=R+rt if rt else 'empty',NextDueDate=t(due)))
for u,c in [('contact.oliver','E-001'),('contact.oliver','E-004'),('contact.petra','E-002'),('contact.petra','E-003'),('contact.petra','E-006')]: b.append(call('SEED_ContactLink',UserName=S(u),Code=S(c)))
b.append('''  (retrieve Wanda (from Food.UserProfile) (where "[UserName = 'admin.wanda']") (first))
  (retrieve Zeno (from Food.UserProfile) (where "[UserName = 'admin.zeno']") (first))
  (create Version1 Food.ChecklistVersion (set VersionNumber "1") (set State "Food.ENUM_VersionState.Retired") (set Revision "1") (commit))
  (create Version2 Food.ChecklistVersion (set VersionNumber "2") (set State "Food.ENUM_VersionState.Active") (set Revision "1") (set Food.ChecklistVersion_ActivatedBy "$Zeno") (commit))
  (create Version3 Food.ChecklistVersion (set VersionNumber "3") (set State "Food.ENUM_VersionState.Draft") (set Revision "1") (set Food.ChecklistVersion_LastEditedBy "$Wanda") (commit))''')
for i,l in enumerate('''Chilled food is kept at a safe temperature|Critical|20
Raw and cooked food are kept apart|Critical|20
Hand-washing places have soap and towels|Major|10
Work surfaces are clean|Major|10
Pest control is recorded|Major|10
Products carry date labels|Minor|5
Staff training is recorded|Minor|5
Waste bins are closed|Minor|3
The allergen list is available|Major|10'''.split('\n'),1):
    x,s,p=l.split('|')
    for v,m in ((1,6),(2,8),(3,9)):
        if i<=m: b.append(call('SEED_Question',VersionNumber=v,Code=S(f'Q{i}'),QuestionText=S(x),Severity='Food.ENUM_Severity.'+s,Points=p,SortOrder=i))
b.append('''  (call Food.SUB_WorkingDay_Is (Day "$Today") (result TodayIsWorkingDay))
  (call Food.SUB_WorkingDay_Subtract (Day "$Today") (Days "1") (result DayBefore))
  (create-variable W0 DateTime "if $TodayIsWorkingDay then $Today else $DayBefore")''')
for n in (1,2,4,30): b.append(f'  (call Food.SUB_WorkingDay_Subtract (Day "$W0") (Days "{n}") (result WMinus{n}))')
for n in (2,3,4,5): b.append(f'  (call Food.SUB_WorkingDay_Add (Day "$W0") (Days "{n}") (result WPlus{n}))')
def I(no,e,kind,ver,st,who,pl,ins,nc,sc,rt,ap,apd): b.append(call('SEED_Inspection',Number=S(no),Code=S(e),Kind='Food.ENUM_InspectionKind.'+kind,VersionNumber=ver,State='Food.ENUM_InspectionState.'+st,InspectorName=S(who),PlannedDate=pl,InspectionDate=ins,NonCompliant=S(nc),Score=sc,Rating=R+rt if rt else 'empty',ApproverName=S(ap),ApprovalDate=apd))
RA,EL,TO='inspector.ravi','inspector.elke','inspector.tomas'
for no,e,ver,st,who,d,nc,sc,rt,ap,apd in [('I-0001','E-002',1,'Closed',RA,-400,'Q1','73.3','C','lead.amara',-395),('I-0002','E-003',1,'Closed',EL,-300,'none','100','A','lead.amara',-298),('I-0003','E-003',2,'Closed',EL,-120,'none','100','A','lead.amara',-118),('I-0004','E-002',2,'Approved',RA,-20,'Q1 Q3 Q4 Q6','45.8','D','lead.amara',-18)]:
    I(no,e,'Routine',ver,st,who,t(d),t(d),nc,sc,rt,ap,t(apd))
I('I-0005','E-002','FollowUp',0,'Planned','','$WPlus3','empty','none','empty','','','empty')
I('I-0006','E-001','Routine',0,'Planned',RA,'$W0','empty','none','empty','','','empty')
I('I-0007','E-004','Routine',2,'Submitted',TO,t(-1),t(-1),'Q5','88.0','B','','empty')
I('I-0008','E-006','FollowUp',2,'InProgress',TO,t(-7),t(-7),'none','empty','','','empty')
I('I-0009','E-005','Routine',2,'Approved',TO,t(-30),t(-30),'Q5 Q7','81.9','B','lead.celia',t(-28))
I('I-0010','E-006','Routine',2,'Approved',TO,t(-60),t(-60),'Q1 Q2 Q3','39.8','D','lead.celia',t(-58))
b.append('''  (retrieve Inspection7 (from Food.Inspection) (where "[Number = 'I-0007']") (first))
  (retrieve Inspection8 (from Food.Inspection) (where "[Number = 'I-0008']") (first))
  (create Sample1 Food.Sample (set Number "'S-0001'") (set ProductName "'Rice pudding'") (set TestKind "Food.ENUM_TestKind.SALMONELLA") (set TakenAt "addHours($Today, -14)") (set State "Food.ENUM_SampleState.Completed") (set RequestId "'demo-request-S-0001'") (set LabReference "'LAB-DEMO-1'") (set Attempts "1") (set HandedInAt "addDaysUTC($Today, -1)")
    (set Result "Food.ENUM_LabResult.PASS") (set MeasuredValue "0.0") (set LimitValue "0.0") (set Unit "'cfu/25g'") (set Food.Sample_Inspection "$Inspection7") (commit))
  (create Sample2 Food.Sample (set Number "'S-0002'") (set ProductName "'Smoked salmon'") (set TestKind "Food.ENUM_TestKind.LISTERIA") (set TakenAt "addHours($Today, -157)") (set State "Food.ENUM_SampleState.Sent") (set RequestId "'demo-request-S-0002'") (set LabReference "'LAB-00001'") (set Attempts "1") (set HandedInAt "addDaysUTC($Today, -7)") (set Food.Sample_Inspection "$Inspection8") (commit))''')
for no,ins,qc,d,st,nt in [('A-0001','I-0001','Q1',t(-390),'Verified',''),('A-0002','I-0004','Q1','$WMinus4','Overdue',''),('A-0003','I-0004','Q3','$WMinus1','Open',''),('A-0004','I-0004','Q4','$WPlus2','Reported','Surfaces replaced'),('A-0005','I-0004','Q6','$WPlus5','Open',''),('A-0006','I-0009','Q5','$WMinus2','Overdue',''),('A-0007','I-0009','Q7','$WMinus2','Overdue',''),('A-0008','I-0010','Q1','$WMinus30','Overdue',''),('A-0009','I-0010','Q2','$WMinus30','Overdue',''),('A-0010','I-0010','Q3','$WMinus30','Overdue','')]:
    b.append(call('SEED_Action',Number=S(no),InspectionNumber=S(ins),QuestionCode=S(qc),Deadline=d,State='Food.ENUM_ActionState.'+st,Note=S(nt) if nt else 'empty'))
b.append('''  (retrieve Action3 (from Food.CorrectiveAction) (where "[Number = 'A-0003']") (first))
  (create Request Food.ExtensionRequest (set RequestedDeadline "$WPlus4") (set Reason "'Supplier delivers late'") (set State "Food.ENUM_RequestState.Pending") (set Food.ExtensionRequest_Action "$Action3") (commit))''')
P=lambda **k: b.append(call('SEED_Penalty',**k))
P(Number=S('P-0001'),InspectionNumber=S('I-0001'),State='Food.ENUM_PenaltyState.Settled',Amount=600,Base=400,Factor='1.5',DaysOverdue=0,FirstApproverName=S('legal.hugo'),SecondApproverName=S(''),FinalApprovalDate=t(-380),DueDate=t(-350),SettledOn=t(-360),AmountDue=600)
P(Number=S('P-0002'),InspectionNumber=S('I-0009'),State='Food.ENUM_PenaltyState.Proposed',Amount=203,Base=195,Factor='1.0',DaysOverdue=2,FirstApproverName=S(''),SecondApproverName=S(''),FinalApprovalDate='empty',DueDate='empty',SettledOn='empty',AmountDue='empty')
P(Number=S('P-0003'),InspectionNumber=S('I-0010'),State='Food.ENUM_PenaltyState.Approved',Amount=2437,Base=950,Factor='2.25',DaysOverdue=7,FirstApproverName=S('legal.hugo'),SecondApproverName=S('lead.dario'),FinalApprovalDate=t(-31),DueDate=t(-1),SettledOn='empty',AmountDue=2437)
for u,e,r,d in [(EL,'E-001','Partner works there',-60),('lead.bjorn','E-003','Owner is a relative',-90),('legal.hugo','E-006','Former employer',-10)]: b.append(call('SEED_Conflict',UserName=S(u),Code=S(e),Reason=S(r),StartDate=t(d)))
for k,v in [('number-E',7),('number-I',10),('number-S',2),('number-A',10),('number-P',3),('lab-sequence',0),('batch',0),('checklist',0),('settings',0)]:
    b.append(f'  (create Lock{k.replace("-","").title()} Food.RecordLock (set LockKey "\'{k}\'") (set Counter "{v}") (set Flip "false") (commit))')
b.append('''  (call Food.SUB_Audit (Kind "Food.ENUM_RecordKind.DemoData") (RecordNumber "''") (Event "'Demo data loaded'") (OldState "''") (NewState "''") (Detail "''"))''')
flow('SEED_All','(Password String)','  (create-variable Today DateTime "#TODAY#")\n'+'\n'.join(b))
flow('ASU_Start','','''  (retrieve Districts (from Food.District))
  (aggregate DistrictCount Count Districts)
  (if "$DistrictCount > 0" (then (log info "'Food'" "Existing data found, no demo data loaded.") (return "true")))
  (java-action Food.ReadDemoPassword (result Password) (catch (log error "'Food'" "Reading DEMO_PW failed: {1}" "$latestError/Message") (return "false")))
  (if "$Password = empty or $Password = ''" (then (log error "'Food'" "DEMO_PW is not set: no demo data and no users.") (return "false")))
  (call Food.SEED_All (Password "$Password"))
  (log info "'Food'" "Demo data loaded.")
  (return "true")''','Boolean')
o.append("(set-setting! 'afterStartupMicroflow 'Food.ASU_Start)\n(diagnostics 'Food 'error)")
open('scripts/src/03-demo-data.scm','w').write('\n'.join(o)+'\n')
