# warm-testflows: captured, not hand-written

`bin/mcp-call.py` answers of Mendix CLI 0.9.0-beta on the toolkit's canary app (blank 11.18 app + module Desk),
Linux x64, 2026-12-22. The only edit: the scratch folder in `(path ...)` reads `/work`.

- `apps-saved.txt`, `apps-unsaved.txt`: `(apps)` after a `(save!)`, and with a change no `(save!)` wrote.
- `start-reload.txt`: `(start-app!)` on a running app after a saved flow change.
- `run-tests-pass.txt`, `run-tests-fail.txt`, `run-tests-error.txt`: `(run-tests! 'Desk)`: the fee rule right, broken, and a
  testflow that throws.
- `run-tests-stale-pass.txt`: `(run-tests! 'Desk.TEST_Parcel_Fee)` with the fee rule broken AND saved, before a
  `(start-app!)`: passed. This is the false green `warm-app.sh test` exists to prevent; one reload later the same call
  answered `run-tests-fail.txt`.
- `run-tests-none.txt`: a module without testflows. `run-tests-unknown.txt`: a name that does not exist.

Read by tests/wave2/test-warm-testflows.sh.
