# Sealed checks: SafePlate (complex)

# Part 1. How to test

- The checks stand in five groups, A to E. **Before each of the groups A, B, C and D: fresh start** with `run/start.sh`, and restart the mock (`python3 sources/mock/lablink_mock.py`, or `POST /control/reset`). Group E goes on with the data of group D. Within a group keep the order given: later checks use what earlier ones left. If a failed check left a record in another state, use an equivalent record of your own or start the group again.
- Do each group on one UTC day, and do not let a group run across 02:00 UTC (automatic daily processing, BR-40). Groups D and E belong together. *T*, *W0*, *W-n* and *W+n* are as in the README ("Demo data, Dates"). Work the real dates out before you begin. "Moved" means moved to a working day (BR-01).
- All demo users sign in with the value of `DEMO_PW`.
- **Refused** means: the action or choice is not offered at all, or it is offered and gives a visible message or field marking. In both cases nothing is saved. Both are a pass (BR-52).
- After handing in a sample, wait up to 10 seconds and refresh once if needed (BR-29). "Synchronise" is the user action of BR-32. "Daily run" is the administrator action of BR-40.
- Names of screens, fields and buttons are free, and so is the division over screens. State names, event names and outcome names are fixed by the specification.
- `mock:` lines are calls to the mock's control endpoints, for example `curl -s -X POST localhost:9090/control/mode -d '{"mode":"slow"}'`.
- Judge each check PASS, FAIL or BLOCKED (name the other defect). Weights: **main**, **rule**, **access**, **edge** (integration trouble, double, stale, simultaneous, restart).

# Part 2. Use cases

Total use cases: **25**. Total checks: **57** (main 24, rule 16, access 7, edge 10).

| Use case | Checks |
|---|---|
| UC-01 See the dashboard | C-01, C-02 |
| UC-02 Add and change establishments | C-10, C-11 |
| UC-03 Link business contacts | C-21 |
| UC-04 Plan an inspection and assign an inspector | C-12, C-13, C-14, C-15 |
| UC-05 Reschedule, reassign or cancel an inspection | C-16, C-17 |
| UC-06 Declare a conflict of interest | C-18, C-19 |
| UC-07 End a conflict of interest | C-20 |
| UC-08 Start an inspection and answer the checklist | C-05, C-23, C-24 |
| UC-09 Take a sample and hand it in | C-25, C-40 |
| UC-10 Synchronise with the laboratory and handle failed or rejected samples | C-27, C-33, C-34, C-35, C-36, C-37 |
| UC-11 Submit an inspection | C-26, C-28, C-39 |
| UC-12 Approve or return an inspection | C-29, C-30, C-31, C-32 |
| UC-13 See the own establishments, results and penalties | C-06, C-09 |
| UC-14 Report a corrective action as done | C-41 |
| UC-15 Verify or reject a reported action | C-42, C-51 |
| UC-16 Ask for an extension | C-43 |
| UC-17 Decide on an extension | C-44 |
| UC-18 Create and propose a penalty | C-45, C-47, C-50 |
| UC-19 Approve or return a penalty | C-07, C-48, C-49 |
| UC-20 Settle a penalty | C-51 |
| UC-21 Prepare and activate a checklist version | C-53, C-54 |
| UC-22 Manage holidays and settings | C-38, C-55 |
| UC-23 Run daily processing | C-46, C-52 |
| UC-24 Read the audit trail | C-08, C-56, C-57 |
| UC-25 Export inspections as CSV | C-03, C-04, C-22 |

# Part 3. Checks

## Group A: reading (fresh start; change nothing)

### C-01 Dashboard for the whole service (main)
- **UC:** UC-01
- **User:** `auditor.selma`. **Start:** demo data.
- **Steps:** 1. Open the dashboard. 2. Set the district filter to South.
- **Expected:** 1. Inspections: Planned 2, In progress 1, Submitted 1, Approved 3, Closed 3, Cancelled 0 (0 or not shown). Overdue actions 6. Average final score 55.8. Ratings: A 1, B 1, C 0, D 2, not rated 3. Past next due date 2. Samples waiting 1. Amount due EUR 2,437. 2. Inspections: In progress 1, Submitted 1, Approved 2, others 0; overdue actions 5; average 60.9 (60.85 rounded half up); B 1, D 1, not rated 1; past due 1; samples 1; amount due 2,437.
- **Tests:** BR-44, BR-45, BR-02.

### C-02 Dashboard of a team lead, with a conflict of interest (access)
- **UC:** UC-01
- **Users:** `lead.amara`, `lead.bjorn` (active conflict with E-003). **Start:** demo data.
- **Steps:** Open the dashboard as each user.
- **Expected:** Amara: Planned 2, Approved 1, Closed 3, none In progress or Submitted; overdue actions 1; average 45.8; A 1, D 1, not rated 2; past due 1; samples 0; amount due 0. Bjorn: the same except Closed 1 and A 0 (E-003 does not count).
- **Tests:** BR-03, BR-06, BR-45.

