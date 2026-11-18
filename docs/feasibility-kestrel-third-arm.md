# Feasibility: Mendix CLI 11.16.1 as third arm of the Kestrel cook-off (Linux x86_64 cloud)

Run 2026-11-18 in a cloud container (x86_64, proxy network policy, Docker client present but no daemon running).
Sources read: HAM-PORT.md, CLI-11.16.1-DIFF.md, project-bin/ham-linux.Dockerfile, mendix-container.sh, mendix-linux.

**VERDICT: GO-WITH-FIXES** for the toolkit and MxBuild side. **Hard stop until the owner supplies a linux-x64 `mendix` CLI build:** no CLI step (3) could be run.

## What was verified

| Item | Result | Evidence |
|---|---|---|
| MxBuild 11.16.1 linux-x64 | **Public, no credentials.** | `https://cdn.mendix.com/runtime/mxbuild-11.16.1.tar.gz`: HTTP 200, 860,291,998 bytes, last-modified 2026-11-02. Downloaded in full, extracted (`modeler/mxbuild`, `mx`, `mxutil`, `runtime/`). URL pattern is documented in docs.mendix.com `refguide/mxbuild` (row "Linux (x64)"). Same CDN path the CLI's `download-toolchain` should use. |
| `mendix` CLI 11.16.1 linux-x64 | **Not found.** | No public page, release note or npm package names the `mendix` CLI (verbs `run-lisp`, `run-mcp-server`, `download-toolchain`). Studio Pro 11.16 / 11.16.1 release notes (mendix/docs) have no CLI entry. Searches only returned the separate Mendix Labs `mxcli`. `cdn.mendix.com/cli/`, `.../mendix-cli/...` -> 403 (bucket answers 403 for any unknown key, so absence is not proven). `github.com` and `api.github.com` return 403 through the proxy (hosts blocked: `github.com`, `api.github.com`). Repo only references the owner's Mac arm64 build. |
| `mendix download-toolchain` | **Not run** (no binary). | |
| Steps 3: `--version`, blank app, `check`, `run-lisp`, `create-portable-package`, `run-app` | **Not run.** | No CLI. Executing the downloaded MxBuild was denied by the session's permission classifier, so even the bare `mxbuild --help` / dotnet check is untested. Docker: client 29.10.0 and `dockerd` binary exist but no daemon is running (`/var/run/docker.sock` missing). Starting one was not attempted. |

## Blockers (ranked)

1. **No linux-x64 `mendix` CLI.** Evidence above. Fix: owner supplies the linux-x64 build of 11.16.1 (same artifact family as `mendix-cli-linux-arm64-11.16-2026-11-13`), through a private channel or `MENDIX_LINUX_CLI` mount. Do not commit it (gitignore it).
2. **No Docker daemon, and a container image that is arm64-only.** `ham-linux.Dockerfile` hard-codes `LD_PRELOAD=/lib/aarch64-linux-gnu/...`; on x86_64 the paths are `/lib/x86_64-linux-gnu/libuuid.so.1` and `libfreetype.so.6`. Fix: parametrise by `$(dpkg-multiarch)`/build arg, or drop the container entirely: **in a Linux cloud container run the CLI natively** (install `libicu`, `libuuid1`, `libfreetype6`, Java 25, Postgres) and skip `mendix-container.sh`/`mendix-linux`. The container layer exists only because macOS has no MxBuild; Linux does. Not tested: the exact native deps (libicu per CLI-11.16.1-DIFF exit 134 note).
3. **Mac-specific paths in the scripts.** `mendix-container.sh`: `E=$HOME/Mendix/roostercommissie-runs/engine`, `~/Mendix` mount, `socat ... 192.168.5.2` (colima host IP), default image `ham-linux:11.16.1`. In cloud: set `MENDIX_BIN` to the native CLI and `MENDIX_HOME`; Postgres is `127.0.0.1` directly, no relays. HAM-PORT's default engine path is also Mac-only. Fix: env overrides already exist (`MENDIX_BIN`, `MENDIX_LINUX_CLI`, `MENDIX_LINUX_HOME`, `MENDIX_CONTAINER_OUT`); document a "native Linux" mode and skip container up.
4. **Ephemeral cloud container.** Gigabyte-scale downloads (MxBuild 860 MB tarball, ~1.7 GB unpacked) repeat per session. Fix: bake toolchain into the environment image/setup script, or cache by `MENDIX_HOME`. Also: build outside `/tmp` (MxBuild deletes temp-folder projects, README via DIFF).

## Fitness for a fair third arm

- **Licence / trial limits:** unknown. Nothing public on the CLI; the repo mentions licence seats only as an UNVERIFIED rc.10 line (HAM-PORT). Ask owner: is the CLI under a trial with session or app-run limits? Mendix runtime without a licence key runs in trial mode (time-limited sessions); long cook-off runs can hit that. Not measured.
- **Claude Code over MCP:** HAM-PORT says never tested (only curl and `mcp-call.py`). Header: `.mcp.json` env expansion for `${MENDIX_MCP_URL}`/Bearer is unproven. Needs one connect test before the run. Risk medium-low (HTTP MCP, standard).
- **Gates comparable to the other arms:** partial. Present: `mendix-gate.sh check` (`mendix check --fail-on error`), `build` (portable package), `app-run.sh` ready line, Playwright journeys (`journeys-lib.js`), `gate-check.sh` build-ready rows. Missing/changed: no `.test.mdl` unit tests (cut), no `ready.sh` equivalent confirmed, no screen-fidelity gate (`page-fidelity`, `check-page-shell`, `design-audit` cut or unrouted). gate-check Stage 5 obligation checks now report MANUAL/PENDING, never PASS. So screen fidelity and tests must be scored by the cook-off's shared harness, not the kit.
- **Kit maturity:** Smoke-tested on a blank app only (2026-11-06) and `check`/model steps on 11.16.1. Every build/run/start-app row for 11.16.1 is UNVERIFIED (CLI-11.16.1-DIFF: B-8 project deletion, blank-app exit 111/104/101, LMDB slot leak, scheduled-event HOCON, Marketplace imports on MxBuild). Many method skills still name mxcli commands; an agent can follow them literally.
- **Cost / time for L2 x 4 apps:** HAM-PORT contains no measured night-run total. Only measured facts: the lead lost 287 of ~500 minutes waiting on helpers (about 57 %); build 35 s (11.16.1 gate build, smoke), `start-app!` 8-45 s warm/cold on 11.16.0, a first `mxbuild` 68-171 s. Rough planning guess (not measured): ~8 h wall-clock per L2 app on one lead with helpers, so ~30 h for four, mostly model time; cost not estimable from the repo. Re-measure from the arm H night run log (not in this repo).

## Recommended next steps

1. Owner provides the linux-x64 CLI (or confirms where to fetch it). Then run step 3 natively, no Docker: `--version`, blank app, `check`, one-entity `run-lisp`, `create-portable-package`, `run-app` against local Postgres.
2. Add a "native Linux" mode note + x86_64 `LD_PRELOAD` to the container files.
3. Connect Claude Code to `mendix run-mcp-server` once; record result in HAM-PORT.
4. Decide scoring: kit gates are weaker than the other arms, so use the harness's common checks.
