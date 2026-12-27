# Verdicts — FoodSafety

Reviewer: review-agent — did not build FoodSafety

Commit b9f6ed4. All 82 tiles, 34 state shots and 2 sign-in shots opened, plus a look in a running copy of the same commit.
Known and not counted: first tap on the phone menu button does nothing; buttons in the next-step bar of a penalty are not full width on a phone.
UNMEASURED: accessibility (keyboard, contrast, screen reader), and every width other than 390, 900, 1280 and, for four pages, 1440.

## FoodSafety.Action_Detail
WIREFRAME-MATCH: FoodSafety.Action_Detail = match
- P3 900: with a long title the button Open inspection drops to a line of its own between title and number (shots/states/action-with-request-lead-900.png): it should stay beside the title
- P3 390: the inspection number breaks over two lines ("I-" / "0004"): keep a record number whole
Seen with a reported action and with a pending request (shots/states/action-with-request-lead-*.png).

## FoodSafety.Action_Overview
WIREFRAME-MATCH: FoodSafety.Action_Overview = match
No findings.

## FoodSafety.Action_Report
WIREFRAME-MATCH: FoodSafety.Action_Report = match
No findings.

## FoodSafety.Admin_Home
WIREFRAME-MATCH: FoodSafety.Admin_Home = match
No findings.

## FoodSafety.Audit_Overview
WIREFRAME-MATCH: FoodSafety.Audit_Overview = match
- P3 1280 and 900: Time (UTC) breaks over two lines at 1280 and three at 900 while Old state and Number are mostly empty: give Time enough width for one line

## FoodSafety.Checklist_Detail
WIREFRAME-MATCH: FoodSafety.Checklist_Detail = match
- P2 900: the row buttons break in the middle of the word ("Chang / e", "Remov / e"): the button column must be wide enough for whole words, or the buttons side by side
- P3 1280: Change and Remove stand above each other, so each question row is about 120px high and nine questions do not fit on the screen: put them side by side
- flag brokenWords: true, the P2 above
- flag narrowText: true, the P2 above

## FoodSafety.Checklist_Overview
WIREFRAME-MATCH: FoodSafety.Checklist_Overview = match
No findings.

## FoodSafety.Conflict_New
WIREFRAME-MATCH: FoodSafety.Conflict_New = match
No findings.

## FoodSafety.Conflict_Overview
WIREFRAME-MATCH: FoodSafety.Conflict_Overview = match
No findings.

## FoodSafety.ContactLink_New
WIREFRAME-MATCH: FoodSafety.ContactLink_New = match
No findings.

## FoodSafety.ContactLink_Overview
WIREFRAME-MATCH: FoodSafety.ContactLink_Overview = match
- P3 390: Remove stands neither left nor right, about 70px from the right edge: right-align it as in the wireframe. Same on Holiday_Overview (Remove) and Conflict_Overview for the administrator (End conflict)

## FoodSafety.Contact_Home
WIREFRAME-MATCH: FoodSafety.Contact_Home = match
- P3 390: Sign out ends 8px from the screen edge, the page content 16px: same side margin (every contact page)
- flag colMisalign: false — the count adds up the headers of all nine tables on the page; headers and cells of each table line up
Also seen for contact.quinn without any establishment and with a Late penalty, in the running copy.

## FoodSafety.Contact_Inspection
WIREFRAME-MATCH: FoodSafety.Contact_Inspection = match
No findings.

## FoodSafety.Daily_Run
WIREFRAME-MATCH: FoodSafety.Daily_Run = match
The result block was seen after a run in the running copy: all four numbers and the date, nothing cut off.
No findings.

## FoodSafety.Dashboard
WIREFRAME-MATCH: FoodSafety.Dashboard = match
- P3 900: the fifth figure stands alone on a second row: spread the five tiles evenly
- P3 390: the two count tables are squeezed side by side and their titles wrap: stack them as in the wireframe

## FoodSafety.Establishment_Detail
WIREFRAME-MATCH: FoodSafety.Establishment_Detail = match
- P3 all widths: Current rating in Data is a plain "D": use the rating badge as everywhere else

## FoodSafety.Establishment_Edit
WIREFRAME-MATCH: FoodSafety.Establishment_Edit = match
No findings.

## FoodSafety.Establishment_Overview
WIREFRAME-MATCH: FoodSafety.Establishment_Overview = match
No findings.

## FoodSafety.Export_Csv
WIREFRAME-MATCH: FoodSafety.Export_Csv = match
No findings.

## FoodSafety.Extension_New
WIREFRAME-MATCH: FoodSafety.Extension_New = match
No findings.