### C-03 CSV export of everything (main)
- **UC:** UC-25
- **User:** `auditor.viktor`. **Start:** demo data.
- **Steps:** Export without dates; open the file as plain text.
- **Expected:** The header line is exactly that of BR-46, then 10 lines, I-0001 to I-0010 in that order. Three of them (quotes around values, a byte order mark at the start, and CRLF or LF line ends are all fine; dates as yyyy-mm-dd): `I-0004,E-002,Harbour Fish Market,North,Routine,Approved,<T-20>,<T-20>,inspector.ravi,45.8,D,1,1`; `I-0005,E-002,Harbour Fish Market,North,Follow-up,Planned,<W+3>,,,,,0,0`; `I-0010,E-006,Grand Regent Hotel,South,Routine,Approved,<T-60>,<T-60>,inspector.tomas,39.8,D,2,3`. In the line of I-0008 score and rating are empty.
- **Tests:** BR-46.

### C-04 CSV export: rows and date range (access)
- **UC:** UC-25
- **Users:** `lead.bjorn`, `auditor.selma`. **Start:** demo data.
- **Steps:** 1. As Bjorn, export without dates. 2. As Selma, export with planned dates from T-60 to T-7.
- **Expected:** 1. Exactly I-0001, I-0004, I-0005, I-0006. 2. Exactly I-0004, I-0008, I-0009, I-0010 (both end dates count).
- **Tests:** BR-03, BR-06, BR-44, BR-46.

### C-05 Which inspections an inspector sees (access)
- **UC:** UC-08
- **Users:** `inspector.ravi`, `inspector.elke`, `inspector.tomas`, `inspector.yuna`. **Start:** demo data.
- **Steps:** List all inspections as each user. As Ravi look for penalties.
- **Expected:** Ravi: I-0001, I-0002, I-0003, I-0004, I-0006. Elke: I-0001 to I-0004. Tomas: I-0007 to I-0010. Yuna: I-0009, I-0010. Nobody sees I-0005 (Planned, not assigned). Ravi sees no penalty, not at I-0004 or I-0001 either.
- **Tests:** BR-03.

### C-06 What a business contact sees (access)
- **UC:** UC-13
- **Users:** `contact.petra`, `contact.oliver`, `contact.quinn`. **Start:** demo data.
- **Steps:** Sign in as each; look at establishments, inspections, actions, penalties.
- **Expected:** Petra: E-002, E-003, E-006; inspections I-0001 to I-0004 and I-0010, not I-0005 and I-0008; for I-0004 score 45.8, rating D and the four Non-compliant answers with remark; penalties P-0001 and P-0003 with amount, due date, amount due and state, without names of approvers. Oliver: E-001 and E-004, no inspections (I-0006 and I-0007 are not shown), no actions, no penalties. Quinn: nothing at all, and no error. Nobody sees samples, conflicts of interest or a CSV export.
- **Tests:** BR-03, BR-44.

### C-07 Legal officers and a conflict of interest (access)
- **UC:** UC-19
- **Users:** `legal.fenna`, `legal.hugo` (active conflict with E-006). **Start:** demo data.
- **Steps:** List inspections and penalties as each user.
- **Expected:** Fenna: I-0001, I-0002, I-0003, I-0004, I-0009, I-0010; P-0001, P-0002, P-0003. Hugo: the same without I-0010 and without P-0003.
- **Tests:** BR-03, BR-06.

### C-08 Administrator and auditor (access)
- **UC:** UC-24
- **Users:** `admin.wanda`, `auditor.selma`. **Start:** demo data.
- **Steps:** 1. As Wanda, look for inspections, corrective actions, penalties and the dashboard; open the conflicts of interest. 2. As Selma, open I-0007, S-0002, A-0003, P-0002 and the conflicts of interest; look for any way to change them; look for settings to change and the daily run.
- **Expected:** 1. No inspections, actions, penalties or dashboard. Three conflicts (Elke with E-001, Bjorn with E-003, Hugo with E-006). 2. Selma can read all of them, change nothing, and cannot start the daily run or a synchronisation.
- **Tests:** BR-03, BR-32, BR-40, BR-44.

### C-09 No way round by address (access)
- **UC:** UC-13
- **Users:** `lead.celia`, then `lead.amara`, `contact.oliver`, `inspector.elke`. **Start:** demo data.
- **Steps:** 1. As Celia, open I-0007 and P-0002 and copy the addresses, if they identify the record. 2. Open them as each other user. 3. As each other user, search the inspection list, where there is one, for `Nursery`.
- **Expected:** Nobody but Celia gets to see the records; a refusal, an empty page or the start page is fine. The search gives nothing. If addresses do not identify records, judge step 3 only.
- **Tests:** BR-04.

## Group B: planning and conflicts of interest (fresh start)

