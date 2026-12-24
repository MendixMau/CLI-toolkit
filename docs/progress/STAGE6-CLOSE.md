# Stage 6 close

App commit fd513a4. Every result below is of that build unless the line says otherwise.

journey-proof: tests/controls.js, 6 of 6 wrong expectations went red (landing, text, target, delta, negative, outcome); the runs of T-01 to T-39 stand in reports/test-report.html
security-is-not-a-later-script: security level production, no anonymous user; 31 of 31 pages and 81 of 164 microflows granted, every one of them a button (ACT_) or data source (DS_), no internal flow (SUB_) granted to a role; every persistent entity has a rule except Mutex, Counter, LabEvent and UsedForm, which no user reads; rows per role proven by T-01, T-02, T-36; a request of the right role sent by the wrong one is refused (F-3)
app-rule 1: PASS every state change locks first and reads again (Core.SUB_Lock, SUB_Sample_LockRow); races in T-38 and in docs/progress/integrity.txt
app-rule 8: PASS no password in the model or a file; without DEMO_PW the package starts empty (GATE package start PASS in docs/progress/GATE-LOG.tsv); with it the 17 demo users sign in (T-01, T-37)
app-rule 9: PASS indexes on the attributes that lists sort and filter on: scripts/02, 03 and 33; the rest is listed with reasons in docs/progress/FINDINGS.md; no delete cascades over business records, only links, holidays and draft questions can be removed
final-unhappy: 16 of 16 cases, 0 defects, package app.zip (delivered copy started with run/start.sh; matrix docs/handoffs/unhappy-path-matrix.md, results docs/progress/unhappy-results.json)
pre-judge: works 21 of 21, ui 31 of 31, testing 3 of 3, 0 P1, commit 74e0395

The numbers of the pre-judge line were measured by the independent judge on a fresh start of that commit (docs/judge/). Before that a separate tester
who did not build the app walked 26 of 28 steps completely on commit 972f04e: 0 P1, 0 P2, 2 wording faults, fixed in fd513a4
(docs/handoffs/prejudge-works.md).

judge: DEMO-READY, 0 P1, 6 P2 (docs/judge/REPORT.html). Its P2 and P3 findings are open; they came at the end of the time limit and are not fixed:

| Finding | What | State |
|---|---|---|
| J-01 | Reasons (return, cancel, reject, refuse, end of a conflict) take 2000 characters; SPEC section 3 allows 200 | open, a fault against the specification |
| J-02 | The district filter of Establishments stands on a second line at 1280 px | open |
| J-03 | Amounts without a thousands separator | decision in PROJECT.md, for a person to confirm |
| J-04 | No index on RiskClass, Severity, and the outcome and sample number of the laboratory log | open |
| J-05 | The CSV export reads answers and actions per inspection | accepted in docs/progress/FINDINGS.md |
| J-06 | Daily processing commits action by action | accepted: each change writes its audit line in the same step, small numbers |
| J-07 to J-09 | Empty starter module; date entry format; no Content-Security-Policy header | open, minor |

## Known limits

- Not run: the 02:00 daily run and the 10-minute synchronisation by the clock itself. Both flows were run by their buttons, and both events are switched on in the package.
- Not run: a database other than the built-in one, more than six users at the same time, browsers other than Chromium.
- No database query tool on this route: data is read back on the screen as a second role.
