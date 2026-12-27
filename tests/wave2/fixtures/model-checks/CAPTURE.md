# model-checks captures (Mendix CLI 0.9.0-beta, Linux x64, 2026-12-27)

Read by `tests/wave2/test-model-checks.sh`. Sample app: `mendix app create --target-version 11.18`, then `sample.scm`.
Its answers are known by construction: `Code` and `Total` have no index, `PlacedAt` has one; `IsOpen`, `Memo` (500
characters) and `Customer` (only in `contains()`) are left out; `Shelf` is second in an index on `Row, Shelf`; `ACT_CloseEach`
commits, retrieves and calls a committing flow in its loop, `ACT_PurgeEach` calls a flow that only deletes, `ACT_CloseTogether`
changes in the loop and commits after it. The stand-in CLI answers a run without `--dry-run` as the real one does beside a
server; with `--dry-run` the real output beside a live `mendix mcp serve` was identical to `run.txt` (same day).

| File | Command |
|---|---|
| `run.txt` | `mendix script run <App.mpr> bin/model-checks.scm --dry-run --lines-only --fuel 4000000000 --time-limit 300 --output-limit 1000000`, exit 0 |
| `run-not-read.txt` | the same after `(create-module! 'PartsLib)` and marking that module imported, exit 0 |
| `run-no-own-module.txt` | the same after the only own module was marked imported, exit 0 |
| `run-fuel.err` | stderr of the same with `--fuel 1000`, exit 64 (path of the script shortened to `bin/`) |
| `run-locked.err` | stderr without `--dry-run` while `mendix mcp serve` held the app, exit 7 (path and process id replaced) |
