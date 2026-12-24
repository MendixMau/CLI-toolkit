# Process-coherence pass, Core + Inspections + Enforcement, 2026-12-24

1 finding, accepted.

1. **Reachable steps (Measured).** `(unused-documents …)` over 4 modules names 1 document, `Inspections.SUB_Sync_Attempt`. It is called from Java
   (`JA_AttemptInOwnTransaction`), which the view cannot see; T-17 runs it. No dead flow, no page without an entrance.
2. **States (Measured).** 31 of 31 state values of the six life cycles are set by a flow, and each is read by a later step or is final
   (Closed, Cancelled, Completed, Verified, Settled, Granted, Refused, Lapsed, Retired).
3. **Documents (Judged).** The BRDs come from one specification and cite its rule numbers; no overlap disagrees.
4. **Goal to outcome (Judged).** Plan, inspect, sample, submit, approve, correct, verify, close: T-12, T-13, T-14, T-16, T-17, T-18. Overdue action,
   penalty, two approvals, settle, close: T-30, T-31, T-32, T-14. Each hop starts from the page the step before left or from the next user's Start page (T-36).
5. **One fact, one source (Measured).** Amount due is shown from `Penalty.AmountShown` in lists and `AmountDue` on the page, both written in the same
   change (flows 24, 25, 26). A date's lateness is only ever the stored state Overdue or Late, set by daily processing.

Finding (Judged, accepted): Core refers to Inspections in 20 places (an establishment shows its inspections; a new conflict takes the inspector off
planned inspections). The two modules cannot be taken apart; the blueprint keeps them in one app.
