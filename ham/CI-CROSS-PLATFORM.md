# Cross-platform smoke (Linux, macOS, Windows Git Bash)

`.github/workflows/cross-platform-smoke.yml` runs the kit on `ubuntu-latest`, `macos-latest` (arm64) and `windows-latest`
(Git Bash), with Mendix CLI 0.0.7-beta from the release channel. Until it runs, the kit is field-proven on Linux cloud
containers only (`ham/SMOKE-LINUX-0.0.7-beta.md`). It needs no secrets.

**Status (2026-12-15): prepared, never run on GitHub.** Actions billing is off on this private repo. The Linux leg's
steps were run by hand in a Linux cloud container, all PASS (below). macOS and Windows have not run at all.

Triggers: `workflow_dispatch`, Mondays 04:17 UTC, and pull requests that touch `bin/`, `project-bin/`, `tests/` or the
workflow. Pull requests run the ubuntu leg only (macOS minutes bill at 10x, Windows at 2x); dispatch and the schedule
run all three. 45 minutes per leg; `fail-fast: false`, so one OS failing does not cancel the others.

## What each leg does, and what a PASS proves

| # | Step | A PASS proves |
|---|---|---|
| 1 | JDK 21 + 25 (Temurin via setup-java; 25 last, so `JAVA_HOME` is 25), Node 22, a Python 3 probe | the prerequisites install on this OS; prints the Python the gate will use |
| 1a | macOS only: `/bin/bash` (3.2) first on PATH | every later `bash` step and every `#!/usr/bin/env bash` script ran under stock macOS bash 3.2, not Homebrew bash 5 |
| 2 | Mendix CLI 0.0.7-beta: `install.sh` (Unix) or `install.ps1 -Version` (Windows), downloaded from `<base>/0.0.7-beta/` and checked against the sha256 pinned in the workflow's `env` (`MENDIX_INSTALL_SH_SHA256`, `MENDIX_INSTALL_PS1_SHA256`; recompute both for a new CLI version); then `mendix --version` and `project-bin/mendix-bin.sh` | the channel installer works on this OS without admin rights, and the kit's resolver finds the CLI |
| 2a | `mendix toolchain download 11.17.0`, cached (`actions/cache/restore` before, `actions/cache/save` right after a successful download, so a red leg still saves it; key OS + arch + toolchain + CLI version) | MxBuild 11.17.0 is available on this OS without Studio Pro |
| 3 | `bin/check-scripts.sh`, `tests/run-tests.sh`, `tests/xplat/fixture-subset.sh` | the kit's scripts parse here, the guard fixtures pass, the platform-relevant wave2 fixtures pass (subset below) |
| 4 | `tests/xplat/smoke-e2e.sh` (end to end, below) | a real project goes from nothing to a started release package on this OS |
| 5 | leftover-process listing, then logs uploaded as `smoke-logs-<os>` | nothing (java, mendix) is left running; the logs are there for a failed leg |

`MENDIX_HOME` is set to `<runner temp>/mendix-home` (forward slashes on Windows, `cygpath -m`) so the toolchain sits on
one known path per OS, for the cache. Users keep the default.

### The fixture subset

