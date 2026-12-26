# Penalties

**Purpose.** Penalties: calculation, two approvals, settlement.

**Why a module.** Own roles, own life cycle, own money rules.

**BRDs.** F008. **Uses.** Core, Establishments, Inspections.

## Entities

| Entity | Stored | Attributes |
|---|---|---|
| Penalty | yes | PenaltyNumber, State, BaseAmount, SizeFactor, RepeatSurcharge, WorkingDaysOverdue, AdjustmentPercentage, AdjustmentReason, Motivation, Amount, FinalApprovalDate, DueDate, LateSurcharge, AmountDue, LastReturnReason, SettledOn |

## Associations

- `Penalties.Penalty` to `Inspections.Inspection` (n:1): At most one penalty that is not cancelled (BR-35).
- `Penalties.Penalty` to `Core.Profile` (n:1): Three links: proposed by, first approver, second approver.

## Pages

| Page | Purpose |
|---|---|
| Penalty_Overview | Penalties |
| Penalty_Detail | One penalty with its calculation |
| Penalty_Edit | Adjustment and motivation |
| Penalty_Reason | Reason for return or withdraw |
| Penalty_Settle | Settlement date |

## Microflows

- `ACT_Penalty_Create`: Create
- `ACT_Penalty_Save`: Change a Draft
- `ACT_Penalty_Propose`: Propose
- `ACT_Penalty_Withdraw`: Withdraw
- `ACT_Penalty_Cancel`: Cancel a Draft
- `ACT_Penalty_FirstApprove`: First approval
- `ACT_Penalty_SecondApprove`: Second approval
- `ACT_Penalty_Return`: Return
- `ACT_Penalty_Settle`: Settle
- `SUB_Penalty_Calculate`: BR-36
- `SUB_Penalty_Rights`: What the user may do now
