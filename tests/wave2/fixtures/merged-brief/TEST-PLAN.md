# TEST-PLAN — PurchaseRequests

Written at Stage 5 start from BRD F001 per `journey-proof.md` (one journey per requirement group, a named positive
control each, run as every actor). Runner: `tests/lib.js` `step()`; results in `tests/results.jsonl`. Journeys open
from the tap a user makes (menu item, dashboard row, list row) and assert the carried context on the next page.
Data rung: read back in the UI as a second role (no DB instrument on HSQLDB). Test data: every journey creates its
own requests with the title prefix `ZZ-T` and the run id, and cancels/cleans them; the seed never uses that prefix,
and Dashboard/lists in a fresh package never show it.

| Id | Module | Requirement | Actors | Journey (taps) | Claim | Positive control (must go red) |
|---|---|---|---|---|---|---|
| T-00 | PurchaseRequests | skeleton (Stage 5) | Administrator | sign in → menu Administration → New supplier → save → row visible | the stack builds, runs, signs in and saves | expect a supplier name never saved → FAIL |
| T-01 | PurchaseRequests | UC-01, UC-02, UC-18, R-09..R-11 | Requester | Dashboard "New request" → fill header → Add line ×2 (popup) → total shows Σ → Save draft → My requests row shows Draft badge | a draft with two lines totals correctly and lists as Draft | expect total 999.99 → FAIL |
| T-02 | PurchaseRequests | UC-03, UC-05, UC-11, UC-12, R-04 (≤5,000) | Requester, Approver, Finance | requester submits 1,920 → approver Dashboard row → detail shows the request number tapped → Approve → finance "To order" row → Place order PO → Record receipt; requester sees Received | ≤5,000 needs one approval and reaches Received | after manager approval expect status Submitted (director step) → FAIL |
| T-03 | PurchaseRequests | UC-03, UC-05, UC-06, R-04 (>5,000), R-05 | Requester, Approver, Director | submit 5,800 → manager approves → status still Submitted + director step pending → director approves → Approved | >5,000 needs manager then director | expect Approved right after the manager step → FAIL |
| T-04 | PurchaseRequests | UC-07, UC-14, R-07, R-08 | Approver, Requester | reject without reason refused → with reason → requester sees reason → Copy to new draft → editor opens with copied lines | reject needs a reason, the reason is shown, copy works | expect reject without reason to succeed → FAIL |
| T-05 | PurchaseRequests | UC-04 | Requester, Approver | submit → cancel → approver inbox no longer shows it | a cancelled request leaves the inbox | expect the row still in the inbox → FAIL |
| T-06 | PurchaseRequests | UC-10 | Finance, Director | All requests → filter status Approved → only Approved rows; search by title | filters narrow the overview | expect a Draft row in an Approved filter → FAIL |
| T-07 | PurchaseRequests | UC-13, UC-09 | Requester, Approver, Finance, Director | each role lands on Dashboard and sees only its panels; counts match its lists | role-shaped dashboard | expect Finance panel for Requester → FAIL |
| T-08 | PurchaseRequests | UC-15, UC-16, UC-17, R-06 | Administrator, Requester | admin sets a requester's line manager to none → requester submit refused with message → admin restores | no manager, no submit | expect submit to succeed without a manager → FAIL |
| T-09 | PurchaseRequests | R-05, R-01 security | Approver, Requester | an approver opens own submitted request: no Approve button; requester cannot open Approvals / All requests (menu absent, direct URL refused) | SoD and role scope | expect Approve visible on own request → FAIL |
| T-10 | PurchaseRequests | R-24 (CR-01) | Requester | request over 5,000 without a cost centre → Submit refused at the field; with one → Submitted; request page shows it | cost centre required over 5,000 | expect the submit without cost centre to succeed → FAIL |
| T-11 | PurchaseRequests | R-04b, UC-19 (CR-02) | Requester, Approver, Director, CFO, Finance | 30,000 request: manager → director → still Submitted (CFO step) → CFO approves → Approved | over 25,000 needs the CFO | expect Approved right after the director → FAIL |
| T-12 | PurchaseRequests | R-25, UC-20 (CR-03) | Approver (line manager), Requester | mark opens My team's requests: only anna's and bob's non-draft requests; a row opens the read-only detail; anna has no menu item | team scope = direct reports, not Draft | expect a Carla Romano row (she reports to diana) → FAIL at team-scope |

## App rules (mendixcli-app-rules.md)

| Rule | Applies | Proof |
|---|---|---|
| 1 state-change guard | yes — approve/reject/cancel/order/receipt re-read status | final unhappy pass: double submit / double approve in two contexts (Promise.all) |
| 2 one open request per thing | N/A — a purchase request is not a claim on a shared slot; several open requests per person are normal | — |
| 3 action matrix | yes | T-09 + buttons hidden per role/status, microflows re-check |
| 4 offline | N/A — online-only web app (R-22 phone = responsive web) | — |
| 5 calendar / time feeds | N/A — no calendar and no time-based feed; NeededBy is a date field validated against today | — |
| 6 backend down | N/A — no REST integrations (R-23) | — |
| 7 platform first | yes — no Java actions; approval is a native workflow | module-review lists 0 Java actions |
| 8 demo users and secrets | yes | committed config DemoMode off, no password in model, `git grep` of DEMO_PW over history |
| 9 indexes | yes | list-page filter/sort attributes vs indexes |
| 10 acting user from session | yes | ACT_Step_* take `$currentUser`; review S2 |
