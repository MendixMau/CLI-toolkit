#!/usr/bin/env python3
"""Writes the BRD files. The BRDs are generated; edit this file, then run it."""
import json,re,os
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','brd')
SPEC='sources/SPEC.md'
I,L,G,C,A,W='Inspector','Team lead','Legal officer','Business contact','Auditor','Administrator'
def at(s):
    """'Name:String(200)*' -> attribute; * mandatory; =Enum"""
    out=[]
    for x in s.split():
        m=re.match(r'(\w+):(\w+)(?:\((\d+)\))?(?:=(\w+))?(\*)?$',x); assert m,x
        d={"name":m[1],"type":m[2]}
        if m[3]: d["length"]=int(m[3])
        d["mandatory"]=bool(m[5])
        if m[4]: d["enumeration"]=m[4]
        out.append(d)
    return out
def ent(mod,name,attrs,assocs="",ref=""):
    as_=[]
    for x in assocs.split():
        n,t=x.split('>'); as_.append({"name":n,"target":t,"type":"ManyToOne","owner":name})
    return {"name":name,"module":mod,"persistent":True,"attributes":at(attrs),"associations":as_,"sourceRef":ref}
def uc(no,title,actors,pre,post,flow,screens,ac,mod):
    return {"id":f"UC-{no:02d}","title":title,"actors":actors,"preconditions":pre,"postconditions":post,
      "mainFlow":[f"{i+1}. {s}" for i,s in enumerate(flow)],"acceptanceCriteria":ac,"screens":screens,"mdlRefs":[mod],
      "status":"doc-confirmed","sourceRef":f"{SPEC} §7 UC-{no:02d}"}
def br(no,text): return {"id":f"BR-{no:02d}","rule":text,"sourceRef":f"{SPEC} BR-{no:02d}"}
def pg(mod,name,purpose,ctx,sections,actions,ref): return {"name":name,"module":mod,"purpose":purpose,"dataContext":ctx,"sections":sections,"actions":actions,"sourceRef":f"{SPEC} §8 {ref}"}
def mf(mod,name,purpose): return {"name":name,"module":mod,"purpose":purpose}
def q(id,question,answer,kind="choice"): return {"id":id,"question":question,"status":"ASSUMED","answer":answer,"kind":kind,"consentBy":"auto-mode","consentAt":"2026-12-26T06:05:00Z"}
ENUMS={
"F001":{"UserRole":"Inspector TeamLead LegalOfficer BusinessContact Auditor Administrator","RecordKind":"Establishment ContactLink Conflict ChecklistVersion Inspection Sample CorrectiveAction ExtensionRequest Penalty Holiday Settings DailyProcessing CsvExport DemoData","Severity":"Critical Major Minor","Rating":"A B C D"},
"F002":{"EstablishmentKind":"Restaurant Shop Bakery InstitutionKitchen Hotel","RiskClass":"High Normal Low","SizeClass":"Small Medium Large"},
"F003":{"VersionState":"Draft Active Retired"},
"F004":{"InspectionType":"Routine FollowUp","InspectionState":"Planned InProgress Submitted Approved Closed Cancelled"},
"F005":{"AnswerValue":"Compliant NonCompliant NotApplicable"},
"F006":{"TestType":"SALMONELLA LISTERIA HISTAMINE","SampleState":"New Retry Sent Failed Rejected Completed Cancelled","LabResult":"PASS FAIL","LabCall":"HandInSample FetchResults","LabOutcome":"Accepted Rejected TechnicalFailure Processed Duplicate Ignored"},
"F007":{"ActionState":"Open Overdue Reported Verified","RequestState":"Pending Granted Refused Lapsed"},
"F008":{"PenaltyState":"Draft Proposed AwaitingSecondApproval Approved Late Settled Cancelled"}}
def write(id,slug,title,mods,**k):
    d={"id":id,"title":title,"modules":mods,"actors":sorted({a for u in k["useCases"] for a in u["actors"]})}
    d.update(k); d["enumerations"]=[{"name":n,"module":mods[0],"values":v.split()} for n,v in ENUMS.get(id,{}).items()]; d["sourceKB"]=["KB_01_Domain_and_Roles.md","KB_02_Rules_and_Processes.md"]+(["KB_03_Laboratory_Link.md"] if id=="F006" else [])
    d["provenance"]="documents"
    json.dump(d,open(f"{OUT}/{id}-{slug}.brd.json","w"),indent=1,ensure_ascii=False); return {"id":id,"title":title,"file":f"{id}-{slug}.brd.json","modules":mods}
