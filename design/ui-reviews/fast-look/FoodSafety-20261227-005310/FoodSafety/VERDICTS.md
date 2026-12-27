# Verdicts — FoodSafety

Reviewer: review-agent — did not build FoodSafety

Commit b921ec0, second look. All 82 tiles, 34 state shots and 2 sign-in shots opened, plus a look in a running copy of the same commit.
The P2 of the first look (Checklist_Detail, row buttons broken in the middle of the word at 900) is gone.
UNMEASURED: accessibility (keyboard, contrast, screen reader), and every width other than 390, 900 and 1280.

## FoodSafety.Action_Detail
WIREFRAME-MATCH: FoodSafety.Action_Detail = match
PROOF-OF-LOOK: FoodSafety.Action_Detail = shots/lead/FoodSafety/Action_Detail-1280.png — A-0004 "Work surfaces are clean", Reported, says "Surfaces replaced" under What was done, with Verify and Reject in the next-step bar.
- P3 900: with a long title the button Open inspection still drops to a line of its own between title and number (shots/states/action-with-request-lead-900.png)
- P3 390: the inspection number still breaks over two lines ("I-" / "0004")

## FoodSafety.Action_Overview
WIREFRAME-MATCH: FoodSafety.Action_Overview = match
PROOF-OF-LOOK: FoodSafety.Action_Overview = shots/lead/FoodSafety/Action_Overview-1280.png — five actions A-0001 to A-0005 are listed, and A-0001 is Verified.
No findings.

## FoodSafety.Action_Report
WIREFRAME-MATCH: FoodSafety.Action_Report = match
PROOF-OF-LOOK: FoodSafety.Action_Report = shots/contactPetra/FoodSafety/Action_Report-1280.png — the window for A-0005 has the hint "An inspector or team lead checks it after this".
No findings.

## FoodSafety.Admin_Home
WIREFRAME-MATCH: FoodSafety.Admin_Home = match
PROOF-OF-LOOK: FoodSafety.Admin_Home = shots/admin/FoodSafety/Admin_Home-1280.png — eight cards, the first one Run daily processing.
No findings.

## FoodSafety.Audit_Overview
WIREFRAME-MATCH: FoodSafety.Audit_Overview = match
PROOF-OF-LOOK: FoodSafety.Audit_Overview = shots/auditor/FoodSafety/Audit_Overview-1280.png — the row of legal.fenna reads Penalty P-0004 Created, Draft, "I-0004, EUR 810", 27 Dec 2026 00:53.
- P3 900: Time (UTC) still breaks over two lines, and so do short texts such as "I-0004, EUR / 810" (one line at 1280 now)

## FoodSafety.Checklist_Detail
WIREFRAME-MATCH: FoodSafety.Checklist_Detail = match
PROOF-OF-LOOK: FoodSafety.Checklist_Detail = shots/admin/FoodSafety/Checklist_Detail-1280.png — version 3 is a Draft with nine questions, and Change and Remove stand side by side as whole words.
No findings.

## FoodSafety.Checklist_Overview
WIREFRAME-MATCH: FoodSafety.Checklist_Overview = match
PROOF-OF-LOOK: FoodSafety.Checklist_Overview = shots/admin/FoodSafety/Checklist_Overview-1280.png — version 3 Draft, 2 Active and 1 Retired, without a Start a draft button.
No findings.

## FoodSafety.Conflict_New
WIREFRAME-MATCH: FoodSafety.Conflict_New = match
PROOF-OF-LOOK: FoodSafety.Conflict_New = shots/lead/FoodSafety/Conflict_New-1280.png — the window warns "Only an administrator can end a conflict".
No findings.

## FoodSafety.Conflict_Overview
WIREFRAME-MATCH: FoodSafety.Conflict_Overview = match
PROOF-OF-LOOK: FoodSafety.Conflict_Overview = shots/admin/FoodSafety/Conflict_Overview-1280.png — Hugo Lanthier, Elke Brandvold and Bjorn Selwyn each have a row with End conflict.
No findings.