## FoodSafety.Holiday_New
WIREFRAME-MATCH: FoodSafety.Holiday_New = match
No findings.

## FoodSafety.Holiday_Overview
WIREFRAME-MATCH: FoodSafety.Holiday_Overview = match
No findings.

## FoodSafety.Inspection_Detail
WIREFRAME-MATCH: FoodSafety.Inspection_Detail = match
- P3 all widths: Submit inspection first asks for confirmation and only then refuses because questions are unanswered or a remark is missing: check first, ask after
- P3 all widths: the question and the refusal are plain message boxes titled "Confirmation" and "Warning", with lighter button text and right-aligned buttons, unlike the other windows: name the action in the title and use the same buttons (same for other refusals shown this way)
- P3 390: for a long question the code (Q3) stands alone on the line above its text: keep code and text together
- P3 1440 lead: a planned inspection whose date has passed still says "Waiting for Ravi Castellan to start on 25 Dec 2026" on 27 Dec: say that the date has passed
- P3 390 lead: the Penalty list shows Amount 2,437 for a Late penalty of which 2,681 is due: show the amount due
The shots inspection-remark-empty-*.png do NOT show an empty remark: all three hold "No soap at the sink", and at 390 the file is identical to the saved one. The empty remark, a second Non-compliant answer and the refusal "Question Q4 is Non-compliant and has no remark yet." were therefore looked at in the running copy at 900.
The phone labels of the Penalty card are right (running copy, 390).

## FoodSafety.Inspection_Overview
WIREFRAME-MATCH: FoodSafety.Inspection_Overview = match
- P3 900: Planned date and Inspector break over two lines in every row: give them more width than Type and Rating

## FoodSafety.Inspection_Plan
WIREFRAME-MATCH: FoodSafety.Inspection_Plan = match
No findings.

## FoodSafety.LabLog_Overview
WIREFRAME-MATCH: FoodSafety.LabLog_Overview = match
- P3 900 and 1280: at 900 the sample number breaks ("S-" / "0003") and the headers Attempt and Outcome run together; at 1280 "Fetch results" breaks over two lines beside empty space: redistribute the column widths
- flag narrowText: true, the P3 above

## FoodSafety.Penalty_Detail
WIREFRAME-MATCH: FoodSafety.Penalty_Detail = match
Seen in Draft, Proposed and Approved. The narrow buttons in the next-step bar at 390 are known and not counted.
No findings.

## FoodSafety.Penalty_Edit
WIREFRAME-MATCH: FoodSafety.Penalty_Edit = match
No findings.

## FoodSafety.Penalty_Overview
WIREFRAME-MATCH: FoodSafety.Penalty_Overview = match
No findings.

## FoodSafety.Penalty_Settle
WIREFRAME-MATCH: FoodSafety.Penalty_Settle = match
No findings.

## FoodSafety.Question_Edit
WIREFRAME-MATCH: FoodSafety.Question_Edit = match
No findings.

## FoodSafety.Reason_Edit
WIREFRAME-MATCH: FoodSafety.Reason_Edit = match
No findings.

## FoodSafety.Sample_Detail
WIREFRAME-MATCH: FoodSafety.Sample_Detail = match
Seen in Sent (tiles) and Completed with its Result card (running copy). New, Retry, Failed and Rejected were not seen.
No findings.

## FoodSafety.Sample_Edit
WIREFRAME-MATCH: FoodSafety.Sample_Edit = match
No findings.

## FoodSafety.Settings_Edit
WIREFRAME-MATCH: FoodSafety.Settings_Edit = match
Also tried at 390 x 667 in the running copy: the window scrolls and Save and Cancel are reachable.
No findings.

## FoodSafety.Settings_View
WIREFRAME-MATCH: FoodSafety.Settings_View = no wireframe
Reached by the auditor from Administration, Open current settings.
No findings.

## FoodSafety.Start
WIREFRAME-MATCH: FoodSafety.Start = match
- P3 900: the menu of a team lead with a longer name (Celia Marchetti) wraps, with only Conflicts on the second line; the auditor's menu also takes two lines
- P3 all widths: an unknown address gives the standard Mendix box "Information" on top of the home page: use a message in the style of the app

## FoodSafety.Sync_Result
WIREFRAME-MATCH: FoodSafety.Sync_Result = match
No findings.

## theme.login
WIREFRAME-MATCH: theme.login = no wireframe
In the design system at both widths, labels present, one clear button, nothing cut off. No findings.
PROOF-OF-LOOK: theme.login@1280 = shots/login/theme.login-1280.png
PROOF-OF-LOOK: theme.login@390 = shots/login/theme.login-390.png

Open totals P1: 0 · P2: 1 · P3: 18
