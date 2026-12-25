# SafePlate: specification

Version 1.0. Rules (BR-nn), use cases (UC-nn), screens (SC-nn) and state tables are referred to throughout.

## 1. Purpose

The Harrowmere Food Safety Service (fictional) inspects every place that serves or sells food. An inspector answers a checklist on the spot and may take samples, which an external laboratory tests. A team lead approves the inspection. That gives the establishment a rating, and corrective actions with deadlines. The business reports its actions as done; the inspector verifies them. If a business lets a deadline pass, a legal officer can propose a penalty, which other people must approve. SafePlate supports this whole chain.

**In scope:** establishments, conflicts of interest, planning, checklists with versions, inspections, samples and the laboratory link, ratings, corrective actions and extensions, penalties, daily processing, dashboard, CSV export, audit trail.
**Not in scope:** taking payments, e-mail or text messages, photos and documents, objections to a decision, printing, managing users and districts (these are demo data and need no screen).

## 2. Roles

A user has exactly one role. Nothing is visible without signing in.

| Role | Belongs to | In short |
|---|---|---|
| Inspector | one district | Carries out inspections, takes samples, verifies corrective actions |
| Team lead | one district | Looks after establishments and planning of the district, approves inspections, decides on extensions, gives the second approval of high penalties |
| Legal officer | no district | Proposes and approves penalties |
| Business contact | no district | Outside user; sees the results of the own establishments, reports actions as done, asks for extensions |
| Auditor | no district | Reads everything, changes nothing |
| Administrator | no district | Checklists, holidays, settings, contact links, ending conflicts, daily processing; sees no inspections or penalties |

## 3. Data

Mandatory fields are marked *. Texts are at most 200 characters, long texts (marked L) 2000. A text of only spaces counts as empty. Numbers such as `I-0011` are set by the app, count up by one per kind, have at least four digits (establishments three) and never change; demo records count.

1. **District**: name*.
2. **User profile**: user name*, full name*, role*, district (inspectors and team leads).
3. **Establishment**: code (`E-001`), name*, address*, district*, type* (Restaurant, Shop, Bakery, Institution kitchen, Hotel), risk class* (High, Normal, Low), size* (Small, Medium, Large), current rating (A to D or none), next due date.
4. **Contact link**: business contact*, establishment*. An establishment can have several contacts and a contact several establishments; the same pair exists once.
5. **Conflict of interest**: user*, establishment*, reason* (L), start date, end date, end reason. Active while it has no end date.
6. **Checklist version**: version number (1, 2, ...), state (Draft, Active, Retired), last edited by, activated by, activated on.
7. **Checklist question**: version, code* (unique in the version), text*, severity* (Critical, Major, Minor), points* (whole number 1 to 25), order.
8. **Inspection**: number (`I-0001`), establishment*, type (Routine, Follow-up), planned date*, inspector, state, checklist version, inspection date, checklist score, final score, rating, submitted at, approved by, approval date, last return reason, cancellation reason.
9. **Answer**: inspection, question, value (Compliant, Non-compliant, Not applicable), remark (L).
10. **Sample**: number (`S-0001`), inspection, product name* (at most 100 characters), test type* (SALMONELLA, LISTERIA, HISTAMINE), taken at* (date and time, not in the future), state, request id, laboratory reference, attempts, handed in at, result (PASS, FAIL), measured value, limit, unit, last error, cancellation reason.
11. **Laboratory log line**: time, call (`Hand in sample` or `Fetch results`), sample, attempt, outcome, HTTP status, detail.
12. **Corrective action**: number (`A-0001`), inspection, description, severity, deadline, state, completion note (L), last rejection reason.
13. **Extension request**: corrective action, requested deadline*, reason* (L), state (Pending, Granted, Refused, Lapsed), decided by, decision reason.
14. **Penalty**: number (`P-0001`), inspection, state, base amount, size factor, repeat surcharge (yes/no), working days overdue, adjustment percentage, adjustment reason, motivation (L), amount, proposed by, first approver, second approver, final approval date, due date, late surcharge, amount due, last return reason, settled on.
15. **Holiday**: date* (unique), name*.
16. **Settings** (one record): laboratory base URL*, automatic laboratory synchronisation (on/off), rate per Critical, Major and Minor action (whole EUR 0 to 5000), second-approval threshold (whole EUR 0 to 5000).
17. **Audit line**: time, user, record kind, record number, event, old state, new state, detail.