### C-10 Add an establishment (main)
- **UC:** UC-02
- **Users:** `lead.amara`, `lead.bjorn`, `lead.celia`. **Start:** highest code is E-007.
- **Steps:** 1. As Amara, add an establishment with name `=Best "Burgers", North`, an address, type Restaurant, risk class Normal, size Small. 2. Look at it as Bjorn and as Celia.
- **Expected:** 1. Code E-008, district North (no other choice), not rated, next due date T+30 moved; rating and next due date could not be typed. 2. Bjorn sees it, Celia does not.
- **Tests:** BR-08, BR-03, section 3.

### C-11 Two leads change the same establishment (edge)
- **UC:** UC-02
- **Users:** `lead.amara`, `lead.bjorn` at the same time. **Start:** E-007, risk class Normal.
- **Steps:** 1. Both open E-007 for changing. 2. Amara sets the address to `1 First Street` and saves. 3. Bjorn, without reloading, sets the address to `2 Second Street` and saves. 4. Bjorn reloads and changes it again.
- **Expected:** 3. Refused with a message that the record has changed; the address is `1 First Street`. 4. Saved.
- **Tests:** BR-50.

### C-12 Plan an inspection and assign an inspector (main)
- **UC:** UC-04
- **Users:** `lead.amara`, `inspector.ravi`, `inspector.elke`. **Start:** highest number is I-0010; E-007 has no inspection.
- **Steps:** 1. Plan an inspection of E-007 on W+6 for Ravi. 2. As Ravi and as Elke, look at the list of inspections.
- **Expected:** I-0011, Routine, Planned, E-007, W+6, Ravi. Ravi sees it, Elke does not.
- **Tests:** BR-10, BR-11, BR-12, BR-03.

### C-13 Limits of the planned date (rule)
- **UC:** UC-04
- **User:** `lead.amara`. **Start:** E-008 (from C-10) has no inspection.
- **Steps:** Plan an inspection of E-008 without inspector on: 1. the last working day before T; 2. the first Saturday after T; 3. the first working day later than T+60; 4. the last working day not later than T+60.
- **Expected:** 1, 2 and 3 refused. 4 is saved as I-0012, without inspector.
- **Tests:** BR-11, BR-12 last sentence.

### C-14 One open inspection for each establishment (rule)
- **UC:** UC-04
- **User:** `lead.amara`. **Start:** E-002 has I-0005 Planned (and I-0004 Approved).
- **Steps:** Plan an inspection of E-002 on W+8 without inspector.
- **Expected:** Refused. (Positive control: C-12 and C-15.)
- **Tests:** BR-10.

### C-15 Rotation and conflict when assigning (rule)
- **UC:** UC-04
- **User:** `lead.amara`. **Start:** E-003: last two inspections by Elke. E-002: last two Approved or Closed by Ravi. Elke has a conflict with E-001.
- **Steps:** 1. Plan E-003 on W+7 with Elke. 2. The same with Ravi. 3. Assign Ravi to I-0005. 4. Assign Elke to I-0005. 5. Assign Elke to I-0006 instead of Ravi. 6. Look whether Tomas can be chosen anywhere.
- **Expected:** 1, 3 and 5 refused. 2 saved as I-0013. 4 saved. 6. No (other district).
- **Tests:** BR-12 a, b, c.

### C-16 At most three inspections a day (rule)
- **UC:** UC-05
- **User:** `lead.amara`. **Start:** Ravi: I-0011 on W+6, I-0006 on W0, I-0013 on W+7; I-0012 (E-008) without inspector.
- **Steps:** 1. Reschedule I-0006 to W+6. 2. Reschedule I-0012 to W+6 and assign Ravi. 3. Reschedule I-0013 to W+6. 4. Reschedule I-0013 to W+8.
- **Expected:** 1 and 2 saved (Ravi now has three on W+6). 3 refused. 4 saved.
- **Tests:** BR-12 d.

### C-17 Cancel an inspection (main)
- **UC:** UC-05
- **Users:** `lead.amara`, `inspector.ravi`. **Start:** I-0013 Planned.
- **Steps:** 1. Cancel I-0013 without a reason. 2. With reason `Closed for rebuilding`. 3. Try to reschedule it. 4. As Ravi, look whether an inspection can be cancelled.
- **Expected:** 1 refused. 2 Cancelled with the reason. 3 refused. 4 not possible.
- **Tests:** table 5.1.

### C-18 Declare a conflict of interest (main)
- **UC:** UC-06
- **Users:** `inspector.ravi`, `lead.amara`. **Start:** I-0011 (E-007) Planned for Ravi.
- **Steps:** 1. As Ravi, declare a conflict with E-007, without a reason. 2. With reason `Neighbour`. 3. Declare it a second time. 4. Look for I-0011 as Ravi, then as Amara. 5. As Amara, assign Ravi to I-0011.
- **Expected:** 1 refused. 2 active from T. 3 refused. 4. Ravi does not see I-0011; Amara sees it Planned without inspector. 5 refused.
- **Tests:** BR-05, BR-06, BR-12 b.