idx=[]
# ---------------------------------------------------------------- F001
M='Core'
idx.append(write("F001","administration-and-audit","Sign-in, administration and audit trail",[M],
useCases=[
 uc(22,"Manage holidays and settings",[W],["Signed in as administrator"],["Holiday list and settings are saved with one audit line per change"],
  ["Administrator opens Administration","Administrator adds or removes a holiday, or edits the settings","App checks the values and saves"],["Core.Administration","Core.Holiday_New","Core.Settings_Edit"],
  ["A holiday needs a name and a date that is not in the list yet; a second holiday on the same date is refused with a message and nothing is saved",
   "Adding and removing a holiday each write one audit line with the date as record number",
   "The base URL is mandatory; rates and the threshold accept whole EUR 0 to 5000 only; other values are refused at the field and what was typed stays",
   "Saving settings that somebody else saved since the screen was opened is refused with a message that the record has changed",
   "Working day n after a date skips Saturday, Sunday and holidays, and a holiday added later leaves stored dates as they are"],M),
 uc(24,"Read the audit trail",[A,W],["Signed in as auditor or administrator"],["Nothing is changed"],
  ["User opens Audit trail","App shows the lines newest first","User filters on record kind, record number or user"],["Core.AuditTrail"],
  ["Lines are shown newest first with time, user, kind, number, event, old state, new state and detail",
   "Filters on record kind, record number and user narrow the list",
   "An administrator sees no line about an inspection, sample, corrective action, extension request or penalty, also not over the client API",
   "No role can create, change or delete an audit line; other roles than auditor and administrator cannot reach the page"],M)],
domainEntities=[
 ent(M,"District","Name:String(200)*","","SPEC §3.1"),
 ent(M,"Profile","FullName:String(200)* RoleName:Enumeration=UserRole*","Profile_District>District","SPEC §3.2; specialises System.User"),
 ent(M,"Holiday","HolidayDate:DateTime* Name:String(200)*","","SPEC §3.15"),
 ent(M,"AppSettings","LabBaseUrl:String(200)* AutoSync:Boolean* RateCritical:Integer* RateMajor:Integer* RateMinor:Integer* SecondApprovalThreshold:Integer* Revision:Integer*","","SPEC §3.16"),
 ent(M,"AuditLine","LoggedAt:DateTime* UserName:String(200)* RecordKind:Enumeration=RecordKind* RecordNumber:String(50) EventName:String(100)* OldState:String(50) NewState:String(50) Detail:String(2500)","","SPEC §3.17"),
 ent(M,"NumberSeries","SeriesKey:String(20)* LastNumber:Integer*","","SPEC §3 numbers count up by one per kind"),
 ent(M,"WriteLock","Tick:Long*","","BR-51: one row that every state change takes first")],
businessRules=[
 br(1,"Working day: Monday to Friday except holidays; n working days after D counts only working days and not D; moved to a working day keeps a working day"),
 br(2,"Round half up, only where a rule says so"),
 br(48,"Every event of the state tables and the listed events without states give exactly one audit line; the app itself is user system"),
 br(49,"Audit trail for auditors and administrators only, newest first, with filters; administrators do not see inspection, sample, action, extension and penalty lines"),
 br(50,"State and conditions are checked when the action runs; a stale establishment, settings or question save is refused with a message"),
 br(51,"Two quick presses, or two users at once, carry an action out once"),
 br(52,"A refusal says in plain English what is wrong, keeps what was typed and saves nothing")],
businessInvariants=[
 {"id":"INV-01","rule":"One holiday per date","kind":"unique","entity":"Core.Holiday","where":"all","per":"HolidayDate","writeActions":["Core.ACT_Holiday_Save"]},
 {"id":"INV-02","rule":"Numbers of one kind count up by one and are never reused","kind":"custom","entity":"Core.NumberSeries","attribute":"LastNumber","writeActions":[{"action":"Core.SUB_NextNumber","effect":"delta"}]}],
microflows=[mf(M,"ACT_Holiday_Save","Add a holiday"),mf(M,"ACT_Holiday_Remove","Remove a holiday"),mf(M,"ACT_Settings_Save","Save the settings with a stale check"),
 mf(M,"SUB_Audit_Write","Write one audit line"),mf(M,"SUB_NextNumber","Next number of a kind"),mf(M,"SUB_TakeLock","Serialise state changes"),mf(M,"SUB_WorkingDays_Add","n working days after a date"),mf(M,"SUB_WorkingDay_MoveTo","Move a date to a working day")],
pages=[
 pg(M,"Home","What waits for this user","Core.Profile",["Work lists per role"],[],"SC-01"),
 pg(M,"Administration","Holidays and settings","Core.AppSettings",["Holidays","Settings"],["ACT_Holiday_Remove"],"SC-14"),
 pg(M,"Holiday_New","Add a holiday","HolidayForm",["Date and name"],["ACT_Holiday_Save"],"SC-14"),
 pg(M,"Settings_Edit","Edit the settings","SettingsForm",["Laboratory","Penalty rates"],["ACT_Settings_Save"],"SC-14"),
 pg(M,"AuditTrail","Read the audit trail","Core.AuditLine",["Filters","Lines"],[],"SC-15")],
integrations=[],
openQuestions=[
 q("Q-01","Does saving the settings or an establishment without any difference count as a change?","Yes: pressing Save on a valid form saves and writes one Changed line"),
 q("Q-02","May numbers have gaps after a refused save?","No gaps: the number is taken in the same transaction as the record, so a refusal gives it back")]))