## 4. Working days and rounding

**BR-01 Working day.** Monday to Friday, except the dates in the holiday list. "*n* working days after date D": step forward day by day from D, counting only working days; D itself does not count. "Moved to a working day": the date itself if it is a working day, else the next working day. Changing the holiday list does not change dates that were already set.

**BR-02 Rounding.** Round half up (0.5 goes up), and only where a rule says so, never in between.

## 5. State tables

What is not in a table is not possible. The word in the column *Event* is the event name in the audit trail (BR-48). "Lead" is a team lead of the district of the establishment. For everybody a conflict of interest excludes the event (BR-06).

### 5.1 Inspection

| State | Event | Who | Condition | Next state | Effect |
|---|---|---|---|---|---|
| (none) | Planned | Lead, or daily processing, or the app after an approval | BR-10, 11, 12, 23, 43 | Planned | |
| Planned | Assigned | Lead | BR-12 | Planned | Inspector set, changed or emptied |
| Planned | Rescheduled | Lead | BR-11, 12 | Planned | |
| Planned | Started | The assigned inspector | BR-13 | In progress | Checklist version and inspection date fixed |
| In progress | Submitted | The assigned inspector | BR-15 | Submitted | Scores and rating calculated |
| Submitted | Returned | Lead | reason mandatory | In progress | Answers stay and can be changed again; scores, rating and time of submission are emptied until the next submission |
| Submitted | Approved | Lead | BR-20 | Approved | BR-21 to BR-23 |
| Approved | Closed | the app | BR-24 | Closed | |
| Planned, In progress, Submitted | Cancelled | Lead | reason mandatory | Cancelled | BR-14 |

### 5.2 Sample (linked to 5.1: an inspection cannot be approved while a sample is unfinished)

| State | Event | Who | Condition | Next state | Effect |
|---|---|---|---|---|---|
| (none) | Taken | The assigned inspector | inspection In progress | New | |
| New | Handed in | The assigned inspector | | Sent, Retry or Rejected | one attempt, BR-30 |
| Retry | Handed in | Synchronisation | | Sent, Retry, Failed or Rejected | one attempt, BR-31 |
| Failed | Handed in | The assigned inspector or lead | inspection In progress or Submitted | Sent, Retry or Rejected | attempts start again at 1, same request id |
| Rejected | Handed in | The assigned inspector | inspection In progress | Sent, Retry or Rejected | the inspector may correct the sample first; new request id, attempts start again at 1 |
| Sent, Retry, Failed | Result received | Synchronisation | BR-33 | Completed | BR-17 |
| New, Retry, Failed, Rejected | Cancelled | The assigned inspector or lead; or the app (BR-14) | reason mandatory; inspection In progress or Submitted | Cancelled | |

Completed and Cancelled are final.

### 5.3 Corrective action (comes into being when an inspection is approved)

| State | Event | Who | Condition | Next state | Effect |
|---|---|---|---|---|---|
| (none) | Created | the app | BR-21 | Open | |
| Open, Overdue | Reported done | A contact of the establishment | completion note mandatory | Reported | a Pending extension request becomes Lapsed |
| Reported | Verified | The inspector of the inspection, or lead | | Verified | may close the inspection (BR-24) |
| Reported | Rejected | The inspector of the inspection, or lead | reason mandatory | Open if today is not later than the deadline, else Overdue | |
| Open | Became overdue | Daily processing | BR-41 | Overdue | |
| Open | Extension granted | Lead | BR-26 | Open | new deadline |

