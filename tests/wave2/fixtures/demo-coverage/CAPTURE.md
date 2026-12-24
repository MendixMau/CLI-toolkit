# fixtures/demo-coverage — captured, not hand-written

Two field runs of `project-bin/demo-coverage.js` (2026-12-16), each on a fresh start of a real release package on
port 8097 with demo mode on (own run-dir and database, stopped after), with the project's own `tests/lib.js`:

| File | Source |
|---|---|
| pr-lean2.json, pr-lean2.txt | ham-build-pr-lean2 package of dd0b9ac (`judge4-app.zip`, the package judge 4 graded), `CONSTANTS_PURCHASEREQUESTS_DEMOMODE=true`; 9 roles, 29 of 29 menu pages, 13 empty lists: the CFO (hannah) and director erik have an empty Approvals inbox and dashboard panel (judge 4's P1) |
| x4-lean2.json, x4-lean2.txt | ham-build-x4-lean2 release package (`EquipmentLoans-release.zip`, 2026-12-16 04:04), `CONSTANTS_LOANS_DEMOMODE=true`; 6 roles, 32 of 32 menu pages, 15 empty lists (desk queue, reminders, managers' own loans) |
| html/*.html | `.mx-page` outerHTML of six of those pages, saved by Playwright in the same runs (1440 px) |
| html/mx1118-*.html | `.mx-page` outerHTML of two pages of a scratch blank app on Mendix 11.18.0 (2026-12-24, Mendix CLI 0.9.0-beta, release package started by `judge-app.sh`, signed in as MxAdmin). Filled: list views over System.User / System.UserRole with one row, two rows, page size 1 (Load more), nested, and a one-character row. Empty: an XPath that matches nothing, alone and nested in a filled list |

The list-view counts in x4-lean2.json and x4-lean2.txt are what the script recorded on 2026-12-16, when it looked for
`.mx-listview-item`, a class the client does not render: a list view reads 0 there also when it had rows (ivy's
handOutList and onLoanList have one each in the saved HTML). They stay as captured, as input for the report rendering.

Only edits: none. `VALID AT` is the commit of the scratch project the script ran in (it records `git rev-parse` of
the project it is installed in). No password is in any file (the script reads `$DEMO_PW` and never writes it).
