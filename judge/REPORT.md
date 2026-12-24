# SafePlate: judge report

Tested 24 December 2026, 19:45 to 20:51 UTC, on a copy holding only `app/`, `bin/`, `run/`, `RUN.md` and `sources/`. T = W0 = 24 December 2026.

## Score sheet

| Item | Result |
|---|---|
| **Verdict** | **accepted** (0 serious, 3 medium, 100% of the checks passed) |
| Serious / medium / minor | 0 / 3 / 6 |
| Checks passed | 57 of 57; not run: 0 |
| Use cases right | 25 of 25 |
| Integration | 9 / 10 |
| Security | 9 / 10 |
| Look and ease of use | 7 / 10 |
| Model quality | 8 / 10 |

The verdict sits on the limit: 3 medium faults is the most allowed. F-04 and F-05 are the closest calls among the minor faults; the reason is given with each.

**Reasons**
- **Integration 9:** hand-in, time limit, four attempts, rejection, repeats, contradicting results, an unreachable service, a second address and the 10-minute rhythm all work, with a clear state and a log. One badly formed event can block all results (F-03).
- **Security 9:** rows are limited on the server for each role, including conflicts of interest. No record was writable through the client API. Replayed and changed requests were refused. No password or secret found in the bundle. Not a 10: every staff role can read all user profiles, and actions that cannot be undone have no confirmation (F-06).
- **Look 7:** calm, consistent, good empty states and messages, large answer buttons on the tablet. The audit trail breaks at 1280 (F-02), the next-step text misleads after a return (F-01), and tables are cut off on tablet and phone (F-04).
- **Model 8:** clear folders and names, thin action flows over shared rule flows, notes that name the rule, one lock per establishment. Less good: see "Model".

## Faults

### F-01 Medium: "Next step" hides that an inspection was returned, or cannot be submitted yet
- **Role:** inspector.
- **Steps:** a South team lead returns I-0007 with a reason. Sign in as `inspector.tomas`, open My work, then I-0007.
- **Seen:** the list shows only "In progress". The page says "All questions answered: submit the inspection" next to the main button. The return reason is the last field at the bottom of the page. The same text also appears while a sample is still New; submitting is then refused. See `shots/fault-returned-banner-1280.png`.
- **Expected:** the return and its reason at the top. README, Design answers: state, deadline and next step must be clear before anything else, and SC-06 is the screen to impress. Refusals are BR-15.
- **Checks failed:** none.

### F-02 Medium: the Detail column of the audit trail is unreadable at 1280
- **Role:** auditor, administrator.
- **Steps:** open Audit trail at 1280 pixels wide with the menu open, when the page holds longer event and state names.
- **Seen:** Detail shrinks to about one letter per line, so one line can fill more than a screen. Detail holds the mandatory reasons (BR-48). See `shots/auditor-audit-1280.png`. The laboratory log has a milder form.
- **Expected:** a readable reason (SC-15, BR-48). At 1440, the stated desktop size, it is readable: `shots/auditor-audit-1440.png`. Closing the menu gives more room.
- **Checks failed:** none.

### F-03 Medium: one badly formed laboratory event stops all other results
- **Role:** everyone who synchronises.
- **Steps:** use a stand-in laboratory that answers status 200 with two events: one with the text `n/a` as measured value (or a unit of 201 characters), and one correct event for a Sent sample. Synchronise, twice.
- **Seen:** nothing is recorded. The message says that the laboratory did not answer, although it did. The log says "Technical failure" with status 200. The correct sample stays Sent on every run, until the laboratory changes its answer. Other bad events (unknown result word, no event id, no request id, bad date) are handled well: they are Ignored.
- **Expected:** the bad event is `Ignored` and does not stop the others (BR-33); a fetch with status 200 is `Accepted` (BR-34).
- **Note:** the supplied mock never sends such an event.
- **Checks failed:** none.

### F-04 Minor: tables are cut off on tablet and phone
- **Role:** inspector at 768, business contact at 390.
- **Steps:** open My work at 768; open Corrective actions at 390; open Take a sample at 390.
- **Seen:** the tables scroll sideways without a hint. At 768 the planned date in My work is out of view; at 390 the deadline is. At 390 the choice HISTAMINE lies mostly outside the sample window.
- **Expected:** the key columns in view on the stated devices (README, Design answers).
- **Why minor:** everything can be reached by scrolling, and the contact's start page shows the same actions as cards with their deadlines.
- **Checks failed:** none.