# ---------------------------------------------------------------- F002
M='Establishments'
idx.append(write("F002","establishments-and-conflicts","Establishments, contact links and conflicts of interest",[M],
useCases=[
 uc(2,"Add and change establishments",[L],["Signed in as team lead"],["The establishment is saved in the lead's own district with one audit line"],
  ["Lead opens Establishments","Lead adds an establishment or opens one and chooses Edit","Lead fills in name, address, type, risk class and size","App checks and saves"],["Establishments.Establishment_Overview","Establishments.Establishment_Detail","Establishments.Establishment_Edit"],
  ["A new establishment gets the next code (E-008 on the demo data), the lead's own district, no rating, and a next due date 30 calendar days after today moved to a working day",
   "Name, address, type, risk class and size are mandatory; a text of only spaces is refused at the field and what was typed stays",
   "Rating, next due date and district cannot be typed",
   "Saving an establishment that somebody else saved since the form was opened is refused with a message and overwrites nothing",
   "A lead cannot see or change an establishment of the other district, and there is no way to delete one",
   "The list searches on part of code and name in any letter case and filters on district and rating"],M),
 uc(3,"Link business contacts",[W],["Signed in as administrator"],["The contact sees the establishment from the next page on, or no longer"],
  ["Administrator opens an establishment","Administrator adds a business contact, or removes a link"],["Establishments.Establishment_Detail","Establishments.ContactLink_New"],
  ["Adding a link gives the contact access to the establishment at once; removing it takes the access away at once",
   "The same contact and establishment cannot be linked twice",
   "Each addition and removal writes one audit line with the establishment code"],M),
 uc(6,"Declare a conflict of interest",[I,L,G],["Signed in as inspector, team lead or legal officer"],["An active conflict with today as start date exists for the user"],
  ["User opens Conflicts of interest and chooses Declare","User picks an establishment and gives a reason","App checks, saves and takes Planned inspections away from the user"],["Establishments.Conflict_Overview","Establishments.Conflict_New"],
  ["A conflict needs an establishment and a reason; an inspector or lead can only pick one of the own district, a legal officer any",
   "A second active conflict for the same user and establishment is refused",
   "Planned inspections of that establishment assigned to the user lose their inspector, each with one Assigned line",
   "The declaration is refused while the user has an inspection of that establishment In progress or Submitted",
   "From then on the user finds no inspection, sample, action, request or penalty of that establishment in lists, counts, exports, by address or over the client API, and cannot change the establishment"],M),
 uc(7,"End a conflict of interest",[W],["An active conflict exists"],["The conflict has today as end date and the end reason"],
  ["Administrator opens Conflicts of interest","Administrator chooses End and gives a reason"],["Establishments.Conflict_Overview","Establishments.Conflict_End"],
  ["Only an administrator can end a conflict, and only with a reason",
   "After the end the user sees the establishment's records again; inspections taken away are not given back",
   "Administrators and auditors see all conflicts; the others see only their own"],M)],
domainEntities=[
 ent(M,"Establishment","Code:String(20)* Name:String(200)* Address:String(200)* Kind:Enumeration=EstablishmentKind* RiskClass:Enumeration=RiskClass* SizeClass:Enumeration=SizeClass* CurrentRating:Enumeration=Rating NextDueDate:DateTime Revision:Integer*","Establishment_District>Core.District","SPEC §3.3"),
 ent(M,"ContactLink","LinkedOn:DateTime*","ContactLink_Profile>Core.Profile ContactLink_Establishment>Establishment","SPEC §3.4"),
 ent(M,"Conflict","Reason:String(2000)* StartDate:DateTime* EndDate:DateTime EndReason:String(2000) Active:Boolean*","Conflict_Profile>Core.Profile Conflict_Establishment>Establishment","SPEC §3.5")],
businessRules=[
 br(3,"Rows per role, see KB_01 Roles"),
 br(4,"What a user may not see does not appear anywhere and cannot be reached by an address"),
 br(5,"Declaring: for oneself, with a reason, active at once; no second active one; Planned inspections lose their inspector; refused with an inspection In progress or Submitted"),
 br(6,"An active conflict hides inspections, samples, actions, requests and penalties of the establishment and blocks every action on it"),
 br(7,"Only an administrator ends a conflict, with a reason; end date today; nothing taken away is given back"),
 br(8,"A lead keeps the establishments of the own district; rating and next due date cannot be typed; first due date today + 30, moved to a working day; no delete"),
 br(9,"An administrator adds and removes contact links, effective at once")],
businessInvariants=[
 {"id":"INV-03","rule":"One link per contact and establishment","kind":"unique","entity":"Establishments.ContactLink","where":"all","per":"ContactLink_Profile, ContactLink_Establishment","writeActions":["Establishments.ACT_ContactLink_Save"]},
 {"id":"INV-04","rule":"One active conflict per user and establishment","kind":"unique","entity":"Establishments.Conflict","where":"Active = true","per":"Conflict_Profile, Conflict_Establishment","writeActions":["Establishments.ACT_Conflict_Save","Establishments.ACT_Conflict_End"]},
 {"id":"INV-05","rule":"An inspector, lead or legal officer sees only their own conflicts","kind":"ownership","entity":"Establishments.Conflict","ownerAttribute":"Establishments.Conflict_Profile","ownerRoles":["Inspector","TeamLead","LegalOfficer"],"writeActions":["Establishments.ACT_Conflict_Save"]}],
microflows=[mf(M,"ACT_Establishment_Save","Add or change an establishment"),mf(M,"ACT_ContactLink_Save","Add a link"),mf(M,"ACT_ContactLink_Remove","Remove a link"),mf(M,"ACT_Conflict_Save","Declare a conflict"),mf(M,"ACT_Conflict_End","End a conflict"),mf(M,"SUB_Conflict_Has","Does the user have an active conflict with the establishment")],
pages=[
 pg(M,"Establishment_Overview","Find an establishment","Establishments.Establishment",["Search and filters","List"],[],"SC-03"),
 pg(M,"Establishment_Detail","One establishment","Establishments.Establishment",["Data","Contacts","Inspections"],["ACT_ContactLink_Remove"],"SC-04"),
 pg(M,"Establishment_Edit","Add or change","EstablishmentForm",["Data"],["ACT_Establishment_Save"],"SC-04"),
 pg(M,"ContactLink_New","Link a contact","ContactLinkForm",["Contact"],["ACT_ContactLink_Save"],"SC-04"),
 pg(M,"Conflict_Overview","Conflicts of interest","Establishments.Conflict",["List"],[],"SC-07"),
 pg(M,"Conflict_New","Declare a conflict","ConflictForm",["Establishment and reason"],["ACT_Conflict_Save"],"SC-07"),
 pg(M,"Conflict_End","End a conflict","ConflictForm",["Reason"],["ACT_Conflict_End"],"SC-07")],
integrations=[],
openQuestions=[
 q("Q-03","Do business contacts see the next due date of their establishment?","No: it announces an inspection, and SC-10 does not list it"),
 q("Q-12","Who sees which business contacts an establishment has?","Team leads of the district, auditors and administrators: BR-03 names contact links for no other role"),
 q("Q-04","What does a user with an active conflict see of the establishment itself?","Code, name and the other establishment data stay readable; inspections and everything under them are hidden and Edit is not offered")]))