Verified is final.

### 5.4 Penalty (needs an Overdue action; keeps the inspection from closing)

| State | Event | Who | Condition | Next state | Effect |
|---|---|---|---|---|---|
| (none) | Created | Legal officer | BR-35 | Draft | amount calculated |
| Draft | Changed | Its creator | | Draft | adjustment, reason, motivation; amount calculated again |
| Draft | Proposed | Its creator | BR-35, motivation mandatory | Proposed | amount calculated again and then fixed |
| Draft | Cancelled | Its creator; or, if the creator has an active conflict with the establishment, any other legal officer | | Cancelled | |
| Proposed, Awaiting second approval | Withdrawn | Its creator | reason mandatory | Draft | a first approval lapses |
| Proposed | First approval | Another legal officer | BR-37 | Approved, or Awaiting second approval | |
| Awaiting second approval | Second approval | Lead | BR-38 | Approved | |
| Proposed | Returned | Another legal officer | reason mandatory | Draft | |
| Awaiting second approval | Returned | Lead | BR-38, reason mandatory | Draft | the first approval lapses |
| Approved | Became late | Daily processing | BR-42 | Late | surcharge |
| Approved, Late | Settled | Any legal officer | settlement date mandatory, not in the future, not before the final approval date | Settled | may close the inspection |

Settled and Cancelled are final.

## 6. Business rules

### Access and conflicts of interest

**BR-03 Rows per role.**
- *Inspector:* the establishments of the own district; the inspections assigned to them in every state; and the Approved and Closed inspections of the own district.
- *Team lead:* everything of the establishments of the own district, except the conflicts of interest of other users (an inspector with a conflict is simply not offered or is refused).
- *Legal officer:* all establishments; the Approved and Closed inspections of all districts; all penalties.
- *Business contact:* the establishments they are linked to; of these the Approved and Closed inspections (score, rating, the non-compliant answers with remark, and the corrective actions with their extension requests) and the penalties in state Approved, Late or Settled (number, amount, due date, late surcharge, amount due, state). Not: samples, conflicts of interest, penalties in other states, names of approvers.
- *Auditor:* everything, read only.
- *Administrator:* checklists, holidays, settings, contact links, all conflicts of interest, the laboratory log and the audit trail; establishments read only; no inspections, samples (apart from the number in the log), corrective actions or penalties.
- Who sees an inspection also sees its answers, samples, corrective actions and extension requests, except where the line for contacts says otherwise.
- Penalties are visible to legal officers, team leads (own district), auditors and contacts as above; not to inspectors.

**BR-04 Out of sight is out of reach.** What a user may not see does not appear in lists, choices, counts, search results or exports, and cannot be reached by an address.

**BR-05 Declaring a conflict of interest.** An inspector or team lead (for an establishment of the own district) or a legal officer (for any establishment) declares a conflict for themselves, with a reason. It is active at once, with today as start date. A second active conflict for the same user and establishment is refused. Inspections of that establishment in state Planned that are assigned to the user lose their inspector (event Assigned, by the app). If the user has an inspection of that establishment In progress or Submitted, the declaration is refused until a lead has cancelled it or it has been approved.

**BR-06 Effect of an active conflict.** The user still sees the name and code of the establishment and their own declaration; its other data may be shown or hidden. They see no inspections, samples, corrective actions, extension requests or penalties of that establishment, whatever BR-03 says, and can do nothing in them. They also cannot change the establishment and cannot be chosen as inspector for it.

**BR-07 Ending a conflict.** Only an administrator can end a conflict, with a reason. The end date is today. From then on BR-03 applies again; inspections that were taken away are not given back.

**BR-08 Establishments.** A lead adds and changes establishments of the own district; the district is always the lead's own. The current rating and the next due date cannot be typed. The next due date of a new establishment is 30 calendar days after today, moved to a working day. Establishments are not deleted.