### C-19 No conflict while the work is going on (rule)
- **UC:** UC-06
- **User:** `inspector.tomas`. **Start:** I-0008 (E-006) In progress and I-0007 (E-004) Submitted, both by Tomas.
- **Steps:** Declare a conflict with 1. E-006; 2. E-004; 3. E-005.
- **Expected:** 1 and 2 refused with a message. 3 accepted; Tomas no longer sees I-0009.
- **Tests:** BR-05, BR-06.

### C-20 End a conflict of interest (main)
- **UC:** UC-07
- **Users:** `lead.bjorn`, `admin.zeno`. **Start:** Bjorn has an active conflict with E-003.
- **Steps:** 1. As Bjorn, look for a way to end the conflict and for I-0002. 2. As Zeno, end it without a reason, then with reason `Relative sold the bakery`. 3. As Bjorn, look for I-0002 and I-0003.
- **Expected:** 1. No way to end it; I-0002 not visible. 2. Without a reason refused; then ended with end date T. 3. Both visible.
- **Tests:** BR-06, BR-07.

### C-21 Link and unlink a business contact (main)
- **UC:** UC-03
- **Users:** `admin.wanda`, `contact.quinn`. **Start:** Quinn has no links.
- **Steps:** 1. As Wanda, link Quinn to E-003. 2. Try the same link again. 3. As Quinn, look around. 4. As Wanda, remove the link. 5. As Quinn, look again.
- **Expected:** 2 refused. 3. Quinn sees E-003 with rating A, and I-0002 and I-0003. 5. Nothing.
- **Tests:** BR-09, BR-03, section 3 (4).

### C-22 Special characters in the CSV export (edge)
- **UC:** UC-25
- **User:** `lead.amara`. **Start:** I-0012 for E-008 `=Best "Burgers", North`.
- **Steps:** Export; read the line of I-0012 as plain text.
- **Expected:** The name stands as `"'=Best ""Burgers"", North"`: a single quote in front, inner double quotes doubled, in double quotes.
- **Tests:** BR-47.

## Group C: inspection and laboratory (fresh start, mock reset, mock mode normal)

### C-23 Start an inspection and answer in parts (main)
- **UC:** UC-08
- **User:** `inspector.ravi`. **Start:** I-0006 (E-001) Planned for W0, Ravi.
- **Steps:** 1. Start I-0006. 2. Answer Q1 Compliant and Q3 Compliant, save, sign out, sign in, open it again.
- **Expected:** 1. In progress, inspection date T, eight questions Q1 to Q8 (not Q9). 2. Both answers are still there, the others are open.
- **Tests:** BR-13, BR-16, BR-19.

### C-24 Not too early, and only the assigned inspector (rule)
- **UC:** UC-08
- **Users:** `lead.amara`, `inspector.elke`, `inspector.ravi`. **Start:** I-0005 Planned for W+3 without inspector.
- **Steps:** 1. As Amara, assign Elke to I-0005. 2. As Elke, start it. 3. As Elke, look for I-0006.
- **Expected:** 2 refused: the planned date has not come. 3. Not visible. (Positive control: C-23.)
- **Tests:** BR-13, BR-03.

### C-25 Take samples and hand them in (main)
- **UC:** UC-09
- **User:** `inspector.ravi`. **Start:** I-0006 In progress; highest sample is S-0002. mock: `DELETE /control/requests`.
- **Steps:** 1. Add a sample: `Tomato soup`, HISTAMINE, taken now. 2. Add a second: `Chicken curry`, LISTERIA, taken now. 3. Hand in the first one. 4. mock: `GET /control/requests`.
- **Expected:** S-0003 and S-0004 in state New; after step 3 S-0003 is Sent with a laboratory reference `LAB-...` and 1 attempt. The mock received one `POST /samples` with sampleNumber S-0003, establishmentCode E-001, productName Tomato soup, testType HISTAMINE, a filled requestId, takenAt of the form 2026-03-01T09:30:00Z that equals the time entered (UTC), answered 202.
- **Tests:** BR-28, BR-30, table 5.2, mock contract.

### C-26 What stops the submission (rule)
- **UC:** UC-11
- **User:** `inspector.ravi`. **Start:** I-0006 with two answers; S-0004 New.
- **Steps:** 1. Submit. 2. Answer all others: Q4 and Q6 Non-compliant without a remark, Q8 Not applicable, the rest Compliant; submit. 3. Add a remark to Q4 and Q6; submit. 4. Hand in S-0004; do not submit yet.
- **Expected:** 1, 2 and 3 refused (missing answers; missing remarks; a sample in state New), still In progress. 4. S-0004 Sent.
- **Tests:** BR-15.

### C-27 Results from the laboratory (main)
- **UC:** UC-10
- **User:** `inspector.ravi`. **Start:** S-0003 and S-0004 Sent.
- **Steps:** 1. mock: complete S-0003 with PASS and S-0004 with FAIL. 2. Look at the samples before synchronising. 3. Synchronise.
- **Expected:** 2. Still Sent. 3. A summary with numbers. S-0003 Completed, PASS, measured 20, limit 200 mg/kg. S-0004 Completed, FAIL, measured 250, limit 100 cfu/g.
- **Tests:** BR-32, BR-33, table 5.2.