## FoodSafety.ContactLink_New
WIREFRAME-MATCH: FoodSafety.ContactLink_New = match
PROOF-OF-LOOK: FoodSafety.ContactLink_New = shots/admin/FoodSafety/ContactLink_New-1280.png — two empty choices, Contact and Establishment.
No findings.

## FoodSafety.ContactLink_Overview
WIREFRAME-MATCH: FoodSafety.ContactLink_Overview = match
PROOF-OF-LOOK: FoodSafety.ContactLink_Overview = shots/admin/FoodSafety/ContactLink_Overview-1280.png — five links, two for Oliver Strand and three for Petra Yilmaz, each with Remove.
No findings.

## FoodSafety.Contact_Home
WIREFRAME-MATCH: FoodSafety.Contact_Home = match
PROOF-OF-LOOK: FoodSafety.Contact_Home = shots/contactPetra/FoodSafety/Contact_Home-1280.png — Harbour Fish Market has rating D and four open actions, and Mill Lane Bakery says "No open action.".
- P3 390: for the business contact Sign out still ends 8px from the screen edge while the content ends at 16px (measured on this page: right edge 381.9 of 390); the other roles line up
- flag colMisalign: false — the count adds up the headers of all nine tables on the page; headers and cells of each table line up

## FoodSafety.Contact_Inspection
WIREFRAME-MATCH: FoodSafety.Contact_Inspection = match
PROOF-OF-LOOK: FoodSafety.Contact_Inspection = shots/contactPetra/FoodSafety/Contact_Inspection-1280.png — I-0004 has 45.8 and D, with four points that say "Seen during the visit".
No findings.

## FoodSafety.Daily_Run
WIREFRAME-MATCH: FoodSafety.Daily_Run = match
PROOF-OF-LOOK: FoodSafety.Daily_Run = shots/admin/FoodSafety/Daily_Run-1280.png — the date is 27 Dec 2026 with the hint "Today, or up to 60 days ahead"; a run in the copy gave 1 for each of the four counts.
No findings.

## FoodSafety.Dashboard
WIREFRAME-MATCH: FoodSafety.Dashboard = match
PROOF-OF-LOOK: FoodSafety.Dashboard = shots/auditor/FoodSafety/Dashboard-1280.png — the auditor has five tiles in one row, among them 6 overdue, 55.8 and EUR 2,437.
- P3 900 auditor (new): "EUR 2,437" breaks into "EUR" / "2,437" in its tile: keep the amount on one line

## FoodSafety.Establishment_Detail
WIREFRAME-MATCH: FoodSafety.Establishment_Detail = match
PROOF-OF-LOOK: FoodSafety.Establishment_Detail = shots/lead/FoodSafety/Establishment_Detail-1280.png — E-002 lists contact.petra and the inspections I-0005, I-0004 and I-0001, with the rating badge beside the title.
No findings.

## FoodSafety.Establishment_Edit
WIREFRAME-MATCH: FoodSafety.Establishment_Edit = match
PROOF-OF-LOOK: FoodSafety.Establishment_Edit = shots/lead/FoodSafety/Establishment_Edit-1280.png — the window Add establishment has five fields.
No findings.

## FoodSafety.Establishment_Overview
WIREFRAME-MATCH: FoodSafety.Establishment_Overview = match
PROOF-OF-LOOK: FoodSafety.Establishment_Overview = shots/auditor/FoodSafety/Establishment_Overview-1280.png — the auditor has seven establishments, the team lead of North four.
No findings.

## FoodSafety.Export_Csv
WIREFRAME-MATCH: FoodSafety.Export_Csv = match
PROOF-OF-LOOK: FoodSafety.Export_Csv = shots/auditor/FoodSafety/Export_Csv-1280.png — two date fields with the hint "Leave a date empty for no limit".
No findings.

## FoodSafety.Extension_New
WIREFRAME-MATCH: FoodSafety.Extension_New = match
PROOF-OF-LOOK: FoodSafety.Extension_New = shots/contactPetra/FoodSafety/Extension_New-1280.png — the hint allows a working day up to 15 Jan 2027.
No findings.