**BR-09 Contact links.** An administrator adds and removes links between business contacts and establishments. The effect is immediate.

### Planning

**BR-10 One open inspection.** An establishment has at most one inspection in state Planned, In progress or Submitted. Another one is refused.

**BR-11 Planned date.** When a lead plans or reschedules, the planned date must be a working day (or today, whatever day it is), not before today and not more than 60 calendar days after today. A lead always plans type Routine; type Follow-up is only made by the app.

**BR-12 Who can be assigned.** An inspector can be assigned, when planning or later, only if all of this holds:
a. the inspector belongs to the district of the establishment;
b. the inspector has no active conflict with it;
c. *rotation:* the last two inspections of the establishment in state Approved or Closed (by inspection date) were not both done by this inspector;
d. *workload:* with this one, the inspector has at most three inspections in state Planned or In progress with the same planned date.
Rescheduling an inspection with an inspector checks (d) again for the new date. An inspection may be planned without an inspector.

**BR-13 Starting.** Only the assigned inspector can start, on the planned date or later. The checklist version that is Active at that moment stays with the inspection for good, and the inspection date becomes today.

**BR-14 Cancelling an inspection.** Its samples in state New, Retry, Failed or Rejected become Cancelled with the reason `Inspection cancelled`. A Sent sample stays Sent; its result is recorded when it comes and has no further effect.

### Checklist and score

**BR-15 Submitting.** Every question of the version has an answer, every Non-compliant answer has a remark, at least one answer is not Not applicable, and no sample is in state New. Samples in another state do not stop the submission.

**BR-16 Editing.** Answers and samples can be added or changed only while the inspection is In progress, by the assigned inspector (exception: handing in again and cancelling a sample, 5.2). Only a sample in state New or Rejected can be changed. Answers can be saved in part.

**BR-17 Score.** Checklist score = 100 × points of the Compliant answers ÷ points of the Compliant and Non-compliant answers together, rounded to one decimal. Not applicable does not count. Final score = checklist score − 10.0 for each sample of the inspection with result FAIL, but at least 0.0. The app calculates both at submission, and calculates the final score and rating again when a result arrives while the inspection is Submitted.

**BR-18 Rating**, from the final score: 90.0 or more is A; 75.0 or more is B; 55.0 or more is C; lower is D. If at least one Critical question is Non-compliant, or at least one sample has result FAIL, the rating is never better than C.

Example with the demo checklist version 2 (83 points in total): only Q3 and Q4 Non-compliant gives 63 ÷ 83 = 75.9, rating B. Only Q1 Non-compliant also gives 75.9, but rating C, because Q1 is Critical. Q3 and Q4 Non-compliant and one failed sample gives 65.9, rating C.

**BR-19 Checklist versions.** At most one version is Draft and exactly one is Active. An administrator starts a Draft as a copy of the questions of the Active version, with the next version number, if there is no Draft. Only a Draft can be changed (questions added, changed, removed). It can be activated only by another administrator than the one who last changed it (or who made it, if nobody changed it since), and only if it has at least one question. Activating makes the previous Active version Retired. Active and Retired versions can be read, not changed. Inspections that were started earlier keep their own version.

### Approval

**BR-20 Approving.** A lead can approve only when every sample of the inspection is Completed or Cancelled. The lead cannot change answers, scores or rating.

**BR-21 Corrective actions.** On approval the app makes one action for each Non-compliant answer (description = text of the question, severity = that of the question) and one Critical action for each sample with result FAIL (description = `Failed laboratory test: ` and the product name). Deadlines: Critical 2, Major 10, Minor 20 working days after the approval date.

**BR-22 Rating and next due date.** On approval the establishment gets the rating of the inspection as current rating. The next due date becomes the inspection date plus the number of months below, moved to a working day. If the target month has no such day, use its last day (31 August plus 6 months is 28 or 29 February).

