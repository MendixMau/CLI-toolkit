# Buildability check

348 interactive elements on 40 wireframes · 0 unchecked · use cases without a wireframe: none (25 of 25 needed)

Checked against the server skill `mendix-pages`. Deviations that Mendix forces: Combo box instead of a native select; filters are Data grid 2 filters; the sign-in page is a theme file, not a page.

| Wireframe | Element | Count | Verdict | Mendix form |
|---|---|---|---|---|
| Login | login | 3 | DEVIATION | theme/web/login.html; login widgets are refused on React pages (CE0572) |
| Home_Inspector | grid | 2 | BUILDABLE | Data grid 2, row click opens the detail page |
| Home_Inspector | nav | 5 | BUILDABLE | navigation menu item |
| Home_TeamLead | grid | 2 | BUILDABLE | Data grid 2, row click opens the detail page |
| Home_TeamLead | nav | 7 | BUILDABLE | navigation menu item |
| Home_Legal | grid | 1 | BUILDABLE | Data grid 2, row click opens the detail page |
| Home_Legal | nav | 6 | BUILDABLE | navigation menu item |
| Dashboard | button | 1 | BUILDABLE | action-button, microflow or page action |
| Dashboard | combo | 1 | REDESIGNED | Combo box widget; drop-down is refused by the React client (CE0582) |
| Dashboard | nav | 9 | BUILDABLE | navigation menu item |
| Establishment_Overview | button | 1 | BUILDABLE | action-button, microflow or page action |
| Establishment_Overview | enum-filter | 2 | REDESIGNED | Data grid 2 drop-down filter; a native select is not in the React client |
| Establishment_Overview | grid | 2 | BUILDABLE | Data grid 2, row click opens the detail page |
| Establishment_Overview | nav | 7 | BUILDABLE | navigation menu item |
| Establishment_Overview | text-filter | 1 | REDESIGNED | Data grid 2 text filter in the filter bar above the grid |
| Establishment_View | button | 3 | BUILDABLE | action-button, microflow or page action |
| Establishment_View | grid | 1 | BUILDABLE | Data grid 2, row click opens the detail page |
| Establishment_View | nav | 7 | BUILDABLE | navigation menu item |
| Establishment_Edit | button | 2 | BUILDABLE | action-button, microflow or page action |
| Establishment_Edit | combo | 1 | REDESIGNED | Combo box widget; drop-down is refused by the React client (CE0582) |
| Establishment_Edit | radio | 2 | BUILDABLE | radio-buttons |
| Establishment_Edit | text | 2 | BUILDABLE | text-box |
| Inspection_Overview | button | 2 | BUILDABLE | action-button, microflow or page action |
| Inspection_Overview | enum-filter | 2 | REDESIGNED | Data grid 2 drop-down filter; a native select is not in the React client |
| Inspection_Overview | grid | 2 | BUILDABLE | Data grid 2, row click opens the detail page |
| Inspection_Overview | nav | 7 | BUILDABLE | navigation menu item |
| Inspection_Overview | text-filter | 1 | REDESIGNED | Data grid 2 text filter in the filter bar above the grid |
| Inspection_Plan | button | 2 | BUILDABLE | action-button, microflow or page action |
| Inspection_Plan | combo | 2 | REDESIGNED | Combo box widget; drop-down is refused by the React client (CE0582) |
| Inspection_Plan | date | 1 | BUILDABLE | date-picker |
| Inspection_View | answer | 9 | BUILDABLE | action-button in a list view row, dynamic class shows the choice |
| Inspection_View | area | 1 | BUILDABLE | text-area |
| Inspection_View | button | 2 | BUILDABLE | action-button, microflow or page action |
| Inspection_View | grid | 1 | BUILDABLE | Data grid 2, row click opens the detail page |
| Inspection_View | nav | 5 | BUILDABLE | navigation menu item |
| Inspection_Submitted | button | 4 | BUILDABLE | action-button, microflow or page action |
| Inspection_Submitted | grid | 1 | BUILDABLE | Data grid 2, row click opens the detail page |
| Inspection_Submitted | nav | 7 | BUILDABLE | navigation menu item |
| Inspection_Approved | button | 1 | BUILDABLE | action-button, microflow or page action |
| Inspection_Approved | grid | 2 | BUILDABLE | Data grid 2, row click opens the detail page |
| Inspection_Approved | nav | 6 | BUILDABLE | navigation menu item |
| Reason_Dialog | area | 1 | BUILDABLE | text-area |
| Reason_Dialog | button | 2 | BUILDABLE | action-button, microflow or page action |
| Sample_View | button | 4 | BUILDABLE | action-button, microflow or page action |
| Sample_View | nav | 5 | BUILDABLE | navigation menu item |
| Sample_Edit | button | 2 | BUILDABLE | action-button, microflow or page action |
| Sample_Edit | datetime | 1 | BUILDABLE | date-picker, format date-time |
| Sample_Edit | radio | 1 | BUILDABLE | radio-buttons |
| Sample_Edit | text | 1 | BUILDABLE | text-box |
| Conflict_Overview | button | 2 | BUILDABLE | action-button, microflow or page action |
| Conflict_Overview | nav | 5 | BUILDABLE | navigation menu item |
| Conflict_Declare | area | 1 | BUILDABLE | text-area |
| Conflict_Declare | button | 2 | BUILDABLE | action-button, microflow or page action |
| Conflict_Declare | combo | 1 | REDESIGNED | Combo box widget; drop-down is refused by the React client (CE0582) |
| LabLog_Overview | button | 1 | BUILDABLE | action-button, microflow or page action |
| LabLog_Overview | enum-filter | 1 | REDESIGNED | Data grid 2 drop-down filter; a native select is not in the React client |
| LabLog_Overview | nav | 10 | BUILDABLE | navigation menu item |
| LabLog_Overview | text-filter | 1 | REDESIGNED | Data grid 2 text filter in the filter bar above the grid |
| MyEstablishments | button | 1 | BUILDABLE | action-button, microflow or page action |
| MyEstablishments | grid | 1 | BUILDABLE | Data grid 2, row click opens the detail page |
| MyEstablishments | nav | 2 | BUILDABLE | navigation menu item |
| Contact_Inspection | grid | 1 | BUILDABLE | Data grid 2, row click opens the detail page |
| Contact_Inspection | nav | 2 | BUILDABLE | navigation menu item |
| Action_Overview | enum-filter | 1 | REDESIGNED | Data grid 2 drop-down filter; a native select is not in the React client |
| Action_Overview | grid | 1 | BUILDABLE | Data grid 2, row click opens the detail page |
| Action_Overview | nav | 2 | BUILDABLE | navigation menu item |
| Action_View | button | 6 | BUILDABLE | action-button, microflow or page action |
| Action_View | nav | 2 | BUILDABLE | navigation menu item |
| Extension_Request | area | 1 | BUILDABLE | text-area |
| Extension_Request | button | 2 | BUILDABLE | action-button, microflow or page action |
| Extension_Request | date | 1 | BUILDABLE | date-picker |
| Penalty_Overview | enum-filter | 1 | REDESIGNED | Data grid 2 drop-down filter; a native select is not in the React client |
| Penalty_Overview | grid | 1 | BUILDABLE | Data grid 2, row click opens the detail page |
| Penalty_Overview | nav | 6 | BUILDABLE | navigation menu item |
| Penalty_Overview | text-filter | 1 | REDESIGNED | Data grid 2 text filter in the filter bar above the grid |
| Penalty_View | button | 7 | BUILDABLE | action-button, microflow or page action |
| Penalty_View | nav | 6 | BUILDABLE | navigation menu item |
| Penalty_Edit | area | 1 | BUILDABLE | text-area |
| Penalty_Edit | button | 2 | BUILDABLE | action-button, microflow or page action |
| Penalty_Edit | number | 1 | BUILDABLE | text-box on an Integer |
| Penalty_Edit | text | 1 | BUILDABLE | text-box |
| Penalty_Settle | button | 2 | BUILDABLE | action-button, microflow or page action |
| Penalty_Settle | date | 1 | BUILDABLE | date-picker |
| Checklist_Overview | button | 1 | BUILDABLE | action-button, microflow or page action |
| Checklist_Overview | grid | 2 | BUILDABLE | Data grid 2, row click opens the detail page |
| Checklist_Overview | nav | 10 | BUILDABLE | navigation menu item |
| Checklist_View | button | 3 | BUILDABLE | action-button, microflow or page action |
| Checklist_View | grid | 1 | BUILDABLE | Data grid 2, row click opens the detail page |
| Checklist_View | nav | 10 | BUILDABLE | navigation menu item |
| Question_Edit | button | 2 | BUILDABLE | action-button, microflow or page action |
| Question_Edit | number | 1 | BUILDABLE | text-box on an Integer |
| Question_Edit | radio | 1 | BUILDABLE | radio-buttons |
| Question_Edit | text | 2 | BUILDABLE | text-box |
| Home_Administrator | button | 8 | BUILDABLE | action-button, microflow or page action |
| Home_Administrator | nav | 10 | BUILDABLE | navigation menu item |
| Holiday_Overview | button | 2 | BUILDABLE | action-button, microflow or page action |
| Holiday_Overview | nav | 10 | BUILDABLE | navigation menu item |
| Holiday_Edit | button | 2 | BUILDABLE | action-button, microflow or page action |
| Holiday_Edit | date | 1 | BUILDABLE | date-picker |
| Holiday_Edit | text | 1 | BUILDABLE | text-box |
| Settings_Edit | button | 1 | BUILDABLE | action-button, microflow or page action |
| Settings_Edit | check | 1 | BUILDABLE | check-box |
| Settings_Edit | nav | 10 | BUILDABLE | navigation menu item |
| Settings_Edit | number | 4 | BUILDABLE | text-box on an Integer |
| Settings_Edit | text | 1 | BUILDABLE | text-box |
| DailyProcessing | button | 1 | BUILDABLE | action-button, microflow or page action |
| DailyProcessing | date | 1 | BUILDABLE | date-picker |
| DailyProcessing | nav | 10 | BUILDABLE | navigation menu item |
| ContactLink_Overview | button | 2 | BUILDABLE | action-button, microflow or page action |
| ContactLink_Overview | nav | 10 | BUILDABLE | navigation menu item |
| ContactLink_Edit | button | 2 | BUILDABLE | action-button, microflow or page action |
| ContactLink_Edit | combo | 2 | REDESIGNED | Combo box widget; drop-down is refused by the React client (CE0582) |
| Audit_Overview | enum-filter | 1 | REDESIGNED | Data grid 2 drop-down filter; a native select is not in the React client |
| Audit_Overview | nav | 9 | BUILDABLE | navigation menu item |
| Audit_Overview | text-filter | 2 | REDESIGNED | Data grid 2 text filter in the filter bar above the grid |
| Export_Form | button | 2 | BUILDABLE | action-button, microflow or page action |
| Export_Form | date | 2 | BUILDABLE | date-picker |
