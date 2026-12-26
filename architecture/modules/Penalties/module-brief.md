# Module Brief — Penalties

- **Dependency order:** 6 (depends on: Inspections, Establishments) · **Build status:** built, checked against the model 2026-12-26
- **Pointers:** BRD F008 · plan rows 12, 39–43 · access: plan "Role to access" table · screens: design/interaction-model.md (Penalty_Overview, _Detail, _Edit, _Reason, _Settle) · tests: TEST-PLAN.md T-601..T-604, T-606, T-607, T-811
- **Write route:** none — every element goes through `apply`
- **Worked examples:** B 550, F 1.5, R 1.25, n 4 gives 1114; adjustment −10 gives 1002; demo I-0004 before daily processing gives 810.

## Field-level validation & edge cases
| Field / action | Rule | Error path the user sees |
|---|---|---|
| Create | inspection Approved, ≥ 1 Overdue action, no penalty that is not Cancelled (BR-35) | "A penalty cannot be created for this inspection." |
| Adjustment | whole number −20 to 20 | "Enter a whole number from -20 to 20." |
| Adjustment reason | required when adjustment ≠ 0, ≤ 2000 | message on the field |
| Motivation | required to propose, ≤ 2000 | "Enter a motivation." |
| Change / propose / withdraw / cancel | creator only; other legal officer cancels a Draft if the creator has a conflict | "You may not do this." |
| First approval | a legal officer other than the proposer; below threshold Approved, else Awaiting second | "Another legal officer must approve." |
| Second approval | lead of the district who did not approve the inspection | "You approved this inspection." |
| Return / withdraw reason | required | "Enter a reason." |
| Settlement date | required, not in the future, not before final approval date | message on the field |
| Amount | B×F×R×D×A, rounded once half up, ≤ 5000; fixed from Proposed | shown, never typed |
| Any action | state read again under the write lock; conflict hides and blocks | "The record has changed. Refresh the page and try again." |

## Golden-path data effects
| Action | Creates/changes | Associations that MUST be set |
|---|---|---|
| Create | Penalty Draft with factors and amount; audit `Created` | Penalty_Inspection, Creator |
| Change / propose | recalculated; Proposed keeps the amount | Creator |
| First approval | Approved (FinalApprovalDate today, DueDate + 30, AmountDue) or Awaiting second approval | FirstApprover |
| Second approval | Approved with the same dates | SecondApprover |
| Return / withdraw | Draft, LastReturnReason, first approval lapses | FirstApprover emptied |
| Settle / cancel | Settled (SettledOn) / Cancelled; may close the inspection (BR-24) | none |

## Open business questions
- [x] none

## Document folder plan
- **Feature groups:** Penalty

| Document | Folder |
|---|---|
| Penalty_*, ACT_Penalty_*, SUB_Penalty_Rights, SUB_Penalty_Calculate | `Penalty` |

## Build steps
| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| 40 | detail, edit, create, save, propose, calculate | BR-35, 36 | unit: 1114 and 1002 | UC-18 |
| 41 | approvals, return, withdraw | BR-37 to 39 | mendix-security skill | UC-19 |
| 42 | settle, close inspection | table 5.4, BR-24 | mendix-pages skill | UC-20 |
| 43 | module gate and LOOK (5 pages) | access table | module-review.md | proof |

## Ready-check
- [x] every field has its rule and error path
- [x] every action lists its data effects
- [x] no open business question
- [x] every document has a folder