### C-28 Score and rating (main)
- **UC:** UC-11
- **Users:** `inspector.ravi`. **Start:** I-0006: Q4 (10) and Q6 (5) Non-compliant, Q8 Not applicable, one failed sample.
- **Steps:** Submit.
- **Expected:** Submitted. Checklist score 81.3 (65 ÷ 80 = 81.25, half up), final score 71.3, rating C. Ravi cannot change an answer or add a sample any more.
- **Tests:** BR-02, BR-16, BR-17, BR-18.

### C-29 Approve an inspection (main)
- **UC:** UC-12
- **Users:** `lead.amara`, `lead.bjorn`, both with I-0006 open at the same time. **Start:** I-0006 Submitted, 71.3, C; E-001 risk class High.
- **Steps:** 1. Both open I-0006. 2. Amara approves. 3. Look at I-0006, E-001 and the inspections of E-001.
- **Expected:** I-0006 Approved by Amara on T. E-001: rating C, next due date is T plus 3 months (if that month has no such day, its last day), moved. Three actions: Q4 Major, deadline 10 working days after T; Q6 Minor, 20 working days; `Failed laboratory test: Chicken curry`, Critical, 2 working days; all Open. A new Follow-up inspection of E-001, Planned, without inspector, planned date T+14 moved.
- **Tests:** BR-01, BR-21, BR-22, BR-23, BR-18.

### C-30 The second approval of the same inspection (edge)
- **UC:** UC-12
- **User:** `lead.bjorn`, with the page from C-29 still open and not reloaded. **Start:** Bjorn's screen still shows I-0006 Submitted.
- **Steps:** Bjorn approves (or returns) I-0006.
- **Expected:** Refused with a message that the record has changed. Still three actions and one Follow-up; approved by Amara.
- **Tests:** BR-50, BR-51.

### C-31 An unfinished sample stops the approval; a late result changes the rating (rule)
- **UC:** UC-12
- **Users:** `inspector.tomas`, `lead.celia`. **Start:** I-0008 In progress, S-0002 Sent.
- **Steps:** 1. As Tomas, answer all eight questions Compliant and submit. 2. As Celia, approve. 3. mock: complete S-0002 with FAIL; as Celia, synchronise. 4. Look at I-0008. 5. Approve.
- **Expected:** 1. Accepted; 100.0, rating A. 2. Refused. 4. Final score 90.0, checklist score 100.0, rating C (a failed sample never gives better than C). 5. Approved; one Critical action; rating of E-006 is C.
- **Tests:** BR-15, BR-17, BR-18, BR-20, BR-21, BR-22.

### C-32 Return an inspection (main)
- **UC:** UC-12
- **Users:** `lead.dario`, `inspector.tomas`. **Start:** I-0007 Submitted, Q5 Non-compliant.
- **Steps:** 1. Return I-0007 without a reason, then with reason `Check the cold store again`. 2. As Tomas, open it, read the reason, and set Q1 to Non-compliant with a remark and Q5 to Compliant; save.
- **Expected:** 1. Without a reason refused; then In progress. 2. The reason is visible, the changes are saved. (Do not submit yet.)
- **Tests:** table 5.1, BR-16.

### C-33 The laboratory answers too late (edge)
- **UC:** UC-10
- **User:** `inspector.tomas`. **Start:** I-0007 In progress. mock: `DELETE /control/requests`, mode slow (8 seconds).
- **Steps:** 1. Take a sample `Rice salad`, SALMONELLA; hand it in; measure the time until the outcome shows. 2. mock: mode normal. 3. Synchronise. 4. mock: requests.
- **Expected:** 1. Within 10 seconds: state Retry, 1 attempt, and the rest of the app keeps working. 3. Sent, 2 attempts, with a laboratory reference. 4. Two `POST /samples` for this sample number with the **same** requestId, answered 202 and 200.
- **Tests:** BR-28, BR-29, BR-30, BR-31.

### C-34 The laboratory is down: four attempts, then stop (edge)
- **UC:** UC-10
- **User:** `inspector.tomas`. **Start:** I-0007 In progress. mock: `DELETE /control/requests`, mode failing.
- **Steps:** 1. Take a sample `Egg wrap`, SALMONELLA; hand it in. 2. Synchronise three times. 3. Synchronise once more. 4. mock: mode normal; synchronise. 5. Hand it in again. 6. mock: requests.
- **Expected:** 1. Retry, 1 attempt. 2. After each run one attempt more; after the third Failed with 4 attempts; each run also says that fetching results failed. 3 and 4. Still Failed. 5. Sent. 6. Exactly five `POST /samples` for this sample (503 four times, then 202), all with the same requestId.
- **Tests:** BR-28, BR-30, BR-31, BR-32.

