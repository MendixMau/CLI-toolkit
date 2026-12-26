"""Generates architecture/build-plan.md, the per-BRD ledgers and the page map from the BRDs. Edit the tables here."""
import json,glob,re,os,collections
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(R)
B={json.load(open(f))['id'][:4]:json.load(open(f)) for f in sorted(glob.glob('analysis/knowledge-base/brd/*.brd.json'))}
OUT=lambda p:open(p,'w')
S='mendixcli-idioms, mendixcli-app-rules, security-is-not-a-later-script'
SP=S+', ui-preflight-pages, design-spacing'
# id, kind, step, produces, depends, skills, claims
# claims: BRD -> dict(uc=[...], br=[...], inv=[...], mf=[...], ent=[...], pg=[...], enum=bool, integ=bool)
P=[]  # phases
def ph(title,rows): P.append((title,rows))
def r(id,kind,step,prod,dep,sk='none',**c): return dict(id=id,kind=kind,step=step,prod=prod,dep=dep,sk=sk,c=c)
MOD=dict(F001='Core',F002='Establishments',F003='Checklists',F004='Inspections',F005='Inspections',F006='Laboratory',F007='Inspections',F008='Penalties',F009='Oversight')
ph('Phase 1: frame and Core',[
 r(1,'BRIEF','Check architecture/modules/Core/module-brief.md exists and covers rows 02 to 08; create or extend it','module brief','','module-brief'),
 r(2,'BUILD','scripts/1-core/00-scaffold.scm','AppShell layout and theme, six user roles, module roles of all seven modules, production security, sign-in page, empty navigation','1',S+', ui-kit'),
 r(3,'BUILD','scripts/1-core/10-core-domain.scm, 11-core-shared.scm','Core entities with grants; lock, numbering, audit line and working-day flows','2',S,F001=dict(ent='*',enum='*',mf=['SUB_Audit_Write','SUB_NextNumber','SUB_TakeLock','SUB_WorkingDays_Add','SUB_WorkingDay_MoveTo'],br=['BR-01','BR-02','BR-48','BR-50','BR-51','BR-52'],inv=['INV-02'],pg=['Home'])),
 r(4,'BUILD','UC-22: scripts/1-core/20-settings.scm','Core.Administration, Holiday_New, Settings_Edit and their save flows, grants','3',SP,F001=dict(uc=['UC-22'],mf=['ACT_Holiday_Save','ACT_Holiday_Remove','ACT_Settings_Save'],inv=['INV-01'],pg=['Administration','Holiday_New','Settings_Edit'])),
 r(5,'BUILD','UC-24: scripts/1-core/21-audit.scm','Core.AuditTrail with filters, grants','3',SP,F001=dict(uc=['UC-24'],br=['BR-49'],pg=['AuditTrail'])),
 r(6,'PROVE','Skeleton: one journey, its broken control, one look, docs/skeleton-proof.md','7 of 7 skeleton steps proven','5','walking-skeleton, testing-shape'),
])
ph('Phase 2: the other domains and the demo data',[
 r(7,'BRIEF','Check the module briefs of Establishments, Checklists, Inspections, Laboratory, Penalties and Oversight exist and cover their domain rows; create them','six module briefs','6','module-brief'),
 r(8,'BUILD','scripts/2-domain/10-establishments-domain.scm','Establishment, ContactLink, Conflict with read grants and indexes','7',S,F002=dict(ent='*',enum='*',br=['BR-03'])),
 r(9,'BUILD','scripts/2-domain/11-checklists-domain.scm','ChecklistVersion, Question with read grants','7',S,F003=dict(ent='*',enum='*')),
 r(10,'BUILD','scripts/2-domain/12-inspections-domain.scm','Inspection, Answer, CorrectiveAction, ExtensionRequest with read grants and indexes','8, 9',S,F004=dict(ent='*',enum='*'),F005=dict(ent='*',enum='*'),F007=dict(ent='*',enum='*')),
 r(11,'BUILD','scripts/2-domain/13-laboratory-domain.scm','Sample, LabLogLine, LabEvent, LabState with read grants','10',S,F006=dict(ent='*',enum='*')),
 r(12,'BUILD','scripts/2-domain/14-penalties-domain.scm','Penalty with read grants','10',S,F008=dict(ent='*',enum='*')),
 r(13,'BUILD','scripts/2-domain/15-oversight-domain.scm, 16-demo-data.scm','CsvExport; start-up flow that loads the demo data of SPEC section 10 once, behind Oversight.DemoMode','11, 12',S,F009=dict(ent='*',enum='*')),
 r(14,'PROVE','(entity-view) and (access-view) of every entity; the app starts on an empty database and counts the demo rows','every demo record of SPEC section 10 present, 17 users','13','testing-shape'),
 r(15,'HARNESS','bin/mendix-gate.sh build Core, then LOOK per module-review.md','no FAULT; 5 of 5 pages reviewed','14','module-review, journey-proof, must-haves'),
])
ph('Phase 3: Establishments',[
 r(16,'BRIEF','Check architecture/modules/Establishments/module-brief.md covers rows 17 to 20; extend it','module brief','15','module-brief'),
 r(17,'BUILD','UC-02: scripts/3-establishments/20-establishments.scm','Establishment_Overview, Establishment_Detail, Establishment_Edit, ACT_Establishment_Save, grants','16',SP,F002=dict(uc=['UC-02'],br=['BR-05'],mf=['ACT_Establishment_Save'],pg=['Establishment_Overview','Establishment_Detail','Establishment_Edit'])),
 r(18,'BUILD','UC-03: scripts/3-establishments/21-contacts.scm','ContactLink_New, link and remove flows, grants','17',SP,F002=dict(uc=['UC-03'],br=['BR-04'],inv=['INV-04'],mf=['ACT_ContactLink_Save','ACT_ContactLink_Remove'],pg=['ContactLink_New'])),
 r(19,'BUILD','UC-06 + UC-07: scripts/3-establishments/22-conflicts.scm','Conflict_Overview, Conflict_New, Conflict_End, save and end flows, SUB_Conflict_Has, grants','17',SP,F002=dict(uc=['UC-06','UC-07'],br=['BR-06','BR-07','BR-08','BR-09'],inv=['INV-03','INV-05'],mf=['ACT_Conflict_Save','ACT_Conflict_End','SUB_Conflict_Has'],pg=['Conflict_Overview','Conflict_New','Conflict_End'])),
 r(20,'HARNESS','bin/mendix-gate.sh build Establishments, then LOOK per module-review.md','no FAULT; 7 of 7 pages reviewed','17, 18, 19','module-review, journey-proof, must-haves'),
])
ph('Phase 4: Checklists',[
 r(21,'BRIEF','Check architecture/modules/Checklists/module-brief.md covers row 22; extend it','module brief','15','module-brief'),
 r(22,'BUILD','UC-21: scripts/4-checklists/20-versions.scm','Checklist_Overview, Checklist_Detail, Question_Edit, start, save, remove and activate flows, grants','21',SP,F003=dict(uc=['UC-21'],br='*',inv='*',mf='*',pg='*')),
 r(23,'HARNESS','bin/mendix-gate.sh build Checklists, then LOOK per module-review.md','no FAULT; 3 of 3 pages reviewed','22','module-review, journey-proof, must-haves'),
])
ph('Phase 5: Inspections',[
 r(24,'BRIEF','Check architecture/modules/Inspections/module-brief.md covers rows 25 to 34; extend it','module brief','20','module-brief'),
 r(25,'BUILD','UC-04: scripts/5-inspections/20-plan.scm','Inspection_Overview, Inspection_Plan, ACT_Inspection_Plan, inspector and date checks, grants','24',SP,F004=dict(uc=['UC-04'],br=['BR-10','BR-11','BR-12'],inv='*',mf=['ACT_Inspection_Plan','SUB_Inspector_Check','SUB_PlannedDate_Check'],pg=['Inspection_Overview','Inspection_Plan'])),
 r(26,'BUILD','UC-05: scripts/5-inspections/21-replan.scm','Inspection_Assign, Inspection_Reschedule, Inspection_Reason, their flows, grants','25',SP,F004=dict(uc=['UC-05'],br=['BR-14'],mf=['ACT_Inspection_Assign','ACT_Inspection_Reschedule','ACT_Inspection_Cancel'],pg=['Inspection_Assign','Inspection_Reschedule','Inspection_Reason'])),
 r(27,'BUILD','UC-08: scripts/5-inspections/22-answer.scm','Inspection_Detail with the checklist, start and answer flows, rights object, grants','26',SP,F005=dict(uc=['UC-08'],br=['BR-13','BR-15','BR-16'],mf=['ACT_Inspection_Start','ACT_Answer_Save','SUB_Inspection_Rights'],pg='*')),
 r(28,'BUILD','UC-11: scripts/5-inspections/23-submit.scm','ACT_Inspection_Submit, SUB_Inspection_Score, grants','27',S,F005=dict(uc=['UC-11'],br=['BR-17','BR-18','BR-20'],mf=['ACT_Inspection_Submit','SUB_Inspection_Score'])),
 r(29,'BUILD','UC-12: scripts/5-inspections/24-approve.scm','approve and return flows, corrective actions, next due date, SUB_Inspection_CloseIfDone, grants','28',S,F005=dict(uc=['UC-12'],br=['BR-21','BR-22','BR-23','BR-24'],inv='*',mf=['ACT_Inspection_Return','ACT_Inspection_Approve','SUB_Inspection_CloseIfDone'])),
 r(30,'BUILD','UC-13: scripts/5-inspections/30-contact.scm','MyEstablishments, MyInspection, Action_Overview, grants','29',SP,F007=dict(uc=['UC-13'],pg=['MyEstablishments','MyInspection','Action_Overview'])),
 r(31,'BUILD','UC-14 + UC-15: scripts/5-inspections/31-report-verify.scm','Action_Detail, Action_Report, Action_Reason, report, verify and reject flows, SUB_Action_Rights, grants','30',SP,F007=dict(uc=['UC-14','UC-15'],br=['BR-26'],inv=['INV-16'],mf=['ACT_Action_Report','ACT_Action_Verify','ACT_Action_Reject','SUB_Action_Rights'],pg=['Action_Detail','Action_Report','Action_Reason'])),
 r(32,'BUILD','UC-16 + UC-17: scripts/5-inspections/32-extension.scm','Extension_New, request, grant and refuse flows, grants','31',SP,F007=dict(uc=['UC-16','UC-17'],br=['BR-25'],inv=['INV-15'],mf=['ACT_Extension_Request','ACT_Extension_Grant','ACT_Extension_Refuse'],pg=['Extension_New'])),
 r(33,'PROVE','Data proof: the score examples of SPEC 6.4 through the app (100.0 A, 79.6 C, 75.9 C, 92.6 A)','four of four examples equal','32','testing-shape'),
 r(34,'HARNESS','bin/mendix-gate.sh build Inspections, then LOOK per module-review.md','no FAULT; 13 of 13 pages reviewed','33','module-review, journey-proof, must-haves'),
])
ph('Phase 6: Laboratory',[
 r(35,'BRIEF','Check architecture/modules/Laboratory/module-brief.md covers rows 36 to 38; extend it','module brief','29','module-brief'),
 r(36,'BUILD','UC-09: scripts/6-laboratory/20-samples.scm, 21-lab-client.scm','Sample_Edit, Sample_Detail, Sample_Cancel, save, hand-in and cancel flows, the LabLink client, grants','35',SP+', mendixcli-gotchas',F006=dict(uc=['UC-09'],br=['BR-27','BR-28','BR-29','BR-34'],inv=['INV-12','INV-13'],mf=['ACT_Sample_Save','ACT_Sample_HandIn','ACT_Sample_Cancel'],pg=['Sample_Detail','Sample_Edit','Sample_Cancel'],integ='*')),
 r(37,'BUILD','UC-10: scripts/6-laboratory/22-synchronise.scm','LabLog_Overview, synchronise and result flows, scheduled event, grants','36',SP,F006=dict(uc=['UC-10'],br=['BR-30','BR-31','BR-32','BR-33'],inv=['INV-14'],mf=['ACT_Lab_Synchronise','SUB_Lab_Synchronise','SUB_Lab_ProcessResult','SCE_Lab_AutoSync'],pg=['LabLog_Overview'])),
 r(38,'HARNESS','bin/mendix-gate.sh build Laboratory, then LOOK per module-review.md; journeys run against sources/mock','no FAULT; 4 of 4 pages reviewed','37','module-review, journey-proof, must-haves'),
])
ph('Phase 7: Penalties',[
 r(39,'BRIEF','Check architecture/modules/Penalties/module-brief.md covers rows 40 to 43; extend it','module brief','29','module-brief'),
 r(40,'BUILD','UC-18: scripts/7-penalties/20-penalty.scm','Penalty_Overview, Penalty_Detail, Penalty_Edit, create, save, propose, withdraw and cancel flows, calculation, grants','39',SP,F008=dict(uc=['UC-18'],br=['BR-35','BR-36'],inv=['INV-17','INV-18'],mf=['ACT_Penalty_Create','ACT_Penalty_Save','ACT_Penalty_Propose','ACT_Penalty_Withdraw','ACT_Penalty_Cancel','SUB_Penalty_Calculate','SUB_Penalty_Rights'],pg=['Penalty_Overview','Penalty_Detail','Penalty_Edit'])),
 r(41,'BUILD','UC-19: scripts/7-penalties/21-approve.scm','Penalty_Reason, first and second approval, return, grants','40',SP,F008=dict(uc=['UC-19'],br=['BR-37','BR-38'],inv=['INV-19'],mf=['ACT_Penalty_FirstApprove','ACT_Penalty_SecondApprove','ACT_Penalty_Return'],pg=['Penalty_Reason'])),
 r(42,'BUILD','UC-20: scripts/7-penalties/22-settle.scm','Penalty_Settle, ACT_Penalty_Settle, grants','41',SP,F008=dict(uc=['UC-20'],br=['BR-39'],mf=['ACT_Penalty_Settle'],pg=['Penalty_Settle'])),
 r(43,'HARNESS','bin/mendix-gate.sh build Penalties, then LOOK per module-review.md','no FAULT; 5 of 5 pages reviewed','42','module-review, journey-proof, must-haves'),
])
ph('Phase 8: Oversight and the role homes',[
 r(44,'BRIEF','Check architecture/modules/Oversight/module-brief.md covers rows 45 to 49; extend it','module brief','38, 43','module-brief'),
 r(45,'BUILD','UC-23: scripts/8-oversight/20-daily.scm','DailyRun, SUB_DailyRun, ACT_DailyRun, scheduled event at 02:00 UTC, grants','44',SP,F009=dict(uc=['UC-23'],br=['BR-40','BR-41','BR-42','BR-43','BR-44'],inv='*',mf=['ACT_DailyRun','SUB_DailyRun','SCE_DailyRun'],pg=['DailyRun'])),
 r(46,'BUILD','UC-01: scripts/8-oversight/21-dashboard.scm, 23-homes.scm','Dashboard, DS_Dashboard, the parts of Core.Home per role, final navigation, grants','44',SP,F009=dict(uc=['UC-01'],br=['BR-45'],mf=['DS_Dashboard'],pg=['Dashboard'])),
 r(47,'BUILD','UC-25: scripts/8-oversight/22-export.scm','Export, ACT_Export, CSV writer, grants','44',SP,F009=dict(uc=['UC-25'],br=['BR-46','BR-47'],mf=['ACT_Export'],pg=['Export'])),
 r(48,'RUN','Start on an empty database; as each of the six roles open the home page and every menu item','every list shown has its demo rows or its empty text','45, 46, 47','journey-proof'),
 r(49,'HARNESS','bin/mendix-gate.sh build Oversight, then LOOK per module-review.md','no FAULT; 3 of 3 pages reviewed','48','module-review, journey-proof, must-haves'),
])
ph('Phase 9: release',[
 r(50,'BRIEF','Check every module brief still matches the built module; note differences','briefs current','20, 23, 34, 38, 43, 49','module-brief'),
 r(51,'BUILD','run/start.sh, run/stop.sh, RUN.md','the run contract of sources/README.md: start with demo data, keep data, stop','50','mendixcli-gotchas'),
 r(52,'RUN','Copy app/, bin/, run/, RUN.md and sources/ to an empty folder and start, restart with kept data and stop from there','READY, 17 users sign in, data kept after the restart','51','journey-proof'),
 r(53,'HARNESS','node bin/journeys-run.js --module all, with the unhappy paths and races of TEST-PLAN.md','every planned test green on the release package','52','unhappy-path-testing, testing-shape'),
 r(54,'HARNESS','build-judge.md, The pre-judge gate','its line in STAGE6-CLOSE.md, N of N each','53','build-judge'),
 r(55,'RUN','gate-check.sh . 5','0 PENDING obligations, or a waiver with its reason','54','none'),
])
GUARD={ # never / only / once / final criteria: what stops the breach on the server
('F001','UC-22',2):'Core.ACT_Settings_Save refuses the value',
('F002','UC-02',1):'none, wording',
('F002','UC-03',0):'entity access on Establishment runs through ContactLink',
('F002','UC-06',0):'Establishments.ACT_Conflict_Save checks the district of the user',
('F002','UC-07',0):'Establishments.ACT_Conflict_End may be executed by Administrator alone',
('F002','UC-07',2):'entity access on Conflict',
('F003','UC-21',1):'Checklists.ACT_Question_Save and ACT_Question_Remove re-read the version state after the lock',
('F004','UC-04',2):'Inspections.SUB_Inspector_Check in the plan and assign flows',
('F004','UC-05',2):'Inspections.ACT_Inspection_Cancel re-reads the state after the lock',
('F005','UC-08',0):'Inspections.ACT_Inspection_Start checks inspector and date',
('F005','UC-08',3):'no write access on Answer; Inspections.ACT_Answer_Save checks state and inspector',
('F005','UC-11',2):'none, wording',('F005','UC-11',4):'none, wording',('F005','UC-12',4):'none, wording',
('F006','UC-09',4):'Laboratory.ACT_Sample_Save and ACT_Sample_HandIn re-read the state after the lock',
('F006','UC-10',0):'Laboratory.SUB_Lab_Synchronise counts attempts on the sample under the lock',
('F006','UC-10',6):'entity access on LabLogLine',
('F007','UC-13',0):'attribute access of the contact role on Penalty, Inspection and CorrectiveAction',
('F007','UC-14',0):'Inspections.ACT_Action_Report checks link, state and note',
('F007','UC-15',0):'Inspections.ACT_Action_Verify and ACT_Action_Reject check the user',
('F007','UC-16',0):'Inspections.ACT_Extension_Request counts earlier requests under the lock',
('F008','UC-18',0):'Penalties.ACT_Penalty_Create counts open penalties under the lock',
('F008','UC-18',2):'Penalties.SUB_Penalty_Calculate caps both',
('F008','UC-18',3):'Penalties.SUB_Penalty_Rights, re-checked in each flow',
('F008','UC-18',5):'Penalties.SUB_Penalty_Calculate runs in the Draft flows alone',
('F008','UC-19',2):'Penalties.ACT_Penalty_FirstApprove and ACT_Penalty_SecondApprove re-read the state after the lock',
('F008','UC-20',0):'Penalties.ACT_Penalty_Settle checks the date',
('F008','UC-20',2):'entity access on Penalty',
('F009','UC-23',2):'Oversight.SUB_DailyRun selects state Approved, which the change to Late leaves',
('F009','UC-25',3):'the export reads with entity access; execute grant for Team lead and Auditor',
}
def leaves(x):
    if isinstance(x,dict): return sum(leaves(v) for v in x.values())
    if isinstance(x,list): return sum(leaves(v) for v in x)
    return 1
