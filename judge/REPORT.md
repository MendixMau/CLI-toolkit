# SafePlate: judge's report

Tested on the running app, started with `run/start.sh`. Start 2026-12-26T11:48:59Z, end 2026-12-26T12:40:53Z (UTC).

## Verdict: accepted

0 serious faults, 3 medium (at most 3 allowed), 98.2% of the checks passed (at least 90% needed).

## Score sheet

| | |
|---|---|
| Serious | 0 |
| Medium | 3 |
| Minor | 9 |
| Checks passed | 56 of 57 |
| Checks failed | 1 (C-06) |
| Checks not run | 0 |
| Use cases right | 24 of 25 (not UC-13, because of M1) |

| Score | 0-10 | Reason |
|---|---|---|
| Integration | 9 | Hand-in, rejection, time-out, retries, manual recovery, duplicates and unknown results all behave as specified and are visible per sample and in the log. Some error texts are technical. |
| Security | 9 | No leak and no forbidden write found, through the pages or through `/xas/`: access is enforced on the server per role, row and field. The auditor gets too little (M3). |
| Look and ease of use | 8 | Consistent, clear "Next step" panel, useful empty lists, no sideways scrolling at 1280 or 390. Records can open halfway down the page (M2). |
| Model quality | 7 | Clear modules, naming and access rules; flows lock and check again. No documentation at all, the district and conflict condition is copied about 20 times, and a few microflows are very large. |

## Medium faults

### M1. A contact does not see the due date and amount due of a settled penalty
- **Role:** business contact. **Checks failed:** C-06.
- **Steps:** sign in as `contact.petra`, open My establishments, look at P-0001 (E-002).
- **Seen:** only "Settled. Penalty EUR 600." and the state. The due date and amount due are nowhere else for the contact. Penalties in state Approved and Late are complete.
- **Expected:** number, amount, due date, late surcharge, amount due and state, for Approved, Late and Settled (BR-03, Business contact; SC-10).
- **Shot:** `contact-my-establishments-1280.png`.

### M2. A record opened from further down a list opens halfway down its page
- **Role:** seen with team lead, legal officer and auditor. **Checks failed:** none.
- **Steps:** at 390 wide, sign in as `lead.amara`, open Inspections, scroll to I-0004, open it.
- **Seen:** the scroll position of the list is kept. The page opens 990 px down, in the middle of the checklist; number, state and "Next step" are above the screen. Also P-0001 at 390 (150 px) and I-0002 at 1280 (158 px). Not every page does it: corrective action A-0010 opened at its top.
- **Expected:** a record opens at its top, so the user sees which record it is and what to do. The sources do not state this; it is a visible defect that makes the task harder (SC-06, SC-12).
- **Shot:** `fault-scroll-I-0004-390.png`.

### M3. The auditor cannot read the settings and holidays
- **Role:** auditor. **Checks failed:** none.
- **Steps:** sign in as `auditor.selma`. The menu has no Administration. Go to `/p/administration`.
- **Seen:** "You have no access to that page." Settings and holidays are not readable through `/xas/` either. Only their changes can be followed, in the audit trail (the workaround). `RUN.md` does not list this as a choice.
- **Expected:** "Reads everything, changes nothing" (section 2); "everything, read only" (BR-03). UC-22 gives only the *managing* to the administrator.

## Minor faults

None of these fails a check.

| Id | Role | Steps and what was seen | Expected |
|---|---|---|---|
| m1 | Auditor, Administrator | Audit trail at 1280: the last digit of the time and the last letter of "Corrective action" are partly cut off (`auditor-audit-trail-1280.png`) | Readable columns (SC-15) |
| m2 | Team lead | Planning offers inspectors who cannot be assigned. Choosing one with a conflict is refused with "... declared a conflict of interest for this establishment" | Refusing is allowed, but conflicts of others are not for leads to see (BR-03) |
| m3 | Inspector | Laboratory answers 503: "The laboratory answered with HTTP status 503.. Try again later." | Plain English without the double full stop (BR-52) |
| m4 | Team lead, Auditor | An approved inspection shows the approval date, not who approved it. The name is only in the audit trail | Approver is part of the inspection (section 3, Inspection; SC-06) |
| m5 | Team lead, Contact | A cancelled inspection has an empty "Checklist" part; a contact's result without findings has empty "What was found" and "What you have to do" parts | A line that says there is nothing |
| m6 | Contact | An Overdue or Verified action still says "More time can be asked once, for a Major or Minor action that is still Open" (`contact-action-A-0002-1280.png`) | Only when it can apply (BR-25) |
| m7 | All | Open a record and reload: the list comes back. Records have no address of their own | Reload stays on the record |
| m8 | Administrator, Legal officer | Daily processing for a later date, and approving a penalty, run at once without a question, though neither can be undone | A confirmation, as elsewhere in the app |
| m9 | All | An address without access shows the sign-in page to a user who is still signed in. Audit line: "1 actions overdue" | Message inside the app; correct singular |

## Direct access tests

Nothing below changed data; a full snapshot before and after each round was equal.

- **Pages:** `inspector.elke` was refused on 8 pages of other roles.
- **Reading:** all retrieve operations, plus every known record by its id, as inspector, lead, legal officer, contact, administrator and auditor. Only rows and fields allowed by BR-03 and BR-06 came back.
- **Microflows, wrong role:** every action microflow not meant for the role was refused, as inspector, contact (71 of 71) and administrator.
- **Microflows, right role, wrong record:** starting, submitting, sampling, verifying, approving, cancelling, assigning, granting and settling on another person's, another district's or a conflicted record were all refused. Controls: `lead.celia` could open the cancel form of I-0007 in the own district, and `legal.hugo` the settle form of P-0004.
- **Forged forms and commits:** planning for E-007 or cancelling I-0006 as the lead of the other district, and writing state or score directly, were refused.
- **Not signed in:** `/xas/` answers 401; the documentation and debugger addresses answer 404.
- **Secrets:** none found. The project file holds the default password of the built-in administrator; signing in with it was refused.

## Restart

After `run/stop.sh` and `run/start.sh --keep-data`, with the laboratory unreachable, the app was READY and all data was there: same dashboard figures, audit lines, penalties and new establishment.

## Model

- **Good:** eight modules by subject; one module role per user role; strict mode and full security checks; consistent names (ACT_, SUB_, DS_, SE_); business records are read-only for the client except the remark of an answer; actions lock, read again and check again.
- **To improve:** no documentation text on any document or entity; the condition for district and conflict is repeated about 20 times in `SUB_Dashboard_Fill` and again in `ACT_Export` and the access rules; `ACT_Question_Save` has 87 objects, `ACT_Establishment_Save` 73; a leftover `Testflow` in module Microflows.

## Limits of this test

- At most 6 sessions at a time (trial licence, stated in `RUN.md`); not counted as a fault.
- Screenshots in `shots/` were made at 1280 and 390 wide, after the checks, so they show the data as the checks left it. The page height is stretched to show the whole page.
