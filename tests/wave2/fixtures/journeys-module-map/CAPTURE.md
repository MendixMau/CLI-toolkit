# journeys-module-map: captured, not hand-written

Captured 2026-12-09 from two live Mendix CLI 0.0.7-beta field builds (fix/field-round-2):

- `plan-with-module-column.TEST-PLAN.md`: the journeys table of a build's `docs/progress/TEST-PLAN.md`, verbatim
  (header `| Id | Module | ...`, 20 rows; build commit 8ca1978c). `with-module-column.results.jsonl`: that build's
  `tests/results.jsonl` at the same commit, verbatim (60 step lines written by journeys-lib.js `record()`). Its
  modules (architecture/modules/): Approval Core Dashboard Maintenance OperatorCheck Packing.
- `plan-no-module-column.TEST-PLAN.md`: the journeys table of a second build's TEST-PLAN.md, verbatim (header
  `| id | Journey / case | ...`, no Module column; build commit 199963b3). `no-module-column.results.jsonl`: the first
  8 lines of that build's `tests/results.jsonl`. Modules: MasterData PurchaseRequests.

Read by tests/wave2/test-obligation-journeys-ran.sh.
