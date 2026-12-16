# TEST-PLAN — PurchaseRequests

From BRDs F001–F005 with `journey-proof.md` (one journey per requirement, a named positive control each, run as
every actor) and `unhappy-path-testing.md`. Runner: `tests/journeys.js` on `tests/lib.js`; each step records its
T-id into `tests/results.jsonl`. Data rung: read back in the UI as a second role (no DB assertion instrument on
the built-in database).

| id | Module | Journey / case | Actor(s) | Requirement | Pass = (positive control) |
|---|---|---|---|---|---|
| T-01 | PurchaseRequests | J1 create draft with 2 lines | Requester | UC201, BR-08 | number PR-nnnnn shown, total = Σ qty × price (control: 2 × 100 + 1 × 50 = 250.00) |
| T-02 | PurchaseRequests | Submit refused: no lines; needed-by in the past | Requester | BR-02, BR-06 | message shown, status stays Draft (control: same draft with a line and future date submits) |
| T-03 | PurchaseRequests | J2 band 1: submit → Approver approves → Approved | Requester, Approver | UC203, UC301, BR-04 | status Approved, history row "Approver Approved" visible to the requester |
| T-04 | PurchaseRequests | J3 band 3: Approver → Senior → Finance → Approved | Approver, Senior, Finance | UC302, UC303 | each task appears only for its role; final Approved; 3 history rows |
| T-05 | PurchaseRequests | J4 reject without comment refused; with comment → Rejected | Approver | BR-05 | validation shown; then Rejected with the comment in history |
| T-06 | PurchaseRequests | J5 Finance places order (PO amount > total +10% refused), requester confirms receipt | Finance, Requester | UC401, UC402, BR-09, QA M3 | PO amount 120 on a total of 90 refused; 95 accepted → Ordered with PO number; then Received with date |
| T-07 | PurchaseRequests | J6 overview filters | Approver | UC501 | status filter narrows rows to that status only (control: clearing it restores the full count) |
| T-08 | MasterData | J8 cost centres: create; duplicate code refused; inactive not offered | Administrator, Requester | UC101, BR-07 | new code listed; duplicate shows message; inactive missing from requester dropdown |
| T-09 | PurchaseRequests | J7 segregation: approver's own request is not in their inbox; another approver gets it | Approver (as requester), Senior | BR-01 | own inbox without it; other approver's inbox has it |
| T-10 | PurchaseRequests | Requester sees only own requests; no "All requests" menu | Requester | BR-10, UC502 | My requests lists only own numbers; All requests not reachable |
| T-11 | PurchaseRequests | Dashboard tiles and status table | Requester, Finance | UC503 | tile counts match the overview counts for the same user |
| T-12 | PurchaseRequests | Submitted request is read-only; band 2 needs senior step | Requester, Approver, Senior | BR-03, BR-04 | no Edit/Delete after submit; band 2 approve by Approver leaves Submitted until Senior approves |
| T-13 | PurchaseRequests | Race: two approvers open the same task, both click Approve | Approver ×2 | app rule 1 | both racers have the task page open (asserted, Operations has no owner), one decision row, no system error |
| T-14 | PurchaseRequests | Empty search: a filter matching nothing shows the empty message | Approver | UC501, must-haves 2 | message shown (control: T-07 clearing restores the full count) |
| T-16 | PurchaseRequests | Demo mode off, or on with a weak password: no demo account signs in | — | app rule 8, QA demo mode | all 7 demo accounts refused with the real demo password after a start without PR_DEMO_MODE, and after a start with PR_DEMO_MODE=on and a weak password (plus an Error log line) (control: the same accounts sign in for T-01..T-22 with demo mode on and the real password) |
| T-15 | PurchaseRequests | Double submit: two fast clicks start one workflow | Requester, Approver | app rule 1, BR-02 | status Submitted and exactly one task in another approver's inbox |
| T-17 | PurchaseRequests | Four-eyes: one user with Approver + SeniorApprover (demo_dual) approves step 1; the senior step is not offered to them and is decided by someone else | Dual, Senior | QA B1 | senior task absent from demo_dual's inbox; two different deciders in history (control: demo_senior gets and approves it) |
| T-18 | MasterData, PurchaseRequests | Owner routing: a FIN request goes only to the FIN cost-centre owner | Requester, Approver2 (owner), Approver | QA M3 | owner's inbox has it, other approver's does not (control: owner approves → Approved) |
| T-19 | PurchaseRequests | Role probes below the UI: request replay; own-request and second-step approval reached through an admin reassign; unsaved price change | Approver, Dual, Admin, Requester | QA B1, M1, B2 | each refused with its message and status unchanged (control: same-session replay by the real target approves; a non-conflicted reassign approves in T-21) |
| T-20 | PurchaseRequests | Band boundaries 4,999.99 / 5,000 / 25,000 from recomputed line totals | Requester | BR-04, QA B2 | Band 1 / Band 2 / Band 3 (each boundary value starts the higher band; control: 4,999.99 one cent below stays Band 1) |
| T-21 | PurchaseRequests | Approval admin reassigns an open task | Admin, Approver, Approver2 | QA M2 | "now waits for demo_approver2"; old target loses it; new target approves |
| T-23 | PurchaseRequests | Lines and their request: cancel a new line, delete a saved line, delete the draft | Requester | app rule 9, review PR-33 | the draft stays usable after cancelling a new line; deleting a line keeps the request and recomputes the total (EUR 100.00); Delete draft removes the request (control: the request is listed before the delete) |
| T-22 | PurchaseRequests | Requester's dashboard shows own figures only | Requester | QA minor | approved-not-ordered tile equals the requester's own Approved count |

## App rules (mendixcli-app-rules.md)

| rule | applies | how |
|---|---|---|
| 1 state-change guard | yes | every ACT_ that changes Status retrieves fresh and checks status; T-13 |
| 2 one open request per thing | N/A | requests are independent purchases; no shared slot/item |
| 3 action matrix per actor | yes | visibility + microflow re-check; T-10, T-12 |
| 4 offline | N/A | online-only web app, no offline profile in scope |
| 5 calendar / time feeds | N/A | no calendar and no time-based feed; dates are entered values |
| 6 backend down | N/A | no REST backend |
| 7 platform first | yes | approvals in a native workflow; two small Java actions, both because the platform has no microflow activity for them: JA_GetEnvironmentValue (reads a whitelisted environment variable: PR_DEMO_MODE, PR_DEMO_PASSWORD, PR_MXADMIN_PASSWORD) and JA_IsDevelopmentRuntime (Core.getConfiguration().isInDevelopment(), so demo mode cannot turn on in production) |
| 8 demo users behind a flag | yes | demo accounts only when the server process has PR_DEMO_MODE=on, the runtime is a development runtime, and PR_DEMO_PASSWORD meets the policy (12+, upper, lower, digit), read in ASu_Startup; any other case logs an Error and deactivates every demo_ account; Mendix built-in demo users off; no demo password in the model (adminPassword is a non-secret placeholder, replaced at runtime from PR_MXADMIN_PASSWORD); T-16 |
| 9 indexes | yes | indexes on PurchaseRequest Status, RequestNumber, SubmittedOn, TotalAmount; module-review |
| 10 acting user from the session | yes | ACT_Task_* and ACT_*_Submit use $currentUser; no input entity carries an actor |
