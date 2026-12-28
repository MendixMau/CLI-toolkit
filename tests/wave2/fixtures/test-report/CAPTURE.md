# Capture

`results.jsonl` and `TEST-PLAN.md` are copied from a real build of a small Mendix 11.18 app (the third trial app of
2026-12-26). The results are the 215 lines its first module-close run wrote (`bin/journeys-run.js --module`, started
2026-12-27 00:01:34 UTC), byte for byte. The last line is that run's own count: planned 39, ran 38, not run T-19.
The plan is as it was at the end of the build, without row T-40, which was added after this run.
`GATE-LOG.tsv` is the whole gate log of that build. `build-plan.md` holds three of its plan rows (2, 26, 29) under two of
its phase headings; headings and rows are as written, the other rows are left out.
