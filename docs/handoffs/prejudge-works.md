# Pre-judge "works": SafePlate, delivered copy, 24 Dec 2026 (T)

Tester did not build the app. Authority: `sources/SPEC.md`, `sources/README.md`, `sources/mock/README.md`.
Steps done: **26 of 28** (the other 2 partly). Faults: **0 P1, 0 P2, 2 P3**.
Screenshots and scripts: `/tmp/claude-0/s/839740732849/scratchpad/works/` (outside the repository, will not last).
"Expected" is my own calculation. Holidays I added first: 25 Dec 2026, 7 Jan 2027, 24 Mar 2027.

## Steps

| # | Step (role) | Expected | Read | Result | Screenshot |
|---|---|---|---|---|---|
| 1.1 | Add establishment (celia) | next due 23 Jan is a Saturday, so 25 Jan 2027 | E-008, 25 Jan 2027 | OK | m01-est |
| 1.2 | Plan; Saturday, holiday, day 61, past, second inspection refused | last day 22 Feb 2027 | all refused with a clear field text; I-0011 planned | OK | m02-sat, m02-second, m02-planned |
| 1.3 | Start, answer Q3+Q6 NC, Q8 N/A (yuna); incomplete submit refused | 65/80 = 81.25, so 81.3, B | 81.3, B | OK | m03-incomplete, m03-answered |
| 1.4 | Two samples, hand in; submit with a New sample refused | Sent, one call each | same; mock agrees | OK | m04-submitNew, m05-S-0003 |
| 1.5 | Submit; synchronise, one FAIL, one PASS; second result ignored; no approval while Sent | 71.3, C | 71.3, C | OK | m06-submitted, m08-after, m08-log |
| 1.6 | Approve by double click (celia) | Critical 29 Dec, Major 11 Jan, Minor 25 Jan; next due 25 Mar 2027; one follow-up 8 Jan 2027 | same, made once | OK | m09-approved, m09-est |
| 1.7 | Link contact (wanda); twice refused | contact sees E-008 | same | OK | m10-link, m11-oliver |
| 1.8 | Report done (oliver); blank note refused | Reported | same | OK | m13-A-0012 |
| 1.9 | Ask extension; none for Critical; 5 bad dates and a blank reason refused | latest 25 Jan 2027 | same | OK | m12-ext |
| 1.10 | Lead grants from Start (celia) | deadline 25 Jan | same | OK | m14-granted |
| 1.11 | Verify one, reject one (yuna); rejected one reported again | Open again, reason shown | same | OK | m15-ver, m16-rej |
| 1.12 | All verified | Closed; one audit line per event | same | OK | m17-closed, m18-audit |
| 2.1 | Create for I-0004 by double click (fenna) | 400 x 1.5 x 1.25 x 1.08 = 810 | one penalty, 810 | OK | p01-create |
| 2.2 | p = 21, -21, 1.5, and 5 without reason refused; p = 5 | 850.5, so 851 | 851 | OK | p02-change |
| 2.3 | Propose; first approval (hugo) | Approved, due 23 Jan 2027 | same | OK | p04-approved |
| 2.4 | Amount equal to threshold (203, setting lowered): celia approved the inspection and is not offered it, dario approves | Awaiting, then Approved | same | OK | p07-await, p08-dario |
| 2.5 | Daily run, today | 1 overdue, 1 lapsed, 1 late (2437 + 244 = 2681), 2 planned (E-007 on 4 Jan; E-006 on 24 Dec, after I cancelled I-0008) | same | OK | p09-today, p09-late |
| 2.6 | Daily run 24 Jan 2027, then again | 1, 1, 2 (936 and 223), 1 (25 Jan); then 0, 0, 0, 0 | same | OK | p10-jan |
| 2.7 | Settle: empty, future and too early date refused; settling closes I-0009 | Settled; Closed | same | OK | p12-settled |
| 3.1 | Return an inspection with reason, return a penalty with reason; blank reason refused at reject and cancel | In progress / Draft, reason shown | same | OK | u-returned, p05-returned |
| 3.2 | Laboratory failing, rejecting, slow, duplicate | 4 attempts then Failed, no 5th; same request id after Failed, new one after Rejected; 5 s limit | same; mock call list agrees | OK | u-failed, u-reject |
| 3.3 | Conflict: ravi loses I-0006; amara no longer sees E-002 records | gone from lists, dashboard and CSV | same | OK | c1-ravi, c2-dash |
| 3.4 | Stale screen: approve after return, hand in after cancel, two approvals at once | "record has changed", nothing written | same | OK | u-stale-approve, u-stale-sample |
| 3.5 | CSV: columns, order, range inclusive, `=1+1, "Quoted" Café` | `"'=1+1, ""Quoted"" Café"` | same | OK | none (file read as text) |
| 4.1 | Rounding and caps: 3037.5; cap EUR 5,000; n = 0 for a future deadline | 3038; 5000; 0 | same | OK | u-cap |
| 4.2 | Dashboard figures after all this (auditor) | average 59.7, 8 overdue, EUR 3840 | same | OK | p11-Dashboard |
| 4.3 | Visibility: contact, inspector, addresses | no draft penalty, no approver names; six staff addresses give a contact only the sign-in page | same | PARTLY: screens and page addresses only, not the client API | x-leak-contact, z-url |
| 4.4 | Audit trail | one line per event with reasons | same for every record I read | PARTLY: read as auditor only; the administrator's filtered view (BR-49) not read | m18-audit |

