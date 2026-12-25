# Capture: Stage 6 close of a real build with one fix after its full run

Verbatim from this repository, branch `exp/pvn-migration-normal` (dc703eb2), `docs/progress/`: `STAGE6-CLOSE.md`, `GATE-LOG.tsv`,
`TEST-PLAN.md`, `demo-coverage.txt`. Times in GATE-LOG.tsv are UTC (the build machine's local time).

Real order (`exp-log/TIMELINE.tsv` and the commit times): build 02:23:34, commit 4b540dd8 02:23:47, full test run from 02:25 with
T-134 red, fix and build 03:00:24, T-132 to T-138 run again 03:01-03:13, commit ec2e9ee9 03:13:11 (theme words for two empty
lists), then the whole chain a second time until 04:35.

Not captured, made by the fixture: `tests/results.jsonl` (that branch does not commit it), the two commits (same times, other
shas, which the fixture puts in the place of the real ones), and the `re-run:` line, which is new and in no real close file yet.
