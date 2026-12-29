# risk-checks captures (Mendix CLI 0.9.0-beta, Linux x64, 2026-12-29)

Read by `tests/wave2/test-risk-outside-roles.sh` and `tests/wave2/test-risk-delete-buttons.sh` through `cli-stub.sh`, the
stand-in CLI. All captured again when the script began to sort the buttons by place. Sample app: `mendix app create --target-version 11.18`, then `sample.scm`. Its answers are known by construction:
a button named `F_...` is a fault and must be found, one named `OK_...` is right and must not,
`GUESS_...` is a known wrong guess that must be listed as a guess; each access rule says the same in
its comment. `app check` on the sample gives CE0106 (flows without allowed roles): the script does not read those. Command:
`mendix script run <App.mpr> bin/risk-checks.scm --dry-run --lines-only --fuel 6000000000 --time-limit 300 --output-limit 1000000`

| File | What |
|---|---|
| `run.txt` | the command, exit 0 |
| `run-named.txt` | with `Partner, Nobody` filled in as the gate does from `Outside roles:` in PROJECT.md, exit 0 |
| `run-not-judged.txt` | after `sample-none.scm` (no anonymous access, no outside role, level below Production), exit 0 |
| `run-none.txt` | the same app with `none` filled in, exit 0 |
| `run-no-own-module.txt` | `sample.scm` and then the only own module marked imported (`importState` of its module settings), exit 0 |
| `run-fuel-late.txt`, `run-fuel-late.err` | with `--fuel 60000`: stopped after the roles, exit 64 (path of the script shortened to `bin/`) |
| `run-fuel-early.err` | with `--fuel 1000`: nothing printed, exit 64 (same) |
