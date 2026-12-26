# module-close: captured, not hand-written

Captured 2026-12-22 from the toolkit's canary app (blank 11.18 app + module Desk, Mendix CLI 0.9.0-beta, Linux x64):

- `TEST-PLAN.md`: the canary's plan, verbatim: 10 journeys, one testflow row, one restart row (`Kind`, `Run` columns).
- `before-close.results.jsonl`: `tests/results.jsonl` lines of its last plain run (`bin/journeys-run.js --lanes 5`):
  all 10 journeys, neither of the other two proofs, no `module_run` line.
- `close-short.results.jsonl`: the lines of the first `bin/journeys-run.js --module Desk --lanes 5`: the restart proof
  could not run (its own script misread the count, exit 2), 11 of 12.
- `close-full.results.jsonl`: the lines of the next `--module Desk` run, the script fixed: 12 of 12.

Each file holds the lines of that one process run (same `run` value), untouched.

Captured 2026-12-26 from the SafePlate re-trial (toolkit test build, Mendix CLI route; its people and records are invented):

- `crash-all.results.jsonl`: lines 969-988 of the build's `tests/results.jsonl`, untouched: `--module Inspections` on an app
  copy with no seed snapshot. 19 journeys, 19 harness crash lines, no step of the app, and `"planned":19,"ran":19,"not_run":[]`.
- `crash-rerun.results.jsonl`: from the re-runs by id after it (two runs), the first line of each of the 19 ids; lines untouched.
- `crash-late.results.jsonl`: every T-811 line of an earlier close run: 20 PASS steps, the crash (the journey's time ran out),
  then the step still under way, SKIPPED. Lines untouched.
- `TEST-PLAN.crash.md`: the plan's 19 rows for that module, cut to the first five columns.

Read by tests/wave2/test-module-close.sh.