## FoodSafety.Holiday_New
WIREFRAME-MATCH: FoodSafety.Holiday_New = match
PROOF-OF-LOOK: FoodSafety.Holiday_New = shots/admin/FoodSafety/Holiday_New-1280.png — the empty Date field shows "d mmm yyyy" above an empty Name field.
No findings.

## FoodSafety.Holiday_Overview
WIREFRAME-MATCH: FoodSafety.Holiday_Overview = match
PROOF-OF-LOOK: FoodSafety.Holiday_Overview = shots/admin/FoodSafety/Holiday_Overview-1280.png — Harrowmere Day is there twice, 15 Jul 2026 and 15 Jul 2027.
No findings.

## FoodSafety.Inspection_Detail
WIREFRAME-MATCH: FoodSafety.Inspection_Detail = match
PROOF-OF-LOOK: FoodSafety.Inspection_Detail = shots/inspectorSouth/FoodSafety/Inspection_Detail-1280.png — I-0008 Grand Regent Hotel says "8 questions have no answer yet." and has sample S-0002 Smoked salmon, Sent.
- P3 all widths: Submit inspection still asks for confirmation first and only then refuses because questions are unanswered
- P3 all widths: the question and the refusal are still message boxes titled "Confirmation" and "Warning", with lighter button text and right-aligned buttons, unlike the other windows
- P3 1280 (new; not tried at 390 and 900): an empty Remark that is entered and left without typing gives no message, while the shots at 900 and 390 do show "Write what you saw. Without a remark this inspection cannot be submitted." Steps: inspector.tomas, I-0008, Q4 Non-compliant, click in Remark, Tab. Show the message every time
Running copy: a planned inspection past its date now says so, and the Penalty card of I-0010 shows Late with 2,681 due after a daily run.

## FoodSafety.Inspection_Overview
WIREFRAME-MATCH: FoodSafety.Inspection_Overview = match
PROOF-OF-LOOK: FoodSafety.Inspection_Overview = shots/auditor/FoodSafety/Inspection_Overview-1280.png — the auditor has ten rows, from I-0010 with 39.8 and D to I-0001 with 73.3 and C.
- P3 900: Planned date and Inspector still break over two lines in every row

## FoodSafety.Inspection_Plan
WIREFRAME-MATCH: FoodSafety.Inspection_Plan = match
PROOF-OF-LOOK: FoodSafety.Inspection_Plan = shots/lead/FoodSafety/Inspection_Plan-1280.png — Planned date is filled with 28 Dec 2026, and under Inspector stands "Leave empty to choose an inspector later.".
No findings.

## FoodSafety.LabLog_Overview
WIREFRAME-MATCH: FoodSafety.LabLog_Overview = match
PROOF-OF-LOOK: FoodSafety.LabLog_Overview = shots/admin/FoodSafety/LabLog_Overview-1280.png — three rows Fetch results, Accepted, 200, "Results after sequence 0".
- P3 900 and 1280: Time (UTC) breaks over two lines at both widths, and "Fetch results" at 900, beside empty Sample and Attempt columns (the headers no longer run together, and "Fetch results" is on one line at 1280)
No row here has a sample number, so whether "S-0003" still breaks at 900 was not seen.

## FoodSafety.Penalty_Detail
WIREFRAME-MATCH: FoodSafety.Penalty_Detail = match
PROOF-OF-LOOK: FoodSafety.Penalty_Detail = shots/legal/FoodSafety/Penalty_Detail-1280.png — P-0003 of Grand Regent Hotel is 2,437, from base 950 and size factor 2.25, with Settle in the next-step bar.
No findings.

## FoodSafety.Penalty_Edit
WIREFRAME-MATCH: FoodSafety.Penalty_Edit = match
PROOF-OF-LOOK: FoodSafety.Penalty_Edit = shots/legal/FoodSafety/Penalty_Edit-1280.png — the window for P-0004 Harbour Fish Market has adjustment 0 and "Mandatory when the adjustment is not 0".
No findings.

## FoodSafety.Penalty_Overview
WIREFRAME-MATCH: FoodSafety.Penalty_Overview = match
PROOF-OF-LOOK: FoodSafety.Penalty_Overview = shots/legal/FoodSafety/Penalty_Overview-1280.png — P-0004 Draft 810, P-0003 Approved 2,437, P-0002 Proposed 203, P-0001 Settled 600.
No findings.

