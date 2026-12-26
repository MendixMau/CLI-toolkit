# KB 02: rules, states and processes

Source: `sources/SPEC.md` §4 (working days, rounding), §5 (state tables), §6 (BR-01..52), §7 (UC-01..25), §8 (SC-01..15).

## State machines
- Inspection: Planned > In progress > Submitted > Approved > Closed; Submitted > In progress (returned); the first three > Cancelled.
- Sample: New > Sent / Retry / Rejected; Retry > Sent / Failed / Rejected; Failed and Rejected can be handed in again; Sent, Retry, Failed > Completed; New, Retry, Failed, Rejected > Cancelled.
- Corrective action: Open or Overdue > Reported > Verified, or back to Open or Overdue.
- Penalty: Draft > Proposed > Approved, or > Awaiting second approval > Approved; Approved > Late; Approved or Late > Settled; back to Draft by withdraw or return; Draft > Cancelled.

## Calculations
- Score: 100 x compliant points / (compliant + non-compliant points), one decimal; minus 10.0 per failed sample, at least 0.0 (BR-17). Rating bands 90/75/55, capped at C by a Critical non-compliance or failed sample (BR-18).
- Penalty: B x F x R x D x A, rounded once, at most 5000 (BR-36). Example 550 x 1.5 x 1.25 x 1.08 = 1114.
- Working days: Monday to Friday minus the holiday list (BR-01).

## Cross-cutting rules
- Every event writes exactly one audit line (BR-48). State and conditions are checked at the moment of the action (BR-50), once only (BR-51), refusals in plain English with the input kept (BR-52).
- Closing an inspection depends on actions and penalties together (BR-24).

## Conflicts looked for
- State table 5.4 lists `Changed` for a penalty, BR-49 hides penalty lines from administrators: consistent.
- BR-43 can plan on a date more than 60 days ahead of a lead's limit (BR-11): BR-11 is for leads only, consistent.

## Open points found
Recorded as open questions in the BRDs: who sees the next due date among contacts, what `Changed` means without a difference, numbering after a refused save.