# ---------------------------------------------------------------- F003
M='Checklists'
idx.append(write("F003","checklist-versions","Checklist versions",[M],
useCases=[uc(21,"Prepare and activate a checklist version",[W],["Signed in as administrator"],["The new version is Active and the previous one Retired"],
  ["Administrator starts a Draft from the Active version","Administrator adds, changes or removes questions","Another administrator activates the Draft"],["Checklists.Checklist_Overview","Checklists.Checklist_Detail","Checklists.Question_Edit"],
  ["Starting a Draft copies the questions of the Active version under the next version number and is not possible while a Draft exists",
   "Only a Draft can be changed; Active and Retired versions can be read only",
   "A question needs a code that is unique in the version, a text, a severity and whole points from 1 to 25",
   "The administrator who last changed the Draft (or made it, if nobody changed it since) cannot activate it; another administrator can",
   "A Draft without questions cannot be activated",
   "Activating makes the previous Active version Retired, and an inspection started earlier keeps its own version",
   "Each added, changed or removed question writes one Draft changed line; Draft made and Activated write one line each",
   "Saving a question that somebody else changed since the form was opened is refused with a message"],M)],
domainEntities=[
 ent(M,"ChecklistVersion","VersionNumber:Integer* State:Enumeration=VersionState* ActivatedOn:DateTime","ChecklistVersion_LastEditedBy>Core.Profile ChecklistVersion_ActivatedBy>Core.Profile","SPEC §3.6"),
 ent(M,"Question","Code:String(20)* QuestionText:String(200)* Severity:Enumeration=Severity* Points:Integer* SortOrder:Integer* Revision:Integer*","Question_ChecklistVersion>ChecklistVersion","SPEC §3.7")],
businessRules=[br(19,"At most one Draft and exactly one Active version; four-eyes activation; only a Draft changes; started inspections keep their version")],
businessInvariants=[
 {"id":"INV-06","rule":"At most one Draft version","kind":"unique","entity":"Checklists.ChecklistVersion","where":"State = Draft","per":"app","writeActions":["Checklists.ACT_Draft_Start"]},
 {"id":"INV-07","rule":"Exactly one Active version","kind":"unique","entity":"Checklists.ChecklistVersion","where":"State = Active","per":"app","writeActions":["Checklists.ACT_Version_Activate"]}],
microflows=[mf(M,"ACT_Draft_Start","Copy the Active version to a Draft"),mf(M,"ACT_Question_Save","Add or change a question"),mf(M,"ACT_Question_Remove","Remove a question"),mf(M,"ACT_Version_Activate","Activate the Draft")],
pages=[
 pg(M,"Checklist_Overview","List of versions","Checklists.ChecklistVersion",["Versions"],["ACT_Draft_Start"],"SC-13"),
 pg(M,"Checklist_Detail","Questions of a version","Checklists.ChecklistVersion",["Version data","Questions"],["ACT_Version_Activate","ACT_Question_Remove"],"SC-13"),
 pg(M,"Question_Edit","Add or change a question","QuestionForm",["Question"],["ACT_Question_Save"],"SC-13")],
integrations=[],
openQuestions=[q("Q-05","Where does a new question go in the order?","At the end; the administrator can type another order number")]))
# ---------------------------------------------------------------- F004
M='Inspections'
idx.append(write("F004","planning","Planning inspections",[M],
useCases=[
 uc(4,"Plan an inspection and assign an inspector",[L],["Signed in as team lead of the district"],["A Planned inspection exists with the next number"],
  ["Lead chooses Plan inspection","Lead picks an establishment, a date and if wanted an inspector","App checks and saves"],["Inspections.Inspection_Overview","Inspections.Inspection_Plan"],
  ["The plan is refused when the establishment has an inspection in state Planned, In progress or Submitted; also when two leads plan at the same moment",
   "The planned date must be a working day or today, not before today and not more than 60 calendar days after today",
   "Only inspectors of the district without an active conflict can be assigned",
   "An inspector who did both of the last two Approved or Closed inspections of the establishment is refused",
   "An inspector with three inspections in state Planned or In progress on the same planned date is refused a fourth",
   "A planned inspection has type Routine and writes one Planned line with the inspector in the detail; it can be planned without an inspector",
   "The inspection list searches on number and establishment name and filters on state and inspector"],M),
 uc(5,"Reschedule, reassign or cancel an inspection",[L],["The inspection is Planned (cancel: also In progress or Submitted)"],["The new date, inspector or state is saved with one audit line"],
  ["Lead opens the inspection","Lead changes the date or the inspector, or cancels with a reason"],["Inspections.Inspection_Detail","Inspections.Inspection_Assign","Inspections.Inspection_Reschedule","Inspections.Inspection_Reason"],
  ["Rescheduling checks the date rules and the workload of the inspector for the new date",
   "The inspector can be set, changed or emptied while the inspection is Planned, under the same rules as planning",
   "Cancelling needs a reason and is possible in Planned, In progress and Submitted only",
   "Cancelling makes New, Retry, Failed and Rejected samples Cancelled with reason Inspection cancelled and leaves a Sent sample Sent"],M)],
domainEntities=[
 ent(M,"Inspection","InspectionNumber:String(20)* InspectionType:Enumeration=InspectionType* PlannedDate:DateTime* State:Enumeration=InspectionState* ChecklistNumber:Integer InspectionDate:DateTime ChecklistScore:Decimal FinalScore:Decimal Rating:Enumeration=Rating SubmittedAt:DateTime ApprovalDate:DateTime LastReturnReason:String(2000) CancellationReason:String(2000)",
  "Inspection_Establishment>Establishments.Establishment Inspection_Inspector>Core.Profile Inspection_ChecklistVersion>Checklists.ChecklistVersion Inspection_ApprovedBy>Core.Profile","SPEC §3.8")],
businessRules=[
 br(10,"At most one inspection in state Planned, In progress or Submitted per establishment"),
 br(11,"Planned date by a lead: working day or today, today to today + 60; type Routine"),
 br(12,"Assignment: own district, no active conflict, rotation, at most three on one planned date"),
 br(14,"Cancelling an inspection cancels its New, Retry, Failed and Rejected samples; Sent stays")],
businessInvariants=[
 {"id":"INV-08","rule":"One open inspection per establishment","kind":"unique","entity":"Inspections.Inspection","where":"State in (Planned, InProgress, Submitted)","per":"Inspection_Establishment","writeActions":["Inspections.ACT_Inspection_Plan","Inspections.ACT_Inspection_Approve","Oversight.ACT_DailyRun"]},
 {"id":"INV-09","rule":"Closed and Cancelled inspections never change state","kind":"final-state","entity":"Inspections.Inspection","attribute":"State","finalStates":["Closed","Cancelled"],"writeActions":["Inspections.ACT_Inspection_Cancel","Inspections.SUB_Inspection_CloseIfDone"]},
 {"id":"INV-10","rule":"An inspector sees unfinished inspections only when assigned","kind":"ownership","entity":"Inspections.Inspection","ownerAttribute":"Inspections.Inspection_Inspector","ownerRoles":["Inspector"],"writeActions":["Inspections.ACT_Inspection_Start","Inspections.ACT_Inspection_Submit"]}],
microflows=[mf(M,"ACT_Inspection_Plan","Plan"),mf(M,"ACT_Inspection_Assign","Set, change or empty the inspector"),mf(M,"ACT_Inspection_Reschedule","New planned date"),mf(M,"ACT_Inspection_Cancel","Cancel with a reason"),mf(M,"SUB_Inspector_Check","BR-12 a to d, returns the refusal text"),mf(M,"SUB_PlannedDate_Check","BR-11, returns the refusal text")],
pages=[
 pg(M,"Inspection_Overview","Find an inspection","Inspections.Inspection",["Search and filters","List"],[],"SC-05"),
 pg(M,"Inspection_Plan","Plan an inspection","PlanForm",["Establishment, date, inspector"],["ACT_Inspection_Plan"],"SC-05"),
 pg(M,"Inspection_Assign","Set the inspector","PlanForm",["Inspector"],["ACT_Inspection_Assign"],"SC-06"),
 pg(M,"Inspection_Reschedule","Set the date","PlanForm",["Date"],["ACT_Inspection_Reschedule"],"SC-06"),
 pg(M,"Inspection_Reason","Reason for cancel or return","ReasonForm",["Reason"],["ACT_Inspection_Cancel","ACT_Inspection_Return"],"SC-06")],
integrations=[],
openQuestions=[q("Q-06","The rotation rule looks at the last two finished inspections by inspection date; what if two have the same date?","The higher number counts as later")]))
# ---------------------------------------------------------------- F005
idx.append(write("F005","inspection","Carrying out and approving an inspection",[M],
useCases=[
 uc(8,"Start an inspection and answer the checklist",[I],["Assigned to the inspector, planned date reached"],["The inspection is In progress with the checklist version that was Active"],
  ["Inspector opens the inspection and chooses Start","Inspector taps an answer per question and adds remarks","Every answer is saved as it is given"],["Inspections.Inspection_Detail"],
  ["Only the assigned inspector can start, and not before the planned date",
   "Starting fixes the Active checklist version and sets the inspection date to today",
   "Answers and remarks are saved one by one and are still there after a reload; saving them writes no audit line",
   "Answers can be changed only while the inspection is In progress and only by the assigned inspector, also over the client API"],M),
 uc(11,"Submit an inspection",[I],["In progress"],["The inspection is Submitted with scores, rating and time of submission"],
  ["Inspector chooses Submit","App checks completeness, calculates scores and rating"],["Inspections.Inspection_Detail"],
  ["Submitting is refused with a message while a question has no answer, a Non-compliant answer has no remark, every answer is Not applicable, or a sample is New",
   "Q3 and Q4 Non-compliant on version 2 gives 75.9 and rating B; Not applicable answers do not count",
   "Only Q1 Non-compliant gives 75.9 and rating C, because a Critical question caps the rating",
   "Each failed sample takes 10.0 off the score, not below 0.0, and caps the rating at C",
   "A result that arrives while the inspection is Submitted recalculates final score and rating"],M),
 uc(12,"Approve or return an inspection",[L],["Submitted"],["The inspection is Approved or Closed with its corrective actions, or In progress again"],
  ["Lead opens a Submitted inspection","Lead approves, or returns it with a reason"],["Inspections.Inspection_Detail","Inspections.Inspection_Reason"],
  ["Approval is refused while a sample is not Completed or Cancelled",
   "Approval makes one action per Non-compliant answer and one Critical action per failed sample, with deadlines 2, 10 and 20 working days after approval",
   "Approval sets the current rating and the next due date by risk class and rating, by months after the inspection date, moved to a working day",
   "A D rating or a Critical action also plans a Follow-up without inspector 14 calendar days later, moved to a working day",
   "An approved inspection without actions is Closed at once",
   "Returning needs a reason, keeps the answers and empties scores, rating and time of submission",
   "Two approvals at the same moment give one set of actions"],M)],
domainEntities=[
 ent(M,"Answer","Code:String(20)* QuestionText:String(200)* Severity:Enumeration=Severity* Points:Integer* SortOrder:Integer* AnswerValue:Enumeration=AnswerValue Remark:String(2000)","Answer_Inspection>Inspection","SPEC §3.9; the question is copied so that the inspection keeps its own text")],
businessRules=[
 br(13,"Start: the assigned inspector, on the planned date or later; Active version and inspection date are fixed"),
 br(15,"Submit: all answered, remarks at Non-compliant, not all Not applicable, no sample New"),
 br(16,"Answers and samples change only In progress and by the assigned inspector"),
 br(17,"Checklist score one decimal; final score minus 10.0 per failed sample, at least 0.0"),
 br(18,"A from 90.0, B from 75.0, C from 55.0, else D; never better than C with a Critical non-compliance or a failed sample"),
 br(20,"Approve only when every sample is Completed or Cancelled"),
 br(21,"One action per Non-compliant answer and one Critical per failed sample; deadlines 2, 10, 20 working days"),
 br(22,"Rating and next due date of the establishment by risk class and rating"),
 br(23,"D or a Critical action plans a Follow-up 14 calendar days after approval, moved to a working day"),
 br(24,"Closed as soon as all actions are Verified and no penalty is open")],
businessInvariants=[
 {"id":"INV-11","rule":"Scores stay between 0.0 and 100.0","kind":"bound","entity":"Inspections.Inspection","attribute":"FinalScore","min":0,"max":100,"writeActions":[{"action":"Inspections.SUB_Inspection_Score","effect":"set"}],"decision":"SPEC BR-17: always calculated anew from answers and samples"}],
microflows=[mf(M,"ACT_Inspection_Start","Start"),mf(M,"ACT_Answer_Save","Save one answer"),mf(M,"ACT_Inspection_Submit","Submit"),mf(M,"ACT_Inspection_Return","Return with a reason"),mf(M,"ACT_Inspection_Approve","Approve"),mf(M,"SUB_Inspection_Score","BR-17 and BR-18"),mf(M,"SUB_Inspection_CloseIfDone","BR-24"),mf(M,"SUB_Inspection_Rights","What the user may do now")],
pages=[pg(M,"Inspection_Detail","The inspection in one place","Inspections.Inspection",["State and next step","Checklist","Samples","Score and rating","Actions","Penalty"],["ACT_Inspection_Start","ACT_Answer_Save","ACT_Inspection_Submit","ACT_Inspection_Approve"],"SC-06")],
integrations=[],
openQuestions=[q("Q-07","When an inspection is returned, does the inspection date change at the next submission?","No: it was fixed at the start (BR-13)")]))
# ---------------------------------------------------------------- F006
M='Laboratory'
idx.append(write("F006","samples-and-laboratory","Samples and the laboratory link",[M],
useCases=[
 uc(9,"Take a sample and hand it in",[I],["The inspection is In progress and assigned to the inspector"],["The sample has an outcome: Sent, Retry or Rejected"],
  ["Inspector adds a sample with product, test and time","Inspector chooses Hand in","App calls the laboratory and shows the outcome"],["Laboratory.Sample_Edit","Laboratory.Sample_Detail"],
  ["A sample needs a product name of at most 100 characters, a test type and a time that is not in the future; it gets the next number and state New",
   "Status 200 or 202 makes it Sent with laboratory reference and time; any other 4xx makes it Rejected with the laboratory's message",
   "No connection, no answer within 5 seconds, a 5xx or an unreadable answer makes it Retry, and the user sees the outcome within 10 seconds",
   "Two quick presses on Hand in give one attempt with one request id",
   "Only a New or Rejected sample can be changed; a Rejected one gets a new request id when handed in again; a Failed one keeps its id and can also be handed in by a lead, while the inspection is In progress or Submitted",
   "New, Retry, Failed and Rejected samples can be cancelled with a reason while the inspection is In progress or Submitted"],M),
 uc(10,"Synchronise with the laboratory",[I,L,W],["Signed in as inspector, team lead or administrator"],["Retry samples had one attempt and new results are recorded"],
  ["User chooses Synchronise with laboratory","App tries every Retry sample once, then fetches results","App shows a summary with numbers"],["Laboratory.LabLog_Overview","Laboratory.Sample_Detail"],
  ["One synchronisation tries every Retry sample once; the fourth technical failure in a row makes it Failed and later synchronisations leave it alone",
   "The first result makes a Sent, Retry or Failed sample Completed with result, value, limit and unit",
   "An event id seen before is Duplicate, also inside one answer; an unknown request id or a Rejected, Completed or Cancelled sample is Ignored",
   "A failed fetch records no result, keeps the last sequence and tells the user that fetching results failed",
   "Every attempt, fetch and event gives one log line with attempt, outcome, HTTP status and detail",
   "With automatic synchronisation on, it runs every 10 minutes as system; with it off it does not",
   "The laboratory log is readable for administrators and auditors only; the lines of a sample for everyone who sees the sample"],M)],
domainEntities=[
 ent(M,"Sample","SampleNumber:String(20)* ProductName:String(100)* TestType:Enumeration=TestType* TakenAt:DateTime* State:Enumeration=SampleState* RequestId:String(64) LabReference:String(100) Attempts:Integer* HandedInAt:DateTime Result:Enumeration=LabResult MeasuredValue:Decimal LimitValue:Decimal Unit:String(50) LastError:String(2000) CancellationReason:String(2000) CallStartedAt:DateTime","Sample_Inspection>Inspections.Inspection","SPEC §3.10"),
 ent(M,"LabLogLine","LoggedAt:DateTime* CallName:Enumeration=LabCall* Attempt:Integer Outcome:Enumeration=LabOutcome* HttpStatus:Integer Detail:String(2000)","LabLogLine_Sample>Sample","SPEC §3.11"),
 ent(M,"LabEvent","EventId:String(200)*","","BR-33: every event id received before"),
 ent(M,"LabState","LastSequence:Long*","","BR-32: last sequence processed completely")],
businessRules=[
 br(27,"Base URL is one setting, effective from the next call; the app works without the laboratory"),
 br(28,"POST /samples with an own unique request id; same id for the same content, new id only after Rejected"),
 br(29,"At most 5 seconds per call; outcome visible within 10 seconds"),
 br(30,"200/202 Sent; other 4xx Rejected; technical failure Retry, at the fourth Failed"),
 br(31,"At most four attempts in a row"),
 br(32,"Synchronisation: retries first, then one fetch; by hand or every 10 minutes when on"),
 br(33,"Results by request id; duplicates and unknown ones change nothing; one bad result does not stop the others"),
 br(34,"Laboratory log line per attempt, fetch and event")],
businessInvariants=[
 {"id":"INV-12","rule":"At most four attempts in a row","kind":"bound","entity":"Laboratory.Sample","attribute":"Attempts","min":0,"max":4,"writeActions":[{"action":"Laboratory.ACT_Sample_HandIn","effect":"set"},{"action":"Laboratory.SUB_Lab_Synchronise","effect":"delta"}],"decision":"SPEC §5.2: a user handing in starts at 1, a synchronisation adds one"},
 {"id":"INV-13","rule":"Completed and Cancelled samples never change","kind":"final-state","entity":"Laboratory.Sample","attribute":"State","finalStates":["Completed","Cancelled"],"writeActions":["Laboratory.SUB_Lab_ProcessResult","Laboratory.ACT_Sample_Cancel"]},
 {"id":"INV-14","rule":"An event id is processed once","kind":"unique","entity":"Laboratory.LabEvent","where":"all","per":"EventId","writeActions":["Laboratory.SUB_Lab_ProcessResult"]}],
microflows=[mf(M,"ACT_Sample_Save","Take or change a sample"),mf(M,"ACT_Sample_HandIn","Hand in"),mf(M,"ACT_Sample_Cancel","Cancel with a reason"),mf(M,"ACT_Lab_Synchronise","Synchronise by hand"),mf(M,"SUB_Lab_Synchronise","Retries, then results"),mf(M,"SUB_Lab_ProcessResult","One result event"),mf(M,"SCE_Lab_AutoSync","Every 10 minutes")],
pages=[
 pg(M,"Sample_Detail","One sample","Laboratory.Sample",["Data and state","Result","Log lines"],["ACT_Sample_HandIn"],"SC-08"),
 pg(M,"Sample_Edit","Take or correct a sample","SampleForm",["Product, test, time"],["ACT_Sample_Save"],"SC-08"),
 pg(M,"Sample_Cancel","Cancel a sample","SampleForm",["Reason"],["ACT_Sample_Cancel"],"SC-08"),
 pg(M,"LabLog_Overview","Laboratory log and synchronisation","Laboratory.LabLogLine",["Synchronise","Log lines"],["ACT_Lab_Synchronise"],"SC-09")],
integrations=[{"name":"LabLink","type":"REST","realTarget":"POST /samples and GET /results on the base URL of the settings","apiDoc":"KB_03_Laboratory_Link.md"}],
openQuestions=[q("Q-08","A process that stops during a laboratory call leaves an attempt without an outcome. What then?","The sample can be handed in again after one minute with the same request id, so the laboratory makes nothing twice")]))
# ---------------------------------------------------------------- F007
M='Inspections'
idx.append(write("F007","corrective-actions","Corrective actions, extensions and the contact's view",[M],
useCases=[
 uc(13,"See the own establishments, results and penalties",[C],["Signed in as business contact"],["Nothing is changed"],
  ["Contact opens My establishments","Contact opens an inspection result or an action"],["Inspections.MyEstablishments","Inspections.MyInspection"],
  ["A contact sees only linked establishments with rating, open actions with deadlines, and penalties in state Approved, Late or Settled with number, amount, due date, surcharge, amount due and state",
   "Of an Approved or Closed inspection the contact sees score, rating, the Non-compliant answers with remark and the actions with their extension requests; not samples, conflicts, other penalties or names of approvers, also not over the client API",
   "A contact without links sees a page that says there is nothing yet"],M),
 uc(14,"Report a corrective action as done",[C],["The action is Open or Overdue"],["The action is Reported with the completion note"],
  ["Contact opens the action","Contact writes what was done and reports it"],["Inspections.Action_Detail","Inspections.Action_Report"],
  ["Only a contact of the establishment can report, only from Open or Overdue, and only with a completion note",
   "Reporting makes a Pending extension request Lapsed, with its own audit line"],M),
 uc(15,"Verify or reject a reported action",[I,L],["The action is Reported"],["The action is Verified, or Open or Overdue again"],
  ["Inspector or lead opens the action","User verifies, or rejects with a reason"],["Inspections.Action_Overview","Inspections.Action_Detail","Inspections.Action_Reason"],
  ["Only the inspector of the inspection or a lead of the district can verify or reject",
   "Rejecting needs a reason and gives Open when today is not later than the deadline, else Overdue",
   "Verifying the last action closes the inspection when no penalty is open"],M),
 uc(16,"Ask for an extension",[C],["Open action, Major or Minor, deadline not passed, no request before"],["A Pending request exists for the action"],
  ["Contact opens the action and chooses Ask for more time","Contact gives a date and a reason"],["Inspections.Action_Detail","Inspections.Extension_New"],
  ["A request is possible only for an Open Major or Minor action whose deadline has not passed and that never had a request",
   "The requested deadline must be a working day after the current deadline and at most 10 working days after it; a reason is mandatory"],M),
 uc(17,"Decide on an extension",[L],["The request is Pending"],["The request is Granted or Refused with who decided"],
  ["Lead opens the action","Lead grants, or refuses with a reason"],["Inspections.Action_Detail","Inspections.Action_Reason"],
  ["Granting makes the requested deadline the deadline and writes one line for the request and one for the action",
   "Refusing needs a reason",
   "A request cannot be granted when the requested deadline is before today"],M)],
domainEntities=[
 ent(M,"CorrectiveAction","ActionNumber:String(20)* Description:String(300)* Severity:Enumeration=Severity* Deadline:DateTime* State:Enumeration=ActionState* CompletionNote:String(2000) LastRejectionReason:String(2000)","CorrectiveAction_Inspection>Inspection","SPEC §3.12"),
 ent(M,"ExtensionRequest","RequestedDeadline:DateTime* Reason:String(2000)* State:Enumeration=RequestState* DecisionReason:String(2000)","ExtensionRequest_CorrectiveAction>CorrectiveAction ExtensionRequest_DecidedBy>Core.Profile","SPEC §3.13")],
businessRules=[
 br(25,"One request ever per action: Open, Major or Minor, deadline not passed; working day, later, at most 10 working days later; reason"),
 br(26,"A lead grants or refuses a Pending request; refusal with reason; no grant when the requested deadline is before today")],
businessInvariants=[
 {"id":"INV-15","rule":"One extension request per action, ever","kind":"unique","entity":"Inspections.ExtensionRequest","where":"all","per":"ExtensionRequest_CorrectiveAction","writeActions":["Inspections.ACT_Extension_Request"]},
 {"id":"INV-16","rule":"A Verified action never changes","kind":"final-state","entity":"Inspections.CorrectiveAction","attribute":"State","finalStates":["Verified"],"writeActions":["Inspections.ACT_Action_Verify","Inspections.ACT_Action_Reject","Inspections.ACT_Action_Report"]}],
microflows=[mf(M,"ACT_Action_Report","Report as done"),mf(M,"ACT_Action_Verify","Verify"),mf(M,"ACT_Action_Reject","Reject with a reason"),mf(M,"ACT_Extension_Request","Ask for an extension"),mf(M,"ACT_Extension_Grant","Grant"),mf(M,"ACT_Extension_Refuse","Refuse with a reason"),mf(M,"SUB_Action_Rights","What the user may do now")],
pages=[
 pg(M,"MyEstablishments","The contact's start page","Establishments.Establishment",["Establishments with rating","Open actions","Penalties"],[],"SC-10"),
 pg(M,"MyInspection","A result for the contact","Inspections.Inspection",["Score and rating","Non-compliant answers","Actions"],[],"SC-10"),
 pg(M,"Action_Overview","Corrective actions","Inspections.CorrectiveAction",["Filter on state","List"],[],"SC-11"),
 pg(M,"Action_Detail","One action","Inspections.CorrectiveAction",["Data and next step","Extension request"],["ACT_Action_Verify","ACT_Extension_Grant"],"SC-11"),
 pg(M,"Action_Report","Report as done","ActionForm",["Completion note"],["ACT_Action_Report"],"SC-11"),
 pg(M,"Action_Reason","Reason for reject or refuse","ActionForm",["Reason"],["ACT_Action_Reject","ACT_Extension_Refuse"],"SC-11"),
 pg(M,"Extension_New","Ask for more time","ActionForm",["Date and reason"],["ACT_Extension_Request"],"SC-11")],
integrations=[],
openQuestions=[q("Q-09","Does a contact see the inspector's name on a result?","No: the sources list what a contact sees and the inspector is not in it")]))
# ---------------------------------------------------------------- F008
M='Penalties'
idx.append(write("F008","penalties","Penalties",[M],
useCases=[
 uc(18,"Create and propose a penalty",[G],["An Approved inspection with an Overdue action and no other open penalty"],["The penalty is Proposed with a fixed amount"],
  ["Legal officer opens an inspection and creates a penalty","Legal officer sets adjustment, reason and motivation","Legal officer proposes it"],["Penalties.Penalty_Overview","Penalties.Penalty_Detail","Penalties.Penalty_Edit"],
  ["A penalty can be created only for an Approved inspection with an Overdue action and without a penalty that is not Cancelled; two at the same moment give one",
   "One Critical and one Major Overdue, size Medium, repeat, 4 working days, no adjustment gives EUR 1,114; with adjustment -10 it gives EUR 1,002",
   "The amount is never more than EUR 5,000 and the delay factor never more than 1.30",
   "Only the creator can change, propose, withdraw or cancel; another legal officer can cancel a Draft whose creator has an active conflict",
   "The adjustment is a whole number from -20 to 20 and needs a reason when it is not 0; proposing needs a motivation and an Overdue action",
   "A rate changed in the settings counts for later calculations only; a Proposed penalty keeps its amount"],M),
 uc(19,"Approve or return a penalty",[G,L],["Proposed or Awaiting second approval"],["The penalty is Approved with due date and amount due, or back in Draft"],
  ["Another legal officer gives the first approval or returns it","From the threshold on, a lead gives the second approval or returns it"],["Penalties.Penalty_Detail","Penalties.Penalty_Reason"],
  ["The first approval is refused to the legal officer who proposed; below the threshold it makes the penalty Approved, at or above it Awaiting second approval",
   "The second approval is for a lead of the district who did not approve the inspection",
   "The final approval sets the approval date to today, the due date 30 calendar days later and the amount due to the amount",
   "Returning and withdrawing need a reason, give Draft and make a first approval lapse"],M),
 uc(20,"Settle a penalty",[G],["Approved or Late"],["The penalty is Settled with its settlement date"],
  ["Legal officer opens the penalty and enters the settlement date"],["Penalties.Penalty_Detail","Penalties.Penalty_Settle"],
  ["The settlement date is mandatory, not in the future and not before the final approval date",
   "Settling or cancelling the penalty closes the inspection when all its actions are Verified",
   "Inspectors never see a penalty; leads see those of the own district"],M)],
domainEntities=[
 ent(M,"Penalty","PenaltyNumber:String(20)* State:Enumeration=PenaltyState* BaseAmount:Integer* SizeFactor:Decimal* RepeatSurcharge:Boolean* WorkingDaysOverdue:Integer* AdjustmentPercentage:Integer* AdjustmentReason:String(200) Motivation:String(2000) Amount:Integer* FinalApprovalDate:DateTime DueDate:DateTime LateSurcharge:Integer AmountDue:Integer LastReturnReason:String(2000) SettledOn:DateTime","Penalty_Inspection>Inspections.Inspection Penalty_Creator>Core.Profile Penalty_FirstApprover>Core.Profile Penalty_SecondApprover>Core.Profile","SPEC §3.14")],
businessRules=[
 br(35,"Create and propose: inspection Approved, at least one Overdue action; one penalty that is not Cancelled per inspection"),
 br(36,"Amount = B x F x R x D x A, rounded once to whole EUR, at most 5000"),
 br(37,"First approval by another legal officer; threshold decides on a second approval"),
 br(38,"Second approval by a lead who did not approve the inspection"),
 br(39,"Final approval date today, due date 30 calendar days later, amount due = amount")],
businessInvariants=[
 {"id":"INV-17","rule":"One penalty that is not Cancelled per inspection","kind":"unique","entity":"Penalties.Penalty","where":"State != Cancelled","per":"Penalty_Inspection","writeActions":["Penalties.ACT_Penalty_Create"]},
 {"id":"INV-18","rule":"An amount is 0 to 5000 EUR","kind":"bound","entity":"Penalties.Penalty","attribute":"Amount","min":0,"max":5000,"writeActions":[{"action":"Penalties.SUB_Penalty_Calculate","effect":"set"}],"decision":"SPEC BR-36: always calculated anew from the overdue actions while in Draft"},
 {"id":"INV-19","rule":"Settled and Cancelled penalties never change","kind":"final-state","entity":"Penalties.Penalty","attribute":"State","finalStates":["Settled","Cancelled"],"writeActions":["Penalties.ACT_Penalty_Settle","Penalties.ACT_Penalty_Cancel"]}],
microflows=[mf(M,n,p) for n,p in [("ACT_Penalty_Create","Create"),("ACT_Penalty_Save","Change a Draft"),("ACT_Penalty_Propose","Propose"),("ACT_Penalty_Withdraw","Withdraw"),("ACT_Penalty_Cancel","Cancel a Draft"),("ACT_Penalty_FirstApprove","First approval"),("ACT_Penalty_SecondApprove","Second approval"),("ACT_Penalty_Return","Return"),("ACT_Penalty_Settle","Settle"),("SUB_Penalty_Calculate","BR-36"),("SUB_Penalty_Rights","What the user may do now")]],
pages=[
 pg(M,"Penalty_Overview","Penalties","Penalties.Penalty",["Filter on state","List"],[],"SC-12"),
 pg(M,"Penalty_Detail","One penalty with its calculation","Penalties.Penalty",["State and next step","Calculation","People"],["ACT_Penalty_Propose","ACT_Penalty_FirstApprove","ACT_Penalty_SecondApprove","ACT_Penalty_Cancel"],"SC-12"),
 pg(M,"Penalty_Edit","Adjustment and motivation","PenaltyForm",["Adjustment","Motivation"],["ACT_Penalty_Save"],"SC-12"),
 pg(M,"Penalty_Reason","Reason for return or withdraw","PenaltyForm",["Reason"],["ACT_Penalty_Return","ACT_Penalty_Withdraw"],"SC-12"),
 pg(M,"Penalty_Settle","Settlement date","PenaltyForm",["Date"],["ACT_Penalty_Settle"],"SC-12")],
integrations=[],
openQuestions=[q("Q-10","Can the first approval still be given when the overdue action was verified after the proposal?","Yes: BR-35 checks at creation and at the proposal only, and the amount is fixed")]))
# ---------------------------------------------------------------- F009
M='Oversight'
idx.append(write("F009","oversight","Daily processing, dashboard and export",[M],
useCases=[
 uc(23,"Run daily processing",[W],["Signed in as administrator"],["Actions, requests, penalties and planning are brought up to the processing date"],
  ["Administrator chooses Run daily processing and a date","App processes and shows four numbers"],["Oversight.DailyRun"],
  ["The processing date is today to today + 60 calendar days, with today filled in at first",
   "Open actions with a deadline before the date become Overdue and their Pending requests Lapsed",
   "Approved penalties with a due date before the date become Late once, with 10% surcharge rounded to whole EUR",
   "An establishment due within 14 calendar days and without an open inspection gets a Routine inspection without inspector on the due date, or the processing date if later, moved to a working day",
   "The administrator sees the four numbers; on the demo data with today they are 1, 1, 1 and 1; a second run with the same date gives 0, 0, 0 and 0",
   "It runs by itself every day at 02:00 UTC as system"],M),
 uc(1,"See the dashboard",[L,A],["Signed in as team lead or auditor"],["Nothing is changed"],
  ["User opens the dashboard","App calculates the figures from the current data"],["Oversight.Dashboard"],
  ["The dashboard shows the seven figures of BR-45, with a dash for the average when there is no inspection in the last 90 days",
   "A lead sees the figures of the own district without the establishments of an active conflict",
   "An auditor sees all figures and can filter by district"],M),
 uc(25,"Export inspections as CSV",[L,A],["Signed in as team lead or auditor"],["A CSV file is downloaded and one CSV exported line is written"],
  ["User sets a range of planned dates if wanted","User chooses Export"],["Oversight.Export"],
  ["The file has exactly the thirteen columns of BR-46, one line per inspection sorted by number, UTF-8, dates as 2026-03-01",
   "The range includes both ends and each end may be empty",
   "Values with a comma, quote or line break are quoted; a text that starts with =, +, - or @ gets a single quote in front",
   "The file holds only rows the user may see; other roles cannot export"],M)],
domainEntities=[ent(M,"CsvExport","CreatedOn:DateTime*","","BR-46; specialises System.FileDocument, removed after the download")],
businessRules=[
 br(40,"Daily processing at 02:00 UTC, or by an administrator for today to today + 60"),
 br(41,"Open actions past the deadline become Overdue; their Pending requests lapse"),
 br(42,"Approved penalties past the due date become Late with 10% surcharge, once"),
 br(43,"Establishments due within 14 days without an open inspection get a Routine inspection"),
 br(44,"Dashboard and export for team leads and auditors"),
 br(45,"Seven figures a to g from the current data"),
 br(46,"CSV columns, order and formats"),
 br(47,"CSV quoting and protection against formulas")],
businessInvariants=[
 {"id":"INV-20","rule":"The late surcharge is added once","kind":"custom","entity":"Penalties.Penalty","attribute":"AmountDue","writeActions":["Oversight.ACT_DailyRun"]}],
microflows=[mf(M,"ACT_DailyRun","Run by hand"),mf(M,"SUB_DailyRun","BR-41 to 43"),mf(M,"SCE_DailyRun","02:00 UTC"),mf(M,"DS_Dashboard","BR-45"),mf(M,"ACT_Export","BR-46")],
pages=[
 pg(M,"Dashboard","Figures","DashboardData",["Seven figures"],[],"SC-02"),
 pg(M,"Export","Export inspections","ExportForm",["Range"],["ACT_Export"],"SC-02"),
 pg(M,"DailyRun","Run daily processing","DailyRunForm",["Date","Result"],["ACT_DailyRun"],"SC-14")],
integrations=[],
openQuestions=[q("Q-11","Do the audit lines of a run by hand carry the administrator or system?","The administrator who started it; the run at 02:00 carries system")]))
json.dump({"brds":idx},open(f"{OUT}/index.json","w"),indent=1)