def pick(b,key,sel,namek):
    L=b[key]; idx=range(len(L)) if sel=='*' else [next(i for i,x in enumerate(L) if x[namek]==s) for s in sel]
    return idx
claimed=collections.defaultdict(set)
def claims(row):
    out=[]
    for f,c in row['c'].items():
        b=B[f]
        for key,k,nk in (('useCases','uc','id'),('businessRules','br','id'),('businessInvariants','inv','id'),('domainEntities','ent','name'),('enumerations','enum','name'),('microflows','mf','name'),('pages','pg','name'),('integrations','integ','name')):
            if k not in c: continue
            for i in pick(b,key,c[k],nk):
                assert (key,i) not in claimed[f],(f,key,i,row['id']); claimed[f].add((key,i))
                out.append(f'{f}/{key}/{i}/* ({leaves(b[key][i])})')
                if key=='useCases':
                    u=b[key][i]
                    for j in range(len(u['acceptanceCriteria'])):
                        g=GUARD.get((f,u['id'],j)); out.append(f'{f}/useCases/{i}/acceptanceCriteria/{j}'+(f' (guard: {g})' if g else ''))
                    for j in range(len(u['postconditions'])): out.append(f'{f}/useCases/{i}/postconditions/{j}')
    return out
ALLR=[x for _,rs in P for x in rs]
CL={x['id']:claims(x) for x in ALLR}
for f,b in B.items():
    for key in ('useCases','businessRules','businessInvariants','domainEntities','enumerations','microflows','pages','integrations'):
        for i in range(len(b[key])): assert (key,i) in claimed[f],('UNCLAIMED',f,key,i,b[key][i].get('name',b[key][i].get('id')))
