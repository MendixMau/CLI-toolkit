# Linux smoke, Mendix CLI 0.0.7-beta (2026-12-09)

Linux x64 cloud container (4 CPU, 15 GB), no Studio Pro, no Docker daemon. CLI from the release channel
(`install.sh --version 0.0.7-beta`, SHA-256 checked by the script), JDK 25 from the Oracle tarball (sha256 checked),
JDK 21 from apt, MxBuild from `mendix toolchain download`. Kit scripts: branch `field/2026-12` (the upstream catch-up plus
#48/#50). Blank apps made by `bin/init-project.sh --blank`. Calls through `bin/mcp-call.py` (no Claude Code client).

| # | Step | 11.17 (default) | 11.12 (`MENDIX_METAMODEL=11.12`) |
|---|---|---|---|
| 1 | `mendix toolchain download [11.12.8]` | PASS, 8 s, MxBuild 11.17.0 | PASS, MxBuild 11.12.8 |
| 2 | `init-project.sh --blank` | PASS | PASS (`show-version`: 11.12.8) |
| 3 | `mendix-serve.sh start`, `(projects)` | PASS | PASS |
| 4 | `apply` add-entity! + add-attributes! + `(save!)` | PASS (`(saved saved)`, CW8437 no access rule) | PASS |
| 5 | `mendix-gate.sh check` beside the server | PASS, 0 errors, 6 s | **FAIL** CE6208 with JDK 25; PASS with JDK 21 |
| 6 | `mendix-gate.sh build` | PASS, 38 s | **FAIL** "needs Java 21" with JDK 25; PASS with JDK 21, 43 s |
| 7 | `(start-app! 'keep-data)` | PASS, 22 s, `localhost:8080` answers 200, login page renders (Playwright) | PASS, 200 |
| 8 | `(stop-app!)`, `mendix-serve.sh stop` | PASS | PASS |

Found and fixed in the kit on this branch:
- **An 11.12 app needs Java 21, not 25.** `bin/mendix-java.sh` forced 25. It now asks `mendix show-java-version` (stdout is
  the bare major) and resolves that JDK; `resolve_java25` stays as an alias.
- **`mendix-serve.sh env` before the first `start` exported an empty token** (`cat: ...token: No such file`), and every
  client then failed. `env` now creates the token file; `init-project.sh`'s closing line names start first.

Not run: Claude Code over `.mcp.json` in a cloud session (#30: the session starts before the server, so the `mendix`
tools never appear; `bin/mcp-call.py` is the route there, `start-app!` included), journeys beyond a login-page render,
Postgres (no Docker daemon), macOS, Windows.
