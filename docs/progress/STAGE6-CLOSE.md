# Stage 6 close

Release commit of the app: b921ec0. Every number below is of that build unless the line says otherwise.

journey-proof: 26 of 26 journeys PASS on b921ec0 (T-01, T-02, T-03, T-04, T-05, T-06, T-07, T-08, T-09, T-10, T-11, T-12, T-13, T-14, T-15, T-16, T-17, T-18, T-19, T-20, T-21, T-22, T-23, T-24, T-25, T-40), each from the start page of the real role, read back as a second role or in the audit trail; every test row names its positive control; evidence `tests/results.jsonl`, `reports/test-report.html`
security-is-not-a-later-script: `(role-matrix)` 18 of 20 stored entities have read rules per role and 0 of 20 can be written by any role, the other 2 (lock row, processed laboratory events) are closed to every client; `(access-view)` 38 of 38 pages and 144 microflows read, no page or action without a role; proven by T-27 (another user's captured calls and reads by id) and T-30 (forbidden addresses)
app-rule 1: PASS T-33, 8 actions with two sessions at the same moment, 3 rounds each, 24 of 24 rounds with one winner; one lock row in the database
app-rule 8: PASS T-37 and the release package: demo mode is off and the demo password is empty in the committed model, 0 hits of the demo password in the whole history, the package refuses the development password
app-rule 9: PASS 45 indexes, one for every attribute a list filters or sorts on, dates used in ranges included; every association has a chosen delete behaviour

Suites on b921ec0: journey 26/26, fault 10/10, race 1/1, restart 1/1, health 1/1, testflow 1/1. In the full run 5 of the 40 were red through the test itself (T-13, T-24, T-26, T-32, T-33: a shared record, a filter list the helper could not open, a number read before the page was there on a busy machine). The tests were corrected and these 5 ran again on the same build: 5 of 5 PASS.
Faults: T-26, T-27, T-28, T-29, T-30, T-31, T-32, T-34, T-35, T-39. Others: T-33, T-36, T-37, T-38.

pre-judge: works 16 of 16, ui 38 of 38, testing 3 of 3, 0 P1, commit b9f6ed4
re-run: full b9f6ed4, fix b921ec0 (shared: theme, menu script, column widths, hand-in time of a sample -> every page and the laboratory flow, because the theme is on all pages), ran T-01, T-02, T-03, T-04, T-05, T-06, T-07, T-08, T-09, T-10, T-11, T-12, T-13, T-14, T-15, T-16, T-17, T-18, T-19, T-20, T-21, T-22, T-23, T-24, T-25, T-26, T-27, T-28, T-29, T-30, T-31, T-32, T-33, T-34, T-35, T-36, T-37, T-38, T-39, T-40, LOOK all 38 pages again (final-look-2026-12-27.html), commit b921ec0

GATE package start PASS (b921ec0, production mode, no debugger, no demo data without the demo constants).

judge J-01 (b921ec0): fixed, T-24
Judge round 2 (`docs/judge2/REPORT.html`, commit fc27a50, app unchanged since b921ec0): DEMO-READY, 0 P1, 1 P2 (J-02, architecture, open), 3 P3 open; 40 of 40 planned tests PASS in the judge's own run; demo data 95 of 95 menu pages as 17 of 17 users.