nb=sum(x['kind']=='BUILD' for x in ALLR)
# ------------------------------------------------------------------ access tables
RO='Inspector TeamLead LegalOfficer BusinessContact Auditor Administrator'.split()
I,L_,G,C,A,D=RO
ACC={
'Core':[('District','entity',RO,'read *'),('Profile','entity',RO,'read FullName, RoleName; Business contact: own row only'),('Holiday','entity',[D],'read *'),('AppSettings','entity',[D],'read *'),
 ('AuditLine','entity',[A,D],'read *; Administrator without the kinds Inspection, Sample, CorrectiveAction, ExtensionRequest, Penalty'),('NumberSeries','entity',[],'none'),('WriteLock','entity',[],'none'),('HolidayForm','entity',[D],'create, read *, write *'),('SettingsForm','entity',[D],'read *, write *'),
 ('Home','page',RO,'view'),('Administration','page',[D],'view'),('Holiday_New','page',[D],'view'),('Settings_Edit','page',[D],'view'),('AuditTrail','page',[A,D],'view'),
 ('ACT_Holiday_Save','microflow',[D],'execute'),('ACT_Holiday_Remove','microflow',[D],'execute'),('ACT_Settings_Save','microflow',[D],'execute'),('SUB_* (shared flows)','microflow',[],'none, called by other flows')],
'Establishments':[('Establishment','entity',RO,'read *; Inspector and Team lead: own district; Business contact: linked ones, without NextDueDate'),('ContactLink','entity',[L_,A,D],'read *; Team lead: own district'),('Conflict','entity',[I,L_,G,A,D],'read *; Inspector, Team lead, Legal officer: own'),
 ('EstablishmentForm','entity',[L_],'read *, write *'),('ContactLinkForm','entity',[D],'read *, write *'),('ConflictForm','entity',[I,L_,G,D],'read *, write *'),
 ('Establishment_Overview','page',[I,L_,G,A,D],'view'),('Establishment_Detail','page',[I,L_,G,A,D],'view'),('Establishment_Edit','page',[L_],'view'),('ContactLink_New','page',[D],'view'),('Conflict_Overview','page',[I,L_,G,A,D],'view'),('Conflict_New','page',[I,L_,G],'view'),('Conflict_End','page',[D],'view'),
 ('ACT_Establishment_Save','microflow',[L_],'execute'),('ACT_ContactLink_Save','microflow',[D],'execute'),('ACT_ContactLink_Remove','microflow',[D],'execute'),('ACT_Conflict_Save','microflow',[I,L_,G],'execute'),('ACT_Conflict_End','microflow',[D],'execute'),('SUB_Conflict_Has','microflow',[],'none')],
'Checklists':[('ChecklistVersion','entity',[A,D],'read *'),('Question','entity',[A,D],'read *'),('QuestionForm','entity',[D],'read *, write *'),('Checklist_Overview','page',[A,D],'view'),('Checklist_Detail','page',[A,D],'view'),('Question_Edit','page',[D],'view'),
 ('ACT_Draft_Start','microflow',[D],'execute'),('ACT_Question_Save','microflow',[D],'execute'),('ACT_Question_Remove','microflow',[D],'execute'),('ACT_Version_Activate','microflow',[D],'execute')],
'Inspections':[('Inspection','entity',[I,L_,G,C,A],'read *; Inspector and Team lead: own district; nobody with an active conflict; Business contact: linked, Approved or Closed, without people and reasons'),('Answer','entity',[I,L_,G,C,A],'read *; as the inspection; Business contact: Non-compliant answers of finished inspections'),('CorrectiveAction','entity',[I,L_,G,C,A],'read *; as the inspection'),('ExtensionRequest','entity',[I,L_,G,C,A],'read *; as the action'),
 ('PlanForm','entity',[L_],'read *, write *'),('ReasonForm','entity',[L_],'read *, write *'),('ActionForm','entity',[I,L_,C],'read *, write *'),('InspectionRights','entity',[I,L_,G,A],'read *'),('ActionRights','entity',[I,L_,G,C,A],'read *'),
 ('Inspection_Overview','page',[I,L_,G,A],'view'),('Inspection_Detail','page',[I,L_,G,A],'view'),('Inspection_Plan','page',[L_],'view'),('Inspection_Assign','page',[L_],'view'),('Inspection_Reschedule','page',[L_],'view'),('Inspection_Reason','page',[L_],'view'),
 ('MyEstablishments','page',[C],'view'),('MyInspection','page',[C],'view'),('Action_Overview','page',[I,L_,G,C,A],'view'),('Action_Detail','page',[I,L_,G,C,A],'view'),('Action_Report','page',[C],'view'),('Action_Reason','page',[I,L_],'view'),('Extension_New','page',[C],'view'),
 ('ACT_Inspection_Plan','microflow',[L_],'execute'),('ACT_Inspection_Assign','microflow',[L_],'execute'),('ACT_Inspection_Reschedule','microflow',[L_],'execute'),('ACT_Inspection_Cancel','microflow',[L_],'execute'),('ACT_Inspection_Return','microflow',[L_],'execute'),('ACT_Inspection_Approve','microflow',[L_],'execute'),
 ('ACT_Inspection_Start','microflow',[I],'execute'),('ACT_Answer_Save','microflow',[I],'execute'),('ACT_Inspection_Submit','microflow',[I],'execute'),('SUB_Inspection_Rights','microflow',[I,L_,G,A],'execute (data source)'),('SUB_Action_Rights','microflow',[I,L_,G,C,A],'execute (data source)'),
 ('ACT_Action_Report','microflow',[C],'execute'),('ACT_Extension_Request','microflow',[C],'execute'),('ACT_Action_Verify','microflow',[I,L_],'execute'),('ACT_Action_Reject','microflow',[I,L_],'execute'),('ACT_Extension_Grant','microflow',[L_],'execute'),('ACT_Extension_Refuse','microflow',[L_],'execute')],
'Laboratory':[('Sample','entity',[I,L_,G,A],'read *; as the inspection'),('LabLogLine','entity',[I,L_,G,A,D],'read *; Auditor and Administrator all, the others through the sample'),('LabEvent','entity',[],'none'),('LabState','entity',[],'none'),('SampleForm','entity',[I,L_],'read *, write *'),
 ('Sample_Detail','page',[I,L_,G,A],'view'),('Sample_Edit','page',[I],'view'),('Sample_Cancel','page',[I,L_],'view'),('LabLog_Overview','page',[A,D],'view'),
 ('ACT_Sample_Save','microflow',[I],'execute'),('ACT_Sample_HandIn','microflow',[I,L_],'execute'),('ACT_Sample_Cancel','microflow',[I,L_],'execute'),('ACT_Lab_Synchronise','microflow',[D],'execute')],
'Penalties':[('Penalty','entity',[L_,G,C,A],'read *; Team lead: own district; nobody with an active conflict; Business contact: six fields of Approved, Late and Settled'),('PenaltyForm','entity',[L_,G],'read *, write *'),
 ('Penalty_Overview','page',[L_,G,A],'view'),('Penalty_Detail','page',[L_,G,A],'view'),('Penalty_Edit','page',[G],'view'),('Penalty_Reason','page',[L_,G],'view'),('Penalty_Settle','page',[G],'view')]+[(m,'microflow',[G],'execute') for m in 'ACT_Penalty_Create ACT_Penalty_Save ACT_Penalty_Propose ACT_Penalty_Withdraw ACT_Penalty_Cancel ACT_Penalty_FirstApprove ACT_Penalty_Settle'.split()]+[('ACT_Penalty_SecondApprove','microflow',[L_],'execute'),('ACT_Penalty_Return','microflow',[L_,G],'execute'),('SUB_Penalty_Rights','microflow',[L_,G,A],'execute (data source)')],
'Oversight':[('CsvExport','entity',[L_,A],'read own file'),('DashboardData','entity',[L_,A],'read *'),('ExportForm','entity',[L_,A],'read *, write *'),('DailyRunForm','entity',[D],'read *, write *'),('Dashboard','page',[L_,A],'view'),('Export','page',[L_,A],'view'),('DailyRun','page',[D],'view'),
 ('DS_Dashboard','microflow',[L_,A],'execute (data source)'),('ACT_Export','microflow',[L_,A],'execute'),('ACT_DailyRun','microflow',[D],'execute')],
}
SHAPE={'Core':('UI + Data','settings and audit are read back on the page'),'Establishments':('UI + Data','access is proven per role over the client API too'),'Checklists':('UI + Data','two sessions activate at once'),'Inspections':('UI + Data + Unit','score, rounding and working-day rules have worked examples'),'Laboratory':('UI + Data + Trace','the mock service lists the calls it received'),'Penalties':('UI + Data + Unit','amounts have worked examples'),'Oversight':('UI + Data','the daily run is repeated; the CSV is read back')}
im=open('design/interaction-model.md').read()
nav={}
for l in im.splitlines():
    c=[x.strip() for x in l.strip('|').split('|')]
    if len(c)==6 and re.match(r'(%s)\.'%'|'.join(ACC),c[0]): nav[c[0]]=(c[1],c[4])
