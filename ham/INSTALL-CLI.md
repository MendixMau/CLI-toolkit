# Installing Mendix CLI

Mendix publishes the install script at `https://artifacts.rnd.mendix.com/mendix-cli/channels/install.sh`
(`install.ps1` beside it for Windows). `MENDIX_CLI_INSTALL_URL` only changes where install.sh comes from; the script
then fetches the channel file and the archive from `MENDIX_CLI_BASE_URL` (default `https://artifacts.rnd.mendix.com/mendix-cli`),
so a mirror sets both, plus `MENDIX_CLI_TOKEN` if it needs one. `project-bin/mendix-bin.sh` finds what you install.

## Install (macOS, Linux)

Pin the version, so every project and every cloud session builds with the same CLI:

```sh
export MENDIX_CLI_INSTALL_URL="${MENDIX_CLI_INSTALL_URL:-https://artifacts.rnd.mendix.com/mendix-cli/channels/install.sh}"
export MENDIX_CLI_VERSION=0.9.0-beta      # the version the kit's skills and field run were checked on (MXTK_CLI_PIN)
curl -fsSL "$MENDIX_CLI_INSTALL_URL" | sh -s -- --version "$MENDIX_CLI_VERSION" --no-modify-path
export PATH="$HOME/.local/bin:$PATH"     # or let the script add it: drop --no-modify-path
mendix --version
bin/mendix-bin.sh                         # in a project (project-bin/mendix-bin.sh in this repo): the line the kit's scripts will use
mendix toolchain download 11.18.0         # Linux: MxBuild for Mendix 11.18 apps (816 MB, ~11 s); macOS: see below
export DENO_NO_UPDATE_CHECK=1             # the kit's scripts set it; MxBuild 11.18's Deno otherwise asks dl.deno.land
```

`~/Mendix/ham-toolkit/bin/doctor.sh --install <project>` does these steps for you, and on Linux the JDK 25 below, after printing its plan (`--yes` for an unattended run),
then offers `mendix agents setup` once its dry run lists the changes.

- **macOS needs Studio Pro 11.18 to build.** Mendix has no MxBuild download for macOS. Install Studio Pro 11.18, then run
  `mendix toolchain find`. Without it you can plan (Stages P to 4) but not build.
  For an existing 11.16 app there is also the container route (`bin/mendix-container.sh`), which nobody has proven on a Mac.
- Unpacks to `~/.local/share/mendix-cli/cli` and links `~/.local/bin/mendix`. Needs curl, no admin rights.
- An old build at `~/Mendix/engine/mendix-cli/mendix` (or `$MENDIX_ENGINE_DIR/mendix-cli/mendix`) still wins over this install: `bin/mendix-bin.sh` tries `MENDIX_BIN`, then that folder, before PATH and `~/.local/bin`. Remove it, or set `MENDIX_BIN`.
- Update: run it again with the new `--version`. Remove: `curl -fsSL "$MENDIX_CLI_INSTALL_URL" | sh -s -- --uninstall`.
- Windows: `irm https://artifacts.rnd.mendix.com/mendix-cli/channels/install.ps1 | iex`; to pin,
  `& ([scriptblock]::Create((irm https://artifacts.rnd.mendix.com/mendix-cli/channels/install.ps1))) -Version 0.9.0-beta`.
- The Studio Pro 11.18 installer runs the same script in installer mode: the CLI lands in the same folder
  (`~/.local/share/mendix-cli/cli`, Windows `%LOCALAPPDATA%\mendix-cli\cli`) and `cli/install.json` says
  `"installer": "studio-pro"`. `bin/mendix-bin.sh` finds it there too; `bin/doctor.sh` names the installer.
- A binary you were handed as a zip works too: put it on PATH or set `MENDIX_BIN` to it.
- A curl install carries no quarantine flag, so the macOS rc 137 kill of an unzipped binary does not happen.
- `mendix agents setup` registers the CLI's MCP server (`mendix mcp serve`) with every coding agent it finds (Claude Code,
  Codex, Copilot, Gemini, Claude Desktop), installs the entry `mendix` skill in each, and replaces an older agent
  package. Run `mendix agents list` first; it is not needed for the kit's scripts.
- **Two versions side by side** (a smoke run of a new release while builds use the pinned one): the install script
  always links `~/.local/bin/mendix` (and refuses root in installer mode, exit 12), so unpack the release zip that `channels/<channel>.json`
  names (check its sha256) into a folder of its own, e.g. `~/.local/share/mendix-cli-<version>/cli`, and point the kit at
  it with `MENDIX_BIN=<that folder>/mendix`. Give it its own `MENDIX_HOME` too, so its settings and toolchains stay apart.

