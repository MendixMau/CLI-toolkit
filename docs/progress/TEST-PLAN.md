# Test plan

Smoke set: T-01, T-09, T-10, T-15

| Id | Module | Kind | Run | Requirement | Proves | Positive control | Fault classes |
|---|---|---|---|---|---|---|---|
| T-01 | Core | journey |  | UC-02 F001/useCases/0/postconditions/0 | add, change, stale save, foreign district | a lead of another district does not see the row | stale tab |
| T-02 | Core | journey |  | UC-03 F001/useCases/1/postconditions/0 | link, duplicate refused, remove | the contact sees the establishment while linked | refusal |
| T-03 | Core | journey |  | UC-06 F001/useCases/2/postconditions/0; UC-07 F001/useCases/3/postconditions/0 | declare, effect, second refused, end | the same user sees the data before declaring | refusal |
| T-04 | Core | journey |  | UC-22 F001/useCases/4/postconditions/0 | holiday add, duplicate, remove; settings, bounds, stale save | a valid save goes through | refusal |
| T-05 | Core | journey |  | UC-24 F001/useCases/5/postconditions/0 | filters, administrator without inspection lines | the auditor does see those lines | refusal |
| T-06 | Inspections | journey |  | UC-21 F002/useCases/5/postconditions/0 | draft, questions, four eyes, activate | another administrator can activate | refusal |
| T-07 | Inspections | journey |  | UC-04 F002/useCases/0/postconditions/0 | plan, weekend, 60 days, open inspection, rotation, workload | an allowed date is accepted | refusal |
| T-08 | Inspections | journey |  | UC-05 F002/useCases/1/postconditions/0 | reschedule, assign, cancel | the audit trail shows each event | refusal |
| T-09 | Inspections | journey |  | UC-08 F002/useCases/2/postconditions/0; UC-11 F002/useCases/3/postconditions/0 | start, answers, remark needed, scores of the BR-18 examples | a complete checklist submits | missing input |
| T-10 | Inspections | journey |  | UC-12 F002/useCases/4/postconditions/0 | return, approve, actions, follow-up, closing | an inspection without actions closes at once | refusal |
| T-11 | Inspections | journey |  | UC-09 F003/useCases/0/postconditions/0 | accepted, rejected, 503, slow; request ids | normal mode gives Sent | backend slow, down |
| T-12 | Inspections | journey |  | UC-10 F003/useCases/1/postconditions/0 | four attempts, Failed, duplicates, second result | one result is processed | refusal |
| T-13 | Inspections | journey |  | UC-14 F004/useCases/0/postconditions/0; UC-15 F004/useCases/1/postconditions/0 | report, reject, verify, close | the note is shown to the inspector | refusal |
| T-14 | Inspections | journey |  | UC-16 F004/useCases/2/postconditions/0; UC-17 F004/useCases/3/postconditions/0 | ask, limits, refuse, grant | a granted date moves the deadline | refusal |
| T-15 | Inspections | journey |  | UC-18 F005/useCases/0/postconditions/0; UC-19 F005/useCases/1/postconditions/0; UC-20 F005/useCases/2/postconditions/0 | amount, four eyes, second approval, settle | a small amount needs one approval | refusal |
| T-16 | Inspections | race | node tests/race.js | BR rules named beside | BR-50, BR-51: two clicks and two users | one click works | double click, two users |
| T-17 | Inspections | journey |  | BR rules named beside | BR-03, BR-04, BR-06: every role, by list and by address | the right role reaches the same address | wrong owner by id |
| T-18 | Oversight | journey |  | UC-01 F006/useCases/0/postconditions/0 | the figures of BR-45 on the demo data, district filter | figures change with the data | refusal |
| T-19 | Oversight | journey |  | UC-13 F006/useCases/1/postconditions/0 | contact at 390 px, user without data | a linked contact sees results | empty user, phone width |
| T-20 | Oversight | journey |  | UC-23 F006/useCases/2/postconditions/0 | counts, second run changes nothing, future date | the first run changes records | refusal |
| T-21 | Oversight | journey |  | UC-25 F006/useCases/3/postconditions/0 | columns, range, quoting, formula prefix | a plain value is not quoted | refusal |
| T-22 | Oversight | restart | bash tests/restart.sh | BR rules named beside | run contract: --keep-data keeps a change, a plain start empties | the change is there before the stop | restart, empty database |

<!-- plan-render:test-stubs BEGIN (bin/plan-render.sh; generated, edits inside are overwritten) -->
### Use cases with no test (generated)

All 25 BRD use cases are named by a test row.
<!-- plan-render:test-stubs END -->

App rules (`mendixcli-app-rules.md`): 1 and 2 T-16; 3 T-17; 4 N/A, no offline in the requirements; 5 T-20 with dates across months; 6 T-12 with the laboratory down; 7 review of the Java actions; 8 T-22 and the check of the committed model; 9 index list; 10 every flow takes the user from the session, T-17.