wf={os.path.basename(f)[:-5] for f in glob.glob('design/wireframes/*.html')}
def slug(p):
    n=p.split('.')[1]; s=re.sub(r'(?<=[a-z])(?=[A-Z])','-',n).replace('_','-').lower(); return s
o=[]
w=o.append
w('# Build plan\n')
w('Generated by `analysis/plan_src.py` from the nine BRDs; edit the tables there and run it again, then the toolkit\'s `bin/plan-render.sh`.\n')
ucs=sum(len(b['useCases']) for b in B.values())
w(f'**Scope.** 7 modules, {sum(len(b["domainEntities"]) for b in B.values())} stored entities, {sum(len(b["microflows"]) for b in B.values())} named microflows, {sum(len(b["pages"]) for b in B.values())} pages, {ucs} use cases, one external service. Everything in SPEC.md, nothing deferred.\n')
w(f'**Granularity.** One row per use case plus foundation rows: {nb} BUILD rows / {ucs} use cases = {nb/ucs:.2f} (bound 0.5 to 1.5). Scripts inside a row are split per layer.\n')
w('## Pending decisions\n\nNone open. The 12 open points of the sources (Q-01 to Q-12) are answered `ASSUMED` in the BRDs and listed in RUN.md.\n')
w('## Marketplace modules\n\nNone to import (fit-gap.md: every candidate needs a personal access token or adds nothing). Atlas_Core and the Web widgets of the blank app stay.\n')
w('## Module order and test shape\n\n| # | Module | Depends on | Test shape | Reason |\n|---|---|---|---|---|')
dep={'Core':'none','Establishments':'Core','Checklists':'Core','Inspections':'Core, Establishments, Checklists','Laboratory':'Inspections (and the reverse at closing time)','Penalties':'Inspections, Establishments','Oversight':'all'}
for i,(m,(s,why)) in enumerate(SHAPE.items(),1): w(f'| {i} | {m} | {dep[m]} | {s} | {why} |')
w('''
## Architecture questions, answered

| Question | Answer | Rows |
|---|---|---|
| Who may write? | No role has write access on a stored entity. Pages fill a form object; one microflow per action checks role, district, conflict, state and revision, then writes | 03, 08 to 12 and every UC row |
| How are two people at the same moment handled? | Each changing flow first commits the one Core.WriteLock row, then reads the record again and checks it | 03 |
| Where do numbers come from? | Core.SUB_NextNumber under the same lock | 03 |
| Real or stubbed service? | Real LabLink calls to the address in the settings; the supplied mock answers in tests | 36, 37 |
''')
w('## Steps\n\nState is kept by the build. `bin/x` in a Step is the project\'s copy, `gate-check.sh` is the toolkit\'s.\n')
for t,rs in P:
    w(f'### {t}\n\n| # | Kind | Step | Produces / Proves | Depends on | Skills | State |\n|---|---|---|---|---|---|---|')
    ST=json.load(open('architecture/plan_state.json')) if os.path.exists('architecture/plan_state.json') else {}
    for x in rs:
        w(f"| {x['id']:02d} | {x['kind']} | {x['step']} | {x['prod']} | {', '.join('%02d'%int(d) for d in x['dep'].split(',') if d.strip()) or 'none'} | {x['sk']} | {ST.get(str(x['id']),'not built')} |")
    w('')
    for x in rs:
        if CL[x['id']]:
            w(f"{x['id']:02d} · {x['step'].split(':')[0]}\nclaims:"); o.extend('  '+c for c in CL[x['id']]); w('')
