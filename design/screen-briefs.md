# Screen briefs

## Object × action × role matrix

| Object | Action | Role | Use case | Screen |
|---|---|---|---|---|
| Establishments | Sign in and see only the own part | Inspector, Lead, Legal, Contact, Auditor, Admin | UC-00 | Establishment_Overview |
| Establishments | Add and change establishments | Lead | UC-02 | Establishment_Overview |
| Establishments | Link business contacts | Admin | UC-03 | Establishment_View |
| Establishments | Declare a conflict of interest | Inspector, Lead, Legal | UC-06 | Conflict_Overview |
| Establishments | End a conflict of interest | Admin | UC-07 | Conflict_Overview |
| Establishments | Manage holidays and settings | Admin | UC-22 | Admin_Settings |
| Establishments | Read the audit trail | Auditor, Admin | UC-24 | Audit_Overview |
| Checklists | Plan an inspection and assign an inspector | Lead | UC-04 | Inspection_Overview |
| Checklists | Reschedule, reassign or cancel an inspection | Lead | UC-05 | Inspection_View |
| Checklists | Start an inspection and answer the checklist | Inspector | UC-08 | Inspection_View |
| Checklists | Submit an inspection | Inspector | UC-11 | Inspection_View |
| Checklists | Approve or return an inspection | Lead | UC-12 | Inspection_View |
| Checklists | Prepare and activate a checklist version | Admin | UC-21 | Checklist_Overview |
| Samples and the laboratory link | Take a sample and hand it in | Inspector | UC-09 | Sample_Edit |
| Samples and the laboratory link | Synchronise and handle failed or rejected samples | Inspector, Lead, Admin | UC-10 | LabLog_Overview |
| Corrective actions and extensions | See the own establishments, results and penalties | Contact | UC-13 | MyEstablishments |
| Corrective actions and extensions | Report a corrective action as done | Contact | UC-14 | Action_View |
| Corrective actions and extensions | Verify or reject a reported action | Inspector, Lead | UC-15 | Action_Overview |
| Corrective actions and extensions | Ask for an extension | Contact | UC-16 | Action_View |
| Corrective actions and extensions | Decide on an extension | Lead | UC-17 | Action_View |
| Penalties | Create and propose a penalty | Legal | UC-18 | Penalty_Overview |
| Penalties | Approve or return a penalty | Legal, Lead | UC-19 | Penalty_View |
| Penalties | Settle a penalty | Legal | UC-20 | Penalty_View |
| Start | See the dashboard | Lead, Auditor | UC-01 | Dashboard |
| Start | Run daily processing | Admin | UC-23 | DailyProcessing |
| Start | Export inspections as CSV | Lead, Auditor | UC-25 | Inspection_Overview |
| Start | Start with what waits for me | Inspector, Lead, Legal, Contact, Auditor, Admin | UC-26 | Home |

Use cases without a screen: UC-27 (scripts for the operator).
Screens without a use case: none.

31 of 31 screens briefed, 28 of 28 use cases traced.

No gap question is open: the specification settles who, when and what; volumes are assumed small (hundreds of establishments, thousands of inspections), so lists page at 20 and filter on the server.

### Home — Lead
Job:            See what waits and open it
Primary action: none — read-only
Page type:      Inbox / approval
Contents:       see the binding table in `wireframes/Home.html`
States:         empty: Nothing waits for you here. · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    one row per part

### Dashboard — Auditor
Job:            Read the state of the service
Primary action: none — read-only
Page type:      Dashboard
Contents:       see the binding table in `wireframes/Dashboard.html`
States:         empty: A dash stands for no figure. · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    demo figures

### DailyProcessing — Admin
Job:            Run the daily work for a date
Primary action: Run daily processing
Page type:      Form
Contents:       see the binding table in `wireframes/DailyProcessing.html`
States:         empty: No run yet in this screen. · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    first run of the demo day

### Establishment_Overview — Lead
Job:            Find an establishment
Primary action: New establishment
Page type:      List with filter
Contents:       see the binding table in `wireframes/Establishment_Overview.html`
States:         empty: No establishment matches. · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> search, filter, paging at 20
Sample data:    E-002, E-001

### Establishment_View — Lead
Job:            See one establishment and its inspections
Primary action: Plan inspection
Page type:      Detail
Contents:       see the binding table in `wireframes/Establishment_View.html`
States:         empty: No inspections yet. · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    E-002

### Establishment_Edit — Lead
Job:            Add or change an establishment
Primary action: Save
Page type:      Form
Contents:       see the binding table in `wireframes/Establishment_Edit.html`
States:         empty: n/a: form · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    a blank name

### ContactLink_Edit — Admin
Job:            Link a contact
Primary action: Link
Page type:      Form
Contents:       see the binding table in `wireframes/ContactLink_Edit.html`
States:         empty: n/a: form · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    Oliver Strand

### Conflict_Overview — Inspector
Job:            See and declare conflicts
Primary action: Declare a conflict
Page type:      List with filter
Contents:       see the binding table in `wireframes/Conflict_Overview.html`
States:         empty: You have declared no conflict. · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> search, filter, paging at 20
Sample data:    E-001 Elke

### Conflict_Declare — Inspector
Job:            Step back from an establishment
Primary action: Declare
Page type:      Form
Contents:       see the binding table in `wireframes/Conflict_Declare.html`
States:         empty: n/a: form · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    no reason

### Conflict_End — Admin
Job:            End a conflict
Primary action: End conflict
Page type:      Form
Contents:       see the binding table in `wireframes/Conflict_End.html`
States:         empty: n/a: form · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    E-006 Hugo