`checks.yml` already runs the whole wave2 suite on Linux on every PR. Three OSes of it would cost about 15 minutes a
leg for fixtures whose logic does not depend on the OS. `tests/xplat/fixture-subset.sh` runs the eight that drive
OS-sensitive code: `test-fresh-clone-files` (init + sync on a fresh clone), `test-gate-merge-marker` (the Stage 5-7
gate script), `test-stage6-proof` (gate-check.sh's main path: register parsing, stat/date fallbacks, dashboard write),
`test-judge-tools` (Node judge scripts), `test-kickoff` (in-place PROJECT.md edits), `test-doctor-portable` (#711,
#728), `test-case-in-subst` (the bash 3.2 parse rule) and `test-status-bare-var` (the bash 3.2 em-dash bug, #467).
About 3 minutes on Linux.

### The end-to-end smoke (`tests/xplat/smoke-e2e.sh`)

Runnable by hand on a Mac or a Windows machine today: `bash tests/xplat/smoke-e2e.sh [<log-dir>]` with the CLI, a JDK 25,
Python 3 and the 11.17 toolchain installed. It uses the build loop's no-server route (no MCP client needed):

| # | Step | PASS when |
|---|---|---|
| 1 | cli | `bin/mendix-bin.sh` resolves `mendix`, it reports 0.0.7-beta |
| 2 | init | `MXTK_NO_GUIDE=1 bin/init-project.sh <scratch> --blank Smoke`: `mendix create-project`, the blank-app fix (security, run settings), the project's `bin/` installed |
| 3 | row | `scripts/smoke-01.scm` (a module, an entity with one attribute, an Atlas page) through `<scratch>/bin/row.sh apply`: `check-scheme`, dry run, `run-scheme` with `(save!)` last, the check gate |
| 4 | check | `mendix check <mpr> --gnu --fail-on error` says `0 errors`, then `bin/mendix-gate.sh check` says PASS |
| 5 | release | `bin/mendix-gate.sh build release`: `GATE build PASS` and `GATE package start PASS` (the runtime started, `/` answered 200, every constant resolved, stopped) |
| 6 | stop | no package runtime left from this run; on CI the toolchain's Gradle daemon is stopped (MxBuild leaves one) |

Each step prints `SMOKE <n> <step> PASS|FAIL (<s>s)` and keeps its output in `<log-dir>/<n>-<step>.log`. After a FAIL
the later steps print SKIP; `stop` always runs.

## Linux leg, run by hand (2026-12-15)

Linux x64 cloud container, Mendix CLI 0.0.7-beta (channel install), JDK 25 (Oracle tarball in `~/.local/share/jdk25`),
toolchain 11.17.0 already downloaded. Branch `ci/cross-platform-smoke`.

| Step | Result |
|---|---|
| actionlint 1.7.7 (with shellcheck) on both workflows | clean |
| `bin/check-scripts.sh` | PASS, 101 shell scripts, 32 Node instruments |
| `bin/check-portability.sh` | clean, 173 files |
| `tests/run-tests.sh` | PASS, 27/27, 95 s |
| `tests/xplat/fixture-subset.sh` | PASS, 8/8, 176 s |
| smoke 1 cli / 2 init / 3 row / 4 check | PASS 2 s / 15 s / 29 s / 6 s (0 errors, 127 warnings, 3 notes) |
| smoke 5 release | PASS 92 s: build 47 s, package start PASS (200 on `/`) |
| smoke 6 stop | PASS: one Gradle daemon (toolchain 11.17.0) stopped |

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
  `run-scheme`. `mendix-serve.sh`'s process checks (`ps -p … -o command=`, `lsof`) are not run.
- **Journeys and judges against a running app** (Playwright), Postgres, Docker/`mendix-container.sh`.
- **A real user's network.** The runner reaches `artifacts.rnd.mendix.com` and the MxBuild CDN directly; a corporate
  proxy is not tested.

## Reading a failure

Open the failed step. Every step prints PASS or FAIL lines; the smoke's logs are in the `smoke-logs-<os>` artifact.

| Where it failed | Most likely | Look at |
|---|---|---|
| Install (Unix) `install.sh sha256` | the installer at `<base>/0.0.7-beta/` changed since it was pinned, or the host answered an error page | download it by hand, read the diff, then re-pin; never drop the check |
| Install (Windows) | `install.ps1` throws (outside installer mode it never calls exit); "doesn't start on this machine" means the zip's `mendix.exe` would not run | the step's own message; `install.ps1` prints the README's "What you need" |
| `mendix --version` | `MENDIX_HOME\cli` not on PATH (Windows: the installer writes the user PATH in the registry, the workflow hands it on through `GITHUB_PATH`) | `echo $PATH` in Git Bash |
| `toolchain download` exit 17 | MxBuild download is not supported on this OS by 0.0.7-beta. Expected risk on macOS and Windows: the build and package start cannot run, steps 5-6 of the smoke FAIL | `mendix toolchain list`; on a Mac a Studio Pro 11.17 install + `mendix toolchain find` is the user's route |
| fixture subset | an OS-specific script bug (bash 3.2, BSD tools, MSYS paths) | the fixture's tail printed under its FAIL line; re-run that one fixture locally with its subject |
| smoke 2 init | `create-project` or the blank-app fix (`run-scheme`); on Windows a path the CLI was given in POSIX form | `2-init.log`, and `.init-blank.log` in the kept scratch dir (`MXTK_SMOKE_KEEP=1`) |
| smoke 4 check | CE6208 = wrong JDK major for the app; otherwise a real model error | `4-check.log`, the `JAVA_HOME` line in the environment report |
| smoke 5 `GATE build FAIL` | no MxBuild (see 2a), or an MxBuild error; `full log:` names the build log | `5-release.log` |
| smoke 5 `package start FAIL` / `NOT RUN` | NOT RUN names the missing tool (Python 3, unzip, curl, `JAVA_HOME`). FAIL: no "successfully started" within 240 s, or `/` not 200 | the `package log:` path in `5-release.log` (deleted with the temp dir on PASS only) |
| smoke 6 stop `LEFT RUNNING` | the gate's `pkg_stop` did not stop the runtime (likely on Windows, below) | the leftover-process step |

## Known risks per OS (read before the first run)

Line numbers are on `main` at a0fb1119.

**macOS (arm64)**
- `project-bin/mendix-java.sh:46` reads `JAVA_HOME_<N>_X64` only; setup-java on arm64 sets `JAVA_HOME_<N>_ARM64`.
  Harmless here because `JAVA_HOME` is 25, but an 11.12 app on an arm64 runner (or Mac) with `JAVA_HOME` at 25 falls
  through to `java_home -v 21` (`:49`), which does not see setup-java's JDKs.
- `mendix toolchain download` may exit 17 (not supported) on macOS; `project-bin/mendix-gate.sh:180` already tells Mac
  users to install Studio Pro, and that hint names a stale command (`download-toolchain`; 0.0.7-beta has
  `toolchain download`).
- bash 3.2: the smoke and the subset are forced onto it; a bash-4 construct in a script they reach fails here first.

**Windows (Git Bash)**
- `project-bin/mendix-java.sh:66` puts `$JAVA_HOME/bin` on PATH; setup-java's `JAVA_HOME` is `C:\hostedtoolcache\...`,
  and the `:` after the drive letter splits that PATH entry. `JAVA_HOME` itself is still exported, so the CLI may not
  care; `java` on PATH may be another one.
- `project-bin/mendix-gate.sh:140` starts the package with `nohup bin/start` and `:106` stops it with `kill $pid`: the
  pid is the MSYS shell's, the JVM is a native `java.exe` child that `kill` may not reach. A JVM left behind holds its
  ports and locks the unzipped package, and `rm -rf` of the temp dir fails. The smoke's stop step and the leftover-process
  listing (`tasklist`) will show it.
- `project-bin/mendix-serve.sh:42,51,53` use `ps -p … -o command=` and `ps -eo`, which Git Bash's `ps` does not have, and
  `lsof` (`:55`), which it lacks: `alive`/`holder` would always say "not running". Not exercised by this smoke (no
  server), but the MCP route on Windows depends on it.
- `bin/doctor.sh:660,702,800` list processes and memory through `wmic`, which current Windows images no longer ship;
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

When the first run lands, record it as `ham/SMOKE-XPLAT-<date>.md` in the form of `ham/SMOKE-LINUX-0.0.7-beta.md`.