## FoodSafety.Penalty_Settle
WIREFRAME-MATCH: FoodSafety.Penalty_Settle = match
PROOF-OF-LOOK: FoodSafety.Penalty_Settle = shots/legal/FoodSafety/Penalty_Settle-1280.png — the window says "P-0003 Grand Regent Hotel, EUR 2,437" with Settled on 27 Dec 2026.
No findings.

## FoodSafety.Question_Edit
WIREFRAME-MATCH: FoodSafety.Question_Edit = match
PROOF-OF-LOOK: FoodSafety.Question_Edit = shots/admin/FoodSafety/Question_Edit-1280.png — under Code stands "Unique in this version, for example Q10", under Points "A whole number from 1 to 25".
No findings.

## FoodSafety.Reason_Edit
WIREFRAME-MATCH: FoodSafety.Reason_Edit = match
PROOF-OF-LOOK: FoodSafety.Reason_Edit = shots/lead/FoodSafety/Reason_Edit-1280.png — titled Reject this report, it says "A-0004 Work surfaces are clean. The contact has to report it again.".
No findings.

## FoodSafety.Sample_Detail
WIREFRAME-MATCH: FoodSafety.Sample_Detail = match
PROOF-OF-LOOK: FoodSafety.Sample_Detail = shots/inspectorSouth/FoodSafety/Sample_Detail-1280.png — Smoked salmon S-0002 has LAB-00001, 1 of 4 attempts, and "No laboratory call is logged for this sample.".
Only the state Sent was seen in this round.
No findings.

## FoodSafety.Sample_Edit
WIREFRAME-MATCH: FoodSafety.Sample_Edit = match
PROOF-OF-LOOK: FoodSafety.Sample_Edit = shots/inspectorSouth/FoodSafety/Sample_Edit-1280.png — "New sample for I-0008 Grand Regent Hotel", Taken at filled with 27 Dec 2026 00:53.
No findings.

## FoodSafety.Settings_Edit
WIREFRAME-MATCH: FoodSafety.Settings_Edit = match
PROOF-OF-LOOK: FoodSafety.Settings_Edit = shots/admin/FoodSafety/Settings_Edit-1280.png — rates 400, 150 and 45, second approval from 1000, and an empty box "Synchronise with the laboratory every 10 minutes".
No findings.

## FoodSafety.Settings_View
WIREFRAME-MATCH: FoodSafety.Settings_View = no wireframe
PROOF-OF-LOOK: FoodSafety.Settings_View = shots/auditor/FoodSafety/Settings_View-1280.png — "Only an administrator can change these", synchronising is Off and second approval from 1,000.
Reached by the auditor from Administration.
No findings.

## FoodSafety.Start
WIREFRAME-MATCH: FoodSafety.Start = match
PROOF-OF-LOOK: FoodSafety.Start = shots/lead/FoodSafety/Start-1280.png — the team lead has I-0005 without an inspector and a request for A-0003 until 31 Dec 2026.
- P3 900: the menu of team lead Celia Marchetti still wraps, with only Conflicts on the second line; the auditor's menu also takes two lines
- P3 all widths: an unknown address still gives the standard box "Information" on top of the home page

## FoodSafety.Sync_Result
WIREFRAME-MATCH: FoodSafety.Sync_Result = match
PROOF-OF-LOOK: FoodSafety.Sync_Result = shots/admin/FoodSafety/Sync_Result-1280.png — two blocks, Samples tried again and Results, seven zeros and a Close button.
No findings.

## theme.login
WIREFRAME-MATCH: theme.login = no wireframe
PROOF-OF-LOOK: theme.login@1280 = shots/login/theme.login-1280.png — a 400px card in the middle with "Harrowmere Food Safety Service" under SafePlate, and the focus ring on User name.
PROOF-OF-LOOK: theme.login@390 = shots/login/theme.login-390.png — the card fills the phone width with a margin on both sides, and Sign in is as wide as the two fields.
No findings.

Open totals P1: 0 · P2: 0 · P3: 12
