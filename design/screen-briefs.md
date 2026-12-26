**40 of 40 screens briefed, 25 of 25 use cases traced**

# Screen briefs

Source: analysis/knowledge-base/brd/*.json. Wireframes: design/wireframes/.

## Coverage matrix

| Object | Action | Role | Use case | Screen |
|---|---|---|---|---|
| Oversight | Filter by district | Team lead, Auditor | UC-01 See the dashboard | Oversight.Dashboard |
| Establishments | Add establishment | Team lead | UC-02 Add and change establishments | Establishments.Establishment_Overview |
| Establishments.Establishment | Plan inspection | Team lead | UC-02 Add and change establishments | Establishments.Establishment_Detail |
| Establishments.Establishment | Save | Team lead | UC-02 Add and change establishments | Establishments.Establishment_Edit |
| Core | Change settings | Administrator | UC-03 Link business contacts | Core.Administration |
| Establishments | Add establishment | Administrator | UC-03 Link business contacts | Establishments.Establishment_Overview |
| Establishments.Establishment | Plan inspection | Administrator | UC-03 Link business contacts | Establishments.Establishment_Detail |
| Establishments.Establishment | Save | Administrator | UC-03 Link business contacts | Establishments.ContactLink_New |
| Establishments.Establishment | Plan inspection | Team lead | UC-04 Plan an inspection and assign an inspector | Establishments.Establishment_Detail |
| Inspections | Plan inspection | Team lead | UC-04 Plan an inspection and assign an inspector | Inspections.Inspection_Overview |
| Establishments.Establishment | Plan | Team lead | UC-04 Plan an inspection and assign an inspector | Inspections.Inspection_Plan |
| Inspections.Inspection | Save | Team lead | UC-04 Plan an inspection and assign an inspector | Inspections.Inspection_Assign |
| Inspections.Inspection | Save | Team lead | UC-05 Reschedule, reassign or cancel an inspection | Inspections.Inspection_Assign |
| Inspections.Inspection | Save | Team lead | UC-05 Reschedule, reassign or cancel an inspection | Inspections.Inspection_Reschedule |
| Inspections.Inspection | Cancel inspection | Team lead | UC-05 Reschedule, reassign or cancel an inspection | Inspections.Inspection_Reason |
| Inspections.Inspection | Submit inspection | Team lead | UC-05 Reschedule, reassign or cancel an inspection | Inspections.Inspection_Detail |
| Establishments.Establishment | Plan inspection | Inspector, Team lead, Legal officer | UC-06 Declare a conflict of interest | Establishments.Establishment_Detail |
| Establishments | Declare conflict | Inspector, Team lead, Legal officer | UC-06 Declare a conflict of interest | Establishments.Conflict_Overview |
| Establishments | Declare | Inspector, Team lead, Legal officer | UC-06 Declare a conflict of interest | Establishments.Conflict_New |
| Establishments | Declare conflict | Administrator | UC-07 End a conflict of interest | Establishments.Conflict_Overview |
| Establishments.Conflict | End conflict | Administrator | UC-07 End a conflict of interest | Establishments.Conflict_End |
| Inspections.Inspection | Submit inspection | Inspector | UC-08 Start an inspection and answer the checklist | Inspections.Inspection_Detail |
| Inspections.Inspection | Submit inspection | Inspector | UC-09 Take a sample and hand it in | Inspections.Inspection_Detail |
| Laboratory.Sample | Hand in | Inspector | UC-09 Take a sample and hand it in | Laboratory.Sample_Detail |
| Inspections.Inspection | Save | Inspector | UC-09 Take a sample and hand it in | Laboratory.Sample_Edit |
| Laboratory.Sample | Hand in | Inspector, Team lead, Administrator | UC-10 Synchronise with the laboratory | Laboratory.Sample_Detail |
| Laboratory.Sample | Cancel sample | Inspector, Team lead, Administrator | UC-10 Synchronise with the laboratory | Laboratory.Sample_Cancel |
| Laboratory | Synchronise with laboratory | Inspector, Team lead, Administrator | UC-10 Synchronise with the laboratory | Laboratory.LabLog_Overview |
| Core | Open the first waiting record | Inspector | UC-11 Submit an inspection | Core.Home |
| Inspections.Inspection | Submit inspection | Inspector | UC-11 Submit an inspection | Inspections.Inspection_Detail |
| Core | Open the first waiting record | Team lead | UC-12 Approve or return an inspection | Core.Home |
| Inspections.Inspection | Cancel inspection | Team lead | UC-12 Approve or return an inspection | Inspections.Inspection_Reason |
| Inspections.Inspection | Submit inspection | Team lead | UC-12 Approve or return an inspection | Inspections.Inspection_Detail |
| Inspections | Open the action with the nearest deadline | Business contact | UC-13 See the own establishments, results and penalties | Inspections.MyEstablishments |
| Inspections.Inspection | Open an action | Business contact | UC-13 See the own establishments, results and penalties | Inspections.MyInspection |
| Inspections | Open the action with the nearest deadline | Business contact | UC-14 Report a corrective action as done | Inspections.MyEstablishments |
| Inspections | Open an action | Business contact | UC-14 Report a corrective action as done | Inspections.Action_Overview |
| Inspections.CorrectiveAction | Report as done | Business contact | UC-14 Report a corrective action as done | Inspections.Action_Detail |
| Inspections.CorrectiveAction | Report as done | Business contact | UC-14 Report a corrective action as done | Inspections.Action_Report |
| Core | Open the first waiting record | Inspector, Team lead | UC-15 Verify or reject a reported action | Core.Home |
| Inspections | Open an action | Inspector, Team lead | UC-15 Verify or reject a reported action | Inspections.Action_Overview |
| Inspections.CorrectiveAction | Report as done | Inspector, Team lead | UC-15 Verify or reject a reported action | Inspections.Action_Detail |
| Inspections.CorrectiveAction | Reject | Inspector, Team lead | UC-15 Verify or reject a reported action | Inspections.Action_Reason |
| Inspections.CorrectiveAction | Report as done | Business contact | UC-16 Ask for an extension | Inspections.Action_Detail |
| Inspections.CorrectiveAction | Ask for more time | Business contact | UC-16 Ask for an extension | Inspections.Extension_New |
| Core | Open the first waiting record | Team lead | UC-17 Decide on an extension | Core.Home |
| Inspections.CorrectiveAction | Report as done | Team lead | UC-17 Decide on an extension | Inspections.Action_Detail |
| Inspections.CorrectiveAction | Reject | Team lead | UC-17 Decide on an extension | Inspections.Action_Reason |
| Penalties | Open a penalty | Legal officer | UC-18 Create and propose a penalty | Penalties.Penalty_Overview |
| Penalties.Penalty | Approve | Legal officer | UC-18 Create and propose a penalty | Penalties.Penalty_Detail |
| Penalties.Penalty | Save | Legal officer | UC-18 Create and propose a penalty | Penalties.Penalty_Edit |
| Core | Open the first waiting record | Legal officer, Team lead | UC-19 Approve or return a penalty | Core.Home |
| Penalties | Open a penalty | Legal officer, Team lead | UC-19 Approve or return a penalty | Penalties.Penalty_Overview |
| Penalties.Penalty | Approve | Legal officer, Team lead | UC-19 Approve or return a penalty | Penalties.Penalty_Detail |
| Penalties.Penalty | Return | Legal officer, Team lead | UC-19 Approve or return a penalty | Penalties.Penalty_Reason |
| Penalties | Open a penalty | Legal officer | UC-20 Settle a penalty | Penalties.Penalty_Overview |
| Penalties.Penalty | Approve | Legal officer | UC-20 Settle a penalty | Penalties.Penalty_Detail |
| Penalties.Penalty | Settle | Legal officer | UC-20 Settle a penalty | Penalties.Penalty_Settle |
| Checklists | Start a draft | Administrator | UC-21 Prepare and activate a checklist version | Checklists.Checklist_Overview |
| Checklists.ChecklistVersion | Activate | Administrator | UC-21 Prepare and activate a checklist version | Checklists.Checklist_Detail |
| Checklists.Question | Save | Administrator | UC-21 Prepare and activate a checklist version | Checklists.Question_Edit |
| Core | Change settings | Administrator | UC-22 Manage holidays and settings | Core.Administration |
| Core | Save | Administrator | UC-22 Manage holidays and settings | Core.Holiday_New |
| Core.AppSettings | Save | Administrator | UC-22 Manage holidays and settings | Core.Settings_Edit |
| Core | Change settings | Administrator | UC-23 Run daily processing | Core.Administration |
| Oversight | Run daily processing | Administrator | UC-23 Run daily processing | Oversight.DailyRun |
| Core | Filter | Auditor, Administrator | UC-24 Read the audit trail | Core.AuditTrail |
| Inspections | Plan inspection | Team lead, Auditor | UC-25 Export inspections as CSV | Inspections.Inspection_Overview |
| Oversight | Download CSV | Team lead, Auditor | UC-25 Export inspections as CSV | Oversight.Export |

## Use cases without a screen

None.

## Screens without a use case

None.

## Briefs

### 1. Core.Home (Start)

- Job: See what waits for me. Roles: every role (one part per role). Use cases: UC-11, UC-12, UC-15, UC-17, UC-19.
- Primary action: Open the first waiting record
- Page type: Role inbox
- Contents: Submitted inspections, Planned without inspector, Extension requests, Penalties for second approval, My inspections, Reported actions, My draft penalties, Proposed penalties
- States: empty: Each part says that nothing waits, for example "No inspections wait for your approval."; loading: grid rows load under a page head that is there at once; error: n/a: read only; no permission: not in the menu, address refused
- Volume: 0 to 20 rows a part
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 2. Core.Administration (Administration)

- Job: Keep settings and holidays right. Roles: Administrator. Use cases: UC-22, UC-23, UC-03.
- Primary action: Change settings
- Page type: Overview
- Contents: Laboratory address, Automatic synchronisation, Rate Critical (EUR), Rate Major (EUR), Rate Minor (EUR), Second approval from (EUR), Change settings, Date, Name, Remove holiday, Add holiday, Daily processing, Contact links, at the establishment, Laboratory log
- States: empty: Holidays: "No holidays yet. Only weekends count as days off."; loading: grid rows load under a page head that is there at once; error: Removing a holiday somebody else removed: "This holiday no longer exists."; no permission: not in the menu, address refused
- Volume: 20 holidays
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 3. Core.Holiday_New (Add holiday)

- Job: Add a day off. Roles: Administrator. Use cases: UC-22.
- Primary action: Save
- Page type: Popup form
- Contents: Date, Name, Save, Close form
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: A date that is already in the list: "This date is already a holiday."; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 4. Core.Settings_Edit (Change settings)

- Job: Change rates or the laboratory address. Roles: Administrator. Use cases: UC-22.
- Primary action: Save
- Page type: Popup form
- Contents: Laboratory address, Automatic synchronisation, Rate per Critical action (EUR), Rate per Major action (EUR), Rate per Minor action (EUR), Second approval from (EUR), Save, Close form
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: The record was changed by somebody else: a message says so, what was typed stays, nothing is saved. A rate outside 0 to 5,000 is marked at the field.; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 5. Core.AuditTrail (Audit trail)

- Job: Find out who did what. Roles: Auditor, Administrator (fewer kinds). Use cases: UC-24.
- Primary action: Filter
- Page type: List
- Contents: Record kind, Record number, User, Time (UTC), User name, Kind, Number, Event, Old state, New state, Detail
- States: empty: "No audit lines match these filters."; loading: grid rows load under a page head that is there at once; error: not a page with actions; no permission: not in the menu, address refused
- Volume: thousands, 20 a page
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 6. Establishments.Establishment_Overview (Establishments)

- Job: Find an establishment. Roles: all but Business contact. Use cases: UC-02, UC-03.
- Primary action: Add establishment
- Page type: List
- Contents: Add establishment, Search code, Search name, District filter, Rating filter, Code, Name, District, Risk class, Rating, Next due
- States: empty: "No establishments match."; loading: grid rows load under a page head that is there at once; error: n/a: read only; no permission: not in the menu, address refused
- Volume: hundreds, 20 a page
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 7. Establishments.Establishment_Detail (Establishment)

- Job: See one establishment and what happens there. Roles: all but Business contact. Use cases: UC-02, UC-03, UC-04, UC-06.
- Primary action: Plan inspection
- Page type: Record page
- Contents: Plan inspection, Edit, Declare conflict, Next due date, Current rating, Risk class, Size, Type, District, Address, Number, Inspection type, State, Planned, Final score, Inspection rating, Contact, Linked on, Add contact, Remove contact
- States: empty: "No inspections yet", "No contacts yet".; loading: grid rows load under a page head that is there at once; error: Removing a link somebody else removed: "This link no longer exists."; no permission: not in the menu, address refused
- Volume: one record, up to 40 inspections
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 8. Establishments.Establishment_Edit (Change establishment)

- Job: Record the data of an establishment. Roles: Team lead. Use cases: UC-02.
- Primary action: Save
- Page type: Popup form
- Contents: Name, Address, Type, Risk class, Size, Save, Close form
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: The record was changed by somebody else: a message says so, what was typed stays, nothing is saved. An empty mandatory field is marked: "Enter a name."; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 9. Establishments.ContactLink_New (Add business contact)

- Job: Give a contact sight of an establishment. Roles: Administrator. Use cases: UC-03.
- Primary action: Save
- Page type: Popup form
- Contents: Business contact, Save, Close form
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: The same pair again: "This contact is already linked to this establishment."; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 10. Establishments.Conflict_Overview (Conflicts of interest)

- Job: See which establishments are closed to me. Roles: all but Business contact. Use cases: UC-06, UC-07.
- Primary action: Declare conflict
- Page type: List
- Contents: Declare conflict, Establishment, Person, Active, Since, Until, Reason, End reason, End conflict
- States: empty: "No conflicts of interest declared."; loading: grid rows load under a page head that is there at once; error: n/a: read only; no permission: not in the menu, address refused
- Volume: tens
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 11. Establishments.Conflict_New (Declare a conflict of interest)

- Job: Step away from an establishment. Roles: Inspector, Team lead, Legal officer. Use cases: UC-06.
- Primary action: Declare
- Page type: Popup form
- Contents: Establishment, Reason, Declare, Close form
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: With an own inspection In progress or Submitted: "You have inspection I-0008 under way here. A team lead must cancel or approve it first." Second active conflict: "You already declared a conflict for this establishment."; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 12. Establishments.Conflict_End (End conflict of interest)

- Job: Give a person sight again. Roles: Administrator. Use cases: UC-07.
- Primary action: End conflict
- Page type: Popup form
- Contents: Reason for ending, End conflict, Close form
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: Already ended: "This conflict has changed. It has already ended."; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 13. Checklists.Checklist_Overview (Checklists)

- Job: See which checklist counts. Roles: Administrator, Auditor. Use cases: UC-21.
- Primary action: Start a draft
- Page type: List
- Contents: Start a draft, Version, Version state, Activated on, Activated by, Last changed by
- States: empty: not possible: one version is always Active; loading: grid rows load under a page head that is there at once; error: A draft exists: "There is already a draft, version 3."; no permission: not in the menu, address refused
- Volume: tens
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 14. Checklists.Checklist_Detail (Checklist version)

- Job: Prepare or read a version. Roles: Administrator, Auditor. Use cases: UC-21.
- Primary action: Activate
- Page type: Record page
- Contents: Add question, Next step, Order, Question code, Text, Severity, Points, Edit question, Remove question, Activate
- States: empty: "No questions yet. Add at least one before the version can be activated."; loading: grid rows load under a page head that is there at once; error: Activating the own draft: "You changed this draft last. Another administrator must activate it."; no permission: not in the menu, address refused
- Volume: up to 40 questions
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 15. Checklists.Question_Edit (Question)

- Job: Word one question. Roles: Administrator. Use cases: UC-21.
- Primary action: Save
- Page type: Popup form
- Contents: Code, Text, Severity, Points, Order, Save, Close form
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: The record was changed by somebody else: a message says so, what was typed stays, nothing is saved. A code used in this version: "Q9 is already used in this version." Points outside 1 to 25 are marked.; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 16. Inspections.Inspection_Overview (Inspections)

- Job: Find an inspection. Roles: Inspector, Team lead, Legal officer, Auditor. Use cases: UC-04, UC-25.
- Primary action: Plan inspection
- Page type: List
- Contents: Plan inspection, Export as CSV, Search number, Search establishment, State filter, Inspector filter, Number, Establishment, Type, State, Planned, Inspector, Final score, Rating
- States: empty: "No inspections match."; loading: grid rows load under a page head that is there at once; error: n/a: read only; no permission: not in the menu, address refused
- Volume: thousands, 20 a page
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 17. Inspections.Inspection_Plan (Plan inspection)

- Job: Put a visit in the calendar. Roles: Team lead. Use cases: UC-04.
- Primary action: Plan
- Page type: Popup form
- Contents: Establishment, Planned date, Inspector, Plan, Close form
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: "This establishment already has an open inspection, I-0008.", "The planned date must be a working day.", or why the inspector cannot be chosen (district, conflict, rotation, workload).; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 18. Inspections.Inspection_Assign (Assign inspector)

- Job: Choose who goes. Roles: Team lead. Use cases: UC-04, UC-05.
- Primary action: Save
- Page type: Popup form
- Contents: Inspector, Save, Close form
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: Why this person cannot go, for example "Tomas Iriarte did the last two inspections here. Choose somebody else."; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 19. Inspections.Inspection_Reschedule (Reschedule inspection)

- Job: Move a visit. Roles: Team lead. Use cases: UC-05.
- Primary action: Save
- Page type: Popup form
- Contents: New planned date, Save, Close form
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: "The planned date must be a working day.", "Yuna Hale already has three inspections on that day."; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 20. Inspections.Inspection_Reason (Cancel or return inspection)

- Job: Say why. Roles: Team lead. Use cases: UC-05, UC-12.
- Primary action: Cancel inspection
- Page type: Popup form
- Contents: Reason, Cancel inspection, Close form, Return inspection
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: An empty reason is marked: "Enter a reason."; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 21. Inspections.Inspection_Detail (Inspection)

- Job: Do or judge one inspection in one place. Roles: Inspector, Team lead, Legal officer, Auditor. Use cases: UC-08, UC-11, UC-12, UC-05, UC-09.
- Primary action: Submit inspection
- Page type: Record page, tablet first
- Contents: Go to the next open question, Next step, Answer Compliant, Answer Non-compliant, Answer Not applicable, Remark Q2, Submit inspection, Take sample, Checklist score, Final score, Rating, Establishment, Planned date, Inspection date, Inspector, Type, Checklist version, Approve, Return, Assign inspector, Reschedule, Cancel inspection, Start inspection, Create penalty, Samples, Actions, Penalty, Last return reason, Cancellation reason
- States: empty: Not started: "The checklist appears when the inspection is started." Samples: "No samples taken."; loading: grid rows load under a page head that is there at once; error: "This inspection has changed. Reload the page and try again." Submitting: "3 questions have no answer: Q2, Q5, Q7."; no permission: The address of an inspection the user may not see opens an empty page with a sentence, no data.
- Volume: 8 to 40 answers, up to 10 samples, up to 20 actions
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 22. Inspections.MyEstablishments (My establishments)

- Job: See how my businesses stand. Roles: Business contact. Use cases: UC-13, UC-14.
- Primary action: Open the action with the nearest deadline
- Page type: Card list, phone first
- Contents: Rating, Address, Open actions, Results, Penalties
- States: empty: "No establishment is linked to your account. Contact the Harrowmere Food Safety Service."; loading: grid rows load under a page head that is there at once; error: n/a: read only; no permission: not in the menu, address refused
- Volume: 1 to 10 establishments
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 23. Inspections.MyInspection (Inspection result)

- Job: Read what was found. Roles: Business contact. Use cases: UC-13.
- Primary action: Open an action
- Page type: Record page, phone first
- Contents: Inspection date, Final score, Rating, State, Findings, Actions
- States: empty: "Nothing was found that needs attention."; loading: grid rows load under a page head that is there at once; error: n/a: read only; no permission: not in the menu, address refused
- Volume: up to 20 findings
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 24. Inspections.Action_Overview (Corrective actions)

- Job: Find actions that need attention. Roles: all but Administrator. Use cases: UC-14, UC-15.
- Primary action: Open an action
- Page type: List
- Contents: State filter, Number, Establishment, Description, Severity, Deadline, State
- States: empty: "No corrective actions match."; loading: grid rows load under a page head that is there at once; error: n/a: read only; no permission: not in the menu, address refused
- Volume: thousands, 20 a page
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 25. Inspections.Action_Detail (Corrective action)

- Job: Finish one action. Roles: all but Administrator. Use cases: UC-14, UC-15, UC-16, UC-17.
- Primary action: Report as done
- Page type: Record page, phone first
- Contents: Report as done, Next step, Deadline, Severity, Establishment, Inspection, Completion note, Last rejection, Requested deadline, Request state, Reason, Decision reason, Ask for more time, Verify, Reject, Grant extension, Refuse extension
- States: empty: "No extension was asked for."; loading: grid rows load under a page head that is there at once; error: "This action has changed. Reload the page and try again."; no permission: not in the menu, address refused
- Volume: one record, one request
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 26. Inspections.Action_Report (Report as done)

- Job: Tell what was done. Roles: Business contact. Use cases: UC-14.
- Primary action: Report as done
- Page type: Popup form
- Contents: What was done, Report as done, Close form
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: An empty note is marked: "Describe what was done."; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 27. Inspections.Action_Reason (Reject report or refuse extension)

- Job: Say why. Roles: Inspector, Team lead. Use cases: UC-15, UC-17.
- Primary action: Reject
- Page type: Popup form
- Contents: Reason, Reject, Close form, Refuse
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: An empty reason is marked: "Enter a reason."; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 28. Inspections.Extension_New (Ask for more time)

- Job: Get a later deadline. Roles: Business contact. Use cases: UC-16.
- Primary action: Ask for more time
- Page type: Popup form
- Contents: New deadline, Reason, Ask for more time, Close form
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: "The new deadline must be a working day after 08 Jan 2027 and at most 10 working days later."; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 29. Laboratory.Sample_Detail (Sample)

- Job: Get one sample to a result. Roles: Inspector, Team lead, Legal officer, Auditor. Use cases: UC-09, UC-10.
- Primary action: Hand in
- Page type: Record page
- Contents: Edit sample, Hand in, Cancel sample, Synchronise with laboratory, Next step, Inspection, Test, Taken at (UTC), Attempts, Laboratory reference, Handed in at (UTC), Last error, Result, Measured value, Limit, Unit, Time (UTC), Call, Attempt, Outcome, HTTP status, Detail
- States: empty: "Not handed in yet."; loading: The button is blocked while the laboratory is called, at most 5 seconds.; error: "The laboratory did not answer. The sample is tried again at the next synchronisation." or the message of the laboratory.; no permission: not in the menu, address refused
- Volume: one record, up to 20 log lines
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 30. Laboratory.Sample_Edit (Take or change sample)

- Job: Record a sample on the spot. Roles: Inspector. Use cases: UC-09.
- Primary action: Save
- Page type: Popup form, tablet first
- Contents: Product name, Test type, Taken at (UTC), Save, Close form
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: "The time taken cannot be in the future.", "Enter a product name."; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 31. Laboratory.Sample_Cancel (Cancel sample)

- Job: Stop with a sample. Roles: Inspector, Team lead. Use cases: UC-10.
- Primary action: Cancel sample
- Page type: Popup form
- Contents: Reason, Cancel sample, Back
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: "This sample has changed. It was sent in the meantime and can no longer be cancelled."; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 32. Laboratory.LabLog_Overview (Laboratory log)

- Job: See whether the link works. Roles: Administrator, Auditor. Use cases: UC-10.
- Primary action: Synchronise with laboratory
- Page type: List
- Contents: Synchronise with laboratory, Time (UTC), Call, Sample, Attempt, Outcome, HTTP status, Detail
- States: empty: "The laboratory has not been called yet."; loading: grid rows load under a page head that is there at once; error: "Fetching results failed. The laboratory did not answer. Try again later."; no permission: not in the menu, address refused
- Volume: thousands, 20 a page
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 33. Penalties.Penalty_Overview (Penalties)

- Job: Find a penalty. Roles: Legal officer, Team lead, Auditor. Use cases: UC-18, UC-19, UC-20.
- Primary action: Open a penalty
- Page type: List
- Contents: Search number, State filter, Number, Establishment, State, Due date, Amount due (EUR)
- States: empty: "No penalties match. A penalty starts at an inspection with an overdue action."; loading: grid rows load under a page head that is there at once; error: n/a: read only; no permission: not in the menu, address refused
- Volume: hundreds, 20 a page
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 34. Penalties.Penalty_Detail (Penalty)

- Job: Judge one penalty with every factor in sight. Roles: Legal officer, Team lead, Auditor. Use cases: UC-18, UC-19, UC-20.
- Primary action: Approve
- Page type: Record page
- Contents: Approve, Return, Next step, Amount (EUR), Base for the overdue actions (EUR), Size factor, Repeat factor, Working days overdue, Adjustment (%), Adjustment reason, Motivation, Last return reason, Final approval date, Due date, Late surcharge (EUR), Amount due (EUR), Settled on, Proposed by, First approval by, Second approval by, Inspection, Withdraw, Edit draft, Propose, Cancel draft, Give second approval, Settle
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: "You proposed this penalty. Another legal officer must approve it.", "There is no overdue action any more. Cancel this draft."; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 35. Penalties.Penalty_Edit (Change penalty)

- Job: Set adjustment and motivation. Roles: Legal officer (creator). Use cases: UC-18.
- Primary action: Save
- Page type: Popup form
- Contents: Adjustment (%), Reason for the adjustment, Motivation, Save, Close form
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: "Enter a reason for the adjustment.", "Enter a whole number from -20 to 20."; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 36. Penalties.Penalty_Reason (Return or withdraw penalty)

- Job: Say why. Roles: Legal officer, Team lead. Use cases: UC-19.
- Primary action: Return
- Page type: Popup form
- Contents: Reason, Return, Close form, Withdraw
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: An empty reason is marked: "Enter a reason."; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 37. Penalties.Penalty_Settle (Settle penalty)

- Job: Record the payment. Roles: Legal officer. Use cases: UC-20.
- Primary action: Settle
- Page type: Popup form
- Contents: Settled on, Settle, Close form
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: "The settlement date cannot be in the future or before the final approval date, 25 Nov 2026."; no permission: not in the menu, address refused
- Volume: one record
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 38. Oversight.Dashboard (Dashboard)

- Job: See where the service stands. Roles: Team lead, Auditor. Use cases: UC-01.
- Primary action: Filter by district
- Page type: Dashboard
- Contents: District, Overdue actions, Average final score, last 90 days, Establishments past their due date, Samples waiting more than 5 days, Penalties to be paid (EUR), Planned, In progress, Submitted, Approved, Closed, Cancelled, Rating A, Rating B, Rating C, Rating D, Not rated
- States: empty: Figures are 0 and the average shows a dash.; loading: grid rows load under a page head that is there at once; error: n/a: read only; no permission: not in the menu, address refused
- Volume: seven figures
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 39. Oversight.Export (Export inspections)

- Job: Get inspections into a spreadsheet. Roles: Team lead, Auditor. Use cases: UC-25.
- Primary action: Download CSV
- Page type: Form page
- Contents: Planned from, Planned to, Download CSV
- States: empty: n/a: the page always has its one record; loading: grid rows load under a page head that is there at once; error: "The first date must not be after the last date."; no permission: not in the menu, address refused
- Volume: one file
- Sample data: as drawn, taken from the demo data in sources/SPEC.md

### 40. Oversight.DailyRun (Daily processing)

- Job: Run the day by hand. Roles: Administrator. Use cases: UC-23.
- Primary action: Run daily processing
- Page type: Form page
- Contents: Processing date, Run daily processing, Actions became overdue, Extension requests lapsed, Penalties became late, Inspections planned
- States: empty: Before the first run there is no result.; loading: grid rows load under a page head that is there at once; error: "Choose today or a date at most 60 days ahead."; no permission: not in the menu, address refused
- Volume: one result
- Sample data: as drawn, taken from the demo data in sources/SPEC.md