### C-35 The laboratory rejects a sample (edge)
- **UC:** UC-10
- **User:** `inspector.tomas`. **Start:** I-0007 In progress. mock: `DELETE /control/requests`, mode reject.
- **Steps:** 1. Take a sample `Fish cake`, HISTAMINE; hand it in. 2. Synchronise. 3. mock: mode normal. 4. Change the product name to `Cod fish cake` and hand it in again. 5. mock: requests.
- **Expected:** 1. Rejected; `The laboratory does not accept this sample.` is shown at the sample. 2. Still Rejected, no new `POST`. 4. Sent. 5. Two `POST /samples` with **different** requestIds, the second with the new name.
- **Tests:** BR-28, BR-30, table 5.2, BR-16.

### C-36 Double and contradicting results (edge)
- **UC:** UC-10
- **Users:** `inspector.tomas`, `admin.wanda`. **Start:** `Rice salad` (C-33) Sent, call its number S-x.
- **Steps:** 1. mock: complete S-x with PASS; mode duplicate. 2. Synchronise twice. 3. mock: mode normal; complete S-x again, now with FAIL. 4. Synchronise. 5. As Wanda, open the laboratory log.
- **Expected:** 2. Completed, PASS, no error. 4. Still PASS. 5. For S-x exactly one line `Processed`, at least one `Duplicate`, and one `Ignored`.
- **Tests:** BR-33, BR-34.

### C-37 The laboratory cannot be reached; cancel a sample (edge)
- **UC:** UC-10
- **Users:** `inspector.tomas`, `lead.dario`. **Start:** I-0007 In progress. Stop the mock process.
- **Steps:** 1. As Tomas, take a sample `Ham roll`, LISTERIA; hand it in. 2. As Dario, open the sample; cancel it without a reason, then with reason `Sample was spoilt`. 3. Start the mock again. 4. Synchronise. 5. mock: requests.
- **Expected:** 1. Retry with a message; the app keeps working. 2. Without a reason refused; then Cancelled. 4. Still Cancelled. 5. No `POST /samples` for this sample.
- **Tests:** BR-27, BR-30, table 5.2.

### C-38 One setting for the address of the laboratory (main)
- **UC:** UC-22
- **Users:** `admin.zeno`, `inspector.tomas`. **Start:** I-0007 In progress. Start a second mock on port 9191 next to the first.
- **Steps:** 1. As Zeno, set the base URL to `http://localhost:9191`. 2. As Tomas, take a sample `Cream cake`, LISTERIA, and hand it in. 3. Look at `/control/requests` of both mocks. 4. Set the base URL back.
- **Expected:** Sent. Only the mock on 9191 received the sample.
- **Tests:** BR-27.

### C-39 A critical question limits the rating (rule)
- **UC:** UC-11
- **User:** `inspector.tomas`. **Start:** I-0007 with only Q1 Non-compliant (C-32) and no sample with result FAIL or state New.
- **Steps:** Submit.
- **Expected:** Checklist and final score 75.9; rating C, not B.
- **Tests:** BR-17, BR-18.

### C-40 Double click on handing in (edge)
- **UC:** UC-09
- **Users:** `lead.dario`, `inspector.tomas`. **Start:** I-0007 Submitted. mock: `DELETE /control/requests`, mode normal.
- **Steps:** 1. As Dario, return I-0007 with a reason. 2. As Tomas, take a sample `Pea soup`, HISTAMINE; double-click on handing in, quickly. 3. mock: requests and state.
- **Expected:** One sample `Pea soup`, Sent. All `POST /samples` for it (one is best) have the same requestId, and the mock holds one sample for it.
- **Tests:** BR-28, BR-51.

## Group D: actions, extensions, penalties, daily processing (fresh start)

### C-41 Report an action as done (main)
- **UC:** UC-14
- **Users:** `contact.petra`, `contact.oliver`. **Start:** A-0002 Overdue (E-002).
- **Steps:** 1. As Oliver, look for A-0002. 2. As Petra, report A-0002 as done without a note, then with note `New fridge installed`.
- **Expected:** 1. Not visible. 2. Without a note refused; then Reported with the note.
- **Tests:** table 5.3, BR-03.

### C-42 Verify and reject (main)
- **UC:** UC-15
- **Users:** `inspector.ravi`, `contact.petra`, `inspector.elke`. **Start:** A-0002 Reported (deadline W-4), A-0004 Reported (deadline W+2).
- **Steps:** 1. As Elke, look whether A-0004 can be verified. 2. As Ravi, reject A-0002 without a reason, then with reason `Fridge is still too warm`. 3. Reject A-0004 with reason `One surface left`. 4. As Petra, read the reason at A-0004 and report it again. 5. As Ravi, verify A-0004.
- **Expected:** 1. No: she is not the inspector of I-0004. 2. Without a reason refused; then Overdue (its deadline has passed). 3. Open (deadline has not passed). 5. Verified; nothing can be changed any more; I-0004 stays Approved.
- **Tests:** table 5.3, BR-24.

