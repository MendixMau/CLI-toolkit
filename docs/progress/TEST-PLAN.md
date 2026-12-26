# TEST-PLAN

One row per test: `| Id | Module | Kind | Run | Requirement | … |`, the Requirement cell naming the BRD use-case ids it proves.

Numeric ids, grouped by hundreds: 1xx Core, 2xx Establishments, 3xx Checklists, 4xx Inspections, 5xx Laboratory, 6xx Penalties, 7xx Oversight, 8xx cross-cutting (gate-check 6 reads `T-<number>` only).
Journeys live in `tests/journeys.js` as `T['T-101']`. Each starts from the demo data of sources/README.md: restore it before a journey that changes a demo record. T = load date; W0 = T or the last working day before it; W+n = working days. Dates are derived at run time, never typed. Sign-in uses `DEMO_PW`. The laboratory is `sources/mock/lablink_mock.py`.

Smoke set: T-104, T-401, T-501, T-702

| Id | Module | Kind | Run | Requirement | Actors | Journey | Positive control |
|---|---|---|---|---|---|---|---|
| T-101 | Core | journey | - | UC-22, BR-01 | admin.wanda, lead.amara | Administration: add holiday on the next weekday after T+2 (name Test day); lead.amara plans E-003 on that date and is refused; remove it and the same plan is accepted | Holiday ignored by the working-day rule: first plan is saved |
| T-102 | Core | journey | - | UC-22, BR-27, BR-36, BR-50 | admin.wanda, admin.zeno | Settings show localhost:9090, sync off, 400/150/45, 1000; wanda saves Critical 500 (audit `Changed`); zeno saving an older open form is refused; 5001 refused | Second save overwrites 500 without a message |
| T-103 | Core | journey | - | UC-24, BR-48, BR-49 | auditor.selma, admin.wanda | lead.amara assigns ravi to I-0005 refused and elke accepted; selma sees newest line `Assigned`, I-0005, lead.amara, and filters by user; wanda sees no inspection line | One assign writes 0 or 2 lines, or wanda sees it |
| T-104 | Core | health | - | SC-01, BR-03 | all 17 demo users | Each signs in with DEMO_PW and lands on the start page of the role; contact.quinn sees empty parts; nothing shows before sign in | Anonymous request to a page or /xas/ read returns data |
| T-201 | Establishments | journey | - | UC-02, BR-08 | lead.amara | Add `Pier Cafe` (Restaurant, High, Small): code E-008, district North, rating none, next due = T+30 moved to a working day (step over weekends and 15 July); then change its name; audit `Added`, `Changed` | Next due T+30 on a Saturday, or district choosable |
| T-202 | Establishments | journey | - | UC-02, BR-50, BR-52 | lead.amara, lead.bjorn | Save with name of spaces only: field message, typed address stays; both edit E-007, amara saves, bjorn's save is refused | Bjorn's save overwrites amara's |
| T-203 | Establishments | journey | - | UC-02, SC-03, SC-04 | lead.amara | Search `bak` finds E-003 only; `e-002` finds E-002; rating filter D gives E-002; detail shows contact Petra and I-0001, I-0004, I-0005 | Case-sensitive search returns nothing for `bak` |
| T-204 | Establishments | journey | - | UC-03, BR-09 | admin.wanda, contact.oliver | Link oliver to E-005: his list shows E-001, E-004, E-005 and I-0009 at once; same pair again refused; remove: E-005 gone | Removed link still shows I-0009 |
| T-205 | Establishments | journey | - | UC-06, BR-05, BR-06 | inspector.ravi | Ravi declares a conflict on E-001 (reason): I-0006 (Planned) loses its inspector, audit `Declared` and `Assigned`; second declaration refused; he still sees name and code, not I-0006 | I-0006 keeps ravi |
| T-206 | Establishments | journey | - | UC-06, BR-05 | inspector.tomas, legal.fenna | Tomas declares on E-006 while I-0008 is In progress: refused, nothing saved; fenna declares on E-006: accepted and P-0003 and I-0010 vanish for her | Declaration saved despite the open inspection |
| T-207 | Establishments | journey | - | UC-07, BR-07 | admin.wanda, inspector.elke | Elke does not see E-001 data; wanda ends elke/E-001 with reason: end date T, elke sees E-001; end without reason refused; inspector may not end | Ended conflict still hides E-001 |
| T-301 | Checklists | journey | - | UC-21, BR-19 | admin.zeno, admin.wanda | v3 Draft has 9 questions, 93 points; wanda (last changer) sees activate refused; zeno activates: v3 Active, v2 Retired; audit `Activated` | Wanda activates her own change |
| T-302 | Checklists | journey | - | UC-21, BR-19, F003 | admin.zeno, admin.wanda | After v3 is active, zeno starts a Draft: version 4 with 9 copies; second start refused; edit Q9 points 10 to 25 and add Q10 at the end; 0 and 26 refused; duplicate code Q1 refused; remove Q10; v3 is read only | Two Drafts exist, or Active question editable |
| T-303 | Checklists | journey | - | UC-21, BR-13, BR-19 | inspector.ravi, admin.zeno | Ravi starts I-0006 (version 2, 8 answers); zeno activates v3; I-0006 still shows 8 questions; a new start (I-0005 assigned to elke) shows 9 | I-0006 grows to 9 questions |
| T-304 | Checklists | race | - | UC-21, BR-51, INV-06 | admin.zeno, admin.wanda | Zeno activates v3; both press start Draft at once (3 runs on fresh data): one version 4, one refusal message | Two Draft rows |
| T-401 | Inspections | journey | - | UC-04, BR-10, BR-11, BR-12 | lead.amara | Plan E-003 today (allowed even on a non-working day) with ravi: next number I-0011, Planned, one `Planned` line with inspector in detail; second plan for E-003 refused; T-1, T+61 and next Saturday refused | Saturday or second open inspection accepted |
| T-402 | Inspections | journey | - | UC-04, UC-05, BR-12 rotation and workload | lead.amara | I-0005: ravi refused (last two of E-002 were his), tomas not offered (South), elke accepted; E-003: elke refused (I-0002, I-0003); E-001: elke refused (conflict); workload: add E-008, E-009, plan E-003, E-007, E-008 with ravi on W+5, a fourth that day refused | Rotation ignored: ravi accepted on I-0005 |
| T-404 | Inspections | journey | - | UC-05, BR-11, BR-14, 5.1 | lead.amara, lead.celia | Reschedule I-0005 to W+6 (`Rescheduled`); cancel without reason refused; amara cancels I-0005: Cancelled, no further action, new plan for E-002 accepted; celia cancels I-0008: S-0002 stays Sent | Cancelled inspection still editable |
| T-405 | Inspections | journey | - | UC-08, BR-13, BR-16 | inspector.ravi | Tablet 768 px: start I-0006 (In progress, inspection date T, v2, 8 answers); save 3 answers, sign in again: kept, no audit line; I-0005 (W+3) offers no start to elke once assigned | Start before the planned date succeeds |
| T-406 | Inspections | journey | - | UC-11, BR-15, BR-52 | inspector.ravi | I-0006 submit: refused with one unanswered; refused when Q1 NC has spaces-only remark; refused when all Not applicable; typed remarks stay; then submit works (`Submitted`) | Submit accepted with a missing remark |
| T-407 | Inspections | journey | - | UC-11, BR-17, BR-18 | inspector.ravi | Score examples on v2, fresh I-0006 each: all Compliant 100.0 A; Q3+Q4 NC 75.9 B (63/83); Q1 NC 75.9 C; Q3, Q7 NA and Q6 NC 92.6 A (63/68) | Q1 NC shows B (critical cap missing) |
| T-408 | Inspections | journey | - | BR-17, BR-18, UC-09 | inspector.ravi | I-0006: Q3, Q4, Q5, Q7 NA, Q6 NC (43/48 = 89.6) plus one sample with mock result FAIL: final 79.6, rating C | FAIL sample not subtracted: 89.6 B |
| T-409 | Inspections | journey | - | UC-12, 5.1, BR-16 | lead.celia, inspector.tomas | Return I-0007 without reason refused; with reason: In progress, scores and rating emptied, answers kept; tomas fixes Q5 to Compliant and resubmits: 100.0 A | Old 88.0 stays after return |
| T-410 | Inspections | journey | - | UC-12, BR-21, BR-22, BR-24 | lead.celia | Approve I-0007: Approved, one Major action (next number A-0011) with deadline 10 working days after T; E-004 rating B, next due = inspection date + 6 months to a working day; no follow-up | Deadline counts calendar days |
| T-411 | Inspections | journey | - | UC-12, BR-21, BR-22, BR-23, 5.1 | inspector.ravi, lead.amara | I-0006 with only Q1 NC approved: rating C, Critical action due 2 working days, Follow-up planned T+14 moved to a working day, no inspector, next due + 3 months; a second fresh I-0006 all Compliant goes straight to Closed, A, + 12 months | No follow-up for a Critical action |
| T-412 | Inspections | journey | - | UC-14, UC-15, BR-24, 5.3 | contact.petra, inspector.ravi, lead.amara | Petra reports A-0002, A-0003, A-0005 done (note required); A-0003 request becomes Lapsed; ravi verifies them and A-0004: I-0004 becomes Closed only after the fourth | I-0004 Closed with an action still Reported |
| T-413 | Inspections | journey | - | UC-15, 5.3 | lead.amara, contact.petra | Reject A-0004 without reason refused; with reason: Open (deadline W+2 ahead); petra reports A-0010 (deadline passed), tomas rejects: Overdue; Verified action offers nothing | Rejected late action becomes Open |
| T-414 | Inspections | journey | - | UC-16, UC-17, BR-25, BR-26 | contact.petra, lead.amara | A-0005: date W+16 refused, W+15 (10 working days) accepted; second request refused; A-0002 and A-0003 offer none; amara refuses A-0005 without reason refused; grants A-0003: deadline W+4, two audit lines | A second request on one action is saved |
| T-415 | Inspections | journey | - | UC-13, BR-03, Q-09 | contact.petra, contact.oliver, contact.quinn | 390 px: petra sees E-002, E-003, E-006, inspections I-0001, 2, 3, 4, 10, penalties P-0001 and P-0003, no sample, no approver or inspector name; oliver sees E-001, E-004 but not I-0007; quinn sees empty text | Petra sees I-0005 or P-0002 |
| T-501 | Laboratory | journey | - | UC-09, BR-28, BR-30, BR-31, 5.2 | inspector.tomas | I-0008: take sample (name 101 chars and future time refused): S-0003 New; hand in (mock normal): Sent, reference stored, one log line `Accepted`; request at mock carries the request id and E-006; mock reject on a second sample: Rejected with the lab message; correct and hand in: Sent, new request id, attempts 1 | Sent without a mock request |
| T-503 | Laboratory | journey | - | UC-10, BR-29, BR-31, BR-32 | inspector.tomas, lead.celia | Mock failing: hand in gives Retry; three synchronisations make Failed (attempts 4) with 4 log lines; celia hands in again (normal): Sent, attempts 1, same request id. Mock slow 8 s: Retry shown within 10 s | Fifth automatic attempt, or a new request id |
| T-504 | Laboratory | journey | - | UC-10, BR-17, BR-18, BR-20, BR-33 | inspector.tomas, lead.celia | Submit I-0008 all Compliant with S-0002 Sent (100.0 A): approve refused; mock completes S-0002 FAIL, celia synchronises: Completed, score 90.0, rating C; approve: action `Failed laboratory test: Smoked salmon`, Critical, follow-up | Rating stays A after FAIL |
| T-505 | Laboratory | fault | - | fault class 14, BR-33, BR-34 | lead.celia, auditor.selma | Take and hand in S-0003; mock completes S-0003 PASS, S-0003 again FAIL, then S-0002 PASS; one synchronise: log Processed, Ignored, Processed; S-0003 stays PASS; mock duplicate mode: Duplicate, values unchanged | Bad event stops S-0002 (2 of 2 good must complete) |
| T-506 | Laboratory | journey | - | UC-10, BR-14, 5.2 | inspector.tomas | Cancel a Retry sample without reason refused, with reason Cancelled (final); New sample blocks submit, Failed does not; cancelling I-0008 sets New sample `Inspection cancelled` | Submit accepted with a New sample |
| T-507 | Laboratory | health | - | BR-27, BR-32, BR-34 | inspector.tomas, admin.wanda | Stop the mock: every lab page opens, hand in gives Retry, synchronise says fetching results failed, last sequence unchanged; wanda reads the log; restart and it works | Error pop-up or blank page with the mock down |
| T-601 | Penalties | journey | - | UC-18, BR-35, BR-36 | legal.fenna | Before daily run, create on I-0004: B 400, F 1.5, R 1.25, n 4, amount 810; P-0004 Draft; second create refused; no create on I-0007 (not approved) or I-0009 (has P-0002) | Amount 600 (repeat ignored) |
| T-602 | Penalties | journey | - | UC-18, BR-36, BR-52 | legal.fenna, admin.wanda | After wanda runs daily today: I-0004 draft B 550, n 4, amount 1114; p=-10 gives 1002; p=+20 gives 1337; p=21 and p=5 without reason refused; propose without motivation refused | 1113 or 1336 shown (rounding) |
| T-603 | Penalties | journey | - | UC-19, BR-36, BR-37, BR-39, 5.4 | legal.fenna, legal.hugo | P-0002 (203): fenna sees no approve; hugo returns without reason refused, returns with reason: Draft; fenna proposes again; hugo approves: Approved, final T, due T+30, amount due 203; fresh data: fenna withdraws P-0002 (reason required): Draft; a Proposed amount ignores a later rate change; Draft cancel: Cancelled, new penalty possible | Proposer approves own penalty |
| T-604 | Penalties | journey | - | UC-19, BR-37, BR-38, 5.4 | legal.hugo, lead.amara, lead.bjorn | Daily run, then I-0004 penalty 1114 proposed by fenna (bjorn return from Awaiting second: Draft, then redo); hugo approves: Awaiting second approval; amara (approved I-0004) refused; bjorn approves: Approved; threshold set to 810 makes an 810 penalty Awaiting second | Lead who approved the inspection gives second approval |
| T-606 | Penalties | journey | - | UC-20, BR-24, 5.4 | legal.hugo, contact.petra | Petra reports A-0008..10, lead.celia verifies: I-0010 stays Approved; hugo sees no P-0003 (conflict); fenna settles: T+1 and T-32 refused, T accepted: Settled, I-0010 Closed | I-0010 Closed while P-0003 Approved |
| T-607 | Penalties | journey | - | BR-03, BR-06, BR-35 | legal.fenna, legal.hugo | Hugo returns P-0002 to Draft (reason); fenna declares a conflict on E-005: P-0002 gone for her; hugo cancels it; contacts never see Draft or Proposed | Conflicted creator still changes the penalty |
| T-701 | Oversight | journey | - | UC-23, BR-40, BR-41, BR-42, BR-43 | admin.wanda | Run today on fresh data: 1 overdue (A-0003), 1 lapsed, 1 late (P-0003, surcharge 244, due 2681), 1 planned (E-007, on T+10 moved to a working day); run again: 0, 0, 0, 0; T-1 and T+61 refused | Second run plans or surcharges again |
| T-702 | Oversight | journey | - | UC-01, BR-06, BR-44, BR-45 | auditor.selma, lead.amara, lead.bjorn | Fresh data: Planned 2, In progress 1, Submitted 1, Approved 3, Closed 3, Cancelled 0; overdue 6; average 55.8; ratings A1 B1 C0 D2 none 3; past due 2; waiting samples 1; amount due 2437; district filter South: average 60.9; lead.amara: average 45.8, overdue 1; lead.bjorn (conflict E-003): Closed 1, ratings A0 | I-0003 counted in the average (66.9) |
| T-704 | Oversight | journey | - | UC-25, BR-46, BR-47 | auditor.selma, lead.amara | Selma: header 13 columns, 10 rows sorted; I-0004 `45.8,D,1,1`; I-0010 `39.8,D,2,3`; amara 6 rows, bjorn 4; from=to=T-20 gives I-0004 only; rename E-007 to `=Deli, "A"`: quoted and prefixed with a quote | Name starts with = in the file |
| T-801 | Oversight | journey | - | BR-03, BR-04, BR-06, SC-05 | ravi, elke, yuna, tomas, amara, bjorn, fenna, hugo, selma, wanda | Inspection rows: ravi 5, elke 4, yuna 2, tomas 4, amara 6, bjorn 4, fenna 6, hugo 5, selma 10, wanda none; search and count show the same; hugo never finds E-006 penalties. Action list: petra 8, ravi 5, yuna 5, hugo 7, fenna 10 | Yuna sees 4 South inspections |
| T-803 | Core | fault | - | fault class 3, BR-03, BR-50, app-rules 3 and 10 | contact.oliver, inspector.yuna, auditor.viktor, admin.wanda | Through /xas/: retrieve ids of I-0004, S-0001, P-0002 and a CSV file guid; call approve, verify, save establishment, daily run: all refused, nothing changed; same calls work for the right user; a crafted commit naming another actor or state is ignored (audit line shows the signed-in user) | Oliver retrieves an I-0004 answer |
| T-805 | Inspections | fault | - | fault class 2, BR-51 | inspector.ravi, lead.amara, inspector.tomas | Double press on Submit, Approve, Hand in and Report done: one state change, one audit line, one set of actions, one request id | Two request ids for one sample |
| T-806 | Inspections | fault | - | fault class 4, BR-50 | lead.celia | I-0007 open in two tabs: approve in tab 2, return in tab 1: changed-record message, I-0007 stays Approved | Tab 1 returns an Approved inspection |
| T-807 | Inspections | fault | - | fault class 5, BR-51 | inspector.ravi | Submit I-0006, browser Back, submit again: one `Submitted` line, no error pop-up | Second submit or default error dialog |
| T-808 | Core | fault | - | fault class 6, BR-04 | inspector.ravi, contact.oliver, admin.wanda | Open deep links for Penalty, Dashboard, Daily run, Checklist, Inspection overview as a role without the page: not shown | Page or data renders |
| T-809 | Checklists | fault | - | fault class 8, BR-19 | admin.wanda | In Draft v3 remove Q9: only Q9 gone (8 questions, 83); v2 still 8; remove Petra-E-003 link: her other two links stay | Remove also deletes another question or link |
| T-811 | Inspections | race | - | fault class 12, app-rule 1, BR-51, INV-08, INV-17 | lead.amara, inspector.ravi, contact.petra | Promise.all, 3 runs each: cancel vs submit I-0006; grant vs report done A-0003; withdraw vs first approval P-0002; hand in twice; daily run twice; two plans for E-007; two approvals of I-0007; two creates on I-0004: one winner, one message, one set of rows | Both calls succeed |
| T-812 | Core | fault | - | fault class 13 | each role | Empty database (no demo data, DemoMode off user per role): every menu page and dashboard opens with empty text, average a dash; daily run gives 0,0,0,0 | Error pop-up on a list page |
| T-813 | Core | restart | - | README run contract | auditor.selma | Restart with --keep-data: T-103 line still there, demo data not loaded twice (10 inspections) | 20 inspections after restart |

