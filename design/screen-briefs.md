# Screen briefs

37 of 37 screens briefed, 25 of 25 use cases traced.

## Object x action x role

| Object | Action | Role | Use case | Screen |
|---|---|---|---|---|
| F004 | See the dashboard | TeamLead, Auditor | UC-01 | Dashboard |
| F001 | Add and change establishments | TeamLead | UC-02 | Establishment_Overview, Establishment_Detail, Establishment_Edit |
| F001 | Link business contacts | Administrator | UC-03 | ContactLink_Overview, ContactLink_New |
| F002 | Plan an inspection and assign an inspector | TeamLead | UC-04 | Inspection_Overview, Inspection_Plan |
| F002 | Reschedule, reassign or cancel an inspection | TeamLead | UC-05 | Inspection_Detail, Inspection_Plan, Reason_Edit |
| F001 | Declare a conflict of interest | Inspector, TeamLead, LegalOfficer | UC-06 | Conflict_Overview, Conflict_New |
| F001 | End a conflict of interest | Administrator | UC-07 | Conflict_Overview, Reason_Edit |
| F002 | Start an inspection and answer the checklist | Inspector | UC-08 | Inspection_Detail |
| F002 | Take a sample and hand it in | Inspector | UC-09 | Sample_Edit, Sample_Detail |
| F002 | Synchronise with the laboratory and handle failed or rejected samples | Inspector, TeamLead, Administrator | UC-10 | Sample_Detail, LabLog_Overview, Sync_Result |
| F002 | Submit an inspection | Inspector | UC-11 | Inspection_Detail |
| F002 | Approve or return an inspection | TeamLead | UC-12 | Inspection_Detail, Reason_Edit |
| F003 | See the own establishments, results and penalties | Contact | UC-13 | Contact_Home, Contact_Inspection |
| F003 | Report a corrective action as done | Contact | UC-14 | Action_Detail, Action_Report |
| F003 | Verify or reject a reported action | Inspector, TeamLead | UC-15 | Action_Overview, Action_Detail, Reason_Edit |
| F003 | Ask for an extension | Contact | UC-16 | Action_Detail, Extension_New |
| F003 | Decide on an extension | TeamLead | UC-17 | Action_Detail, Reason_Edit |
| F003 | Create and propose a penalty | LegalOfficer | UC-18 | Penalty_Overview, Penalty_Detail, Penalty_Edit |
| F003 | Approve or return a penalty | LegalOfficer, TeamLead | UC-19 | Penalty_Detail, Reason_Edit |
| F003 | Settle a penalty | LegalOfficer | UC-20 | Penalty_Detail, Penalty_Settle |
| F001 | Prepare and activate a checklist version | Administrator | UC-21 | Checklist_Overview, Checklist_Detail, Question_Edit |
| F001 | Manage holidays and settings | Administrator | UC-22 | Admin_Home, Holiday_Overview, Holiday_New, Settings_Edit |
| F004 | Run daily processing | Administrator | UC-23 | Daily_Run |
| F001 | Read the audit trail | Auditor, Administrator | UC-24 | Audit_Overview |
| F004 | Export inspections as CSV | TeamLead, Auditor | UC-25 | Export_Csv |

Use cases without a screen: none. Screens without a use case: Start (SC-01, chrome: the home of three roles), Admin_Home (chrome).

