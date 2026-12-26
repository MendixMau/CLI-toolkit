# Stage 6 close: SafePlate

Release commit of the app: 4efb979. Full run of every planned proof: aaf92b7. What changed between the two is styling only.

journey-proof: 22 of 22 planned proofs PASS on aaf92b7 (journey 20 of 20, race 1 of 1, restart 1 of 1), tests/results.jsonl and test-report.html: T-01, T-02, T-03, T-04, T-05, T-06, T-07, T-08, T-09, T-10, T-11, T-12, T-13, T-14, T-15, T-16, T-17, T-18, T-19, T-20, T-21, T-22. Named positive control: `node tests/control.js`, a right name is found, a wrong name and a wrong menu item turn red (2 of 2).
security-is-not-a-later-script: 20 of 20 stored entities checked in `(role-matrix ...)` and `(access-view ...)`: 17 have rules per role, 3 (Core.Counter, Inspections.LabEvent, Inspections.LabState) have none on purpose, so no role reads them. 0 of 20 can be created or deleted by a role; 1 attribute can be written by a client, the remark of an answer, by the assigned inspector while the inspection is In progress. Security level Production, no anonymous role. Probes by role: T-17 PASS; an independent tester replayed captured calls as other roles and got no forbidden row.
app-rule 1: PASS every change locks, reads fresh and checks before it writes; T-16 (6 steps, two sessions and double clicks)
app-rule 8: PASS committed constants Oversight.DemoMode is false and Oversight.DemoPassword is empty; the release build found no demo seed and refused the dev admin password; the demo password has 0 hits in the history of the branch
app-rule 9: PASS 27 indexes for 27 filter and sort attributes of the list pages
re-run: full aaf92b7, fix 4efb979 (local: styling of choice buttons and of the version column), ran T-01, T-06, T-09, T-10, T-15, LOOK Establishment_Edit, LOOK Checklist_Overview, LOOK Checklist_Detail, commit 4efb979

Final look: design/ui-reviews/final-look-2026-12-26.html, 40 of 40 pages and the sign-in page, 6 of 6 roles, two independent reviewers: 0 P1, 0 P2 after the fix, 26 P3.
Lanes: three, not the runner's five, because the trial licence allows six sessions and several journeys use up to three users at once.

## Not run

- Accessibility with a tool; a real tablet or phone (browser at 1024 and 390 wide instead).
- The 02:00 run by the clock. The flow behind it is T-20; the ten-minute synchronisation was seen to start by itself at 00:10:00 UTC.
- Load.