Count: 28 steps, 26 done, 2 partly (4.3 and 4.4).

## Faults

### F1, P3: a technical name in a text for users
- Rule: BR-52 asks for plain English in messages; this is an empty-list text, so the rule applies by analogy.
- Steps: open an Approved or Closed inspection that has no penalty you may see, as legal officer, lead, auditor or contact.
- Expected: for example "No penalty to show."
- Actual: `No Inspection_View-penalty.`
- Reproduced: yes, on I-0004, I-0011 and I-0013, in separate sessions, business contact included.
- Screenshots: `z-emptytext.png`, `z-emptytext-contact.png`.

### F2, P3: a draft penalty says a motivation is still needed when it has one
- Rule: README, look and feel: "state, deadline and next step must be clear before anything else". No BR is broken; proposing works.
- Steps: create a penalty, Change, fill in the motivation, Save.
- Expected: the hint goes away or changes.
- Actual: still "A motivation is needed before it can be proposed."
- Reproduced: yes, on P-0004 and P-0005. Also after all actions were verified, when the draft can only be cancelled (the refusal itself says so correctly).
- Evidence: page text; no clean screenshot of the hint next to the filled-in motivation.

## Not tested
- 02:00 run and 10-minute synchronisation by themselves; laboratory fully unreachable (mock stopped); changed base URL.
- Checklist versions (BR-19: draft, change, activation by another administrator).
- Ending a conflict (BR-07); declaring refused with an inspection In progress or Submitted (BR-05).
- Rotation and workload limits (BR-12c, d); rescheduling to another date.
- Refusing an extension; lead returning a penalty at second approval; cancelling a draft of a conflicted creator.
- Stale save of establishments, settings and questions (second half of BR-50).
- Direct client API access to hidden records; administrator's audit view; restart with `--keep-data`; tablet and phone widths.

## Notes
- Most steps were opened through the menu, not from the Start page; Start lists were read for each role and used for the main hand-overs.
- One sign-in was refused by the licence limit and worked after 60 seconds; caused by my own sessions as far as I can tell.
- The copy now holds test data: E-008, E-009, I-0011 to I-0017, P-0004, P-0005, three extra holidays, new conflicts of ravi and amara, a link quinn to E-005. Rates and threshold are back at their first values.
