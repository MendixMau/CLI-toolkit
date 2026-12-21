# Mendix CLI 0.0.11-beta to 0.9.0-beta, and Mendix 11.18: what changed, and what the kit does

Measured 2026-12-21 on a 4-CPU Linux x64 box (JDK 25), 0.9.0-beta unpacked beside the pinned 0.0.11 with its own
`MENDIX_HOME`. Two runs: the SPIKE-118 captures (a blank 11.18 app, an EssentialsBank copy with 8 planted errors) and the
kit's field run on a copy of EssentialsBank 2db486e (`tests/wave2/fixtures/cli-0.9/CAPTURE.md`). On-demand reference:
the rules are in `skills/mendixcli-gotchas.md`; this file holds the detail and the older command maps moved out of it.

## The command line

| 0.0.11-beta | 0.9.0-beta | Kit |
|---|---|---|
| `--engine <v>`, `MENDIX_ENGINE`, `mendix engines` | gone: `--engine` is `error: unknown command --engine` (exit 2); `MENDIX_ENGINE` is ignored without a word; the engine is "the oldest at or above the newest app the command opens" | `mendix_cmds` sets `MX_ENGINE_SEL=app` and `MX_ENGINE_IGNORED`; the gate prints one note when the shell still sets it |
| `app convert --to <v>` | `app convert --target-version <v>`; `app create --target-version <v>` is new | `mendix-gate.sh upgrade <v>`; `init-project.sh --blank` passes `--target-version 11.18` (or the shell's MENDIX_ENGINE) |
| `mendix 0.0.11-beta (2026-12-15), reading and writing projects as Mendix 11.18.0, MPR v2` | `Mendix CLI 0.9.0-beta (2026-12-16, 6d45dc98dcaf)` then a blank line and the versions it saves | `mendix_version` and `warm-app.sh form` read both (golden: `fixtures/cli-0.9/version*.txt`) |
| — | `agents export-skill [DIR]`, `update [--check]` (writes `update-check.json` in `MENDIX_HOME`, 24-hour cache) | not used by the scripts |
| `script run` prints the `(run ...)` datum | a readable summary on a terminal; the datum when piped or with `--plain` | the scripts capture or pipe it, so they read the datum |
| `mcp serve --port/--token` | only with `--http` (stdio is the default) | `mendix-serve.sh` passes `--http --port` |

Unchanged: the command groups, the MCP tools `read` and `apply` with the same arguments (the `engine` argument's
description still names `(engines)`), Scheme (896 to 900 names, none removed: `app-query`, `execute-app-oql!`,
`replace-widget!`, `widget-packages` are new; `script check` over the 46 EssentialsBank row scripts gives the same 393
findings on both). Skills: `mendix-choosing-documents` and `mendix-conventions` are new (it names native testflows `TF_`;
`references/unit-tests.md` names them `TEST_`/`UT_`; the kit writes `TEST_`).

## Install and setup

- `mendix toolchain download 11.18.0` works: 816 MB in 8 to 11 s, about 1.6 GB on disk. The 0.0.11-era workaround
  (create apps with `MENDIX_ENGINE=11.17`, download 11.17.1) is obsolete and removed from the kit.
- Mendix's install script (`https://artifacts.rnd.mendix.com/mendix-cli/channels/install.sh`) unpacks to
  `${MENDIX_HOME:-~/.local/share/mendix-cli}/cli` and links `~/.local/bin/mendix`; `--version <v>` pins a release. The macOS
  Studio Pro installer runs the same script with `--installer --studio-pro-version <v>` (it refuses root, exit 12, and
  leaves an existing install alone, exit 10) and records `"installer": "studio-pro"` in `cli/install.json`; on Windows
  `install.ps1 -Installer` puts it in `%LOCALAPPDATA%\mendix-cli\cli` on the user's PATH. `project-bin/mendix-bin.sh`
  looks in both folders after PATH and `~/.local/bin`; `bin/doctor.sh` names the installer. (From the public scripts;
  a Studio Pro 11.18 install itself was not available on the Linux box.)
- `mendix agents setup --dry-run` lists what it would do and exits 1 while changes are pending ("2 changes to make, 0
  failures"); it registers the absolute path of the `mendix` that ran it. `bin/doctor.sh` shows the dry run and offers the
  real run under `--install`.
- MxBuild 11.18.0's bundled Deno asks `dl.deno.land` for updates (blocked behind the proxy). `DENO_NO_UPDATE_CHECK=1`,
  which `bin/mendix-bin.sh` exports, did not stop that attempt in SPIKE-118; the first build of the spike died with
  `Component Host failed to start within the expected time` (exit 64, 68.7 s) and the 13 builds after it passed. The
  gates retry that line once.

## Gates

| Fact | Evidence | Kit |
|---|---|---|
| A saved `script run` that adds errors exits 0; `--dry-run` exits 64 for new errors but 0 for a security gap (CW8437 warning) | field: `row.sh apply` of "remove KitComponent's access rules": dry run 0, run 0, then `GATE check FAIL: ... 21 errors` | the check gate after every row is the verdict |
| `app check` found all 8 planted errors in one 14 s pass; MxBuild found them in stages (3, then 5, then the 21 CE2729) | SPIKE-118 §2 | keep both gates; check is the fast full pass |
| `app build` exits 9 when MxBuild fails ("MxBuild failed with exit code 3"); help says 64; `<out>.errors.json` lists the problems | field: `GATE build FAIL (exit 9, 43s, 21 error(s) in app.errors.json)` | build gate: non-zero OR an `Error` in errors.json is FAIL |
| No MxBuild: exit 12, `error: No MxBuild toolchain is configured for Mendix 11.18.0 ...` | field, empty `MENDIX_HOME` | the hint names `toolchain download <the app's version>` |
| After `app convert -p`, writes to the app's own modules failed `MML5008 ... is an imported module` until `.mendix-cache/cli/cache` was deleted (reproduced twice) | SPIKE-118 §3 | `mendix-gate.sh upgrade` deletes it; field: the row dry run right after the upgrade wrote into Catalog |
| `mcp serve`'s `open-app!` writes `<App>.mpr.lock` (JSON: SessionId, ProcessId, MachineName, ...); a second writer gets exit 7; `app check` still runs; the lock goes with `close-app!` or the server | field: `script run` exit 7 "already open in another process (5181)" | `mendix_lock_check`; `row.sh apply`, `layout`, `upgrade` refuse first; exit 7 reads "another writer" |

## Testflows (the unit rung)

`mendix app test <app> [Module|Module.TEST_x]... [--configuration <name>] [--json <file|->]` builds, starts the app,
runs the testflows and stops it: about 55 to 65 s a call, the tests themselves a few ms. JSON:
`{runId, passed, failed, errors, notFound, durationMs, tests[{id, status, durationMs, message, assertions[]}]}`.
Exit 0 all passed, 1 a test failed or errored, 3 a named test does not exist (refused before the run, though the help puts
"not found" under 1), 0 with `No testflows found in the app` (also for a module with none). `(run-tests! ...)` through
MCP reuses the running app but exits 0 on failures: read its `(summary (failed n) (errors k))`.
`bin/mendix-gate.sh test` PASSes only on exit 0 with `passed >= 1` and nothing failed; no testflows is PENDING (exit 3);
exit 3 or 7 is a fault. Field: `Catalog.TEST_F09_Pass` PASS 64 s; `Catalog` (pass + fail) FAIL 61 s naming
`Expected 3, got 2`; `Catalog.TEST_F09_Nope` fault 3 s; `Partners` PENDING 5 s. The same `test` call PASSed on a
single-tree copy (`.mpr` at the root), 62 s.

## Modules

- Imported (locked) module: a write is `MML5008`, exit 64, with two remedies in the message (a copy in an own module, or
  `importState Source` after asking); `(allow-marketplace-writes ...)` opens it. The kit never wraps a write in it unasked.
- Private: a cross-module use of a private entity or attribute is written and reported as `info CI8487` only; a call to a
  private microflow gives no diagnostic. `app check --info --codes CI8487` lists them.
- `(add-attribute! 'System.User ...)` is accepted (then CE0066), though `allow-marketplace-writes`'s doc says System stays
  refused.

## Timings (EssentialsBank, 4 CPUs)

| Step | 0.9.0-beta + MxBuild 11.18.0 |
|---|---|
| `mendix-gate.sh upgrade 11.18` (convert 593 units + cache + check) | 33 to 35 s (convert 19 to 20 s) |
| `mendix-gate.sh check` | 12 to 16 s |
| `mendix-gate.sh build` | 65 s pass, 43 s fail |
| `row.sh lint` / `dry` | 4 s / 5 s |
| `warm-app.sh up` cold / page reload / entity restart / nothing changed | 60 s / 7 s / 17 to 19 s / 0.1 s |
| `fast-look.sh Inventory` (13 pages, 4 shot, 9 without a recipe) | 36 s, of which warm restart 19.6 s and capture 10.6 s |
| `mendix-gate.sh test <one test or module>` | 61 to 64 s |

## Moved here from skills/mendixcli-gotchas.md (2026-12-21)

The command maps of the older builds, kept for a project still on one of them:

- **0.0.11-beta put every command in a group, with no aliases** ("unknown command check"): `app check|create|build|run|test`,
  `script run|check|repl|format`, `mcp serve`, `skills list|show|search`, `legacy <mx command>` (`show-java-version`,
  `merge`, `module-import`, `convert`, ...), `engines`. `MENDIX_ENGINE`/`--engine` replace `MENDIX_METAMODEL`/`--metamodel`,
  which 0.0.11 ignores without a word. Gone: `--legacy`, `--rich`, `MENDIX_OUTPUT`, `--ham-codes`, `export-skills`,
  `show-conversion-diagnostics`. The bin/ scripts pick either form (`mendix_cmds` in `bin/mendix-bin.sh`). Scheme:
  `diagnostics-of` is `diagnostics`, `allow-page!`/`allow-microflow!` are `allow!`, `branch!`/`merge!` are
  `create-branch!`/`merge-branch!`, `replace-microflow!` is `set-microflow!`, `(projects)` is `(apps)`, `load-project` is
  `open-app!`; the MCP argument `project` is `app`; a save ends `(saved #t)`, not `(saved saved)`. Lines below keep the
  command names of the version they were verified on. (V 0.0.11-beta, 2026-12-16)
- `mendix <command> --help` documents every command. 0.0.4-beta renamed `run-lisp`/`check-lisp` to `run-scheme`/`check-scheme`
  (same flags; the old names are "unknown command"; `bin/row.sh` picks via `mendix_lang`) and the toolchain commands to
  `toolchain list|find|set|download`. 11.16.1 names: `run-lisp MPR [SCRIPT] [-e forms]` (project is
  positional; `--project`/`-p` are gone), `check-lisp SCRIPT --mpr-file MPR`, `run-mcp-server MPR --http --port N`,
  `run-app MPR`, `create-portable-package MPR -o x.zip`, `export-skills <dir>`, `show-toolchain|find-toolchain|set-toolchain`,
  `download-toolchain`. `--check` is now `-n/--dry-run`. Exit codes: 0 ok, 100 bad arguments, 111 project not found,
  200 output not writable, 300 failed, 400 unsupported version; `check` returns a bitmask (1 errors, 2 warnings,
  4 deprecations, 8 best practice) unless `--fail-on <level>` (then 0/1). The gate uses `--gnu --fail-on error`. (V 11.16.1)
- **Toolchain on 11.16.1**: MxBuild must be 11.16.1 or a later 11.16 patch. Studio Pro 11.16.0 Beta is refused (MML2005,
  `create-portable-package`, `run-app`, `(start-app!)`, `(check-build)`); a project saved by the 11.16.1 CLI is refused
  by the 11.16.0 CLI. `MENDIX_TOOLCHAIN` wins over `MENDIX_STUDIO_PRO_ROOT`. `mendix download-toolchain` FAILS on macOS
  arm64 (exit 44, the CDN has Linux and Windows only); the dev build's own archive goes in via `install.sh --toolchain <dir>`.
  **`~/.local/share/mendix-cli/toolchains.txt` is shared by both CLI builds**: set `MENDIX_HOME` to a separate folder
  when you test, or you change what the live build uses. (V 11.16.1)
- **`start-app!` is also listed by `run-lisp` on 11.16.1** (MCP-only on 11.16.0, B-6); both refuse without MxBuild 11.16.1
  (MML2005); with it (`mendix download-toolchain`) `start-app!` works (V 11.16.1, Linux). Use MCP for the normal start. The shell route is `mendix app run app/App.mpr` (prints the URL, runs until
  Ctrl-C). (V 11.16.1 for the refusal)
- **FIXED on 11.16.1 (model side): JSON structure, import/export mapping, Send REST request.** `create-json-structure!`,
  `create-import-mapping!`, `create-export-mapping!`, `create-consumed-rest-service!` with `send-rest`, and
  `create-published-rest-service!` exist and ran clean in `run-lisp` (published REST: repair it, see Writing the model); prefer them to the Java route below, which was the
  11.16.0 workaround (runtime behaviour UNVERIFIED 11.16.1). Old text: a working route is a Java
  action pair written on disk (`javasource/<module>/actions/X.java`, class `extends UserAction<T>`, constructor
  `(IContext context, java.lang.String _param)`) declared with `create-java-action!`: one does the HTTP GET, one flattens
  JSON into a non-persistent row entity. MxBuild compiles them (gate build PASS). (V 11.16)
