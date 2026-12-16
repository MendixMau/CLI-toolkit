# Installing Mendix CLI

**There is no public download link for Mendix CLI yet.** Use the install link you were given (from Mendix, or from
your team), and keep it out of this repository. Checked 2026-12-16: docs.mendix.com publishes the `mx` tool that ships
with Studio Pro and MxBuild, but not this CLI. When Mendix publishes one, it goes here.
`project-bin/mendix-bin.sh` finds what you install.

## Install (macOS, Linux)

Put your link in an environment variable, never in a committed file. Pin the version, so every project and every
cloud session builds with the same CLI:

```sh
export MENDIX_CLI_INSTALL_URL='<the install.sh link you were given>'
export MENDIX_CLI_VERSION=0.0.7-beta      # the version the kit's skills and smoke runs were checked on
curl -fsSL "$MENDIX_CLI_INSTALL_URL" | sh -s -- --version "$MENDIX_CLI_VERSION" --no-modify-path
export PATH="$HOME/.local/bin:$PATH"     # or let the script add it: drop --no-modify-path
mendix --version
bin/mendix-bin.sh                         # in a project (project-bin/mendix-bin.sh in this repo): the line the kit's scripts will use
```

- Unpacks to `~/.local/share/mendix-cli/cli` and links `~/.local/bin/mendix`. Needs curl, no admin rights.
- Update: run it again with the new `--version`. Remove: `curl -fsSL "$MENDIX_CLI_INSTALL_URL" | sh -s -- --uninstall`.
- Windows: the PowerShell installer from the same source, `irm '<the install.ps1 link you were given>' | iex`; to pin,
  `& ([scriptblock]::Create((irm '<the install.ps1 link you were given>'))) -Version 0.0.7-beta`.
- A binary you were handed as a zip works too: put it on PATH or set `MENDIX_BIN` to it.
- A curl install carries no quarantine flag, so the macOS rc 137 kill of an unzipped binary does not happen.
- `mendix agents setup` registers the CLI's MCP server with every coding agent it finds (Claude Code, Codex, Copilot,
  Gemini, Claude Desktop) and replaces an older agent package. Run `mendix agents list` first; it is not needed for the
  kit's scripts.

## JDK and MxBuild (Linux, no Studio Pro)

- **The JDK follows the app's version:** Mendix 11.16+ apps need Java 25, Mendix 11.12 apps need Java 21
  (`mendix show-java-version <mpr>` prints the major). `bin/mendix-java.sh` picks it per project.
- **Java 25 without an apt package** (Ubuntu 24.04 has none): the Oracle build, free to use (NFTC), checked against its sha256:
  `curl -fsSLO https://download.oracle.com/java/25/latest/jdk-25_linux-x64_bin.tar.gz`, compare with the `.sha256` file beside it,
  then `mkdir -p ~/.local/share/jdk25 && tar -xzf jdk-25_linux-x64_bin.tar.gz -C ~/.local/share/jdk25 --strip-components=1`.
  `bin/mendix-java.sh` looks in `~/.local/share/jdk<N>`. Java 21: `apt-get install openjdk-21-jdk-headless`.
- **MxBuild:** `mendix toolchain download` (11.17.0, 8 s, about 820 MB) and `mendix toolchain download 11.12.8` for 11.12 apps;
  `mendix toolchain list` shows what each metamodel builds with. 11.16 needs `mendix toolchain download 11.16.1`.
- **An 11.12 app:** `MENDIX_METAMODEL=11.12` on every command (`init-project.sh --blank` included). Smoke:
  `ham/SMOKE-LINUX-0.0.7-beta.md`.

## 0.0.4-beta against the 2026-11-25 build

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

## What the kit still has to follow up

- The docs name Mendix CLI 11.16.1. New apps on 0.0.4-beta are 11.17 unless `--metamodel 11.16` is passed.
- `skills/mendixcli-idioms.md` writes Lisp forms; check them against the Scheme server before the next build round.
- Run `ham/SMOKE-LINUX-11.16.1.md` on 0.0.4-beta (create-project, check, `mendix toolchain download`, build, run) and
  record it as a new smoke file.
