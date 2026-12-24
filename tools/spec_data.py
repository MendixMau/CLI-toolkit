# One source for BRDs, plan claims, ledgers and TEST-PLAN. UC = (id,title,actors,screens,[(criterion,test)])
I,L,G,C,A,Z='Inspector','Lead','Legal','Contact','Auditor','Admin'
ALL=[I,L,G,C,A,Z]
BRDS=[
dict(id='F001',slug='core',title='Establishments, contacts, conflicts, administration, audit',module='Core',uc=[
 ('UC-00','Sign in and see only the own part',ALL,['Establishment_Overview'],[
  ('BR-03: each role sees exactly the establishments of its line; a contact without links sees none','T-01'),
  ('BR-04: a page or record outside the role cannot be opened by its address and is in no list, choice or count','T-01')]),
 ('UC-02','Add and change establishments',[L],['Establishment_Overview','Establishment_View','Establishment_Edit'],[
  ('BR-08: a new establishment gets the lead\'s district, the next E-number, no rating and a due date today + 30 days moved to a working day','T-02'),
  ('BR-50: saving over a change somebody else made meanwhile is refused with a message, and nothing is written','T-02'),
  ('BR-52: a blank mandatory field, or one of only spaces, is refused beside the field and what was typed stays','T-02')]),
 ('UC-03','Link business contacts',[Z],['Establishment_View','ContactLink_Edit'],[
  ('BR-09: a link added or removed changes what the contact sees at once','T-03'),
  ('BR-09: the same pair cannot be linked twice','T-03')]),
 ('UC-06','Declare a conflict of interest',[I,L,G],['Conflict_Overview','Conflict_Declare'],[
  ('BR-05: active at once from today; own Planned inspections there lose their inspector with an Assigned audit line','T-04'),
  ('BR-05: refused for a second active conflict, or with an own inspection there In progress or Submitted','T-04'),
  ('BR-06: inspections, samples, actions, requests and penalties of that establishment disappear for the user','T-04')]),
 ('UC-07','End a conflict of interest',[Z],['Conflict_Overview','Conflict_End'],[
  ('BR-07: only an administrator ends it, with a reason; end date today, sight returns, inspections are not given back','T-04')]),
 ('UC-22','Manage holidays and settings',[Z],['Admin_Settings','Holiday_Overview'],[
  ('BR-01: a holiday is no working day; a date can be entered once; dates already set do not move','T-05'),
  ('BR-27: base URL, rates 0 to 5000 and threshold 0 to 5000 are validated and count from the next use','T-05')]),
 ('UC-24','Read the audit trail',[A,Z],['Audit_Overview'],[
  ('BR-48: each event writes exactly one line with user, kind, number, old and new state, and the reason in the detail','T-06'),
  ('BR-49: newest first, filters on kind, number and user; an administrator does not see inspection, sample, action, extension and penalty lines','T-06')])],
 ent=dict(District='Name',UserProfile='UserName, FullName, Role; District, Account',Establishment='Code, Name, Address, Type, RiskClass, Size, CurrentRating, NextDueDate; District',ContactLink='Contact, Establishment, unique pair',Conflict='User, Establishment, Reason, StartDate, EndDate, EndReason, IsActive',Holiday='Day unique, Name',Settings='BaseUrl, AutoSync, RateCritical, RateMajor, RateMinor, Threshold, LastSequence',AuditLine='At, UserName, RecordKind, RecordNumber, Event, OldState, NewState, Detail',Counter='Kind, LastNumber',Mutex='Tick')),
dict(id='F002',slug='inspections',title='Checklists, planning, inspections, approval',module='Inspections',uc=[
 ('UC-04','Plan an inspection and assign an inspector',[L],['Inspection_Overview','Inspection_Plan'],[
  ('BR-10: a second open inspection of an establishment is refused','T-10'),
  ('BR-11: the planned date is today or a working day, not before today and at most 60 days ahead','T-10'),
  ('BR-12: other district, active conflict, rotation (last two) and a fourth inspection on one date are refused; planning without inspector works','T-10')]),
 ('UC-05','Reschedule, reassign or cancel an inspection',[L],['Inspection_View','Inspection_Plan','Reason_Popup'],[
  ('BR-12: rescheduling checks the workload of the inspector on the new date','T-11'),
  ('BR-14: cancelling needs a reason and cancels New, Retry, Failed and Rejected samples; a Sent sample stays Sent','T-11')]),
 ('UC-08','Start an inspection and answer the checklist',[I],['Inspection_View'],[
  ('BR-13: only the assigned inspector, from the planned date on; Active version and inspection date are fixed','T-12'),
  ('BR-16: answers can be saved in part while In progress, by nobody else','T-12')]),
 ('UC-11','Submit an inspection',[I],['Inspection_View'],[
  ('BR-15: refused while an answer or a remark is missing, everything is Not applicable, or a sample is New','T-12'),
  ('BR-17: score = compliant points over counted points, one decimal, minus 10 per failed sample, never below 0','T-12'),
  ('BR-18: limits 90, 75, 55; a Critical non-compliance or a failed sample caps the rating at C','T-12')]),
 ('UC-12','Approve or return an inspection',[L],['Inspection_View','Reason_Popup'],[
  ('BR-20: refused while a sample is not Completed or Cancelled','T-13'),
  ('BR-21: one action per Non-compliant answer and per failed sample, due 2, 10 or 20 working days later','T-13'),
  ('BR-22: rating and next due date of the establishment follow the table, moved to a working day','T-13'),
  ('BR-23: rating D or a Critical action plans one Follow-up 14 days later without inspector','T-13'),
  ('BR-24: the inspection closes by itself when all actions are Verified and no penalty is alive','T-14'),
  ('State table 5.1: a return needs a reason, keeps the answers and empties scores, rating and submission time','T-13')]),
 ('UC-21','Prepare and activate a checklist version',[Z],['Checklist_Overview','Checklist_View','Question_Edit'],[
  ('BR-19: one Draft at most, made as a copy of the Active version; only a Draft can be changed','T-15'),
  ('BR-19: only another administrator than the last editor activates it; the old version becomes Retired, running inspections keep theirs','T-15')])],
 ent=dict(ChecklistVersion='VersionNo, State, LastEditedBy, ActivatedBy, ActivatedOn',Question='Code, QuestionText, Severity, Points, SortOrder; version',Inspection='Number, Type, PlannedDate, State, InspectionDate, ChecklistScore, FinalScore, Rating, SubmittedAt, ApprovedBy, ApprovalDate, LastReturnReason, CancelReason; Establishment, Inspector, ChecklistVersion',Answer='Value, Remark, snapshot of the question; Inspection')),
dict(id='F003',slug='laboratory',title='Samples and the laboratory link',module='Inspections',uc=[
 ('UC-09','Take a sample and hand it in',[I],['Sample_Edit','Sample_View'],[
  ('BR-28: POST /samples with the six fields; the request id is made once and kept for every attempt','T-16'),
  ('BR-29: no answer in 5 seconds is a technical failure and the user sees the outcome within 10 seconds','T-16'),
  ('BR-30: 200 or 202 Sent, other 4xx Rejected with the laboratory\'s message, technical failure Retry','T-16')]),
 ('UC-10','Synchronise and handle failed or rejected samples',[I,L,Z],['LabLog_Overview','Sample_View','Reason_Popup'],[
  ('BR-31: the fourth technical failure makes the sample Failed; handing in again starts at attempt 1 with the same request id','T-17'),
  ('BR-28: a Rejected sample can be corrected and gets a new request id when handed in again','T-16'),
  ('BR-32: one attempt per Retry sample, then one fetch since the last sequence; a failed fetch changes nothing and says so','T-17'),
  ('BR-33: first result counts; repeats are Duplicate, unknown or settled samples Ignored; the last sequence follows the answer','T-17'),
  ('BR-34: one log line per attempt, per fetch and per event; read by administrators, auditors and who sees the sample','T-17'),
  ('BR-17: a result that arrives while Submitted recalculates final score and rating','T-17')])],
 ent=dict(Sample='Number, ProductName, TestType, TakenAt, State, RequestId, LabReference, Attempts, HandedInAt, Result, MeasuredValue, LimitValue, Unit, LastError, CancelReason; Inspection',LabLogLine='At, Call, SampleNumber, Attempt, Outcome, HttpStatus, Detail; Sample',LabEvent='EventId unique'),
 integ=[dict(name='LabLink',type='REST',realTarget='Core.Settings.BaseUrl, sources/mock/README.md',stubBehaviour='none: real calls, the supplied mock in tests')]),
dict(id='F004',slug='actions',title='Corrective actions and extensions',module='Inspections',uc=[
 ('UC-13','See the own establishments, results and penalties',[C],['MyEstablishments','Inspection_View'],[
  ('BR-03: a contact sees Approved and Closed results, non-compliant answers, actions, requests and Approved, Late or Settled penalties of linked establishments; no samples, conflicts or approver names','T-20')]),
 ('UC-14','Report a corrective action as done',[C],['Action_View','Reason_Popup'],[
  ('State table 5.3: Open or Overdue becomes Reported with a mandatory note; a Pending request lapses','T-18')]),
 ('UC-15','Verify or reject a reported action',[I,L],['Action_Overview','Action_View','Reason_Popup'],[
  ('State table 5.3: verify, or reject with a reason, back to Open up to the deadline day and to Overdue after it','T-18')]),
 ('UC-16','Ask for an extension',[C],['Action_View','Extension_Ask'],[
  ('BR-25: once per action, Open, Major or Minor, not past the deadline; a working day at most 10 working days later; reason mandatory','T-19')]),
 ('UC-17','Decide on an extension',[L],['Action_View','Reason_Popup'],[
  ('BR-26: granting moves the deadline and writes two audit lines; refusing needs a reason; no grant for a date before today','T-19')])],
 ent=dict(CorrectiveAction='Number, Description, Severity, Deadline, State, CompletionNote, LastRejectionReason; Inspection',ExtensionRequest='RequestedDeadline, Reason, State, DecidedBy, DecisionReason; CorrectiveAction')),
dict(id='F005',slug='penalties',title='Penalties',module='Enforcement',uc=[
 ('UC-18','Create and propose a penalty',[G],['Penalty_Overview','Penalty_View','Penalty_Edit'],[
  ('BR-35: only for an Approved inspection with an Overdue action and no other live penalty; checked again when proposed','T-30'),
  ('BR-36: B x F x R x D x A rounded once, at most 5,000; 1,113.75 gives 1,114 and with p = -10 gives 1,002; a reason when p is not 0','T-30'),
  ('State table 5.4: only the creator changes, proposes, cancels a Draft or withdraws a proposal; motivation mandatory','T-30')]),
 ('UC-19','Approve or return a penalty',[G,L],['Penalty_View','Reason_Popup'],[
  ('BR-37: another legal officer; below the threshold Approved, else Awaiting second approval','T-31'),
  ('BR-38: second approval by a lead of the district who did not approve the inspection','T-31'),
  ('BR-39: final approval date today, due date 30 days later, amount due = amount','T-31')]),
 ('UC-20','Settle a penalty',[G],['Penalty_View','Penalty_Settle'],[
  ('State table 5.4: settlement date mandatory, not in the future, not before the final approval; may close the inspection','T-32')])],
 ent=dict(Penalty='Number, State, BaseAmount, SizeFactor, RepeatSurcharge, WorkingDaysOverdue, AdjustmentPct, AdjustmentReason, Motivation, Amount, ProposedBy, FirstApprover, SecondApprover, FinalApprovalDate, DueDate, LateSurcharge, AmountDue, LastReturnReason, SettledOn; Inspection, Creator (stored in the Inspections domain model)')),
dict(id='F006',slug='operations',title='Start, dashboard, export, daily processing, running the app',module='Enforcement',uc=[
 ('UC-01','See the dashboard',[L,A],['Dashboard'],[
  ('BR-45: figures a to g from current data; the auditor filters by district; an establishment in conflict does not count for the lead','T-34')]),
 ('UC-23','Run daily processing',[Z],['DailyProcessing'],[
  ('BR-40: by itself at 02:00 UTC, or by hand for today up to 60 days ahead, with four counts; a second run changes nothing','T-33'),
  ('BR-41: Open actions past the deadline become Overdue and their Pending request lapses','T-33'),
  ('BR-42: Approved penalties past the due date become Late once with 10% surcharge','T-33'),
  ('BR-43: a Routine inspection is planned for each establishment due within 14 days without an open one','T-33')]),
 ('UC-25','Export inspections as CSV',[L,A],['Inspection_Overview'],[
  ('BR-46: exactly the 13 columns, sorted by number, an optional range of planned dates, only rows the user may see','T-35'),
  ('BR-47: quoting, doubled quotes and a single quote before = + - @','T-35')]),
 ('UC-26','Start with what waits for me',ALL,['Home'],[
  ('SC-01: each role finds its own waiting work after signing in and opens it with one tap','T-36')]),
 ('UC-27','Start, stop and restart the app with the demo data',[Z],[],[
  ('README demo data: exactly the listed records after a fresh start, at most one audit line','T-39'),
  ('Run contract: start.sh prints READY; --keep-data keeps every change; stop.sh ends with 0','T-37'),
  ('BR-51: two presses at the same moment carry an action out once','T-38')])],
 ent=dict(PenaltyForm='non-persistent form',DashboardView='non-persistent figures',DailyRun='non-persistent date and counts',ExportFilter='non-persistent range')),
]
MODS={'Core':['F001'],'Inspections':['F002','F003','F004'],'Enforcement':['F005','F006']}
FLOW={
'UC-00':['Opens the app and signs in','The app shows the menu of the role','Each list shows only the rows of BR-03 and BR-06'],
'UC-01':['Opens Dashboard','The app calculates figures a to g','The auditor picks a district and the figures follow'],
'UC-02':['Opens Establishments, taps New or a row','Fills in name, address, type, risk class and size','Saves; the app checks and stores it, or marks what is wrong'],
'UC-03':['Opens an establishment','Taps Link a contact and picks one','The contact sees the establishment at once; Remove ends it'],
'UC-04':['Taps Plan inspection','Picks establishment, date and, if wished, an inspector','The app checks BR-10 to BR-12 and plans it'],
'UC-05':['Opens a Planned inspection','Taps Reschedule, Assign or Cancel','The app checks again and changes it'],
'UC-06':['Opens Conflicts, taps Declare','Picks the establishment and gives a reason','The app hides everything of that establishment'],
'UC-07':['Opens an active conflict','Taps End and gives a reason','Sight returns to the user'],
'UC-08':['Opens the inspection on the tablet and taps Start','Taps Compliant, Non-compliant or N/A per question','Types a remark at a Non-compliant answer; each tap is kept'],
'UC-09':['Taps Add sample and fills it in','Taps Hand in','The app calls the laboratory and shows Sent, Retry or Rejected'],
'UC-10':['Taps Synchronise with laboratory','The app retries, then fetches results','A summary with numbers appears; Failed and Rejected samples offer Hand in again and Cancel'],
'UC-11':['Taps Submit','The app checks BR-15','Score and rating appear and the lead sees it waiting'],
'UC-12':['Opens a Submitted inspection','Reads answers, samples and score','Approves, or returns it with a reason'],
'UC-13':['Opens My establishments on the phone','Reads rating, open actions with deadlines and penalties','Opens a result'],
'UC-14':['Opens an action','Taps Report done and writes a note','The action is Reported'],
'UC-15':['Opens a Reported action','Verifies it, or rejects it with a reason','The inspection may close'],
'UC-16':['Opens an Open action','Taps Ask for an extension, picks a date and gives a reason','The request is Pending'],
'UC-17':['Opens a Pending request','Grants, or refuses with a reason','The deadline moves, or stays'],
'UC-18':['Opens an Approved inspection with an Overdue action','Taps Create penalty; the app calculates','Adds motivation and adjustment, then proposes'],
'UC-19':['Opens a Proposed penalty','Reads every factor','Approves, or returns it with a reason; a lead gives the second approval when needed'],
'UC-20':['Opens an Approved or Late penalty','Enters the settlement date','The penalty is Settled and the inspection may close'],
'UC-21':['Starts a Draft from the Active version','Adds, changes or removes questions','Another administrator activates it'],
'UC-22':['Opens Holidays or Settings','Adds, removes or changes','The app checks and stores'],
'UC-23':['Opens Daily processing','Gives a processing date','Reads the four counts'],
'UC-24':['Opens Audit trail','Filters on kind, number or user','Reads the lines, newest first'],
'UC-25':['Opens Inspections','Gives a range of planned dates, or none','Downloads the CSV'],
'UC-26':['Signs in','Reads what waits','Opens the first item'],
'UC-27':['Runs run/start.sh with DEMO_PW','Uses the app','Runs run/stop.sh, then run/start.sh --keep-data']}
QS={'F001': [('Q1', 'BR-06 lets the other data of the establishment be shown or hidden: which?', 'Shown, read only; everything below it is hidden')], 'F002': [('Q1', 'BR-12c says the last two inspections "by inspection date"; when fewer than two exist, does rotation block?', 'No: rotation needs two finished inspections, both by this inspector'), ('Q2', 'BR-12d: does the inspection itself count when it is rescheduled or reassigned?', 'It is left out of the count and then added: at most three with this one')], 'F003': [('Q1', 'BR-32: does a sample whose inspection was cancelled still get its result?', 'Yes, a Sent sample is Completed, with no effect on scores (BR-14)'), ('Q2', 'A 2xx or 3xx status other than 200 and 202?', 'Technical failure: an answer that cannot be read as the contract says')], 'F004': [('Q1', 'May a contact ask for an extension on the deadline day itself?', 'Yes: "today is not later than the deadline"')], 'F005': [('Q1', 'BR-36 R: does a settled penalty of the same inspection count as another penalty?', 'Yes, any other penalty of the establishment with final approval in the last 24 months'), ('Q2', 'Who cancels a Draft when the creator has a conflict?', 'Any other legal officer without a conflict (table 5.4)')], 'F006': [('Q1', 'BR-42 with a run date in the future: does the surcharge stay after it?', 'Yes, the run writes what it finds (BR-40)')]}
BRN={'F001': [1, 3, 4, 5, 6, 7, 8, 9, 27, 48, 49, 50, 52], 'F002': [2, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24], 'F003': [28, 29, 30, 31, 32, 33, 34], 'F004': [25, 26], 'F005': [35, 36, 37, 38, 39], 'F006': [40, 41, 42, 43, 44, 45, 46, 47, 51]}
