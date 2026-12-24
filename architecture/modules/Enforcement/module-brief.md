# Module Brief — Enforcement

- **Dependency order:** 3 (depends on: Core, Inspections) · **Build status:** built
- **Written late:** on 2026-12-24 after rows 24–29 were applied; it records what was built.
- **Pointers:** BRD F005, F006 · plan rows 24–31 · access: plan Step 6 · screens: `design/interaction-model.md` · tests: T-30 to T-39
- **Write route:** none — every element goes through `apply`; one Java body and `run/*.sh` are written on disk

## Field-level validation & edge cases
| Field / action | Rule | Error path the user sees |
|---|---|---|
| Create, propose | Approved, an Overdue action, no other live penalty (BR-35) | not offered; at propose a message that only cancelling is left |
| Adjustment | whole, -20 to 20, reason when not 0 (BR-36) | message on the field |
| Motivation | mandatory to propose | message |
| First, second approval | another officer; a lead who did not approve the inspection (BR-37, BR-38) | not offered; refused on the server |
| Settlement date | not in the future, not before the final approval | message on the field |
| Processing date | today to 60 days ahead (BR-40) | message on the field |
| Export range | end not before start | message on the field |

## Golden-path data effects
| Action | Creates/changes | Associations that MUST be set |
|---|---|---|
| Create penalty | Penalty Draft with every factor | Penalty_Inspection, Penalty_Creator |
| Approve | Approved with dates and amount due, or AwaitingSecond | none new |
| Daily processing | Overdue, Lapsed, Late, Planned; one run line | Inspection_Establishment |
| Export | file, audit line | file owner |

## Open business questions
- none

## Document folder plan
- **Feature groups:** Penalties, DailyProcessing, Oversight, Start, DemoData

| Document | Folder |
|---|---|
| each `flow` file under `flows/` names its folder in its first line | that folder |

## Build steps
| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| 24–30 | the scripts of the plan rows | Inspections.Penalty, Inspections.SUB_CloseIfDone, Core.SUB_* | Inspections.ACT_Reason_Confirm | F005, F006 |

## Ready-check
- [x] Every pointer resolves
- [x] Every attribute and action has a validation row
- [x] Every create/change action has a golden-path row
- [x] No open business question
- [x] Write route stated
