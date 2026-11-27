# Container mode on a Mac — 10-command proof

**Applies to:** a HAM project on macOS (Apple silicon first, Intel second).
**Purpose:** one session on a Mac proves or refutes container mode. It was field-run end to end on Linux x86_64 only
(2026-11-27). On macOS, none of the script changes made that day has been run.

Run from a scratch folder under `~/Mendix/runs/` (never `/tmp`). `T` is the toolkit clone. Record each command's
real output and time next to the expected one. One mismatch is a finding: stop and write it down, don't work around it.

Before you start: Docker Desktop, or `colima start --arch aarch64 --cpu 4 --memory 8`. On colima, also
`export TMPDIR=$HOME/Mendix/.tmp; mkdir -p $TMPDIR`: colima shares only `~`, and `mendix-gate.sh build` writes its
package to a `mktemp` dir. The Linux CLI folder must be at `~/Mendix/engine/mendix-cli-linux-arm64/mendix`
(`-amd64` on Intel).

| # | Command | Expected (Linux x86_64 output of 2026-11-27, where it exists) |
|---|---|---|
| 1 | `docker info --format '{{.OSType}}/{{.Architecture}}'` | `linux/aarch64` (Intel: `linux/x86_64`) |
| 2 | `docker build --platform linux/arm64 -t ham-linux:11.16.1 -f $T/project-bin/ham-linux.Dockerfile $T/project-bin` | builds; `docker image inspect -f '{{index .Config.Labels "ham.image-rev"}}' ham-linux:11.16.1` prints `2`. Linux: 77 s cold, 955 MB |
| 3 | `P=$PWD/p1; mkdir -p $P; export MENDIX_BIN=$P/bin/mendix-linux MENDIX_APP_PORT=18080; bash $T/bin/init-project.sh $P` | `init: done. ...`; `$P/.mendix-port` holds a port |
| 4 | `cd $P && sh bin/mendix-container.sh up && sh bin/mendix-container.sh up` | `ham-p1 up (MCP <port>, app host 18080 -> 8080, ...)`, then `ham-p1 already running` |
| 5 | `sh bin/mendix-linux --version` | `mendix dev, reading and writing projects as Mendix 11.16.1, MPR v2` (1 s) |
| 6 | `sh bin/mendix-linux download-toolchain` (once; skip if `~/Mendix/engine/mx-home-linux/toolchains.txt` names 11.16.1) | saved under `/mxhome/toolchain/11.16.1`. **UNKNOWN on arm64**: whether the CDN serves a linux-arm64 MxBuild. A refusal here is the finding. |
| 7 | `bash $T/bin/init-project.sh $P --blank KitApp && sh bin/mendix-gate.sh check smoke` | `init: created blank app app/KitApp.mpr`; `GATE check PASS: ... 0 errors` (Linux: 2 s) |
| 8 | `sh bin/mendix-serve.sh start && eval "$(sh bin/mendix-serve.sh env)" && python3 bin/mcp-call.py read "(app-status)"` | `listening on http://127.0.0.1:<port>/mcp ... toolchain container`; a `(read (dry-run) ...)` reply |
| 9 | `python3 bin/mcp-call.py apply "(start-app! 'keep-data)"` (repeat `read "(app-status)"` while it prints `in-progress`), then `curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:18080/` | `(app running (url "http://localhost:8080/") ...)`, then `200` (Linux: 33-64 s) |
| 10 | `sh bin/mendix-gate.sh build smoke; sh bin/mendix-serve.sh stop; sh bin/mendix-container.sh down` | `GATE build PASS (<n>s)` (Linux: 33-60 s). `GATE build FAIL (exit 0` here means the temp dir is not shared (see "Before you start") |

If step 8 or 9 fails with `Component Host failed to start` or `Failed to load platform certificates`, the wrapper
passed a host CA or proxy variable it should have dropped. Note the variable's name (`env | grep -iE 'cert|proxy'`)
and add it to `MENDIX_CONTAINER_ENV_DROP` for the run. On Docker Desktop, set
`MENDIX_HOST_ADDR=host.docker.internal` before step 4 if the app must reach a host database.
