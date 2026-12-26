# Stage 6 close

Full run on model commit d1f81c8; one fix commit after it. Times are in `tests/results.jsonl`, shots in `docs/progress/snapshots/`.

journey-proof: 55 of 55 planned tests PASS as the real roles, each requirement with a named positive control (`docs/trace.md`, 25 of 25 use cases): T-101, T-102, T-103, T-104, T-201, T-202, T-203, T-204, T-205, T-206, T-207, T-301, T-302, T-303, T-304, T-401, T-402, T-404, T-405, T-406, T-407, T-408, T-409, T-410, T-411, T-412, T-413, T-414, T-415, T-501, T-503, T-504, T-505, T-506, T-507, T-601, T-602, T-603, T-604, T-606, T-607, T-701, T-702, T-704, T-801, T-803, T-805, T-806, T-807, T-808, T-809, T-811, T-812, T-813, T-814

security-is-not-a-later-script: T-803 (calls through /xas/ refused for the wrong role, the same call works for the right one), T-808 (deep links), `docs/progress/proofs/row-visibility.txt` (row counts per role)

app-rule 1: PASS T-811 (eight races, three runs each), T-304 (two activations of one checklist version)

app-rule 2: PASS T-401, T-414, T-601

app-rule 6: PASS T-507, T-503 (laboratory down, failing, then back)

app-rule 8: PASS release package: demo mode off, no demo user or password in it, dev administrator password refused (`docs/progress/GATE-LOG.tsv` release rows); demo password only from `DEMO_PW` (RUN.md)

app-rule 9: PASS T-809 (delete scope), indexes and delete behaviour in `scripts/2-domain/`

pre-judge: works 21 of 21, ui 17 of 17, testing 6 of 6, 0 P1, commit 2e8fe45

re-run: full d1f81c8, fix 2e8fe45 (local: column widths of the Audit trail grid, empty text of My establishments, blank rating cell of the Inspections list, one label on Penalty detail, a message on the sign-in page), ran T-103, T-410, T-415, T-601, T-811, T-814, LOOK Core.AuditTrail, LOOK Inspections.MyEstablishments, LOOK Inspections.Inspection_Overview, LOOK Penalties.Penalty_Detail, commit 2e8fe45


Pre-judge counts: 21 checks, 17 page views and 6 probe groups were run on d1f81c8 (round 1; one page view, the Audit trail, failed there with a P2). Round 2 on 2e8fe45 repeated 4 of the checks and looked at the 5 faults of round 1, which are fixed; the other checks were not repeated. Round 2 left one P3: at 1440 px a long Detail text on the Audit trail wraps in a 170 px column. The three journeys round 2 had no time for (T-103, T-410, T-415) were run on 2e8fe45 with `bin/journeys-run.js`.

Demo coverage on the documented start: every menu page opened as all six roles; lists that are empty on purpose are in `tests/demo-coverage-skip.tsv`.

Judge on 2e8fe45 (`docs/judge/REPORT.html`): NOT DEMO-READY, 0 P1, 3 P2, 6 P3. Works, ui, architecture, testing and security are fair, video is good; five aspects are capped because checks were NOT RUN. The three P2s are open: they were found about 25 minutes before the time limit, and a model change then could not have been tested again.

Not closed: the Inspections module-close run (`--module Inspections` in one run). All its 19 tests passed one by one; the single run had 17 of 19 done when it was stopped for the time limit. The FAIL lines in `tests/results.jsonl` at 11:12Z (test copy without its start data) and 11:42Z (run stopped) come from the harness.

Read the gate line with this in mind: `gate-check.sh . 6` prints "RELEASE CANDIDATE (auto-mode)" since 11:46Z, but it counts Inspections as closed on the module-run record of 11:12:31Z. In that run all tests failed in 12 seconds because the test copy had no start data; the gate looks at "ran", not at the result. So the module-close run for Inspections is still owed: `node bin/journeys-run.js --module Inspections`.