### C-43 Limits of an extension request (rule)
- **UC:** UC-16
- **User:** `contact.petra`. **Start:** A-0005 Open, Minor, deadline W+5, no request; A-0003 with a Pending request; A-0002 Overdue, Critical.
- **Steps:** Ask for an extension: 1. for A-0002; 2. a second one for A-0003; for A-0005 with reason `Printer broken` and date 3. W+5; 4. the first Saturday after W+5; 5. W+16; 6. W+15. 7. A second one for A-0005.
- **Expected:** 1 to 5 refused. 6 accepted, Pending; the deadline is still W+5. 7 refused.
- **Tests:** BR-25.

### C-44 Decide on an extension (main)
- **UC:** UC-17
- **Users:** `lead.amara`, `contact.petra`. **Start:** Pending requests for A-0003 and A-0005.
- **Steps:** 1. Refuse the request for A-0003 without a reason (do not decide it). 2. Grant the request for A-0005. 3. As Petra, look at A-0005.
- **Expected:** 1 refused, still Pending. 2 and 3. Granted, deadline W+15, action Open.
- **Tests:** BR-26, table 5.3.

### C-45 Create a penalty (main)
- **UC:** UC-18
- **User:** `legal.hugo`. **Start:** I-0004 (E-002, Medium) with only A-0002 (Critical, deadline W-4) Overdue; P-0001 approved T-380.
- **Steps:** 1. Create a penalty for I-0004. 2. Set the adjustment to −10 without a reason, then with reason `Business cooperates`. 3. Try the adjustment −21. 4. Set the adjustment back to 0. 5. Propose it without a motivation.
- **Expected:** 1. P-0004, Draft, EUR 810 (400 × 1.5 × 1.25 × 1.08), showing B 400, F 1.5, repeat yes, n 4, p 0. 2. Without a reason refused; then EUR 729. 3 refused. 4. EUR 810. 5 refused.
- **Tests:** BR-35, BR-36, table 5.4.

### C-46 Daily processing (main)
- **UC:** UC-23
- **Users:** `admin.zeno`, `auditor.selma`. **Start:** A-0003 Open, deadline W-1, with a Pending request; P-0003 Approved, due T-1, 2437; E-007 next due T+10 without inspection.
- **Steps:** 1. As Zeno, run daily processing with today's date. 2. As Selma, look at A-0003, its request, P-0003, the inspections of E-007. 3. Run it again with today's date.
- **Expected:** 1. Summary: 1 action overdue, 1 request lapsed, 1 penalty late, 1 inspection planned. 2. A-0003 Overdue; request Lapsed; P-0003 Late, surcharge 244, amount due 2,681; I-0011 Routine, Planned, no inspector, planned date T+10 moved. A-0005 is still Open. 3. Zero for all four; amount due still 2,681.
- **Tests:** BR-40 to BR-43.

### C-47 The amount is calculated again when proposed (rule)
- **UC:** UC-18
- **Users:** `legal.hugo`. **Start:** P-0004 Draft, 810; meanwhile A-0003 (Major) is Overdue as well.
- **Steps:** 1. Give the motivation `Deadlines passed` and propose P-0004. 2. Look for a way to change or approve it as Hugo.
- **Expected:** 1. Proposed, EUR 1,114 (550 × 1.5 × 1.25 × 1.08 = 1,113.75; n still from W-4). 2. Neither is possible while it is Proposed. Withdrawing it (with a reason) may be offered; do not use it.
- **Tests:** BR-02, BR-36, BR-37, table 5.4.

### C-48 Two approvals above the threshold (main)
- **UC:** UC-19
- **Users:** `legal.fenna`, `lead.amara` (approved I-0004), `lead.bjorn`, `contact.petra`. **Start:** P-0004 Proposed by Hugo, 1,114.
- **Steps:** 1. As Petra, look for P-0004. 2. As Fenna, approve. 3. As Amara, approve. 4. As Bjorn, approve. 5. As Petra, look again.
- **Expected:** 1. Not visible. 2. Awaiting second approval. 3 refused. 4. Approved: final approval date T, due date T+30, amount due 1,114. 5. Visible with amount and due date.
- **Tests:** BR-37, BR-38, BR-39, BR-03.

### C-49 One approval below the threshold, but never by the proposer (rule)
- **UC:** UC-19
- **Users:** `legal.fenna`, `legal.hugo`. **Start:** P-0002 Proposed by Fenna, 203.
- **Steps:** 1. As Fenna, approve P-0002. 2. As Hugo, return it without a reason. 3. As Hugo, approve it.
- **Expected:** 1 and 2 refused. 3. Approved at once, due date T+30, amount due 203.
- **Tests:** BR-37, BR-39, table 5.4.

### C-50 When no penalty can be created (rule)
- **UC:** UC-18
- **User:** `legal.fenna`. **Start:** I-0004 has P-0004 Approved; I-0002 is Closed; I-0010 has P-0003.
- **Steps:** Create a penalty for 1. I-0004; 2. I-0002; 3. I-0010.
- **Expected:** All refused. (Positive control: C-45.)
- **Tests:** BR-35.