### Admin_Settings — Admin
Job:            Change the settings
Primary action: Save settings
Page type:      Form
Contents:       see the binding table in `wireframes/Admin_Settings.html`
States:         empty: n/a: singleton · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    demo settings

### Holiday_Overview — Admin
Job:            Keep the holiday list
Primary action: Add holiday
Page type:      List with filter
Contents:       see the binding table in `wireframes/Holiday_Overview.html`
States:         empty: No holidays yet. · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> search, filter, paging at 20
Sample data:    two days

### Audit_Overview — Auditor
Job:            Find what happened to a record
Primary action: none — read-only
Page type:      List with filter
Contents:       see the binding table in `wireframes/Audit_Overview.html`
States:         empty: No line matches. · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> search, filter, paging at 20
Sample data:    A-0003

### Inspection_Overview — Lead
Job:            Find an inspection
Primary action: Plan inspection
Page type:      List with filter
Contents:       see the binding table in `wireframes/Inspection_Overview.html`
States:         empty: No inspection matches. · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> search, filter, paging at 20
Sample data:    I-0005, I-0004

### Inspection_Plan — Lead
Job:            Plan, move or assign
Primary action: Plan
Page type:      Form
Contents:       see the binding table in `wireframes/Inspection_Plan.html`
States:         empty: n/a: form · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    rotation refused

### Inspection_View — Inspector
Job:            Carry an inspection from start to approval in one place
Primary action: Submit
Page type:      Detail
Contents:       see the binding table in `wireframes/Inspection_View.html`
States:         empty: Start the inspection to see its checklist. · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    I-0008 with Q1 Non-compliant

### Reason_Popup — Lead
Job:            Give the reason for a step back
Primary action: Confirm
Page type:      Form
Contents:       see the binding table in `wireframes/Reason_Popup.html`
States:         empty: n/a: form · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    no reason

### Checklist_Overview — Admin
Job:            See the versions
Primary action: Start a draft
Page type:      List with filter
Contents:       see the binding table in `wireframes/Checklist_Overview.html`
States:         empty: n/a: always one Active · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> search, filter, paging at 20
Sample data:    3 versions

### Checklist_View — Admin
Job:            Prepare and activate a version
Primary action: Activate
Page type:      Detail
Contents:       see the binding table in `wireframes/Checklist_View.html`
States:         empty: No questions yet. · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    Q1 to Q9

### Question_Edit — Admin
Job:            Write a question
Primary action: Save
Page type:      Form
Contents:       see the binding table in `wireframes/Question_Edit.html`
States:         empty: n/a: form · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    26 points

### Sample_Edit — Inspector
Job:            Record a sample
Primary action: Save
Page type:      Form
Contents:       see the binding table in `wireframes/Sample_Edit.html`
States:         empty: n/a: form · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    Rice salad

### Sample_View — Inspector
Job:            Get a sample to the laboratory and read its result
Primary action: Hand in again
Page type:      Detail
Contents:       see the binding table in `wireframes/Sample_View.html`
States:         empty: No calls yet. · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    a rejected sample

### LabLog_Overview — Admin
Job:            Synchronise and see every call
Primary action: Synchronise with laboratory
Page type:      List with filter
Contents:       see the binding table in `wireframes/LabLog_Overview.html`
States:         empty: No calls yet. · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> search, filter, paging at 20
Sample data:    503 on attempt 4

### MyEstablishments — Contact
Job:            See what the business must do and by when
Primary action: none — read-only
Page type:      Inbox / approval
Contents:       see the binding table in `wireframes/MyEstablishments.html`
States:         empty: No establishment is linked to you yet. Ask the Food Safety Service. · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    E-002 with an overdue action

### Action_Overview — Inspector
Job:            Find an action
Primary action: none — read-only
Page type:      List with filter
Contents:       see the binding table in `wireframes/Action_Overview.html`
States:         empty: No action matches. · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> search, filter, paging at 20
Sample data:    A-0004 Reported

### Action_View — Contact
Job:            Bring one action to its end
Primary action: Report done
Page type:      Detail
Contents:       see the binding table in `wireframes/Action_View.html`
States:         empty: No extension was asked for. · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    A-0003 with a pending request

### Extension_Ask — Contact
Job:            Ask for more time once
Primary action: Send request
Page type:      Form
Contents:       see the binding table in `wireframes/Extension_Ask.html`
States:         empty: n/a: form · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    W+4

### Penalty_Overview — Legal
Job:            Find a penalty
Primary action: none — read-only
Page type:      List with filter
Contents:       see the binding table in `wireframes/Penalty_Overview.html`
States:         empty: No penalty matches. · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> search, filter, paging at 20
Sample data:    P-0003, P-0002

### Penalty_View — Legal
Job:            Judge a penalty and move it on
Primary action: Approve
Page type:      Detail
Contents:       see the binding table in `wireframes/Penalty_View.html`
States:         empty: n/a: one object · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    P-0002

### Penalty_Edit — Legal
Job:            Set adjustment and motivation
Primary action: Save
Page type:      Form
Contents:       see the binding table in `wireframes/Penalty_Edit.html`
States:         empty: n/a: form · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    p without a reason

### Penalty_Settle — Legal
Job:            Record the payment date
Primary action: Settle
Page type:      Form
Contents:       see the binding table in `wireframes/Penalty_Settle.html`
States:         empty: n/a: form · loading: Mendix progress bar · error-validation: drawn · no permission: the page is not offered and the address is refused
Volume:         under 1,000 -> none, under one screen
Sample data:    today