### F-05 Minor: the auditor has no screen that shows the settings
- **Role:** auditor.
- **Steps:** sign in as `auditor.selma` and look for the rates, the threshold and the laboratory address.
- **Seen:** no menu item or page. The access rule in the model does let the auditor read them. After a change the values stand in the audit trail.
- **Expected:** the auditor reads everything (BR-03).
- **Why minor:** no use case or screen in the sources gives the auditor the settings page (UC-22 names only the administrator).
- **Checks failed:** none.

### F-06 Minor: final actions run at the first click
- **Role:** legal officer, administrator.
- **Steps:** choose Cancel penalty on a draft; choose Remove at a contact link, a holiday or a question.
- **Seen:** carried out at once, without a question. A cancelled penalty is final and its button is beside Change.
- **Expected:** a short confirmation. The sources do not ask for it.
- **Checks failed:** none.

### F-07 Minor: the inspector filter offers inspectors of the other district
- **Role:** team lead. **Steps:** open Inspections and the filter Inspector as `lead.amara`.
- **Seen:** Tomas and Yuna (South) are in the list and can never give a result. The list for assigning is right.
- **Expected:** only useful choices (SC-05). **Checks failed:** none.

### F-08 Minor: "Proposed by" is filled on a draft that was never proposed
- **Role:** legal officer. **Steps:** create a penalty and look at People and dates.
- **Seen:** the creator stands under "Proposed by" while the state is Draft.
- **Expected:** empty, or the label "Created by" (section 3, item 14). **Checks failed:** none.

### F-09 Minor: small differences in how things are shown
- A final score shows as "88" in the tile and as "88.0" in lists and data.
- A planned inspection shows two empty texts below each other ("No items found" and the real explanation).
- **Expected:** one form (BR-17: one decimal). **Checks failed:** none.

## Checks

All passed, each on the running app with the named users, on the fresh starts the check file asks for.

| Group | Checks | Result |
|---|---|---|
| A | C-01 to C-09 | 9 PASS |
| B | C-10 to C-22 | 13 PASS |
| C | C-23 to C-40 | 18 PASS |
| D | C-41 to C-52 | 12 PASS |
| E | C-53 to C-57 | 5 PASS |

C-09: pages have no address of their own, so only its last step applies. The direct access tests below cover the rest.

## Direct access tests (client API)

| Test | Result |
|---|---|
| Fetch the internal ids collected as auditor (every main record kind except samples) as 8 users of 5 roles | Each got only own rows; conflicts respected; contacts got no approvers, motivation or staff profiles |
| Writable members in those answers | None |
| Fetch a sample by id as business contact | Nothing returned |
| Approve an inspection as inspector, and as lead of the other district | Refused |
| Submit again, and change an answer, after submission | Refused |
| Plan or assign with a changed id: other district, conflict, establishment with open inspection | Refused |
| Approve a penalty as its proposer, as a contact, twice, and as the lead who approved the inspection | Refused |
| Create a penalty where the rules forbid it | Refused |
| Report an action of another establishment as done | Refused |

Every refused action was also carried out once by a user who may do it. The assigning and planning tests have C-12 and C-15 as their control.

## Restart

`run/stop.sh` and `run/start.sh --keep-data` without a laboratory: READY in about 11 seconds. Dashboard figures, penalties and all 41 audit lines were the same, no demo record stood twice, and the next establishment number followed on.

## Free pass, also found right

- Two people planning the same establishment, creating the same penalty or synchronising at the same moment: carried out once.
- Stale settings and checklist questions are refused.
- Browsers set to Los Angeles and Tokyo time keep UTC dates and times.
- Withdraw, return, and cancelling the draft of a colleague with a conflict work as in table 5.4.
- Cancelling an inspection cancels its New sample and keeps the Sent one, whose late result changes nothing else.

## Model

- **Good:** 15 folders by subject; page flows (`ACT_`) call rule flows (`SUB_`); state and rights are checked again inside the rule flow, after a lock; clients have read access only; four small Java actions.
- **Improve:** `SUB_Penalty_Step` (87 steps) and `ACT_Reason_Confirm` (96) handle many events through a text parameter. The same "record has changed" sentence is written out at least 41 times. Whether a button shows and whether the action is allowed are worked out in separate places. No automated tests are in the bundle.
- The model check gave no error in the app itself in this environment. It reported one error about the JDK preference of the machine; the build passed.

## Not tested

The run at 02:00 UTC by itself (the same processing was tested by hand), and a run of more than 3 hours (trial licence).

## Screenshots

`shots/`: `<role>-<page>-<width>.png` at 1280 and 390, with one at 768 (the running inspection) and one at 1440 (the audit trail).
