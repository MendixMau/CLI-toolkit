---
name: mendixcli-gotchas-toolchain
description: On-demand part of mendixcli-gotchas.md - CLI folder in container mode, MxBuild/Studio Pro toolchain, download-toolchain, JDK 25, Linux host, the PostgreSQL package route and the old reader-slot leak. Open when installing or moving the engine, or on MML2005, CE6208, a refused toolchain, a package/PostgreSQL run, or MDB_READERS_FULL.
---

# Mendix CLI gotchas: toolchain, install and the packaged app

Moved verbatim from `mendixcli-gotchas.md` (2026-11-27) so a build session does not read install traps it never
hits. Status tags (V 11.16.1, rc.10, UNVERIFIED, B-n) are defined at the top of that file.

## The binary and the toolchain (moved lines)
- **CLI folder moved (Wave 0):** container mode mounts `$MENDIX_ENGINE_DIR/mendix-cli-linux-<amd64|arm64>` with its
  toolchain state in `$MENDIX_ENGINE_DIR/mx-home-linux`; an `mx-home-linux` in the old folder is NOT picked up (an empty
  one is made, the toolchain downloads again): move it too, or set `MENDIX_BIN` / `MENDIX_ENGINE_DIR` / `MENDIX_LINUX_CLI`. (kit rule)
- **Toolchain:** MxBuild must be 11.16.1 or a later 11.16 patch; Studio Pro 11.16.0 Beta is refused (MML2005,
  `create-portable-package`, `run-app`, `(start-app!)`, `(check-build)`), and a project saved by the 11.16.1 CLI is
  refused by the 11.16.0 CLI. `MENDIX_TOOLCHAIN` wins over `MENDIX_STUDIO_PRO_ROOT`. A staged rc.10 toolchain builds
  but `app run` fails "Specified 'target' is invalid" (B-9). `~/.local/share/mendix-cli/toolchains.txt` is shared by
  every CLI build: set `MENDIX_HOME` to a separate folder when you test. (V 11.16.1)
- **`mendix download-toolchain`** (no argument = 11.16.1) is the Linux route to MxBuild: ~820 MB into
  `~/.local/share/mendix-cli/toolchain/`; a Gradle daemon stays after a build (`pkill -f gradle-daemon-main`). It FAILS
  on macOS arm64 (exit 44, the CDN has Linux and Windows only); there `install.sh --toolchain <dir>` takes a dev
  archive. A Mac cannot use `~/.mxcli/mxbuild/11.16.0` (Linux ELF). (V 11.16.1; B-10)
- **Linux host: JDK 25 is mandatory.** Without it `check` fails `CE6208 ... Java 25` and packaging `System Java 25 is
  required`. `apt-get install openjdk-25-jdk-headless`; `bin/mendix-java.sh` finds it (`MENDIX_JAVA_HOME`, `JAVA_HOME`
  if 25, macOS java_home, `/usr/lib/jvm/*25*`, PATH). (V 11.16.1 Linux x64, L-18)
- **Linux host with the native CLI: skip the container** (`MENDIX_BIN=<cli>/mendix`; `mendix-container.sh up` then does
  nothing). The container route is proven on Linux x86_64 only. (V 11.16.1, L-25)

## The packaged app and PostgreSQL (moved from "Running the app")
- **Data survives a restart** (issue #11): PostgreSQL package route (`bin/mendix-postgres-run.sh` twice, same ids) and
  `(start-app! 'keep-data)`. Linux x64, PostgreSQL 16, once (`ham/DB-PERSISTENCE.md`). (V 11.16.1)
- **`run-app` is HSQLDB only**; it ignores `MX_*` / `MXRUNTIME_*` database settings. For PostgreSQL:
  `create-portable-package`, then `bin/mendix-postgres-run.sh <app.zip>`. Never `include file("etc/Default")` in
  `Default.conf`: silently ignored (no logs, no admin user, `560`, "Security level should be set to CHECKEVERYTHING"). (V 11.16.1, L-19/L-20)
## Reader slots (B-37): NOT reproduced on 11.16.1

`lock.mdb` holds 1024 slots; 10 were in use by the server before and after 150 reads, 11 after an apply with `(save!)`
(probe 09-reader-slots). History: on 11.16.0 ~100 calls filled all 126 slots and `(save!)` failed "MDB_READERS_FULL";
only a server restart freed them, and the rest was replayed from the row scripts on a copy. If it returns: count slots
(64-byte slots from offset 128, `<QI` = txnid, pid) before a long session.

## Moved from mendixcli-gotchas.md (2026-11-27, word budget)

- **Constants leak in logs**: the runtime may log constant values as "Unknown configuration setting" warnings, and
  `MicroflowConstants` holds plain text. Read custom settings by name only; filter Configuration out of an `app-log`
  read before you quote it. (rc.10)
- **Page bundles lost after a warm rebuild**: `check-build` or `start-app!` on a running app rewrote `deployment/web`
  with only `dist/index.js` (404 `dist/pages/M.P.js`, "An error occurred"). After every start curl one
  `dist/pages/<Module.Page>.js` for 200; on 404 `(stop-app!)`, move `deployment/web` aside, `(start-app! 'keep-data)`. (rc.10, 18 losses in one run)
- A project-root `package.json` with `"type": "commonjs"` breaks MxBuild's web bundle: Playwright lives in `tests/`. (rc.10)
- **Scheduled events run locally**, two enabled ones too (info CI8436); the Java timer and the two-events stop (rc.2,
  B-11) are not reproduced. A log step writes its expression text literally; the app log covers only the last start.
  Never the `ScheduledEventExecution` custom setting (broke every package build, B-12). (V 11.16.1, probeC 61-64)
