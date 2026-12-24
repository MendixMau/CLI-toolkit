# Buildability check

59 of 59 elements checked against the server skill `mendix-pages` · 0 unchecked · 4 deviations · use cases with a wireframe: 10 of 10

| Wireframe | Element | Mendix widget | Verdict |
|---|---|---|---|
| Category_Form | name | text box | BUILDABLE |
| Category_Form | retention | text box | BUILDABLE |
| Category_Form | base fee | text box | BUILDABLE |
| Category_Form | valuable | check box | BUILDABLE |
| Category_Form | active | check box | BUILDABLE |
| Category_Form | save | action button | BUILDABLE |
| Category_Overview | grid | Data grid 2 | BUILDABLE |
| Category_Overview | toggle | action button | BUILDABLE |
| Disposal_Overview | grid | Data grid 2 | BUILDABLE |
| Home | tiles | clickable container per count | DEVIATION; a clickable container, not a real link, because a tile opens its list through a microflow |
| Home | register | action button | BUILDABLE |
| Item_CancelReservation | confirm | action button | BUILDABLE |
| Item_Detail | hero | containers, dynamic text, badge class | BUILDABLE |
| Item_Detail | next | text and buttons | BUILDABLE; one text widget and one button per action with visibility on DS_ItemView booleans |
| Item_Detail | details | dynamic text | BUILDABLE |
| Item_Detail | report link | action button as link | DEVIATION; plain text plus an "Open report" button shown only when the user may see the report |
| Item_Detail | history | list view | BUILDABLE |
| Item_Detail | handover | list view | BUILDABLE |
| Item_Dispose | outcome | radio buttons | DEVIATION; two radio sets (with and without Destroyed), one visible, because an enumeration widget cannot drop one value |
| Item_Dispose | dispose | action button | BUILDABLE |
| Item_Form | title | text box | BUILDABLE |
| Item_Form | category | combo box, active only (plus the current one) | BUILDABLE |
| Item_Form | found date | date picker | BUILDABLE |
| Item_Form | found place | text box | BUILDABLE |
| Item_Form | desk | combo box | BUILDABLE; shown to supervisors on a new item only |
| Item_Form | description | text area | BUILDABLE |
| Item_Form | save | action button | BUILDABLE |
| Item_HandOver | fee | dynamic text, read only | BUILDABLE |
| Item_HandOver | receiver | text box | BUILDABLE |
| Item_HandOver | document | radio buttons | BUILDABLE |
| Item_HandOver | waive | check box | BUILDABLE |
| Item_HandOver | reason | text box | BUILDABLE |
| Item_HandOver | confirm | action button | BUILDABLE |
| Item_Overview | search | text box, applies while typing | BUILDABLE |
| Item_Overview | state | combo box | BUILDABLE |
| Item_Overview | category | combo box, inactive ones too | BUILDABLE |
| Item_Overview | desk | combo box | BUILDABLE |
| Item_Overview | clear | action button | BUILDABLE |
| Item_Overview | grid | Data grid 2 | BUILDABLE; the whole row opens the item |
| Item_Receive | confirm | action button | BUILDABLE |
| Item_Reserve | reports | list view | BUILDABLE |
| Item_Send | desk | combo box, not the own desk | BUILDABLE |
| Item_Send | send | action button | BUILDABLE |
| Login | sign-in | theme/web/login.html | DEVIATION; theme/web/login.html, because login widgets are refused on React client pages (CE0572) |
| Report_Detail | edit | action button | BUILDABLE |
| Report_Detail | withdraw | action button | BUILDABLE |
| Report_Detail | facts | dynamic text | BUILDABLE |
| Report_Detail | found item | list view over association | BUILDABLE |
| Report_Form | passenger | text box | BUILDABLE |
| Report_Form | contact | text box | BUILDABLE |
| Report_Form | category | combo box, active only (plus the current one) | BUILDABLE |
| Report_Form | lost date | date picker | BUILDABLE |
| Report_Form | description | text area | BUILDABLE |
| Report_Form | save | action button | BUILDABLE |
| Report_Overview | search | text box | BUILDABLE |
| Report_Overview | state | combo box | BUILDABLE |
| Report_Overview | clear | action button | BUILDABLE |
| Report_Overview | grid | Data grid 2 | BUILDABLE |
| Report_Withdraw | withdraw | action button | BUILDABLE |

Every other link and button in the wireframes is a page or microflow action on a standard action button: BUILDABLE.
Labels sit above the inputs. Dialogs use the Atlas pop-up layout. The wireframes draw every state of a page below each other; the app shows one at a time.
