# Mendix CLI 0.9.0-beta captures (Linux x64, MxBuild 11.18.0, 2026-12-21)

Verbatim output of real runs, read by `tests/wave2/test-cli09-gates.sh` and `test-fast-look.sh` (F3). Nothing here is
hand-written except this file and `test-unknown.txt`'s single line, copied from the field run's gate output.

| File | Command | Where |
|---|---|---|
| `version.txt` | `mendix --version` (0.9.0-beta) | field run, unpacked release zip (sha256 checked against `channels/beta.json`) |
| `version-0.0.11.txt` | `mendix --version` (0.0.11-beta) | the pinned 0.0.11 install on the same box |
| `help.txt`, `help-0.0.11.txt` | `mendix --help` | SPIKE-118 transcripts `01-help-09.txt`, `01-help-0011.txt` |
| `check-pass.txt` | `mendix app check <EssentialsBank.mpr> --gnu --fail-on error`, exit 0 | field copy of EssentialsBank 2db486e after `mendix-gate.sh upgrade 11.18` |
| `check-lint.txt` | `mendix app check <App.mpr> -b -w --info --fail-on error --module-names Orders,Catalog`, exit 0 | a private build, 2026-12-24, macOS; app and module names replaced |
| `check-lint-unknown.txt` | `mendix app check App.mpr -b -w --info --enable-security-recommendations --fail-on error --module-names Order`, exit 0 | the sample app of `../cli-0.0.7/CAPTURE.md` made with 0.9.0-beta (Mendix 11.18.0), 2026-12-24, Linux x64: it has a module Orders and a loop variable Order |
| `mxcli-extra-rules.txt` | `mxcli lint -q -p <App.mpr> -m Probe -r CONV020 -r ERR001 -r MPR018 -r SEC008 -r SEC011`, exit 1 | mxcli 0.34.0, 2026-12-28, macOS; a module `Probe` with one planted mistake per rule |
| `build-fail.errors.json` | MxBuild's `<out>.errors.json` from `mendix-gate.sh build` (`app build` exit 9), 21 `Error` of 51 problems | field copy, KitComponent's access rules removed (SPIKE-118 E4) |
| `build-fail-log-tail.txt` | the last 25 lines of that build's log (`BUILD FAILED`) | same run |
| `build-no-toolchain.txt` | `app build` with an empty `MENDIX_HOME`, exit 12 | field copy |
| `component-host-fail.txt` | `app test` on a first build: `Component Host failed to start within the expected time`, exit 64 | SPIKE-118 `13a-app-test-all.txt` (path shortened to `<spike>`) |
| `test-pass.json` | `app test ... MyFirstModule.TEST_Pass --json -`, exit 0 | SPIKE-118 `13c` |
| `test-module-fail.json` | `app test <mpr> Catalog --json <file>`: TEST_F09_Pass passed, TEST_F09_Fail failed, exit 1 | field copy, `mendix-gate.sh test Catalog` |
| `test-notests.txt` | `app test` on an app without testflows: "No testflows found in the app", exit 0 | SPIKE-118 `13g` (the field run's `test Partners` printed the same line, exit 0) |
| `test-unknown.txt` | `app test ... Catalog.TEST_F09_Nope`, exit 3 (stderr) | field copy |
| `mpr.lock.json` | `<App>.mpr.lock` while `mendix mcp serve` held the app (`warm-app.sh up`) | field copy |
