FoodSafety · 13 of 13 rows ticked or NOT DONE with a reason · pages 38 of 38

Written by review-agent (did not build FoodSafety) from the look FoodSafety-20261227-000425 (commit b9f6ed4). `shots/` and `tiles/` are in `design/ui-reviews/fast-look/FoodSafety-20261227-000425/`. "Running copy" means looked at in the browser on the same commit, without a shot in the run folder.

1 TICKED — name, role and Sign out are in the top bar at 390, 900 and 1280 for all six roles, e.g. shots/legal/FoodSafety/Start-390.png, shots/admin/FoodSafety/Conflict_Overview-1280.png
2 TICKED — every empty list that was seen has its own sentence: shots/lead/FoodSafety/Start-1280.png, shots/inspectorSouth/FoodSafety/Sample_Detail-1280.png, shots/contactPetra/FoodSafety/Contact_Home-390.png; no empty list without a sentence was found. Which ones were not seen: row 11
3 TICKED — shots/lead/FoodSafety/Start-1280.png (I-0005, A-0003), shots/inspectorSouth/FoodSafety/Start-1280.png (I-0008), shots/legal/FoodSafety/Start-1280.png (P-0002), shots/contactPetra/FoodSafety/Contact_Home-390.png (three establishments)
4 NOT DONE — errors in windows are in the page, at the field (shots/states/window-with-field-error-390.png), but the refusal of Submit is a Mendix message box titled "Warning" (shots/states/submit-refused-1280.png), and an unknown address gives the standard "Information" box (running copy). The texts are plain English
5 TICKED — right on first landing (Start, Dashboard, Admin_Home, Contact_Home), by address on the lists of establishments, inspections, actions, penalties, laboratory log and audit trail (running copy), and for a contact on an action (shots/contactPetra/FoodSafety/Action_Report-1280.png)
6 NOT DONE — not seen: no demo list is longer than one page, so no pager or count was on any screen
7 NOT DONE — all 38 pages were seen at 1280 and 390 and the opened phone menu once (shots/states/menu-open-390.png), but the first tap on the menu button did nothing on this commit (known, being fixed); not every role was taken to each of its pages at 390
8 NOT DONE — not proven: I did not run the journeys, and found no recorded run of the full set on a used database
9 TICKED — no demo-user switcher or debug control on any tile or shot, sign-in page included (shots/login/theme.login-1280.png)
10 NOT DONE — not run: contact.quinn, who has no data, was only seen on the first page (running copy); no flow was run end to end by a user who starts with nothing
11 NOT DONE — seen: the empty sentences on Start (inspector, lead), Contact_Home (actions, penalties, and no establishment at all), Conflict_Overview (own), Sample_Detail (log), Action_Detail (request), Inspection_Detail (samples, checklist before the start), and "nothing matches" for establishments, inspections, actions and penalties; not seen: audit trail, laboratory log, holidays, contact links, checklist questions, legal officer's Start
12 NOT DONE — the database of this look holds a leftover of the capture, draft penalty P-0004 (shots/legal/FoodSafety/Start-1280.png, shots/auditor/FoodSafety/Audit_Overview-1280.png). A fresh start without leftovers was not looked at
13 TICKED — regions counted against the 37 wireframes below: none is missing; the parts missing in the first look (Remark field, District, User name, Requested deadline) are there

Regions per page. A region is a card, list, filter bar, KPI row, next-step bar or form the wireframe draws, its state variants included.

| Page | Present | Remark |
|---|---|---|
| Action_Detail | 3 of 3 | next step, Data, extension request (with data: shots/states/action-with-request-lead-1280.png) |
| Action_Overview | 2 of 2 | filters, list |
| Action_Report | 1 of 1 | form |
| Admin_Home | 1 of 1 | all 6 tasks, plus laboratory log and audit trail |
| Audit_Overview | 2 of 2 | filters, list with 8 columns |
| Checklist_Detail | 1 of 1 | Questions; Activate not offered to the last editor, as it should be |
| Checklist_Overview | 1 of 1 | list with 6 columns |
| Conflict_New | 1 of 1 | form, 2 fields |
| Conflict_Overview | 1 of 1 | list; User only for the administrator |
| ContactLink_New | 1 of 1 | form, 2 fields |
| ContactLink_Overview | 1 of 1 | list |
| Contact_Home | 4 of 4 | establishment, Open actions, Results, Penalties |
| Contact_Inspection | 3 of 3 | Result, What was not in order, Corrective actions |
| Daily_Run | 2 of 2 | form; result block seen in the running copy |
| Dashboard | 4 of 4 | district filter (auditor), 5 KPI tiles, two tables |
| Establishment_Detail | 3 of 3 | Data, Contacts with User name, Inspections |
| Establishment_Edit | 1 of 1 | form, 5 fields |
| Establishment_Overview | 2 of 2 | filters, list with 6 columns |
| Export_Csv | 1 of 1 | form, 2 fields |
| Extension_New | 1 of 1 | form, 2 fields |
| Holiday_New | 1 of 1 | form, 2 fields |
| Holiday_Overview | 1 of 1 | list |
| Inspection_Detail | 7 of 7 | next step, Checklist with Remark field, Details with District, Samples, Score and rating; Corrective actions and Penalty seen in the running copy |
| Inspection_Overview | 2 of 2 | filters, list with 8 columns |
| Inspection_Plan | 1 of 1 | form, 3 fields |
| LabLog_Overview | 1 of 1 | list with 7 columns, plus filters |
| Penalty_Detail | 3 of 3 | next step, calculation, people and dates (spread over three cards) |
| Penalty_Edit | 1 of 1 | form, 3 fields, at all widths |
| Penalty_Overview | 2 of 2 | filters, list |
| Penalty_Settle | 1 of 1 | form, 1 field |
| Question_Edit | 1 of 1 | form, 4 fields |
| Reason_Edit | 1 of 1 | form, 1 field |
| Sample_Detail | 4 of 4 | next step, Data, Laboratory log; Result seen in the running copy |
| Sample_Edit | 1 of 1 | form, 3 fields |
| Settings_Edit | 1 of 1 | form, 6 fields |
| Settings_View | no wireframe | Laboratory, Penalties; read only, for the auditor |
| Start | 9 of 9 | lead 4 with Requested deadline, inspector 3, legal 2 |
| Sync_Result | 1 of 1 | all numbers and Close at all widths |