App rules (skills/mendixcli-app-rules.md): 1 = T-811, T-304; 2 = T-401, T-414, T-601; 3 = T-803 and each actor journey; 6 = T-507; 10 = T-803; 7, 8, 9 are review rows (Java actions listed; no committed secret and demo users behind a flag; indexes and delete behaviour) with lines in STAGE6-CLOSE.md.
App-rule 4 (offline reload): not applicable, the app is online only and has no offline requirement.
App-rule 5 (calendar across months): not applicable, no calendar or time-based feed; month-end date rules are unit tests of BR-22.
fault class 1: not a journey of its own, inputs are covered in T-202, T-302, T-406, T-501, T-602.
fault class 7: not a journey, the 390 px LOOK at module review.
fault class 9: not a journey, the release gate checks the package.
fault class 10: not applicable, monkey run on demand only.
fault class 11: not applicable, one role per user, so nobody can give both approvals (BR-38 refusal is T-604).

<!-- plan-render:test-stubs BEGIN (bin/plan-render.sh; generated, edits inside are overwritten) -->
### Use cases with no test (generated)

25 of 25 BRD use cases are named by no test row above. One stub each, its id from the use-case id. To write the test, copy the stub above this block and fill it in; a test that names the use-case id retires the stub on the next run.

| Id | Module | Kind | Run | Requirement | Actors | Journey | Positive control |
|---|---|---|---|---|---|---|---|
| T-UC-22 | - | journey | - | UC-22 Manage holidays and settings (F001) | Administrator | TODO | TODO |
| T-UC-24 | - | journey | - | UC-24 Read the audit trail (F001) | Auditor, Administrator | TODO | TODO |
| T-UC-02 | - | journey | - | UC-02 Add and change establishments (F002) | Team lead | TODO | TODO |
| T-UC-03 | - | journey | - | UC-03 Link business contacts (F002) | Administrator | TODO | TODO |
| T-UC-06 | - | journey | - | UC-06 Declare a conflict of interest (F002) | Inspector, Team lead, Legal officer | TODO | TODO |
| T-UC-07 | - | journey | - | UC-07 End a conflict of interest (F002) | Administrator | TODO | TODO |
| T-UC-21 | - | journey | - | UC-21 Prepare and activate a checklist version (F003) | Administrator | TODO | TODO |
| T-UC-04 | - | journey | - | UC-04 Plan an inspection and assign an inspector (F004) | Team lead | TODO | TODO |
| T-UC-05 | - | journey | - | UC-05 Reschedule, reassign or cancel an inspection (F004) | Team lead | TODO | TODO |
| T-UC-08 | - | journey | - | UC-08 Start an inspection and answer the checklist (F005) | Inspector | TODO | TODO |
| T-UC-11 | - | journey | - | UC-11 Submit an inspection (F005) | Inspector | TODO | TODO |
| T-UC-12 | - | journey | - | UC-12 Approve or return an inspection (F005) | Team lead | TODO | TODO |
| T-UC-09 | - | journey | - | UC-09 Take a sample and hand it in (F006) | Inspector | TODO | TODO |
| T-UC-10 | - | journey | - | UC-10 Synchronise with the laboratory (F006) | Inspector, Team lead, Administrator | TODO | TODO |
| T-UC-13 | - | journey | - | UC-13 See the own establishments, results and penalties (F007) | Business contact | TODO | TODO |
| T-UC-14 | - | journey | - | UC-14 Report a corrective action as done (F007) | Business contact | TODO | TODO |
| T-UC-15 | - | journey | - | UC-15 Verify or reject a reported action (F007) | Inspector, Team lead | TODO | TODO |
| T-UC-16 | - | journey | - | UC-16 Ask for an extension (F007) | Business contact | TODO | TODO |
| T-UC-17 | - | journey | - | UC-17 Decide on an extension (F007) | Team lead | TODO | TODO |
| T-UC-18 | - | journey | - | UC-18 Create and propose a penalty (F008) | Legal officer | TODO | TODO |
| T-UC-19 | - | journey | - | UC-19 Approve or return a penalty (F008) | Legal officer, Team lead | TODO | TODO |
| T-UC-20 | - | journey | - | UC-20 Settle a penalty (F008) | Legal officer | TODO | TODO |
| T-UC-23 | - | journey | - | UC-23 Run daily processing (F009) | Administrator | TODO | TODO |
| T-UC-01 | - | journey | - | UC-01 See the dashboard (F009) | Team lead, Auditor | TODO | TODO |
| T-UC-25 | - | journey | - | UC-25 Export inspections as CSV (F009) | Team lead, Auditor | TODO | TODO |
<!-- plan-render:test-stubs END -->