w('## Role-to-access table\n\nModule roles carry the same six names in every module; one user role maps to one module role per module. No role may create, change or delete a stored entity.\n')
nm=dict(zip(RO,['Inspector','Team lead','Legal officer','Business contact','Auditor','Administrator']))
for m,rows in ACC.items():
    w(f'### {m}\n\n| Element | Type | Module role(s) | Access level |\n|---|---|---|---|')
    for e,t,rr,a in rows: w(f"| `{m}.{e}` | {t} | {', '.join(f'`{m}.{q}`' for q in rr) or 'none'} | {a} |")
    w('')
w('''**Roll-up.** Each user role reaches its home page and every menu page of `design/interaction-model.md`; row 48 proves it in the running app.

## Demo users and roles

17 users of SPEC section 10, created by the demo-data flow with the password in the environment variable `DEMO_PW` (never written down).

| Target role | Maps to source role | Happy-path user |
|---|---|---|
| Inspector | Inspector | inspector.ravi, inspector.elke (North), inspector.tomas (South) |
| TeamLead | Team lead | lead.amara, lead.bjorn (North), lead.celia (South) |
| LegalOfficer | Legal officer | legal.fenna, legal.hugo |
| BusinessContact | Business contact | contact.oliver |
| Auditor | Auditor | auditor.selma |
| Administrator | Administrator | admin.wanda (settings; never used for another role's journey) |

## Navigation and prototype routes

| Page | Module | Wire point | Prototype route |
|---|---|---|---|''')
pm=[]
for f,b in B.items():
    for p in b['pages']:
        q=p['module']+'.'+p['name']; h,n=nav[q]; s=slug(q)
        cand=[x for x in wf if x==s or x==slug(q).replace('-overview','-overview')]
        assert cand,(q,s,sorted(wf)); w(f"| `{q}` | {p['module']} | {('menu: '+n[5:]) if n.startswith('yes') else 'opened from: '+h} | `#/{cand[0]}` |"); pm.append((p['name'],cand[0]))
