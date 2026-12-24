# Test plan

One journey per group of requirements, run on the running app as every actor named. Each journey first proves its positive case (the right user can), then the refusals. Unhappy cases beyond the rules are one final pass at Stage 6.

| Id | Module | Kind | Run | Requirement | Claims |
|---|---|---|---|---|---|
| T-01 | Core | journey | bash tests/fresh.sh T-01 | Every role signs in, sees its menu and its rows; a refused address: F001-UC-00 | F001/useCases/0/acceptanceCriteria/0; F001/useCases/0/acceptanceCriteria/1 |
| T-02 | Core | journey |  | Add, change, stale save, blank and spaces: F001-UC-02 | F001/useCases/1/acceptanceCriteria/0; F001/useCases/1/acceptanceCriteria/1; F001/useCases/1/acceptanceCriteria/2 |
| T-03 | Core | journey |  | Link, duplicate, remove, contact sees it: F001-UC-03 | F001/useCases/2/acceptanceCriteria/0; F001/useCases/2/acceptanceCriteria/1 |
| T-04 | Core | journey |  | Declare, refused twice, hidden rows, end: F001-UC-06, F001-UC-07 | F001/useCases/3/acceptanceCriteria/0; F001/useCases/3/acceptanceCriteria/1; F001/useCases/3/acceptanceCriteria/2; F001/useCases/4/acceptanceCriteria/0 |
| T-05 | Core | journey |  | Holidays, settings limits, stale settings: F001-UC-22 | F001/useCases/5/acceptanceCriteria/0; F001/useCases/5/acceptanceCriteria/1 |
| T-06 | Core | journey |  | Filters, order, administrator view: F001-UC-24 | F001/useCases/6/acceptanceCriteria/0; F001/useCases/6/acceptanceCriteria/1 |
| T-10 | Inspections | journey |  | Planning refusals and success: F002-UC-04 | F002/useCases/0/acceptanceCriteria/0; F002/useCases/0/acceptanceCriteria/1; F002/useCases/0/acceptanceCriteria/2 |
| T-11 | Inspections | journey |  | Reschedule, reassign, cancel with samples: F002-UC-05 | F002/useCases/1/acceptanceCriteria/0; F002/useCases/1/acceptanceCriteria/1 |
| T-12 | Inspections | journey |  | Start, partial answers, refusals, submit, score: F002-UC-08, F002-UC-11 | F002/useCases/2/acceptanceCriteria/0; F002/useCases/2/acceptanceCriteria/1; F002/useCases/3/acceptanceCriteria/0; F002/useCases/3/acceptanceCriteria/1; F002/useCases/3/acceptanceCriteria/2 |
| T-13 | Inspections | journey |  | Approve, actions, due date, follow-up, return: F002-UC-12 | F002/useCases/4/acceptanceCriteria/0; F002/useCases/4/acceptanceCriteria/1; F002/useCases/4/acceptanceCriteria/2; F002/useCases/4/acceptanceCriteria/3; F002/useCases/4/acceptanceCriteria/5 |
| T-14 | Inspections, Enforcement | journey |  | Closing after the last verification and settlement: F002-UC-12 | F002/useCases/4/acceptanceCriteria/4 |
| T-15 | Inspections | journey |  | Draft, edit, two administrators, activate: F002-UC-21 | F002/useCases/5/acceptanceCriteria/0; F002/useCases/5/acceptanceCriteria/1 |
| T-16 | Inspections | journey |  | Hand in: accepted, rejected, unavailable, slow, unreachable: F003-UC-09, F003-UC-10 | F003/useCases/0/acceptanceCriteria/0; F003/useCases/0/acceptanceCriteria/1; F003/useCases/0/acceptanceCriteria/2; F003/useCases/1/acceptanceCriteria/1 |
| T-17 | Inspections | journey |  | Retry to Failed, synchronise, duplicates, late result: F003-UC-10 | F003/useCases/1/acceptanceCriteria/0; F003/useCases/1/acceptanceCriteria/2; F003/useCases/1/acceptanceCriteria/3; F003/useCases/1/acceptanceCriteria/4; F003/useCases/1/acceptanceCriteria/5 |
| T-18 | Inspections | journey |  | Report, reject, verify: F004-UC-14, F004-UC-15 | F004/useCases/1/acceptanceCriteria/0; F004/useCases/2/acceptanceCriteria/0 |
| T-19 | Inspections | journey |  | Ask, grant, refuse, limits: F004-UC-16, F004-UC-17 | F004/useCases/3/acceptanceCriteria/0; F004/useCases/4/acceptanceCriteria/0 |
| T-20 | Inspections | journey |  | What a contact sees and does not see: F004-UC-13 | F004/useCases/0/acceptanceCriteria/0 |
| T-30 | Enforcement | journey |  | Create, calculate, change, propose: F005-UC-18 | F005/useCases/0/acceptanceCriteria/0; F005/useCases/0/acceptanceCriteria/1; F005/useCases/0/acceptanceCriteria/2 |
| T-31 | Enforcement | journey |  | Approvals, return, withdraw: F005-UC-19 | F005/useCases/1/acceptanceCriteria/0; F005/useCases/1/acceptanceCriteria/1; F005/useCases/1/acceptanceCriteria/2 |
| T-32 | Enforcement | journey |  | Settle, limits of the date: F005-UC-20 | F005/useCases/2/acceptanceCriteria/0 |
| T-33 | Enforcement | journey | bash tests/fresh.sh T-33 | Daily run on the demo day, again, and ahead: F006-UC-23 | F006/useCases/1/acceptanceCriteria/0; F006/useCases/1/acceptanceCriteria/1; F006/useCases/1/acceptanceCriteria/2; F006/useCases/1/acceptanceCriteria/3 |
| T-34 | Enforcement | journey | bash tests/fresh.sh T-34 | Figures against the demo data: F006-UC-01 | F006/useCases/0/acceptanceCriteria/0 |
| T-35 | Enforcement | journey |  | CSV columns, range, quoting: F006-UC-25 | F006/useCases/2/acceptanceCriteria/0; F006/useCases/2/acceptanceCriteria/1 |
| T-36 | Enforcement | journey | bash tests/fresh.sh T-36 | Start page per role: F006-UC-26 | F006/useCases/3/acceptanceCriteria/0 |
| T-37 | Enforcement | restart | bash tests/restart.sh | Start, change, stop, keep data: F006-UC-27 | F006/useCases/4/acceptanceCriteria/1 |
| T-38 | Inspections, Enforcement | journey |  | Two presses at once: F006-UC-27 | F006/useCases/4/acceptanceCriteria/2 |
| T-39 | Enforcement | journey | bash tests/fresh.sh T-39 | Demo data exactly as listed: F006-UC-27 | F006/useCases/4/acceptanceCriteria/0 |

<!-- plan-render:test-stubs BEGIN (bin/plan-render.sh; generated, edits inside are overwritten) -->
### Use cases with no test (generated)

All 28 BRD use cases are named by a test row.
<!-- plan-render:test-stubs END -->

The five journeys with a `Run` command need the demo data exactly as loaded: `tests/fresh.sh` restores it first.

Unit rung (testflows, `bin/warm-app.sh test <Module>`): U-01 working days, U-02 score and rating, U-03 next due date, U-04 penalty amount with the examples of BR-17, BR-18, BR-22, BR-36.
App rules: 4 (offline) N/A, the specification asks for none; 5 (calendar) N/A, no calendar page, dates across a year in U-01 and U-03.