## Acceptance criteria and their tests

Every criterion of the nine BRDs, with the tests that prove it.

| Criterion | Text | Tests |
|---|---|---|
| F001/useCases/0/postconditions/0 | Holiday list and settings are saved with one audit line per change | T-101, T-102 |
| F001/useCases/0/acceptanceCriteria/0 | A holiday needs a name and a date that is not in the list yet; a second holiday on the same date is refused wi | T-101 |
| F001/useCases/0/acceptanceCriteria/1 | Adding and removing a holiday each write one audit line with the date as record number | T-101 |
| F001/useCases/0/acceptanceCriteria/2 | The base URL is mandatory; rates and the threshold accept whole EUR 0 to 5000 only; other values are refused a | T-102 |
| F001/useCases/0/acceptanceCriteria/3 | Saving settings that somebody else saved since the screen was opened is refused with a message that the record | T-102 |
| F001/useCases/0/acceptanceCriteria/4 | Working day n after a date skips Saturday, Sunday and holidays, and a holiday added later leaves stored dates  | T-101, T-814 |
| F001/useCases/1/postconditions/0 | Nothing is changed | T-103 |
| F001/useCases/1/acceptanceCriteria/0 | Lines are shown newest first with time, user, kind, number, event, old state, new state and detail | T-103 |
| F001/useCases/1/acceptanceCriteria/1 | Filters on record kind, record number and user narrow the list | T-103 |
| F001/useCases/1/acceptanceCriteria/2 | An administrator sees no line about an inspection, sample, corrective action, extension request or penalty, al | T-103, T-803 |
| F001/useCases/1/acceptanceCriteria/3 | No role can create, change or delete an audit line; other roles than auditor and administrator cannot reach th | T-803, T-808 |
| F002/useCases/0/postconditions/0 | The establishment is saved in the lead's own district with one audit line | T-201 |
| F002/useCases/0/acceptanceCriteria/0 | A new establishment gets the next code (E-008 on the demo data), the lead's own district, no rating, and a nex | T-201 |
| F002/useCases/0/acceptanceCriteria/1 | Name, address, type, risk class and size are mandatory; a text of only spaces is refused at the field and what | T-202 |
| F002/useCases/0/acceptanceCriteria/2 | Rating, next due date and district cannot be typed | T-201 |
| F002/useCases/0/acceptanceCriteria/3 | Saving an establishment that somebody else saved since the form was opened is refused with a message and overw | T-202 |
| F002/useCases/0/acceptanceCriteria/4 | A lead cannot see or change an establishment of the other district, and there is no way to delete one | T-801, T-803 |
| F002/useCases/0/acceptanceCriteria/5 | The list searches on part of code and name in any letter case and filters on district and rating | T-203 |
| F002/useCases/1/postconditions/0 | The contact sees the establishment from the next page on, or no longer | T-204 |
| F002/useCases/1/acceptanceCriteria/0 | Adding a link gives the contact access to the establishment at once; removing it takes the access away at once | T-204 |
| F002/useCases/1/acceptanceCriteria/1 | The same contact and establishment cannot be linked twice | T-204 |
| F002/useCases/1/acceptanceCriteria/2 | Each addition and removal writes one audit line with the establishment code | T-204 |
| F002/useCases/2/postconditions/0 | An active conflict with today as start date exists for the user | T-205 |
| F002/useCases/2/acceptanceCriteria/0 | A conflict needs an establishment and a reason; an inspector or lead can only pick one of the own district, a  | T-205, T-206 |
| F002/useCases/2/acceptanceCriteria/1 | A second active conflict for the same user and establishment is refused | T-205 |
| F002/useCases/2/acceptanceCriteria/2 | Planned inspections of that establishment assigned to the user lose their inspector, each with one Assigned li | T-205 |
| F002/useCases/2/acceptanceCriteria/3 | The declaration is refused while the user has an inspection of that establishment In progress or Submitted | T-206 |
| F002/useCases/2/acceptanceCriteria/4 | From then on the user finds no inspection, sample, action, request or penalty of that establishment in lists,  | T-205, T-206, T-801, T-803 |
| F002/useCases/3/postconditions/0 | The conflict has today as end date and the end reason | T-207 |
| F002/useCases/3/acceptanceCriteria/0 | Only an administrator can end a conflict, and only with a reason | T-207 |
| F002/useCases/3/acceptanceCriteria/1 | After the end the user sees the establishment's records again; inspections taken away are not given back | T-207 |
| F002/useCases/3/acceptanceCriteria/2 | Administrators and auditors see all conflicts; the others see only their own | T-207 |
| F003/useCases/0/postconditions/0 | The new version is Active and the previous one Retired | T-301 |
| F003/useCases/0/acceptanceCriteria/0 | Starting a Draft copies the questions of the Active version under the next version number and is not possible  | T-302 |
| F003/useCases/0/acceptanceCriteria/1 | Only a Draft can be changed; Active and Retired versions can be read only | T-302 |
| F003/useCases/0/acceptanceCriteria/2 | A question needs a code that is unique in the version, a text, a severity and whole points from 1 to 25 | T-302 |
| F003/useCases/0/acceptanceCriteria/3 | The administrator who last changed the Draft (or made it, if nobody changed it since) cannot activate it; anot | T-301 |
| F003/useCases/0/acceptanceCriteria/4 | A Draft without questions cannot be activated | T-814 |
| F003/useCases/0/acceptanceCriteria/5 | Activating makes the previous Active version Retired, and an inspection started earlier keeps its own version | T-303 |
| F003/useCases/0/acceptanceCriteria/6 | Each added, changed or removed question writes one Draft changed line; Draft made and Activated write one line | T-302 |
| F003/useCases/0/acceptanceCriteria/7 | Saving a question that somebody else changed since the form was opened is refused with a message | T-814 |
| F004/useCases/0/postconditions/0 | A Planned inspection exists with the next number | T-401 |
| F004/useCases/0/acceptanceCriteria/0 | The plan is refused when the establishment has an inspection in state Planned, In progress or Submitted; also  | T-401, T-811 |
| F004/useCases/0/acceptanceCriteria/1 | The planned date must be a working day or today, not before today and not more than 60 calendar days after tod | T-401 |
| F004/useCases/0/acceptanceCriteria/2 | Only inspectors of the district without an active conflict can be assigned | T-402 |
| F004/useCases/0/acceptanceCriteria/3 | An inspector who did both of the last two Approved or Closed inspections of the establishment is refused | T-402 |
| F004/useCases/0/acceptanceCriteria/4 | An inspector with three inspections in state Planned or In progress on the same planned date is refused a four | T-402 |
| F004/useCases/0/acceptanceCriteria/5 | A planned inspection has type Routine and writes one Planned line with the inspector in the detail; it can be  | T-401, T-814 |
| F004/useCases/0/acceptanceCriteria/6 | The inspection list searches on number and establishment name and filters on state and inspector | T-801 |
| F004/useCases/1/postconditions/0 | The new date, inspector or state is saved with one audit line | T-404 |
| F004/useCases/1/acceptanceCriteria/0 | Rescheduling checks the date rules and the workload of the inspector for the new date | T-404, T-814 |
| F004/useCases/1/acceptanceCriteria/1 | The inspector can be set, changed or emptied while the inspection is Planned, under the same rules as planning | T-103, T-402, T-814 |
| F004/useCases/1/acceptanceCriteria/2 | Cancelling needs a reason and is possible in Planned, In progress and Submitted only | T-404 |
| F004/useCases/1/acceptanceCriteria/3 | Cancelling makes New, Retry, Failed and Rejected samples Cancelled with reason Inspection cancelled and leaves | T-404, T-506 |
| F005/useCases/0/postconditions/0 | The inspection is In progress with the checklist version that was Active | T-405 |
| F005/useCases/0/acceptanceCriteria/0 | Only the assigned inspector can start, and not before the planned date | T-405 |
| F005/useCases/0/acceptanceCriteria/1 | Starting fixes the Active checklist version and sets the inspection date to today | T-405, T-303 |
| F005/useCases/0/acceptanceCriteria/2 | Answers and remarks are saved one by one and are still there after a reload; saving them writes no audit line | T-405 |
| F005/useCases/0/acceptanceCriteria/3 | Answers can be changed only while the inspection is In progress and only by the assigned inspector, also over  | T-405, T-803 |
| F005/useCases/1/postconditions/0 | The inspection is Submitted with scores, rating and time of submission | T-406, T-407 |
| F005/useCases/1/acceptanceCriteria/0 | Submitting is refused with a message while a question has no answer, a Non-compliant answer has no remark, eve | T-406, T-506 |
| F005/useCases/1/acceptanceCriteria/1 | Q3 and Q4 Non-compliant on version 2 gives 75.9 and rating B; Not applicable answers do not count | T-407 |
| F005/useCases/1/acceptanceCriteria/2 | Only Q1 Non-compliant gives 75.9 and rating C, because a Critical question caps the rating | T-407 |
| F005/useCases/1/acceptanceCriteria/3 | Each failed sample takes 10.0 off the score, not below 0.0, and caps the rating at C | T-408, T-504 |
| F005/useCases/1/acceptanceCriteria/4 | A result that arrives while the inspection is Submitted recalculates final score and rating | T-504 |
| F005/useCases/2/postconditions/0 | The inspection is Approved or Closed with its corrective actions, or In progress again | T-410 |
| F005/useCases/2/acceptanceCriteria/0 | Approval is refused while a sample is not Completed or Cancelled | T-504 |
| F005/useCases/2/acceptanceCriteria/1 | Approval makes one action per Non-compliant answer and one Critical action per failed sample, with deadlines 2 | T-410, T-411, T-504 |
| F005/useCases/2/acceptanceCriteria/2 | Approval sets the current rating and the next due date by risk class and rating, by months after the inspectio | T-410, T-411 |
| F005/useCases/2/acceptanceCriteria/3 | A D rating or a Critical action also plans a Follow-up without inspector 14 calendar days later, moved to a wo | T-411, T-504 |
| F005/useCases/2/acceptanceCriteria/4 | An approved inspection without actions is Closed at once | T-411 |
| F005/useCases/2/acceptanceCriteria/5 | Returning needs a reason, keeps the answers and empties scores, rating and time of submission | T-409 |
| F005/useCases/2/acceptanceCriteria/6 | Two approvals at the same moment give one set of actions | T-811 |
| F006/useCases/0/postconditions/0 | The sample has an outcome: Sent, Retry or Rejected | T-501, T-503 |
| F006/useCases/0/acceptanceCriteria/0 | A sample needs a product name of at most 100 characters, a test type and a time that is not in the future; it  | T-501 |
| F006/useCases/0/acceptanceCriteria/1 | Status 200 or 202 makes it Sent with laboratory reference and time; any other 4xx makes it Rejected with the l | T-501 |
| F006/useCases/0/acceptanceCriteria/2 | No connection, no answer within 5 seconds, a 5xx or an unreadable answer makes it Retry, and the user sees the | T-503, T-507 |
| F006/useCases/0/acceptanceCriteria/3 | Two quick presses on Hand in give one attempt with one request id | T-805, T-811 |
| F006/useCases/0/acceptanceCriteria/4 | Only a New or Rejected sample can be changed; a Rejected one gets a new request id when handed in again; a Fai | T-501, T-503 |
| F006/useCases/0/acceptanceCriteria/5 | New, Retry, Failed and Rejected samples can be cancelled with a reason while the inspection is In progress or  | T-506 |
| F006/useCases/1/postconditions/0 | Retry samples had one attempt and new results are recorded | T-503, T-504 |
| F006/useCases/1/acceptanceCriteria/0 | One synchronisation tries every Retry sample once; the fourth technical failure in a row makes it Failed and l | T-503 |
| F006/useCases/1/acceptanceCriteria/1 | The first result makes a Sent, Retry or Failed sample Completed with result, value, limit and unit | T-504 |
| F006/useCases/1/acceptanceCriteria/2 | An event id seen before is Duplicate, also inside one answer; an unknown request id or a Rejected, Completed o | T-505 |
| F006/useCases/1/acceptanceCriteria/3 | A failed fetch records no result, keeps the last sequence and tells the user that fetching results failed | T-507 |
| F006/useCases/1/acceptanceCriteria/4 | Every attempt, fetch and event gives one log line with attempt, outcome, HTTP status and detail | T-503, T-505 |
| F006/useCases/1/acceptanceCriteria/5 | With automatic synchronisation on, it runs every 10 minutes as system; with it off it does not | T-814 |
| F006/useCases/1/acceptanceCriteria/6 | The laboratory log is readable for administrators and auditors only; the lines of a sample for everyone who se | T-505, T-808 |
| F007/useCases/0/postconditions/0 | Nothing is changed | T-415 |
| F007/useCases/0/acceptanceCriteria/0 | A contact sees only linked establishments with rating, open actions with deadlines, and penalties in state App | T-415 |
| F007/useCases/0/acceptanceCriteria/1 | Of an Approved or Closed inspection the contact sees score, rating, the Non-compliant answers with remark and  | T-415 |
| F007/useCases/0/acceptanceCriteria/2 | A contact without links sees a page that says there is nothing yet | T-415 |
| F007/useCases/1/postconditions/0 | The action is Reported with the completion note | T-412 |
| F007/useCases/1/acceptanceCriteria/0 | Only a contact of the establishment can report, only from Open or Overdue, and only with a completion note | T-412, T-803 |
| F007/useCases/1/acceptanceCriteria/1 | Reporting makes a Pending extension request Lapsed, with its own audit line | T-412 |
| F007/useCases/2/postconditions/0 | The action is Verified, or Open or Overdue again | T-412, T-413 |
| F007/useCases/2/acceptanceCriteria/0 | Only the inspector of the inspection or a lead of the district can verify or reject | T-412, T-803 |
| F007/useCases/2/acceptanceCriteria/1 | Rejecting needs a reason and gives Open when today is not later than the deadline, else Overdue | T-413 |
| F007/useCases/2/acceptanceCriteria/2 | Verifying the last action closes the inspection when no penalty is open | T-412 |
| F007/useCases/3/postconditions/0 | A Pending request exists for the action | T-414 |
| F007/useCases/3/acceptanceCriteria/0 | A request is possible only for an Open Major or Minor action whose deadline has not passed and that never had  | T-414 |
| F007/useCases/3/acceptanceCriteria/1 | The requested deadline must be a working day after the current deadline and at most 10 working days after it;  | T-414 |
| F007/useCases/4/postconditions/0 | The request is Granted or Refused with who decided | T-414 |
| F007/useCases/4/acceptanceCriteria/0 | Granting makes the requested deadline the deadline and writes one line for the request and one for the action | T-414 |
| F007/useCases/4/acceptanceCriteria/1 | Refusing needs a reason | T-414 |
| F007/useCases/4/acceptanceCriteria/2 | A request cannot be granted when the requested deadline is before today | T-814 |
| F008/useCases/0/postconditions/0 | The penalty is Proposed with a fixed amount | T-602 |
| F008/useCases/0/acceptanceCriteria/0 | A penalty can be created only for an Approved inspection with an Overdue action and without a penalty that is  | T-601, T-811 |
| F008/useCases/0/acceptanceCriteria/1 | One Critical and one Major Overdue, size Medium, repeat, 4 working days, no adjustment gives EUR 1,114; with a | T-602 |
| F008/useCases/0/acceptanceCriteria/2 | The amount is never more than EUR 5,000 and the delay factor never more than 1.30 | T-814 |
| F008/useCases/0/acceptanceCriteria/3 | Only the creator can change, propose, withdraw or cancel; another legal officer can cancel a Draft whose creat | T-603, T-607 |
| F008/useCases/0/acceptanceCriteria/4 | The adjustment is a whole number from -20 to 20 and needs a reason when it is not 0; proposing needs a motivat | T-602 |
| F008/useCases/0/acceptanceCriteria/5 | A rate changed in the settings counts for later calculations only; a Proposed penalty keeps its amount | T-814 |
| F008/useCases/1/postconditions/0 | The penalty is Approved with due date and amount due, or back in Draft | T-603 |
| F008/useCases/1/acceptanceCriteria/0 | The first approval is refused to the legal officer who proposed; below the threshold it makes the penalty Appr | T-603, T-604 |
| F008/useCases/1/acceptanceCriteria/1 | The second approval is for a lead of the district who did not approve the inspection | T-604 |
| F008/useCases/1/acceptanceCriteria/2 | The final approval sets the approval date to today, the due date 30 calendar days later and the amount due to  | T-603 |
| F008/useCases/1/acceptanceCriteria/3 | Returning and withdrawing need a reason, give Draft and make a first approval lapse | T-603, T-604 |
| F008/useCases/2/postconditions/0 | The penalty is Settled with its settlement date | T-606 |
| F008/useCases/2/acceptanceCriteria/0 | The settlement date is mandatory, not in the future and not before the final approval date | T-606 |
| F008/useCases/2/acceptanceCriteria/1 | Settling or cancelling the penalty closes the inspection when all its actions are Verified | T-606, T-814 |
| F008/useCases/2/acceptanceCriteria/2 | Inspectors never see a penalty; leads see those of the own district | T-801, T-808 |
| F009/useCases/0/postconditions/0 | Actions, requests, penalties and planning are brought up to the processing date | T-701 |
| F009/useCases/0/acceptanceCriteria/0 | The processing date is today to today + 60 calendar days, with today filled in at first | T-701 |
| F009/useCases/0/acceptanceCriteria/1 | Open actions with a deadline before the date become Overdue and their Pending requests Lapsed | T-701 |
| F009/useCases/0/acceptanceCriteria/2 | Approved penalties with a due date before the date become Late once, with 10% surcharge rounded to whole EUR | T-701 |
| F009/useCases/0/acceptanceCriteria/3 | An establishment due within 14 calendar days and without an open inspection gets a Routine inspection without  | T-701 |
| F009/useCases/0/acceptanceCriteria/4 | The administrator sees the four numbers; on the demo data with today they are 1, 1, 1 and 1; a second run with | T-701 |
| F009/useCases/0/acceptanceCriteria/5 | It runs by itself every day at 02:00 UTC as system | T-814 |
| F009/useCases/1/postconditions/0 | Nothing is changed | T-702 |
| F009/useCases/1/acceptanceCriteria/0 | The dashboard shows the seven figures of BR-45, with a dash for the average when there is no inspection in the | T-702, T-812 |
| F009/useCases/1/acceptanceCriteria/1 | A lead sees the figures of the own district without the establishments of an active conflict | T-702 |
| F009/useCases/1/acceptanceCriteria/2 | An auditor sees all figures and can filter by district | T-702 |
| F009/useCases/2/postconditions/0 | A CSV file is downloaded and one CSV exported line is written | T-704 |
| F009/useCases/2/acceptanceCriteria/0 | The file has exactly the thirteen columns of BR-46, one line per inspection sorted by number, UTF-8, dates as  | T-704 |
| F009/useCases/2/acceptanceCriteria/1 | The range includes both ends and each end may be empty | T-704 |
| F009/useCases/2/acceptanceCriteria/2 | Values with a comma, quote or line break are quoted; a text that starts with =, +, - or @ gets a single quote  | T-704 |
| F009/useCases/2/acceptanceCriteria/3 | The file holds only rows the user may see; other roles cannot export | T-704, T-808 |