w('''
## Decisions and where they land

| Decision (stage) | Built in |
|---|---|
| Entry mode, build type, interview mode (P) | process; row 55 |
| Whole application, no slice (0) | rows 01 to 55 |
| State tables become guarded microflows (2) | rows 26 to 32, 36, 37, 40 to 42 |
| Seven modules and AppShell; associations across modules (3) | rows 02, 08 to 13 |
| Six roles, one per user (3) | row 02 |
| No workflow module, no agent (3) | nothing to build, by decision |
| Data volume: indexes, 20 rows a page (3) | rows 08 to 12 and every list page |
| LabLink contract, 5 s limit (3) | rows 36, 37 |
| Sidebar layout, closed at phone width (3) | row 02 |
| One home page with a part per role (3) | rows 03, 46 |
| Responsive web, no native, no offline (3) | row 02 |
| Design direction, text name, no style gallery (3) | row 02 |
''')
OUT('architecture/build-plan.md').write('\n'.join(o))
OUT('design/wireframes/PAGE-MAP.tsv').write(''.join(f'{a}\t../prototype.html#/{b}\n' for a,b in pm))
# ledgers (Table 2)
for f,b in B.items():
    d=f'architecture/modules/{MOD[f]}/coverage-ledger'; os.makedirs(d,exist_ok=True); p=f'{d}/{f}.md'
    t2=[]
    for k,why in (('id','identifier'),('title','heading'),('modules','names the module; built through its rows'),('actors','role names; built as user roles in row 02')):
        n=leaves(b[k]); t2.append((f'/{k}' if not isinstance(b[k],(list,dict)) else f'/{k}/* ({n})','provenance',why))
    for i,q in enumerate(b['openQuestions']): t2.append((f'/openQuestions/{i}/* ({leaves(q)})','interpretation',f"{q['id']}: answered ASSUMED, it shaped the rows of {f}; listed in RUN.md"))
    for k in ('sourceKB','provenance'):
        if k in b: t2.append((f'/{k}' if not isinstance(b[k],(list,dict)) else f'/{k}/* ({leaves(b[k])})','provenance','where the text came from'))
    tab='## NON-BUILDABLE\n\n| pointer | category | reason |\n|---|---|---|\n'+''.join(f'| {a} | {c} | {w_} |\n' for a,c,w_ in t2)
    if os.path.exists(p): s=open(p).read(); s=s[:s.index('## NON-BUILDABLE')]+tab
    else: s=f'# Coverage ledger {f}\n\nBRD: {glob.glob("analysis/knowledge-base/brd/"+f+"*")[0]}\n\n'+tab
    OUT(p).write(s)
    OUT(f'architecture/modules/{MOD[f]}/coverage-ledger.md').write(f'# Coverage ledgers of {MOD[f]}\n\nOne file per requirements document:\n\n'+''.join(f'- `coverage-ledger/{g}.md`\n' for g in B if MOD[g]==MOD[f]))
print('BUILD rows',nb,'UC',ucs,round(nb/ucs,2),'claims',sum(map(len,CL.values())))