| Risk class | A | B | C | D |
|---|---|---|---|---|
| High | 12 | 6 | 3 | 1 |
| Normal | 18 | 9 | 4 | 1 |
| Low | 24 | 12 | 6 | 2 |

**BR-23 Follow-up.** If the rating is D, or there is at least one Critical action, the approval also plans a new inspection of type Follow-up, without inspector, with planned date 14 calendar days after the approval date, moved to a working day.

**BR-24 Closing.** An Approved inspection becomes Closed by itself as soon as all its actions are Verified (or it has none) and it has no penalty in state Draft, Proposed, Awaiting second approval, Approved or Late. The app checks this at approval and after every verification, settlement and cancellation of a penalty.

### Extensions

**BR-25 Asking for an extension.** A contact of the establishment can ask for a later deadline only for an action that is Open, has severity Major or Minor, whose deadline has not passed (today is not later than the deadline), and for which there has never been a request before. The requested deadline is a working day, later than the current deadline and at most 10 working days after it. A reason is mandatory.

**BR-26 Deciding.** A lead grants or refuses a Pending request; for refusing a reason is mandatory. Granting makes the requested deadline the deadline of the action. A Pending request can be decided until it lapses, also after the deadline, but it cannot be granted when the requested deadline is before today.

### Laboratory link (the contract is in `mock/README.md`)

**BR-27 Address.** The base URL is one setting (default `http://localhost:9090`), changed by an administrator, effective from the next call. The app must start and work normally, apart from the link, when the laboratory cannot be reached.

**BR-28 Handing in.** The app calls `POST /samples` with a request id of its own making (at most 64 characters, unique, for example a UUID), the sample number, establishment code, product name, test type and time taken. The request id stays the same for every attempt for the same content, also after Failed; only a Rejected sample gets a new one when it is handed in again.

**BR-29 Time limit.** The app waits at most 5 seconds for an answer; after that the call counts as a technical failure. The user sees the outcome of handing in within 10 seconds, if needed after refreshing the page.

**BR-30 Outcome of an attempt.** Status 200 or 202: Sent, and the laboratory reference and the time are recorded. Any other 4xx status: Rejected; the error message of the laboratory is shown at the sample; no automatic retry. Technical failure (no connection, time limit passed, any 5xx status, or an answer that cannot be read): Retry; if this was the fourth attempt: Failed.

**BR-31 Retries.** A sample is tried at most four times in a row: the first time when the user hands it in, then once in every synchronisation. After the fourth technical failure it is Failed and is not tried again until a user hands it in again.

**BR-32 Synchronisation.** One synchronisation does two things in this order: (1) one attempt for every sample in state Retry; (2) one call `GET /results?since=n`, where *n* is the last sequence that was processed completely (0 at first). It runs when an inspector, team lead or administrator chooses **Synchronise with laboratory** (it always covers all districts, but shows the user only a summary with numbers), and every 10 minutes by itself while the setting for automatic synchronisation is on. If step 2 fails, the last sequence stays as it was, no result is recorded, and the user gets a message that fetching results failed.

**BR-33 Processing results.** A result belongs to the sample with the same request id. The first result makes the sample Completed and records result, measured value, limit and unit. An event whose event id was processed before does nothing (outcome `Duplicate`). An event for an unknown request id, or for a sample that is Rejected, Completed or Cancelled, does not change anything (outcome `Ignored`); the first result stands. When a Rejected sample is handed in again, its old request id counts as unknown. Every event id that was received before counts as processed, whatever its outcome was then, and this check comes first. A result that cannot be processed is `Ignored` and does not stop the others; the last sequence then becomes the `lastSequence` of the answer.

**BR-34 Laboratory log.** Every attempt to hand in a sample gives one log line with the attempt number and outcome `Accepted`, `Rejected` or `Technical failure`. Every fetch gives one line with outcome `Accepted` (status 200) or `Technical failure` (anything else), and every event in the answer one line with outcome `Processed`, `Duplicate` or `Ignored`. HTTP status is empty when there was no answer. The log is read by administrators and auditors; the lines of a sample can also be read by everyone who may see that sample.