### Start — Team lead
Job:            What waits for you
Primary action: none — read-only
Page type:      Inbox / approval
Contents:       Submitted inspections, Planned inspections without an inspector, Pending extension requests, Penalties awaiting second approval, My planned and running inspections, Reported actions to check, My samples that need attention, My draft penalties, Penalties to approve
States:         empty drawn / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Dashboard — Auditor
Job:            Dashboard
Primary action: none — read-only
Page type:      Dashboard
Contents:       Export inspections, District, Inspections per state, Establishments per rating, Menu
States:         empty n/a: one object / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Establishment_Overview — Team lead
Job:            Establishments
Primary action: Add establishment
Page type:      List with filter
Contents:       Add establishment, Search code or name, District, Rating, List, Menu
States:         empty drawn / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         7 now, hundreds later -> search, filters, paging 20
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Establishment_Detail — Team lead
Job:            Harbour Fish Market
Primary action: Plan inspection
Page type:      Detail
Contents:       Change, Plan inspection, Declare a conflict, Address, District, Type, Risk class, Size, Next due date
States:         empty n/a: one object / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Establishment_Edit — Team lead
Job:            Change establishment
Primary action: Save
Page type:      Form
Contents:       Name, Address, Type, Risk class, Size, Save, Cancel
States:         empty n/a: one object / loading n/a: platform indicator / error-validation drawn / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Inspection_Overview — Team lead
Job:            Inspections
Primary action: Plan inspection
Page type:      List with filter
Contents:       Plan inspection, Export inspections, Search number or establishment, State, Inspector, List, Menu
States:         empty drawn / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         10 now, thousands later -> search, filters, paging 20
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Inspection_Plan — Team lead
Job:            Plan an inspection
Primary action: Plan inspection
Page type:      Form
Contents:       Establishment, Planned date, Inspector, Plan inspection, Cancel
States:         empty n/a: one object / loading n/a: platform indicator / error-validation drawn / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Inspection_Detail — Inspector
Job:            Golden Ladle Bistro
Primary action: Submit inspection
Page type:      Detail
Contents:       Submit inspection, Checklist, Remark, Compliant, Non-compliant, Not applicable, Inspector, Planned date, Inspection date
States:         empty n/a: one object / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Reason_Edit — Team lead
Job:            Return the inspection
Primary action: Return
Page type:      Form
Contents:       Reason, Return, Cancel
States:         empty n/a: one object / loading n/a: platform indicator / error-validation drawn / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Conflict_Overview — Inspector
Job:            Conflicts of interest
Primary action: Declare a conflict
Page type:      List with filter
Contents:       Declare a conflict, List, End conflict, Menu
States:         empty drawn / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         tens -> paging 20
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Conflict_New — Inspector
Job:            Declare a conflict of interest
Primary action: Declare conflict
Page type:      Form
Contents:       Establishment, Reason, Declare conflict, Cancel
States:         empty n/a: one object / loading n/a: platform indicator / error-validation drawn / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Sample_Edit — Inspector
Job:            Take a sample
Primary action: Save
Page type:      Form
Contents:       Product name, Test, Taken at (UTC), Save, Cancel
States:         empty n/a: one object / loading n/a: platform indicator / error-validation drawn / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Sample_Detail — Inspector
Job:            Rice salad
Primary action: Synchronise with laboratory
Page type:      Detail
Contents:       Synchronise with laboratory, Cancel sample, Test, Taken at (UTC), Attempts, Laboratory reference, Last error, Laboratory log, Hand in
States:         empty n/a: one object / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### LabLog_Overview — Administrator
Job:            Laboratory log
Primary action: Synchronise with laboratory
Page type:      List with filter
Contents:       Synchronise with laboratory, List, Menu
States:         empty drawn / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         tens -> paging 20
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Sync_Result — Administrator
Job:            Synchronisation finished
Primary action: none — read-only
Page type:      Form
Contents:       Samples tried again, Accepted, Rejected, Technical failures, Results processed, Duplicate or ignored, Close
States:         empty n/a: one object / loading n/a: platform indicator / error-validation drawn / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Contact_Home — Business contact
Job:            My establishments
Primary action: none — read-only
Page type:      Inbox / approval
Contents:       Open actions, Results, Penalties, Menu
States:         empty drawn / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Contact_Inspection — Business contact
Job:            Inspection result
Primary action: none — read-only
Page type:      Detail
Contents:       Final score, Rating, State, What was not in order, Corrective actions, Menu
States:         empty n/a: one object / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Action_Overview — Team lead
Job:            Corrective actions
Primary action: none — read-only
Page type:      List with filter
Contents:       State, List, Menu
States:         empty drawn / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         tens -> paging 20
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Action_Detail — Business contact
Job:            Work surfaces are clean
Primary action: Report as done
Page type:      Detail
Contents:       Report as done, Ask for more time, Severity, Deadline, Completion note, Last rejection reason, Verify, Reject, Requested deadline
States:         empty n/a: one object / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Action_Report — Business contact
Job:            Report as done
Primary action: Report as done
Page type:      Form
Contents:       What did you do?, Report as done, Cancel
States:         empty n/a: one object / loading n/a: platform indicator / error-validation drawn / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Extension_New — Business contact
Job:            Ask for more time
Primary action: Send request
Page type:      Form
Contents:       New deadline, Reason, Send request, Cancel
States:         empty n/a: one object / loading n/a: platform indicator / error-validation drawn / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Penalty_Overview — Legal officer
Job:            Penalties
Primary action: none — read-only
Page type:      List with filter
Contents:       State, List, Menu
States:         empty drawn / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         tens -> paging 20
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Penalty_Detail — Legal officer
Job:            Penalty P-0002
Primary action: Approve
Page type:      Detail
Contents:       Approve, Return, Base amount (B), Size factor (F), Repeat (R), Working days overdue (n), Adjustment (p), Reason for the adjustment, Amount
States:         empty n/a: one object / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Penalty_Edit — Legal officer
Job:            Change penalty
Primary action: Save
Page type:      Form
Contents:       Adjustment (%), Reason for the adjustment, Motivation, Save, Cancel
States:         empty n/a: one object / loading n/a: platform indicator / error-validation drawn / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Penalty_Settle — Legal officer
Job:            Settle penalty
Primary action: Settle
Page type:      Form
Contents:       Settled on, Settle, Cancel
States:         empty n/a: one object / loading n/a: platform indicator / error-validation drawn / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Checklist_Overview — Administrator
Job:            Checklist versions
Primary action: Start a draft
Page type:      List with filter
Contents:       Start a draft, List, Menu
States:         empty n/a: one object / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         tens -> paging 20
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Checklist_Detail — Administrator
Job:            Checklist version 3
Primary action: Activate
Page type:      Detail
Contents:       Activate, Add question, Remove, Questions, Menu
States:         empty n/a: one object / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Question_Edit — Administrator
Job:            Change question
Primary action: Save
Page type:      Form
Contents:       Code, Text, Severity, Points, Save, Cancel
States:         empty n/a: one object / loading n/a: platform indicator / error-validation drawn / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Admin_Home — Administrator
Job:            Administration
Primary action: none — read-only
Page type:      List with filter
Contents:       Menu
States:         empty n/a: one object / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         tens -> paging 20
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Holiday_Overview — Administrator
Job:            Holidays
Primary action: Add holiday
Page type:      List with filter
Contents:       Add holiday, Remove, List, Menu
States:         empty drawn / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         tens -> paging 20
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Holiday_New — Administrator
Job:            Add holiday
Primary action: Save
Page type:      Form
Contents:       Date, Name, Save, Cancel
States:         empty n/a: one object / loading n/a: platform indicator / error-validation drawn / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Settings_Edit — Administrator
Job:            Settings
Primary action: Save
Page type:      Form
Contents:       Laboratory base URL, Automatic laboratory synchronisation, Rate Critical (EUR), Rate Major (EUR), Rate Minor (EUR), Second-approval threshold (EUR), Save, Cancel
States:         empty n/a: one object / loading n/a: platform indicator / error-validation drawn / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Daily_Run — Administrator
Job:            Run daily processing
Primary action: Run now
Page type:      Form
Contents:       Processing date, Run now, Cancel, Actions became overdue, Extension requests lapsed, Penalties became late, Inspections planned
States:         empty n/a: one object / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### ContactLink_Overview — Administrator
Job:            Contact links
Primary action: Add link
Page type:      List with filter
Contents:       Add link, Remove, List, Menu
States:         empty drawn / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         tens -> paging 20
Sample data:    demo data of sources/README.md, drawn in the wireframe

### ContactLink_New — Administrator
Job:            Add contact link
Primary action: Save
Page type:      Form
Contents:       Contact, Establishment, Save, Cancel
States:         empty n/a: one object / loading n/a: platform indicator / error-validation drawn / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Audit_Overview — Auditor
Job:            Audit trail
Primary action: none — read-only
Page type:      List with filter
Contents:       Record kind, Record number, User, List, Menu
States:         empty drawn / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         thousands a year -> filters, newest first, paging 50
Sample data:    demo data of sources/README.md, drawn in the wireframe

### Export_Csv — Auditor
Job:            Export inspections
Primary action: Export CSV
Page type:      Form
Contents:       Planned from, Planned to, Export CSV, Cancel
States:         empty n/a: one object / loading n/a: platform indicator / error-validation n/a: no input / no permission n/a: page not offered
Volume:         one record
Sample data:    demo data of sources/README.md, drawn in the wireframe

