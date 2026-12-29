# Cross-platform smoke (Linux, macOS, Windows Git Bash)

`.github/workflows/cross-platform-smoke.yml` runs the kit on `ubuntu-latest`, `macos-15-intel` (x64) and `windows-latest`
(Git Bash), with Mendix CLI 0.9.0-beta (the kit's pin, `MXTK_CLI_PIN` in `project-bin/mendix-bin.sh`) and MxBuild
11.18.0 for a blank Mendix 11.18 app (`MXTK_ENGINE_PIN`). It needs no secrets.

**Apple silicon is not covered since 2026-12-22.** GitHub gave most `macos-latest` (arm64) jobs that day no runner, so the
macOS leg is the Intel image. No leg installs or runs the arm64 build of the Mendix CLI, or the kit on Apple silicon; the
arm64 results below are from run 51026024319, before the switch. Go back to `macos-latest` when runners are available.

**Status (2026-12-22): all three legs green in run 51026024319** (branch `fix/xplat-first-run`, CLI 0.9.0-beta), with one
gap that green does not cover: **on macOS the release build and the start of a real package are NOT RUN** (no MxBuild for
macOS on the CDN, no Studio Pro on a runner). macOS does start and stop a stand-in package (`test-package-start`).
Results and causes: "What the runs on GitHub showed" below.

Triggers: `workflow_dispatch`, Mondays 04:17 UTC, and pull requests that touch `bin/`, `project-bin/`, `tests/` or the
workflow. Pull requests run the ubuntu leg only (macOS minutes bill at 10x, Windows at 2x); dispatch and the schedule
run all three. 80 minutes per leg (Windows needs more than 45); `fail-fast: false`, so one OS failing does not cancel the others.

## What each leg does, and what a PASS proves

| # | Step | A PASS proves |
|---|---|---|
| 1 | JDK 21 + 25 (Temurin via setup-java; 25 last, so `JAVA_HOME` is 25), Node 22, a Python 3 probe | the prerequisites install on this OS; prints the Python the gate will use |
| 1a | macOS only: `/bin/bash` (3.2) first on PATH | every later `bash` step and every `#!/usr/bin/env bash` script ran under stock macOS bash 3.2, not Homebrew bash 5 |
| 2 | Mendix CLI 0.9.0-beta: `install.sh --version` (Unix) or `install.ps1 -Version` (Windows), as `ham/INSTALL-CLI.md` pins it, downloaded from the versioned `<base>/0.9.0-beta/` (byte-identical to `<base>/channels/` on 2026-12-21, but it does not move when the channel does) and checked against the sha256 pinned in the workflow's `env` (`MENDIX_INSTALL_SH_SHA256`, `MENDIX_INSTALL_PS1_SHA256`; recompute both for a new CLI version); then `mendix --version` and `project-bin/mendix-bin.sh` | the channel installer works on this OS without admin rights, and the kit's resolver finds the CLI |
| 2a | `mendix toolchain download 11.18.0`, cached (`actions/cache/restore` before, `actions/cache/save` right after a successful download, so a red leg still saves it; key OS + arch + toolchain + CLI version) | MxBuild 11.18.0 is available on this OS without Studio Pro (`app build` exits 12 without it). macOS: there is none on the CDN (exit 12); the step warns `release build NOT RUN` and goes on, any other failure is red |
| 3 | `bin/check-scripts.sh`, `tests/run-tests.sh`, `tests/xplat/fixture-subset.sh` | the kit's scripts parse here, the guard fixtures pass, the platform-relevant wave2 fixtures pass (subset below) |
| 4 | `tests/xplat/smoke-e2e.sh` (end to end, below) | a real project goes from nothing to a started release package on this OS |
| 5 | leftover-process listing, then logs uploaded as `smoke-logs-<os>` | nothing (java, mendix) is left running; the logs are there for a failed leg |

`MENDIX_HOME` is set to `<runner temp>/mendix-home` (forward slashes on Windows, `cygpath -m`) so the toolchain sits on
one known path per OS, for the cache (`toolchain/` and `toolchains.txt`, where 0.9 saves a download). Users keep the
default. `DENO_NO_UPDATE_CHECK=1` is set as the kit's scripts set it: MxBuild 11.18's Deno otherwise asks `dl.deno.land`.

### The fixture subset

`checks.yml` already runs the whole wave2 suite on Linux on every PR. Three OSes of it would cost about 15 minutes a
leg for fixtures whose logic does not depend on the OS. `tests/xplat/fixture-subset.sh` runs the ten that drive
OS-sensitive code: `test-fresh-clone-files` (init + sync on a fresh clone), `test-gate-merge-marker` (the Stage 5-7
gate script), `test-package-start` (`build release` after the build: unzip, start, stop, clean up, with a stand-in
package, so macOS runs that part too), `test-stage6-proof` (gate-check.sh's main path: register parsing, stat/date fallbacks, dashboard write),
`test-judge-tools` (Node judge scripts), `test-kickoff` (in-place PROJECT.md edits), `test-doctor-portable` (#711,
#728), `test-case-in-subst` (the bash 3.2 parse rule) and `test-status-bare-var` (the bash 3.2 em-dash bug, #467).
About 3 minutes on Linux.

### The end-to-end smoke (`tests/xplat/smoke-e2e.sh`)

Runnable by hand on a Mac or a Windows machine today: `bash tests/xplat/smoke-e2e.sh [<log-dir>]` with the CLI, a JDK 25,
Python 3 and the 11.18.0 toolchain installed. It uses the build loop's no-server route (no MCP client needed). Command
words come from `mendix_cmds` (`project-bin/mendix-bin.sh`), as in the gate:

| # | Step | PASS when |
|---|---|---|
| 1 | cli | `bin/mendix-bin.sh` resolves `mendix`, `mendix_version` reports `$MENDIX_CLI_VERSION` (default 0.9.0-beta) |
| 2 | init | `MXTK_NO_GUIDE=1 bin/init-project.sh <scratch> --blank Smoke`: `mendix app create --target-version 11.18`, the blank-app fix (security, run settings), the project's `bin/` installed |
| 3 | row | `scripts/smoke-01.scm` (a module, an entity with one attribute, an Atlas page) through `<scratch>/bin/row.sh apply`: `script check`, dry run, `script run` with `(save!)` last, the check gate. The page uses 0.9's `(create-page! 'Module '(page Module.Name (layout L) ...))` form; 0.0.7's 5-argument form is MML2003 on 0.9 |
| 4 | check | `mendix app check <mpr> --gnu --fail-on error` says `0 errors`, then `bin/mendix-gate.sh check` says PASS |
| 4b | secret | `bin/run-settings.scm` on a copy of the app with a credential-named and a private constant: it runs, names both under `secrets-left-empty`, and neither its output nor the setting it writes holds the secret |
| 5 | release | `bin/mendix-gate.sh build release`: `GATE build PASS` and `GATE package start PASS` (the runtime started, `/` answered 200, every constant resolved, stopped) and the gate left no runtime or file behind. macOS without MxBuild: **NOT RUN**, with the reason, in the step, the result line and the job summary; never PASS |
| 6 | stop | no package runtime left from this run; on CI the toolchain's Gradle daemon is stopped (MxBuild leaves one) |

Each step prints `SMOKE <n> <step> PASS|FAIL|NOT RUN (<s>s)` and keeps its output in `<log-dir>/<n>-<step>.log`. After a FAIL
the later steps print SKIP; `stop` always runs.

## What the runs on GitHub showed (2026-12-22)

First run on all three systems: 51009411675, on main f5a779ca. Ubuntu passed; what failed elsewhere, and why:

| System | Failure | Cause | Wrong | Now |
|---|---|---|---|---|
| Windows | `package start NOT RUN: no unzip` | Git for Windows ships no `unzip` | product | Python's zipfile |
| Windows | (behind it) start and stop never ran | the stop cannot reach a native java.exe; `JAVA_HOME=C:\...` splits PATH; Python and mendix.exe end lines with CR LF | product | `bin/start.bat`, `taskkill` on its own process tree (never by port), PATH through `cygpath`, CR removed, deletes retried |
| Windows | run-tests "false and null count as leaves" | jq.exe writes CR LF: `coverage-check.sh` matched no leaf at all there | product | `bin/lib/jq-lf.sh` |
| Windows | run-tests "did not report the missing Python" | Git Bash copies on `ln -s`; a copied bash.exe misses its DLLs | test | wrapper scripts |
| Windows | test-judge-tools A1 | .conf was not in .gitattributes, so it was checked out with CRLF | product (repo) | LF for every text file |
| Windows | test-doctor-portable `--install` | Git Bash reports no x bit for an ELF, and doctor then advised `chmod +x` | product | the format is checked without the x bit |
| macOS | test-gate-merge-marker (4) | TMPDIR ends in `/`; the gate prints the path without `//` | test | the path is normalised |
| macOS | test-judge-tools A4 | the stand-in said "started", then python's http.server looked up the host name before it listened | test | it says so once it listens |
| macOS | test-status-bare-var T1/T2 | the fixture had no entry mode, which `status.sh` puts first. Linux skipped T1/T2 for lack of an ISO-8859-1 locale | test | entry mode set; the locale is compiled where `localedef` can |
| macOS | toolchain exit 12 | no MxBuild for macOS on the CDN | neither | NOT RUN, visible |
| macOS (Intel) | test-package-start P5 (run 51144197657) | `python -m http.server` looks up the host name before it listens, longer than the gate's 30 s wait | test | the stand-in is a plain `TCPServer` |

Run 51026024319, after the fixes:

| | ubuntu | macOS (arm64, bash 3.2) | Windows (Git Bash) |
|---|---|---|---|
| `tests/run-tests.sh` | 28 of 28 | 28 of 28 | 28 of 28 (about 13 min) |
| fixture subset | 9 of 9 | 9 of 9 | 9 of 9 (T1/T2 of the status fixture SKIP: no locale; A4-A7 of the judge fixture NOT RUN) |
| smoke 1-4 | PASS | PASS | PASS |
| smoke 5 release | PASS | **NOT RUN** | PASS: build 80 s, package started in production mode, stopped, no java.exe left |

The run before it (51019373820) passed on ubuntu and Windows; GitHub had no macOS runner free, so that leg was cancelled.

## Linux leg, run by hand (2026-12-21)

Linux x64 cloud container, Mendix CLI 0.9.0-beta installed with the pinned `<base>/0.9.0-beta/install.sh --version
0.9.0-beta --no-modify-path` into its own `MENDIX_HOME`, JDK 25 (Oracle tarball in `~/.local/share/jdk25`),
`mendix toolchain download 11.18.0` (10 s). Branch `ci/cross-platform-smoke` after merging main e7e450b3.
The 2026-12-15 run on 0.0.7-beta / 11.17.0 passed the same steps; it is in git history.

| Step | Result |
|---|---|
| actionlint 1.7.12 (with shellcheck) on both workflows, shellcheck on `tests/xplat/*.sh` | clean (after replacing two `… \| grep -q` pipes, SC2337 under pipefail, with here-strings) |
| `bin/check-scripts.sh` | PASS, 102 shell scripts, 14 Node instruments, 0 s |
| `bin/check-portability.sh` | clean, 165 files, 51 s |
| `tests/run-tests.sh` | PASS, 27/27, 62 s |
| `tests/xplat/fixture-subset.sh` | PASS, 8/8, 103 s |
| smoke 1 cli / 2 init / 3 row / 4 check | PASS 1 s / 18 s / 18 s / 6 s (`app check`: 0 errors, 34 warnings, 3 notes; app read as 11.18.0) |
| smoke 5 release | PASS 100 s: build 68 s, package start PASS (production mode, stopped) |
| smoke 6 stop | PASS: no package runtime left. By hand the Gradle daemon is left (not CI); the one this run's toolchain started was stopped by its pid afterwards. Whole smoke 143 s |

The workflow's install, setup-java, cache and artifact steps did not run here (no Actions).

## What this cannot prove

- **Studio Pro next to the CLI.** No runner has Studio Pro. Two writers on one `.mpr`, Studio Pro's own locks, and its
  "the model changed on disk" prompt are untested.
- **File locks on a developer's Windows machine.** Antivirus, the indexer, an editor or Studio Pro holding a file; a
  runner has none of them. A clean Windows leg does not mean `rm -rf` of a build dir always works on a laptop.
- **The user's own JDK setup.** The runner's JDKs come from setup-java (Temurin, `JAVA_HOME` and `JAVA_HOME_<N>_X64`
  set). A user with Oracle or Zulu JDKs, a JDK only on PATH, or `/Library/Java/JavaVirtualMachines` on macOS takes other
  branches of `project-bin/mendix-java.sh`. Only `MXTK_JAVA_MAJOR` / `show-java-version` = 25 is exercised; the 11.12
  app (Java 21) path is not.
- **The MCP route.** No `mendix-serve.sh start`, no `mcp-call.py`, no Claude Code client: the smoke writes the row with
  `script run`. `mendix-serve.sh`'s process checks (`ps -p … -o command=`, `lsof`) are not run.
- **Journeys and judges against a running app** (Playwright), Postgres, Docker/`mendix-container.sh`.
- **A real user's network.** The runner reaches `artifacts.rnd.mendix.com` and the MxBuild CDN directly; a corporate
  proxy is not tested.

## Reading a failure

Open the failed step. Every step prints PASS or FAIL lines; the smoke's logs are in the `smoke-logs-<os>` artifact.

| Where it failed | Most likely | Look at |
|---|---|---|
| Install (Unix) `install.sh sha256` | the installer at `<base>/0.9.0-beta/` changed since it was pinned, or the host answered an error page | download it by hand, read the diff, then re-pin; never drop the check |
| Install (Windows) | `install.ps1` throws (outside installer mode it never calls exit); "doesn't start on this machine" means the zip's `mendix.exe` would not run | the step's own message; `install.ps1` prints the README's "What you need" |
| `mendix --version` | `MENDIX_HOME\cli` not on PATH (Windows: the installer writes the user PATH in the registry, the workflow hands it on through `GITHUB_PATH`) | `echo $PATH` in Git Bash |
| `toolchain download` exit 12 or 17 | the CDN has no MxBuild for this OS (12 on macOS, seen 2026-12-22) or the CLI does not support it (17). On macOS that is a NOT RUN with a warning, elsewhere a FAIL | `mendix toolchain list`; on a Mac a Studio Pro 11.18 install + `mendix toolchain find` is the user's route |
| fixture subset | an OS-specific script bug (bash 3.2, BSD tools, MSYS paths) | the fixture's tail printed under its FAIL line; re-run that one fixture locally with its subject |
| smoke 2 init | `app create` or the blank-app fix (`script run`); on Windows a path the CLI was given in POSIX form | `2-init.log`, and `.init-blank.log` in the kept scratch dir (`MXTK_SMOKE_KEEP=1`) |
| smoke 3 row `dry run failed` | a Scheme form changed with the CLI version (MML2003 wrong arity, MML1011 unknown name): the smoke's row is written for the pinned CLI | `3-row.log`; `mendix skills search <form>` names the current shape |
| smoke 4 check | CE6208 = wrong JDK major for the app; otherwise a real model error | `4-check.log`, the `JAVA_HOME` line in the environment report |
| smoke 5 `GATE build FAIL` | no MxBuild (see 2a), or an MxBuild error; `full log:` names the build log | `5-release.log` |
| smoke 5 `package start FAIL` / `NOT RUN` | NOT RUN names the missing tool (Python 3, curl, `JAVA_HOME`). FAIL: no "successfully started" within 240 s, or `/` not 200 | the `package log:` path in `5-release.log` (deleted with the temp dir on PASS only) |
| smoke 5 `package start WARN` / `could not delete`, smoke 6 `LEFT RUNNING` | the gate's `pkg_stop` did not stop the runtime, or a file stayed locked | the leftover-process step |

## Known risks per OS (not covered by a green run)

Line numbers are on `main` at e7e450b3. What the first runs settled is out of this list.

**macOS (arm64)**
- `project-bin/mendix-java.sh:50` reads `JAVA_HOME_<N>_X64` only; setup-java on arm64 sets `JAVA_HOME_<N>_ARM64`.
  Harmless here because `JAVA_HOME` is 25, but an 11.12 app on an arm64 runner (or Mac) with `JAVA_HOME` at 25 falls
  through to `java_home -v 21` (`:53`), which does not see setup-java's JDKs.
- No MxBuild on the CDN (`mendix toolchain download` exit 12): on a Mac the release build needs Studio Pro of the app's
  version (for an 11.16 app also `bin/mendix-container.sh`, whose image and engine are 11.16.1). **No run has built or started a real release package on macOS.**
- The gate, the MCP server and `init-project.sh` look in /Applications for the Studio Pro of the app's own version and hand it
  to the CLI (`mendix_studio_pro_root` in `project-bin/mendix-bin.sh`; until 2026-12-29 always "Studio Pro 11.16"). Tested with
  a stand-in folder only; no Mac with Studio Pro at hand.
- bash 3.2: the smoke and the subset are forced onto it; a bash-4 construct in a script they reach fails here first.

**Windows (Git Bash)**
- `project-bin/judge-app.sh` (the build judge's own runtime) still needs `unzip` and starts `bin/start` directly, so it
  does not run on Windows: "no unzip". `test-judge-tools` A4-A7 report NOT RUN there.
- `project-bin/mendix-serve.sh:42,51,53` use `ps -p … -o command=` and `ps -eo`, which Git Bash's `ps` does not have, and
  `lsof` (`:55`), which it lacks: `alive`/`holder` would always say "not running". Not exercised by this smoke (no
  server), but the MCP route on Windows depends on it.
- `bin/doctor.sh:665,707,804` list processes and memory through `wmic`, which current Windows images no longer ship;
  doctor then says "cannot list processes" instead of checking leftover MxBuild helpers.
- `project-bin/judge-app.sh:54-58` verifies a pid through `/proc/<pid>/cwd`, else `ps -o pgid=`; Git Bash's `/proc`
  covers MSYS processes only, so it refuses to signal a native one (it says so). Not in this smoke.
- `project-bin/_common.sh:918-922,1104` (`pgrep`, `/proc/<pid>/cwd`, `/proc/<pid>/stat`): the same class, guarded to
  fall back, untested on Windows.
- `install.ps1` adds `MENDIX_HOME\cli` to the user PATH in the registry only; the workflow writes it to `GITHUB_PATH`.
  A user's already-open Git Bash does not see it until reopened.
- MSYS path conversion: `mendix.exe` gets the `.mpr` path converted from `/d/a/...` automatically, but a path inside a
  Scheme string (`-e '...'`) is not converted.

**Linux**
- MxBuild tries `dl.deno.land` during the build (seen as a refused proxy connection in the cloud container); the build
  passed without it. A runner reaches it.
- MxBuild leaves a Gradle daemon per toolchain; the smoke stops it on CI only (`gradle --stop` would stop another
  session's daemon on a shared machine).
