# Improvement register

| Date | Module/Cluster | Source pass | Defect class | Severity | Finding | Disposition |
|---|---|---|---|---|---|---|
| 2026-12-26 | FoodSafety | prototype look 1 | layout | P1 | Start drawn for the team lead only | fixed same session |
| 2026-12-26 | FoodSafety | prototype look 1 | role view | P1 | Buttons of several roles and states shown together on the detail pages | fixed same session |
| 2026-12-26 | FoodSafety | prototype look 1 | role view | P1 | Approve offered to the proposer of the penalty | fixed same session: the page is the approver's view |
| 2026-12-26 | FoodSafety | prototype look 1 | content | P1 | Score, action and penalty shown on an inspection In progress | fixed same session |
| 2026-12-26 | FoodSafety | prototype look 1 | layout | P1 | Tables cut off at 390, state and amount out of sight | fixed same session: rows stack with labels |
| 2026-12-26 | FoodSafety | prototype look 1 | content | P2 | Assign button, inspection details, deadline text, settlement date, Retry sample details | fixed same session |
| 2026-12-26 | FoodSafety | prototype look 1 | content | P2 | Failed and rejected samples appear in no inbox | row 26: Start of inspector and team lead lists samples that need attention |
| 2026-12-26 | FoodSafety | prototype look 2 | content | P2 | Penalty detail drawn with the proposer's name in the top bar | row 20: Approve is hidden for the proposer; the prototype stays as looked at |
| 2026-12-26 | FoodSafety | prototype look 2 | content | P2 | Score and rating not drawn for a Submitted inspection | row 14: shown from Submitted on |
| 2026-12-26 | FoodSafety | prototype look 2 | layout | P3 | Menu button visible on desktop in the prototype | row 3: only below 768 px in the app |
| 2026-12-26 | FoodSafety | prototype look 2 | content | P3 | A-0003 has two titles in the drawings | prototype only: the app uses the demo data |
| 2026-12-26 | FoodSafety | prototype look 2 | content | P3 | No contact view of an existing extension request | row 19 |
| 2026-12-26 | FoodSafety | prototype look 2 | layout | P3 | Long state badge clipped at 390 | row 3: badges wrap |
| 2026-12-26 | FoodSafety | prototype look 2 | content | P3 | Create penalty drawn beside an existing penalty | row 20: hidden while a penalty is not Cancelled |
| 2026-12-26 | FoodSafety | prototype look 2 | content | P3 | Submit with open questions, how a remark is saved, tablet width | row 14: message names what is missing; remark has its own save; looked at 768 and 1024 |
| 2026-12-26 | FoodSafety | prototype look 2 | content | P3 | Hand-in time on the sample, severity in the contact's action list | rows 15 and 21 |
| 2026-12-27 | FoodSafety | specification test | behaviour | P1 | 9 points, 3 serious (see `exp-log/CATCHES.tsv`) | fixed in 6405110 |
| 2026-12-27 | FoodSafety | final look 1 | layout | P2 | Row buttons break mid-word on Checklist_Detail at 900 | fixed in b921ec0 |
| 2026-12-27 | FoodSafety | pre-judge | content | P3 | Hand-in time filled for samples that were not accepted; auditor menu on two lines at 1440 | fixed in b921ec0 |
| 2026-12-27 | FoodSafety | pre-judge | behaviour | P3 | A forbidden address shows a signed-in user the sign-in page without a message | platform behaviour, left open |
| 2026-12-27 | FoodSafety | final look 2 | layout | P3 | Action_Detail: 900: with a long title the button Open inspection still drops to a line of its own between title and number (shots/states/action-with-request-lead-900.png) | open, small |
| 2026-12-27 | FoodSafety | final look 2 | layout | P3 | Action_Detail: 390: the inspection number still breaks over two lines ("I-" / "0004") | open, small |
| 2026-12-27 | FoodSafety | final look 2 | layout | P3 | Audit_Overview: 900: Time (UTC) still breaks over two lines, and so do short texts such as "I-0004, EUR / 810" (one line at 1280 now) | open, small |
| 2026-12-27 | FoodSafety | final look 2 | layout | P3 | Contact_Home: 390: for the business contact Sign out still ends 8px from the screen edge while the content ends at 16px (measured on this page: right edge 381.9 of 390); the other roles line up | open, small |
| 2026-12-27 | FoodSafety | final look 2 | layout | P3 | Dashboard: 900 auditor (new): "EUR 2,437" breaks into "EUR" / "2,437" in its tile: keep the amount on one line | open, small |
| 2026-12-27 | FoodSafety | final look 2 | layout | P3 | Inspection_Detail: all widths: Submit inspection still asks for confirmation first and only then refuses because questions are unanswered | open, small |
| 2026-12-27 | FoodSafety | final look 2 | layout | P3 | Inspection_Detail: all widths: the question and the refusal are still message boxes titled "Confirmation" and "Warning", with lighter button text and right-aligned buttons, unlike the other windows | open, small |
| 2026-12-27 | FoodSafety | final look 2 | layout | P3 | Inspection_Detail: 1280 (new; not tried at 390 and 900): an empty Remark that is entered and left without typing gives no message, while the shots at 900 and 390 do show "Write what you saw. Without a remark this inspection cannot be submitted." Steps: inspector.tomas, I-0008, Q4 Non-compliant, click in Remark, Tab. Show the message every time | open, small |
| 2026-12-27 | FoodSafety | final look 2 | layout | P3 | Inspection_Overview: 900: Planned date and Inspector still break over two lines in every row | open, small |
| 2026-12-27 | FoodSafety | final look 2 | layout | P3 | LabLog_Overview: 900 and 1280: Time (UTC) breaks over two lines at both widths, and "Fetch results" at 900, beside empty Sample and Attempt columns (the headers no longer run together, and "Fetch results" is on one line at 1280) | open, small |
| 2026-12-27 | FoodSafety | final look 2 | layout | P3 | Start: 900: the menu of team lead Celia Marchetti still wraps, with only Conflicts on the second line; the auditor's menu also takes two lines | open, small |
| 2026-12-27 | FoodSafety | final look 2 | layout | P3 | Start: all widths: an unknown address still gives the standard box "Information" on top of the home page | open, small |
| 2026-12-27 | FoodSafety | judge 1 | test | P1 | J-01: T-24 could not open the record kind filter; the filter itself works | test corrected, T-24 PASS on b921ec0 |
| 2026-12-27 | FoodSafety | judge 1 | test | P1 | J-07: T-38, T-34 and T-39 not run in full by the judge, the port was in use | closed: the second judge ran all 40, 40 PASS |
| 2026-12-27 | FoodSafety | judge 1 | architecture | P2 | J-02: `SUB_Daily_Process` commits and reads per record in its loop, `SUB_Lab_Synchronise` reads each sample again | open: each change needs its own audit line and state check, tens of records a day |
| 2026-12-27 | FoodSafety | judge 1 | content | P3 | J-03: skip file for empty demo lists not in the form the count reads | `tests/demo-coverage-skip.tsv` rewritten, 33 lines |
| 2026-12-27 | FoodSafety | judge 1 | layout | P3 | J-04: End conflict cut off at the right edge at 900 | open, small |
| 2026-12-27 | FoodSafety | judge 1 | layout | P3 | J-05: a record number breaks over two lines at 390 | open, small |
| 2026-12-27 | FoodSafety | judge 1 | security | P3 | J-06: the administrator role also has the platform's administrator roles; no menu item leads there | open, small |