### C-51 Settle a penalty; the inspection closes by itself (main)
- **UC:** UC-20, UC-15
- **Users:** `legal.hugo`, `admin.wanda`, `contact.quinn`, `inspector.tomas`. **Start:** P-0002 Approved; I-0009 (E-005) Approved with A-0006 and A-0007 Overdue; E-005 has no contact.
- **Steps:** 1. As Hugo, settle P-0002 with date T+1, then with date T. 2. Look at I-0009. 3. As Wanda, link Quinn to E-005. 4. As Quinn, report A-0006 and A-0007 as done with a note. 5. As Tomas, verify A-0006; look at I-0009; verify A-0007; look again.
- **Expected:** 1. T+1 refused; then Settled. 2. Still Approved. 5. After the first Approved, after the second Closed.
- **Tests:** BR-24, BR-09, tables 5.3 and 5.4.

### C-52 A processing date in the future (rule)
- **UC:** UC-23
- **Users:** `admin.zeno`, `legal.fenna`. **Start:** P-0004 Approved, due T+30, 1,114; P-0003 Late, 2,681.
- **Steps:** 1. Run daily processing with date T+61, then T-1. 2. With date T+31. 3. Look at P-0004 and P-0003.
- **Expected:** 1 refused both times. 2 and 3. P-0004 Late, surcharge 111, amount due 1,225. P-0003 unchanged at 2,681. A-0005 is Overdue if its deadline W+15 is before T+31.
- **Tests:** BR-40, BR-41, BR-42.

## Group E: checklists, administration, audit trail, restart (goes on with the data of group D)

### C-53 Activate a new checklist version with four eyes (main)
- **UC:** UC-21
- **Users:** `admin.wanda`, `admin.zeno`, `inspector.tomas`, `inspector.ravi`. **Start:** version 2 Active, version 3 Draft; I-0008 In progress on version 2; I-0006 Planned for W0.
- **Steps:** 1. As Wanda, change the points of Q9 in version 3 to 12; try points 26. 2. As Wanda, activate version 3. 3. As Zeno, activate it. 4. Try to change a question of version 3 and of version 2. 5. As Tomas, open I-0008. 6. As Ravi, start I-0006.
- **Expected:** 1. 12 saved, 26 refused. 2 refused: she changed it last. 3. Version 3 Active, version 2 Retired. 4 refused. 5. Still eight questions. 6. Nine questions, Q9 with 12 points if points are shown.
- **Tests:** BR-19, BR-13, section 3 (7).

### C-54 One Draft at a time (rule)
- **UC:** UC-21
- **User:** `admin.zeno`. **Start:** version 3 Active, no Draft.
- **Steps:** 1. Start a new Draft. 2. Start another one. 3. Add a question with code `Q9`, then with code `Q10`, text `Menu is correct`, Minor, 2 points.
- **Expected:** 1. Version 4, Draft, nine questions. 2 refused. 3. Q9 refused (code exists), Q10 saved.
- **Tests:** BR-19, section 3 (7).

### C-55 A holiday is not a working day (rule)
- **UC:** UC-22
- **Users:** `admin.wanda`, `lead.amara`. **Start:** E-003 has no open inspection, or cancel the one it has. Choose a working day H between W+5 and W+20.
- **Steps:** 1. As Wanda, add holiday H, `Test Day`; add it a second time. 2. As Amara, plan an inspection of E-003 on H. 3. As Wanda, remove the holiday. 4. As Amara, plan it on H again.
- **Expected:** 1. Saved; the second one refused. 2 refused. 4 saved.
- **Tests:** BR-01, BR-11, section 3 (15).

### C-56 The audit trail (main)
- **UC:** UC-24
- **Users:** `auditor.selma`, `admin.zeno`, `lead.amara`. **Start:** group D done.
- **Steps:** 1. As Selma, filter on P-0004. 2. Filter on A-0002. 3. As Zeno, open the audit trail and look for P-0004, `Daily processing run` and the contact link of C-51. 4. As Amara, look for the audit trail. 5. As Selma, look for a way to change or delete a line.
- **Expected:** 1. Newest first and each with user, time, old and new state: Became late, Second approval (Bjorn), First approval (Fenna), Proposed (Hugo, Draft to Proposed), one or more Changed (Hugo), Created (Hugo); no line for the refused attempts. 2. Reported done (Petra), Rejected (Ravi) with the reason `Fridge is still too warm`, Reported to Overdue. 3. No P-0004; the other two are there. 4 and 5. Not possible.
- **Tests:** BR-48, BR-49.

### C-57 Restart on existing data without the laboratory (edge)
- **UC:** UC-24
- **Users:** `auditor.selma`, `lead.amara`. **Start:** all of the above. Stop all mocks.
- **Steps:** 1. Note Selma's dashboard figures. 2. `run/stop.sh`, then `run/start.sh --keep-data`. 3. Compare the dashboard; open P-0004 and the audit trail. 4. As Amara, add an establishment.
- **Expected:** 2. READY although no laboratory is running. 3. Same figures; P-0004 Late with 1,225; no demo record twice; the audit trail is complete. 4. The code is one higher than the highest so far.
- **Tests:** README Run contract and The laboratory service, BR-27, section 3.
