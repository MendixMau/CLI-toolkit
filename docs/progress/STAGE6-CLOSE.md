# Stage 6 close

Full run on model commit d1f81c8, then two fix commits. The whole plan ran again on the last one, 50c233a (26 Dec, 12:06Z to 13:04Z, one run per module). Times are in `tests/results.jsonl`, shots in `docs/progress/snapshots/`.

journey-proof: 55 of 55 planned tests PASS as the real roles, each requirement with a named positive control (`docs/trace.md`, 25 of 25 use cases): T-101, T-102, T-103, T-104, T-201, T-202, T-203, T-204, T-205, T-206, T-207, T-301, T-302, T-303, T-304, T-401, T-402, T-404, T-405, T-406, T-407, T-408, T-409, T-410, T-411, T-412, T-413, T-414, T-415, T-501, T-503, T-504, T-505, T-506, T-507, T-601, T-602, T-603, T-604, T-606, T-607, T-701, T-702, T-704, T-801, T-803, T-805, T-806, T-807, T-808, T-809, T-811, T-812, T-813, T-814

security-is-not-a-later-script: T-803 (calls through /xas/ refused for the wrong role, the same call works for the right one), T-808 (deep links), `docs/progress/proofs/row-visibility.txt` (row counts per role)

app-rule 1: PASS T-811 (eight races, three runs each), T-304 (two activations of one checklist version)

app-rule 2: PASS T-401, T-414, T-601

app-rule 6: PASS T-507, T-503 (laboratory down, failing, then back)

app-rule 8: PASS release package: demo mode off, no demo user or password in it, dev administrator password refused (`docs/progress/GATE-LOG.tsv` release rows); demo password only from `DEMO_PW` (RUN.md)

app-rule 9: PASS T-809 (delete scope), indexes and delete behaviour in `scripts/2-domain/`

pre-judge: works 21 of 21, ui 17 of 17, testing 6 of 6, 0 P1, commit 2e8fe45

re-run: full d1f81c8, fix 2e8fe45 (local: column widths of the Audit trail grid, empty text of My establishments, blank rating cell of the Inspections list, one label on Penalty detail, a message on the sign-in page), ran T-103, T-410, T-415, T-601, T-811, T-814, LOOK Core.AuditTrail, LOOK Inspections.MyEstablishments, LOOK Inspections.Inspection_Overview, LOOK Penalties.Penalty_Detail, commit 2e8fe45

re-run: full d1f81c8, fix 50c233a (shared: Inspection, Sample and District indexes, cancel and conflict flows, demo data -> every id, all seven modules use them), ran T-101, T-102, T-103, T-104, T-201, T-202, T-203, T-204, T-205, T-206, T-207, T-301, T-302, T-303, T-304, T-401, T-402, T-404, T-405, T-406, T-407, T-408, T-409, T-410, T-411, T-412, T-413, T-414, T-415, T-501, T-503, T-504, T-505, T-506, T-507, T-601, T-602, T-603, T-604, T-606, T-607, T-701, T-702, T-704, T-801, T-803, T-805, T-806, T-807, T-808, T-809, T-811, T-812, T-813, T-814, LOOK Core.Home, commit 50c233a

The pre-judge was made on 2e8fe45 and not repeated on 50c233a: that fix changes no page, only two microflows, four indexes and one demo date.

Pre-judge counts: 21 checks, 17 page views and 6 probe groups were run on d1f81c8 (round 1; one page view, the Audit trail, failed there with a P2). Round 2 on 2e8fe45 repeated 4 of the checks and looked at the 5 faults of round 1, which are fixed; the other checks were not repeated. Round 2 left one P3: at 1440 px a long Detail text on the Audit trail wraps in a 170 px column. The three journeys round 2 had no time for (T-103, T-410, T-415) were run on 2e8fe45 with `bin/journeys-run.js`.

Demo coverage on the documented start: every menu page opened as all six roles; lists that are empty on purpose are in `tests/demo-coverage-skip.tsv`.

First judge, on 2e8fe45: NOT DEMO-READY, 0 P1, 3 P2, 6 P3. Its three P2s are fixed in 50c233a:

judge UI-1 (2e8fe45): fixed, look at Home as the team lead
judge AR-1 (2e8fe45): fixed, T-404, T-506, T-607 and the model check (no commit in a loop left)
judge AR-2 (2e8fe45): fixed, model check (no filtered attribute without an index left)

Module-close runs on 50c233a, one run each, 55 of 55 PASS: Core 8, Establishments 7, Checklists 5, Inspections 19, Laboratory 6, Penalties 6, Oversight 4. The FAIL lines in `tests/results.jsonl` at 11:12Z (test copy without its start data) and 11:42Z (run stopped) are from the harness; the complete Inspections run ended 12:56Z.

Release package on 50c233a: build, strip and package start PASS (`docs/progress/GATE-LOG.tsv`). The start from a stripped copy (`RUN.md`) was proven again on this app version at 14:46Z: READY in 71 s, with `--keep-data` READY in 61 s, a clear message without `DEMO_PW`, sign-in accepted and a wrong password refused, stop works.

Second judge, a new one, on 50c233a (`docs/judge/REPORT.html`): DEMO-READY, 0 P1, 1 P2, 13 P3. UI good; works, architecture, testing, video and security excellent; no required check NOT RUN. Not fixed: J-01 (P2), on a tablet the open menu hides list columns or turns tables into cards; the P3s J-02 to J-14.

Test limit to know: T-811 takes about 1,000 s, and `bin/journeys-run.js` stops a journey at 900 s; set `JOURNEY_TIMEOUT_MS` higher on a slow machine.