### Penalties

**BR-35 When.** A legal officer can create a penalty for an inspection that is Approved and has at least one action in state Overdue. An inspection has at most one penalty that is not Cancelled. The same two conditions are checked again when it is proposed (the penalty itself does not count); if there is no Overdue action any more, the only way on is to cancel the Draft.

**BR-36 Amount.** Calculated as one formula and rounded once, at the end, to whole EUR:

amount = B × F × R × D × A, and at most EUR 5,000.
- B (base): the sum of the rates of the actions of this inspection that are Overdue now. Rates at first: Critical 400, Major 150, Minor 45.
- F (size): Small 1.0; Medium 1.5; Large 2.25.
- R (repeat): 1.25 if the establishment has another penalty in state Approved, Late or Settled whose final approval date is at most 24 months before today; else 1.
- D (delay): 1 + 0.02 × n, and at most 1.30. n is the number of working days after the earliest deadline of the actions counted in B, up to and including today (0 if that deadline is not in the past).
- A (adjustment): 1 + p ÷ 100, where p is a whole number from −20 to 20 that the creator may enter (0 at first). A reason is mandatory if p is not 0.

Example: one Critical and one Major action Overdue, size Medium, repeat, n = 4, p = 0: 550 × 1.5 × 1.25 × 1.08 = 1,113.75, so EUR 1,114. With p = −10: 1,002.375, so EUR 1,002.

Without any Overdue action B, n and the amount are 0. A change of the rates in the settings counts for calculations after the change; a penalty that is Proposed or further keeps its amount.

**BR-37 First approval.** By a legal officer other than the one who proposed the penalty. If the amount is lower than the second-approval threshold (first value EUR 1,000), the penalty is Approved. If it is equal or higher, it is Awaiting second approval.

**BR-38 Second approval.** By a lead who did not approve the inspection the penalty belongs to. If conflicts of interest leave nobody who may give an approval, the penalty waits until the creator withdraws it or an administrator ends a conflict; the app needs no other way out.

**BR-39 Due date.** On the approval that makes it Approved: final approval date = today, due date = 30 calendar days later, amount due = amount.

### Daily processing

**BR-40 Running it.** Daily processing runs by itself every day at 02:00 UTC with the current date. A run that was missed because the app was not running is not made up. An administrator can also choose **Run daily processing** at any time and give a processing date: today (filled in at first) or a date up to 60 calendar days later. BR-41 to BR-43 then take the processing date as "today"; nothing else in the app does. Afterwards the administrator sees how many actions became overdue, how many extension requests lapsed, how many penalties became late and how many inspections were planned. Running again with the same date changes nothing more.

**BR-41 Overdue actions.** Every Open action with a deadline before the processing date becomes Overdue. A Pending extension request for it becomes Lapsed.

**BR-42 Late penalties.** Every Approved penalty with a due date before the processing date becomes Late: late surcharge = 10% of the amount, rounded to whole EUR; amount due = amount + surcharge. This happens once.

**BR-43 Planning ahead.** For every establishment whose next due date is not later than 14 calendar days after the processing date and that has no inspection in state Planned, In progress or Submitted, the app plans a Routine inspection without inspector. Planned date: the next due date or, if that is earlier than the processing date, the processing date; moved to a working day.

### Dashboard, export and audit trail

**BR-44 Who.** The dashboard and the CSV export are for team leads (rows of BR-03 and BR-06) and auditors (all rows). Auditors can filter the dashboard by district.

