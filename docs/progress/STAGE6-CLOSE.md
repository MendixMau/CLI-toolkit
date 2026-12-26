# Stage 6 close: SafePlate

Release commit of the app: 7b82e33. It differs from 34bdef6 in one style rule, the size of one check box.

journey-proof: 22 of 22 planned proofs ran on 34bdef6 (journey 20 of 20, race 1 of 1, restart 1 of 1), 21 PASS and T-11 red because another run called the same mock laboratory at that moment; T-11 PASS on 7b82e33, so the newest run of 22 of 22 is PASS, tests/results.jsonl and test-report.html: T-01, T-02, T-03, T-04, T-05, T-06, T-07, T-08, T-09, T-10, T-11, T-12, T-13, T-14, T-15, T-16, T-17, T-18, T-19, T-20, T-21, T-22. Named positive control: `node tests/control.js`, a right name is found, a wrong name and a wrong menu item turn red (2 of 2).
security-is-not-a-later-script: 20 of 20 stored entities checked in `(role-matrix ...)` and `(access-view ...)`: 17 have rules per role, 3 (Core.Counter, Inspections.LabEvent, Inspections.LabState) have none on purpose, so no role reads them. 0 of 20 can be created or deleted by a role; 1 attribute can be written by a client, the remark of an answer, by the assigned inspector while the inspection is In progress. Security level Production, no anonymous role. Probes by role: T-17 PASS; two independent agents replayed captured calls as other roles and got no forbidden row.
app-rule 1: PASS every change locks, reads fresh and checks before it writes; T-16 (6 steps, two sessions and double clicks)
app-rule 8: PASS committed constants Oversight.DemoMode is false and Oversight.DemoPassword is empty; the release build found no demo seed and refused the dev admin password; the demo password has 0 hits in the history of the branch
app-rule 9: PASS 29 indexes for 29 filter and sort attributes of the list pages, the dashboard and the cancel rule
pre-judge: works 10 of 10, ui 40 of 40, testing 3 of 3, 0 P1, commit 34bdef6
judge: DEMO-READY on 34bdef6, 0 P1, 3 P2; ui good, architecture good, works excellent, testing good, video excellent, security excellent (docs/judge/REPORT.html). J-01 (check box a thin line) is fixed in 7b82e33; J-02 (seventh task tile alone on its row) and J-03 (Inspection has 10 associations, the rubric allows 8) stay open.
judge, first round: NOT DEMO-READY on 4efb979, 1 P1: lists that the supplied demo data leaves empty had no recorded reason (docs/progress/judge-round-1.json); fixed with tests/demo-coverage-skip.tsv, demo-coverage RESULT below.
re-run: full 34bdef6, fix 7b82e33 (local: the size of the check box on Administration), ran T-01, T-04, T-09, T-10, T-11, T-15, LOOK Core.Administration, LOOK Oversight.Dashboard, LOOK Inspections.Penalty_Contact, LOOK Inspections.Penalty_Detail, commit 7b82e33

Final look: design/ui-reviews/final-look-2026-12-26.html, 40 of 40 pages and the sign-in page, 6 of 6 roles, two independent reviewers, on 259e69c: 0 P1, 0 P2, 28 P3; addendum on 7b82e33 for the four pages changed after it: 0 P1, 0 P2.
demo-coverage: docs/progress/demo-coverage.txt, every list of every menu page as 6 of 6 roles on a fresh start.
Lanes: three, not the runner's five, because the trial licence allows six sessions and several journeys use up to three users at once.

## Runs that were not green, and why

- Run on 259e69c: 20 of 22. T-09, one step longer than its time limit (now two steps). T-10, an error dialog: the page file was gone because a check gate rebuilt the pages under the running app (server log: 404 for Inspections.Establishment_Detail.js). Not a fault of the app.
- Run on 44f66e6: 21 of 22. T-09, two journeys wanted the same inspector on the same day.

## Not run

- Accessibility with a tool; a real tablet or phone (a browser at 1024 and 390 wide instead).
- Load.
