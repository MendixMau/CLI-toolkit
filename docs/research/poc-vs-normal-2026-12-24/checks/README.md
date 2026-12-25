# Hidden acceptance checks — published with results

These three check sets were written by a separate spec-writer session and kept **encrypted**
(AES-256-CBC) for the whole run, so no builder could target them. They are published here now that
the experiment is over, each reproduced verbatim as the judges received it.

Each set is the full test script a judge ran blind against the live app. Per-check PASS/FAIL verdicts
live in each cell's judge report on its judge branch (`exp/pvn-judge-<code>`, files `judge/REPORT.md`
and, for the migration retest, `judge/REPORT-2.md`). The authoritative summary:

| Set | Checks | POC result | Normal result |
|---|---|---|---|
| `checks-small.md` (Lost & Found Desk) | 27 | **27/27 PASS** | — (not built) |
| `checks-complex.md` (SafePlate) | 57 | **57/57 PASS** | **57/57 PASS** |
| `checks-migration.md` (Fernwater Blogs) | 56 | **54/56** (M-05 and M-26 fail from one cause) | **55/56** first pass (M-15 fail) → **56/56** after fix round 1 |

Notes:

- "NOT RUN" counts as not passed; every number above is checks actually executed on the running app.
- **small · normal** was never built (installer approval was never given; see `../PROTOCOL.md`
  Deviations), so there is no normal column for the small set.
- **migration · POC** missed M-05 and M-26 (two checks, one underlying cause) and reached 54/56
  (96%) at first pass — still accepted (0 serious).
- **migration · normal** passed 55/56 at first pass but shipped a **serious** cross-user data-read
  that its own Stage-6 self-judge had already flagged; the fix round closed it and the retest reached
  56/56 with 0 serious. The cost of reaching that bar is in `../RESULTS.md`.

The migration source app is **Apache Roller 6.1.3** (Apache License 2.0, public). The small and
complex apps (Lost & Found Desk, SafePlate) are requirements-driven specs written for this
experiment. No customer material was used in any cell.
