# Judge report: SafePlate

Tested on 2026-12-26 (T, a Saturday, so W0 = 2026-12-25), 02:44 to 03:21 UTC.

## Score sheet

| | |
|---|---|
| Verdict | **accepted** |
| Serious / medium / minor | 0 / 1 / 6 |
| Checks passed | 57 of 57 |
| Checks not run | 0 |
| Use cases right | 25 of 25 |
| Integration | 9 |
| Security | 9 |
| Look and ease of use | 7 |
| Model quality | 8 |

- **Integration 9:** time-out, 503, 422, no connection, duplicates and contradicting results all end in the stated state, with one request id, a log and a way to recover. The automatic synchronisation ran by itself at 03:20 and is logged as `system`. One gap: after somebody else changes a sample its page can show the old state (F-01).
- **Security 9:** row and role rules hold on the server; replayed calls of other users were refused or had no effect; no secret found in the bundle. What is left is tidying: an unused `User` role and unused module roles.
- **Look 7:** calm, consistent, every detail page shows state, deadline and next step, and lists become cards at 390 and 768. F-01 undermines exactly that state strip, and related records are not linked (F-02).
- **Model 8:** clear modules, folders and names, one lock and one audit routine, rules checked in separate microflows. No microflow is documented; the "record has changed" text stands 43 times in the flows and the blank-text test 13 times.

## Checks

PASS: C-01 to C-57. NOT RUN: none. FAIL: none.

- C-53 and C-54: my script used a wrong field label, so version 3 was activated without the change of points. I tested the change, its limits, the four-eyes rule and the new value in a started inspection on version 4 instead.
- C-18, third step: the establishment is no longer offered, which counts as refused.
- C-37: the record itself stayed Cancelled, so the check passes; the page of the inspector still showed `Retry` (F-01).

## Faults

### F-01 Detail pages show old data after another user changed the record (medium)
- **Role:** every role that opens a record twice in one session. Seen for sample, inspection, corrective action and establishment.
- **Steps:** 1. `lead.dario` opens submitted inspection I-0008 and leaves it. 2. `lead.celia` returns it with a reason. 3. Dario opens I-0008 again from the menu and the list.
- **Seen:** state `Submitted` and rating `D`, next to the new next step "Tomas Iriarte answers the questions and submits it"; the return reason is missing. The list is right. Going to other pages does not help; only a reload in the browser does.
  - A returned inspection shows its inspector `Submitted` and no return reason.
  - An inspector verified A-0004 while the page showed the old completion note, not the one just reported.
  - A cancelled sample shows `New` or `Retry` with "Nothing: this sample is finished". An establishment shows its old address.
- **Expected:** the current record. README, Design answers: "state, deadline and next step must be clear before anything else"; SPEC section 8, SC-06, SC-08 and SC-11.
- **Workaround:** reload the page. Every action still checks the real state, so nothing wrong is saved.
- **Checks failed:** none (seen beside C-37, C-39, C-40 and C-42).
- **Shots:** `fault-F01-stale-inspection.png`, `fault-F01-stale-sample.png`, `fault-F01-stale-establishment.png`

### F-02 Related records are not linked (minor)
- **Role:** all. **Steps:** open a sample, action, penalty or inspection.
- **Seen:** the inspection or establishment it belongs to is plain text; the user goes back through the menu and searches.
- **Expected:** finding your way; SPEC section 8 (SC-06, SC-08, SC-11, SC-12). **Checks failed:** none.

### F-03 Final actions run on one click (minor)
- **Role:** team lead, inspector, legal officer, administrator.
- **Seen:** Approve, Verify, Grant, Cancel draft and the removal of a contact link or holiday run at once, without a question. Most cannot be undone.
- **Expected:** README, Design answers: "The results have legal effect". No rule asks for a confirmation. **Checks failed:** none.

### F-04 A withdrawn penalty shows old decision data (minor)
- **Role:** legal officer. **Steps:** a penalty is returned, proposed again, approved once, then withdrawn with a reason.
- **Seen:** the Draft still says "Returned: ..." with the older reason and still names a proposer; the reason for withdrawing is not on the page.
- **Expected:** data that fits the state Draft; SPEC table 5.4. **Checks failed:** none.

### F-05 User names break in the middle of a word (minor)
- **Role:** auditor, administrator. **Steps:** open the audit trail at 1280.
- **Seen:** `admin.wand / a`, `inspector.to / mas`. **Expected:** readable names; SC-15. **Checks failed:** none.

### F-06 The district filter of the dashboard is an empty box (minor)
- **Role:** auditor. **Seen:** nothing says that empty means all districts, and a second button, Show, is needed.
- **Expected:** a clear filter; BR-44. **Checks failed:** none.

### F-07 Rough wording in the audit trail (minor)
- **Role:** auditor, administrator. **Seen:** "1 actions overdue", "EUR 1225" against "1,225" elsewhere, a loose comma after an amount.
- **Expected:** the same number format and correct English. **Checks failed:** none.

## Direct access tests

- Pages of another role by address: refused, back to sign-in with a message. A record of another district by its address: start page, no data.
- `/xas/`: `retrieve_by_ids` gives only records the user may see. Free XPath, free microflow calls and direct commits are refused.
- Replayed operations (approve, settle, verify, report as done, activate, cancel): refused for another role, another district, the proposer, the last editor, an inspector of the same district and a legal officer with a conflict. In two cases, and for the conflicted officer, only an empty form came back. The records stayed unchanged; the same actions succeeded for the right user in the checks.
- The contact's client receives no approver names, no samples and no conflicts.
- Two users at once and double clicks (approve, plan, create penalty, daily run, hand in): carried out once.

## Restart

`run/stop.sh` twice gave code 0. `run/start.sh --keep-data` gave READY in about 7 seconds with no laboratory running; dashboard, penalties, audit trail and numbering went on unchanged.

## Not covered

- The automatic run at 02:00 UTC was not awaited; its schedule and flow were read in the model.
- Refusing to grant an extension whose requested date has passed was only read in the model.
- MxBuild 11.18 was missing on the test machine at the first start; that is the machine, not the app. After installing it, the app built and started at once.

Shots: `judge/shots/`, named role-page-width.
