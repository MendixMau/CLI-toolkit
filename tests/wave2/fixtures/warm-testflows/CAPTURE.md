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
- `model/`: the units of module Desk's three testflows and one microflow with the folders and module above them, copied
  untouched from the canary's MPR v2 model, and a `Canary.mpr` whose `Unit` table holds the rows of those units only.
- `check-pass.txt`, `check-ce0161.txt`, `check-java.txt`, `check-ce0109.txt`, `check-storage.txt`, `check-many.txt`: `(list (check-build!) (app-diagnostics 'error 'storage))`
  on the clean model, with a rule on `System.owner` of an entity that stores no owner, with a Java syntax error (on disk
  only), with an unknown variable in a flow, with an enumeration whose unit was copied under a new unit id and name with its
  inner ids kept, and with 70 bad steps in one flow (the answer is cut at 18000 characters).
- `check-slow.txt`, `check-slow-finished.txt`: the same call when MxBuild's first start took over 60 s, and the answer to the
  next call.
- `app-check-storage.txt`: `mendix app check` on the copied enumeration: exit 1, CE7609.
- `app-check-ce0161.txt`, `app-check-java.txt`: `mendix app check <mpr> --gnu --fail-on error` on those two models: 0 errors,
  exit 0. With `-w -d -b --info` it did not name them either.
- `pull-under-server.txt`: one run, in order. The fee rule was right (12.50), saved and served; then the model files were
  replaced on disk by a copy with the rule broken (13.50), as a `git pull` does, with the server left running. The `;` lines
  naming each call were added by hand; the answers are untouched.

Read by tests/wave2/test-warm-testflows.sh.
