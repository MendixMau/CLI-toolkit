| id | Journey / case | Actor(s) | Requirement | Pass = (positive control) |
|---|---|---|---|---|
| T-01 | J1 create draft with 2 lines | Requester | UC201, BR-08 | number PR-nnnnn shown, total = Σ qty × price (control: 2 × 100 + 1 × 50 = 250.00) |
| T-02 | Submit refused: no lines; needed-by in the past | Requester | BR-02, BR-06 | message shown, status stays Draft (control: same draft with a line and future date submits) |
| T-03 | J2 band 1: submit → Approver approves → Approved | Requester, Approver | UC203, UC301, BR-04 | status Approved, history row "Approver Approved" visible to the requester |
| T-04 | J3 band 3: Approver → Senior → Finance → Approved | Approver, Senior, Finance | UC302, UC303 | each task appears only for its role; final Approved; 3 history rows |
| T-05 | J4 reject without comment refused; with comment → Rejected | Approver | BR-05 | validation shown; then Rejected with the comment in history |
| T-06 | J5 Finance places order, requester confirms receipt | Finance, Requester | UC401, UC402, BR-09 | Ordered with PO number; then Received with date |
| T-07 | J6 overview filters | Approver | UC501 | status filter narrows rows to that status only (control: clearing it restores the full count) |
| T-08 | J8 cost centres: create; duplicate code refused; inactive not offered | Administrator, Requester | UC101, BR-07 | new code listed; duplicate shows message; inactive missing from requester dropdown |
| T-09 | J7 segregation: approver's own request is not in their inbox; another approver gets it | Approver (as requester), Senior | BR-01 | own inbox without it; other approver's inbox has it |
| T-10 | Requester sees only own requests; no "All requests" menu | Requester | BR-10, UC502 | My requests lists only own numbers; All requests not reachable |
| T-11 | Dashboard tiles and status table | Requester, Finance | UC503 | tile counts match the overview counts for the same user |
| T-12 | Submitted request is read-only; band 2 needs senior step | Requester, Approver, Senior | BR-03, BR-04 | no Edit/Delete after submit; band 2 approve by Approver leaves Submitted until Senior approves |
| T-13 | Race: two approvers open the same task, both click Approve | Approver ×2 | app rule 1 | one decision row; the second gets a message, not an error |
| T-14 | Empty search: a filter matching nothing shows the empty message | Approver | UC501, must-haves 2 | message shown (control: T-07 clearing restores the full count) |
| T-16 | Demo mode off: no demo account signs in | — | app rule 8 | all 6 demo accounts refused after a start without PR_DEMO_MODE (control: the same accounts sign in for T-01..T-15 with demo mode on) |
| T-15 | Double submit: two fast clicks start one workflow | Requester, Approver | app rule 1, BR-02 | status Submitted and exactly one task in another approver's inbox |