**BR-45 Dashboard figures**, always calculated from the current data:
a. number of inspections per state;
b. number of actions in state Overdue;
c. average final score of the inspections in state Approved or Closed with an approval date in the last 90 days (today − 90 included), rounded to one decimal; a dash if there are none;
d. number of establishments per current rating A, B, C, D and not rated;
e. number of establishments whose next due date is before today;
f. number of samples in state Sent that were handed in more than 5 calendar days ago (by date);
g. total amount due of the penalties in state Approved or Late.
For a lead with an active conflict, the establishment of that conflict does not count in any figure.

**BR-46 CSV export** of inspections, with an optional range of planned dates (from and to included, each may be empty). UTF-8, comma as separator, one header line, then one line for each inspection, sorted by number. Exactly these columns:

`inspection_number,establishment_code,establishment_name,district,type,state,planned_date,inspection_date,inspector,final_score,rating,critical_count,overdue_actions`

Dates as `2026-03-01`; final score with one decimal and a decimal point; inspector is the user name; critical_count is the number of Non-compliant answers to Critical questions plus the number of samples with result FAIL; overdue_actions is the number of actions in state Overdue; what does not exist (yet) is empty, the two counts are then 0. Score and rating are empty until the inspection has been submitted.

**BR-47 CSV safety.** A value that contains a comma, a double quote or a line break stands in double quotes, with inner double quotes doubled. It is also fine to quote every value. A text that starts with `=`, `+`, `-` or `@` gets a single quote (`'`) in front of it.

**BR-48 Audit trail.** Every event in the tables of section 5 gives exactly one audit line, with old and new state. The same holds for these events without states: establishment `Added` and `Changed`; contact link `Added` and `Removed`; conflict `Declared` and `Ended`; checklist version `Draft made`, `Draft changed` (one for each question added, changed or removed), `Activated`; extension request `Requested`, `Granted`, `Refused`, `Lapsed`; holiday `Added` and `Removed`; settings `Changed`; `Daily processing run`; `CSV exported`. Choosing the inspector while planning gives only the line `Planned`, with the inspector in the detail. Granting an extension thus gives a line for the request and one for the action. Mandatory reasons are in the detail. Saving answers gives no audit line. What the app does by itself (daily processing at 02:00, automatic synchronisation) has the user name `system`. What the app does as a consequence of something a person did (follow-ups, corrective actions, closing, samples cancelled with their inspection, the effects of a run started by hand) may have either that person or `system`. The record number is: for an extension request that of the action, for a conflict or contact link the establishment code, for a checklist version its version number, for a holiday its date, for the other kinds without a number empty.

**BR-49 Reading the audit trail.** Only auditors and administrators, newest first, with filters on record kind, record number and user. For an administrator the lines about inspections, samples, corrective actions, extension requests and penalties are left out. Nobody can change or delete a line.

### General

**BR-50 Stale data.** Every action checks state and conditions at the moment it is carried out, not those on the screen. If the action is no longer allowed, it is refused with a message that says the record has changed, and nothing is written. For establishments, settings and checklist questions: if somebody else has saved the record since the screen was opened, saving is refused with such a message, so nobody overwrites the work of somebody else unseen.

**BR-51 Once only.** Pressing a button twice quickly, or two users pressing it at the same time, carries the action out once: one inspection, one set of corrective actions, one penalty, one request id for each sample.

**BR-52 Refusals.** When a rule refuses something, the user sees a message or field marking in plain English that says what is wrong, what was typed stays on the screen, and nothing is saved. It is equally fine not to offer an action at all to a user, for a choice or in a state where it is not allowed.

## 7. Use cases