## Upgrading a project from 0.0.11-beta to 0.9.0-beta and Mendix 11.18

1. Install 0.9.0-beta (above), `mendix toolchain download 11.18.0`, then `~/Mendix/ham-toolkit/bin/sync-project.sh <project>`.
2. Remove `MENDIX_ENGINE`/`MENDIX_METAMODEL` from `toolkit.env`, CI and run notes: 0.9 ignores them without a word (the gate
   prints one note while they are set) and `--engine` is "unknown command" (exit 2). The engine follows the app.
3. Upgrade the app: `bin/mendix-gate.sh upgrade 11.18` (`app convert --target-version 11.18 -p`, then it deletes
   `.mendix-cache/cli/cache`, whose stale copy made writes to the app's own modules fail MML5008, then the check gate).
   Commit the converted app before the first row.
4. `bin/row.sh lint <row>` on your row scripts: Scheme only gained names (none removed or renamed).
5. Optional: native testflows as the unit rung, `bin/mendix-gate.sh test <Module>`.
What changed and the field run: `ham/CLI-0.9-DIFF.md`. A project that stays on 0.0.11 keeps working: the scripts
branch per version.

## Upgrading a project from 0.0.7-beta

0.0.11-beta (2026-12-15) put every command in a group with no aliases (`app check`, `app create`, `app build`,
`app run`, `app test`, `script run`, `script check`, `mcp serve`, `legacy <mx command>`, `engines`) and renamed
`MENDIX_METAMODEL` to `MENDIX_ENGINE` (the old name is ignored without a word). The full list, with the Scheme
renames, is in `ham/CLI-0.9-DIFF.md` ("Moved here").

1. Install 0.0.11-beta (above), then run `~/Mendix/ham-toolkit/bin/sync-project.sh <project>`: it refreshes the project's
   `bin/` scripts that were not edited there. They pick the command form from the CLI they find (`mendix_cmds` in
   `bin/mendix-bin.sh`), so the same scripts run a project still on 0.0.7 and one on 0.0.11.
2. A project script you edited is not refreshed: `diff` it against the toolkit's `project-bin/` copy. A script that
   calls `mendix check`, `run-scheme`, `create-portable-package` or `run-mcp-server` gets "unknown command" on 0.0.11.
3. Rename `MENDIX_METAMODEL` to `MENDIX_ENGINE` in the project's env files (`toolkit.env`, CI, run notes). The kit's
   scripts pass either name on to the CLI.
4. Your `scripts/<row>.scm` files: `bin/row.sh lint <row>`, then `bin/row.sh dry <row>`. Lint finds the renamed forms
   (MML1011, with a "did you mean" hint for `diagnostics-of`, `allow-page!`, `load-project`; none for `branch!`/`merge!`,
   now `create-branch!`/`merge-branch!`, or `(projects)`, now `(apps)`). Only the dry run finds the changed arguments:
   `create-snippet!` takes one spec `(snippet Name widget ...)`, `copy-layout!`'s `(without ...)` takes symbols, a widget
   name is a symbol (`(widget 'M.Page 'grid1)`), render modes are lower case (`'h4`), `grant!` rights are `'read-write`
   (0.0.7 takes the symbol widget name and `'read-write` too, but reads `'h4` as an attribute). `bin/ui-starter.scm` reads which CLI runs it and works on both.
5. Restart the MCP server (`bin/mendix-serve.sh stop`, `start`) after `(save!)`; it now runs `mendix mcp serve`.
6. New in 0.0.11: native testflows, `mendix app test` and `(run-tests!)` (Mendix 11.18+); the kit's gate is
   `bin/mendix-gate.sh test`.
7. **New apps: Mendix 11.18** (0.0.11's default engine; `init-project.sh --blank` pins `MENDIX_ENGINE=11.18`, and on 0.9
   `app create --target-version 11.18`). The earlier "create new apps with `MENDIX_ENGINE=11.17`" is obsolete:
   `mendix toolchain download 11.18.0` (816 MB, 9 s; 404 until 2026-12-16, on the CDN since). Blank-app smoke on
   2026-12-21, Linux x64, JDK 25: init 19 s, `row.sh apply` 15 s, `app check` 0 errors (2 s), `mendix-gate.sh build
   release` 97 s build, package start PASS (129 s in all). An existing 11.17, 11.16 or 11.12 app stays on its
   version: the CLI opens it in its own engine and a save keeps it (11.17.1 app checked and saved without
   `MENDIX_ENGINE`, still 11.17.1). Its MxBuild: `toolchain download 11.17.1` (0.0.11 writes 11.17 apps as 11.17.1
   and refuses an 11.17.0 MxBuild), `11.16.1`, `11.12.9`. Studio Pro 11.18 opens 11.18 apps; to stay on 11.17
   for an app, set `MENDIX_ENGINE=11.17` before `--blank`.

## JDK and MxBuild (Linux, no Studio Pro)

- **The JDK follows the app's version:** Mendix 11.16+ apps (11.18 included) need Java 25, Mendix 11.12 apps need Java 21
  (`mendix legacy show-java-version <mpr>` prints the major; `show-java-version` on 0.0.7). `bin/mendix-java.sh` picks it per project.
- **Java 25 without an apt package** (Ubuntu 24.04 has none): the Oracle build, free to use (NFTC), checked against its sha256:
  `curl -fsSLO https://download.oracle.com/java/25/latest/jdk-25_linux-x64_bin.tar.gz`, compare with the `.sha256` file beside it,
  then `mkdir -p ~/.local/share/jdk25 && tar -xzf jdk-25_linux-x64_bin.tar.gz -C ~/.local/share/jdk25 --strip-components=1`.
  `bin/mendix-java.sh` looks in `~/.local/share/jdk<N>`. Java 21: `apt-get install openjdk-21-jdk-headless`.
- **MxBuild:** `mendix toolchain download <the app's version>`: 11.18.0 (816 MB, 8 to 11 s) for new apps; 11.17.1, 11.16.1
  and 11.12.9 for existing apps of those versions (on 0.0.7 the default was 11.17.0 and 11.12 took 11.12.8); `mendix
  toolchain list` names the build each engine wants. `app build` exits 12 without it.
- **An 11.12 app:** 0.9 opens it in its own engine; create one with `app create --target-version 11.12`
  (`init-project.sh --blank` reads `MENDIX_ENGINE` for that). On 0.0.11 `MENDIX_ENGINE=11.12` (0.0.7: `MENDIX_METAMODEL`)
  on every command. Smoke: `ham/SMOKE-LINUX-0.0.7-beta.md`.

## History, not needed to install

What follows is a test of an old CLI version and the to-do list of that day. It is kept as a record: skip it when you install.

### 0.0.4-beta against the 2026-11-25 build

Tested 2026-12-04 on FSM 9.24.2 (58 modules), macOS arm64. Convert, check and module import only: build and app start
(`create-portable-package`, `run-app`) are not tested yet.

| | 2026-11-25 build | 0.0.4-beta |
|---|---|---|
| Engines | 11.16 | 11.12, 11.16, 11.17; default 11.17, `--metamodel <v>` or `MENDIX_METAMODEL` picks another |
| `convert -p` FSM 9.24.2 | to 11.16, 6 errors, 4962 CI7625 | to 11.17 in 23 s, same 6 errors, 4962 CI7625; `--metamodel 11.12` converts to 11.12 |
| `module-import --import-mode update` | duplicated the module, exit 0 | needs `--original-mpk`; on a pre-9.18 package refuses with exit 52 (package ID mismatch). Use `replace` there |
| update before the first save | exit 52 | still exit 52: save once first |
| folder as project path | exit 129 | works |
| `update-widgets` (project) | skipped everything | updates app modules (40 to 18 errors), still skips Marketplace modules (Atlas_*: 14 CE0463) |
| scripting | `run-lisp` | `run-scheme`, `run-scheme-repl`, `check-scheme`, `format-scheme` (R7RS); save once is `run-scheme <mpr> -e '(save!)'` |
| version labels | 11.16.0 and 11.16.1 mixed | 11.17.0 throughout |
| output | mx lines | rich by default; `--legacy` or `MENDIX_OUTPUT=legacy` for mx lines when a script parses them |
| skills | | `mendix export-skills <dir>` writes the server's skills, `mendix-upgrade` among them |

Open: `show-module-version` reports NanoflowCommons 7.4.2 as 1.0.0.

### What the kit still had to follow up then

- The docs name Mendix CLI 11.16.1. New apps on 0.0.4-beta are 11.17 unless `--metamodel 11.16` is passed.
- `skills/mendixcli-idioms.md` writes Lisp forms; check them against the Scheme server before the next build round.
- Run `ham/SMOKE-LINUX-11.16.1.md` on 0.0.4-beta (create-project, check, `mendix toolchain download`, build, run) and
  record it as a new smoke file.