| No. | Use case | Roles | Screens | Main rules |
|---|---|---|---|---|
| UC-01 | See the dashboard | Team lead, Auditor | SC-02 | BR-44, 45 |
| UC-02 | Add and change establishments | Team lead | SC-03, 04 | BR-08, 50 |
| UC-03 | Link business contacts | Administrator | SC-04 | BR-09 |
| UC-04 | Plan an inspection and assign an inspector | Team lead | SC-05, 06 | BR-10 to 12 |
| UC-05 | Reschedule, reassign or cancel an inspection | Team lead | SC-06 | BR-11, 12, 14 |
| UC-06 | Declare a conflict of interest | Inspector, Team lead, Legal officer | SC-07 | BR-05, 06 |
| UC-07 | End a conflict of interest | Administrator | SC-07 | BR-07 |
| UC-08 | Start an inspection and answer the checklist | Inspector | SC-06 | BR-13, 16 |
| UC-09 | Take a sample and hand it in | Inspector | SC-08 | BR-28 to 30 |
| UC-10 | Synchronise with the laboratory and handle failed or rejected samples | Inspector, Team lead, Administrator | SC-08, 09 | BR-30 to 34 |
| UC-11 | Submit an inspection | Inspector | SC-06 | BR-15, 17, 18 |
| UC-12 | Approve or return an inspection | Team lead | SC-06 | BR-20 to 24 |
| UC-13 | See the own establishments, results and penalties | Business contact | SC-10 | BR-03 |
| UC-14 | Report a corrective action as done | Business contact | SC-10, 11 | table 5.3 |
| UC-15 | Verify or reject a reported action | Inspector, Team lead | SC-11 | table 5.3, BR-24 |
| UC-16 | Ask for an extension | Business contact | SC-11 | BR-25 |
| UC-17 | Decide on an extension | Team lead | SC-11 | BR-26 |
| UC-18 | Create and propose a penalty | Legal officer | SC-12 | BR-35, 36 |
| UC-19 | Approve or return a penalty | Legal officer, Team lead | SC-12 | BR-37 to 39 |
| UC-20 | Settle a penalty | Legal officer | SC-12 | table 5.4, BR-24 |
| UC-21 | Prepare and activate a checklist version | Administrator | SC-13 | BR-19 |
| UC-22 | Manage holidays and settings | Administrator | SC-14 | BR-01, 27, 36 |
| UC-23 | Run daily processing | Administrator | SC-14 | BR-40 to 43 |
| UC-24 | Read the audit trail | Auditor, Administrator | SC-15 | BR-48, 49 |
| UC-25 | Export inspections as CSV | Team lead, Auditor | SC-05 or SC-02 | BR-46, 47 |

## 8. Screens

Names and the division into screens are free, as long as every use case can be done.

- **SC-01 Start**: what waits for this user. Inspector: own Planned and In progress inspections, and Reported actions of the own inspections. Team lead: Submitted inspections, Planned inspections without inspector, Pending extension requests, penalties Awaiting second approval. Legal officer: penalties in Draft (own) and Proposed. Contact: see SC-10. Auditor: the dashboard. Administrator: links to the own tasks. Each part shows only records the user may see.
- **SC-02 Dashboard**: the figures of BR-45.
- **SC-03 Establishments**: list with code, name, district, risk class, rating, next due date; search on code and name (part of the text, upper and lower case equal); filters on district and rating.
- **SC-04 Establishment**: data, contacts, and its inspections.
- **SC-05 Inspections**: list with number, establishment, type, state, planned date, inspector, final score, rating; filters on state and inspector; search on number and establishment name.
- **SC-06 Inspection**: data, checklist with answers, samples, score and rating, actions, penalty (for those who may see it), and the events the user may carry out now.
- **SC-07 Conflicts of interest**: the own ones; for administrators and auditors all.
- **SC-08 Sample**: data, state, attempts, last error, result, log lines.
- **SC-09 Laboratory log.**
- **SC-10 My establishments** (contacts): each establishment with rating, open actions with deadlines, and penalties.
- **SC-11 Corrective actions**: list with number, establishment, description, severity, deadline, state; filter on state; detail with extension request.
- **SC-12 Penalties**: list with number, establishment, state, amount due (amount before final approval); detail shows every factor of the calculation (B, F, R, n, p) and the people involved.
- **SC-13 Checklist versions**: list and questions.
- **SC-14 Administration**: holidays, settings, daily processing, contact links.
- **SC-15 Audit trail.**
