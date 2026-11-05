---
name: mendixcli-gotchas
description: Mendix CLI 11.16 (formerly HAM) traps met in practice, each with its fix. Read before the first row of Stage 5, before dispatching a build helper, and when a Mendix CLI call or an app start fails in a way the server skills do not explain.
---

# Mendix CLI gotchas (11.16.0, CLI at ~/Mendix/roostercommissie-runs/engine/mendix-cli-11.16/mendix)

Status per line: **V 11.16** = reproduced on Mendix CLI 11.16.0 + Studio Pro 11.16.0 Beta on 2026-11-05 (blank app);
**rc.10** = seen on HAM rc.10 (Oct 2026), not yet re-checked on 11.16: treat as likely, verify when it bites.
**B-n** = entry n of `~/Mendix/roostercommissie-runs/HAM-BUGS.md` (the night log, with proof). A trap that a release
fixes is deleted here, with a line in CHANGELOG-HAM.md. Ported from
personal-toolkit/ham/skills/ham-gotchas.md and the procureflow-ham-runs findings.

## The binary and the toolchain

- **Use the frozen CLI by full path**: `~/Mendix/roostercommissie-runs/engine/mendix-cli-11.16/mendix`. Never
  `~/.local/share/mendix-ham` (old rc.10, command `ham`) or `~/.local/share/mendix-cli`. The project scripts
  (`bin/mendix-*.sh`) take `MENDIX_BIN` to override. (V 11.16)
- **MxBuild comes from Studio Pro**: `MENDIX_STUDIO_PRO_ROOT=/Applications/Mendix Studio Pro 11.16.0 Beta.app`; the
  project scripts find it. A staged rc.10 toolchain (`MENDIX_TOOLCHAIN=…/toolchain-11.16-rc10`) builds but its
  `app run` fails "Specified 'target' is invalid": don't use it (B-9). Java 25:
  `/Library/Java/JavaVirtualMachines/temurin-25.jdk/Contents/Home`. (V 11.16)
- `mendix help <command>` documents every command; read it instead of guessing a flag. `mendix lisp run -e '<forms>'
  --project App.mpr` (not `-p`); `mendix skills write <dir>` (not `mendix skills <dir>`). (V 11.16, B-7)
- A Mac cannot use `~/.mxcli/mxbuild/11.16.0` (Linux ELF). Linux CLI zips exist (x64, arm64) for a cloud container. (B-10)

## Server and sessions

- **The MCP server serves ONE client.** A client that leaves without an HTTP DELETE of its session blocks the
  server: every later client gets HTTP 409 "already has an agent connected". Claude Code closes its session; a curl
  probe does not. Script probes only through `bin/mcp-call.py` (always DELETEs), and only when no Claude session is
  connected. Fix for a stuck server: `bin/mendix-serve.sh stop && bin/mendix-serve.sh start` (unsaved changes lost,
  so save after every merge). (V 11.16)
- **The server holds the project open for writing.** While it runs, a writable `mendix lisp run` on the .mpr fails
  "already open in another process". These still work, on the SAVED files: `mendix check`, `mendix lisp run --check`,
  `mendix app build`, `mendix app run`. So the gates (`bin/mendix-gate.sh`) and the context pack run beside the
  server; a change must be saved before a gate sees it. (V 11.16)
- **The server log prints the token** ("Token: …", and a ready-made `claude mcp add` line). `bin/mendix-serve.sh`
  keeps it in `.mendix-serve/server.log` (0600, gitignored) and redacts it when it prints; never `cat` that log. (V 11.16)
- **Defer to a running server.** In a harness arm the MCP server belongs to the harness (arm H: its `serve.sh`,
  port 7363, server name `mendix`, token from the harness). `bin/mendix-serve.sh` sees that the port answers and
  does nothing: start is a no-op, status exits 0, stop leaves it alone. Never start a second server on the project
  and never kill one this kit did not start. (kit rule)
- **Subagents share the lead's MCP connection.** All definitions live for the connection and are shared: prefix your
  helper names, check `(definitions)` first. Pass `project` and `branch` on every call (server skill
  `mendix-project`). (from the 11.16 server skills)

## Writing the model

- **`(save!)` and `(merge! …)` are not rolled back when a later form in the same apply fails.** Verified: an apply
  `(add-entity! …) (save!) (car '())` returned the error AND left the entity saved on disk. Rule: `(save!)` is only
  ever the LAST form of an apply, or alone; one `merge!` per apply, then read back. (V 11.16)
- **The security level** is the project security's `securityLevel`:
  `(transform! (car (documents 'ProjectSecurity)) (lambda (root) (with root 'securityLevel 'CheckEverything)))`,
  then `(save!)` in its own apply. `(security (level …))` is the view output of `(security-view)`, not a command;
  the `mendix-security` skill example reads like one. (V 11.16, B-1, B-5)
- **`with` + `append` on a ref list drops the existing parts** (lost 4 of 5 custom settings): read the list, build the
  full new list, write it whole, read back the count. `bin/run-settings.scm` does it this way. (rc.10)
- **`(element …)` prints `(association (broken))` for a valid association index**: check with `(exists? 'M.Assoc)`
  or `entity-view`. (rc.10)
- **Nanoflow decisions made by `create-microflow!` can get Rollback error handling** → CE6035: set
  `errorHandlingType` explicitly, then build. (rc.10)
- **A Marketplace import is not checked by the CLI diagnostics**: 0 errors while MxBuild had 61 CE0463. After an
  import run `(update-widgets! 'Module)` per imported module (named; the bare call skips Marketplace modules), then
  `bin/mendix-gate.sh build`. A widget-only .mpk cannot be imported (exit 117): copy it to `widgets/`. There is no
  Marketplace download: modules come as local .mpk files. (rc.10)
- **The CLI's checks are not MxBuild's.** CE0117, CE2729, CE0495 were caught only by an MxBuild build. That is why
  `bin/mendix-gate.sh build` runs at module close and before every test start. (rc.10)
- First `check-build` after new microflows can report a false CE0108/CE0115; a second build with no change is clean.
  Rerun once before you fix. (rc.10)

## Running the app

- **A blank app from `create-project` cannot run** (V 11.16, `start-app!` and `mendix app run` alike):
  1. exit 111 "Security level should be set to CHECKEVERYTHING" (B-1): set it (above).
  2. exit 104 "Missing microflow constant definitions" (B-2): the runtime reads constants only from the Default
     configuration's custom setting `MicroflowConstants`, not the `Application.Constants` key the CLI writes.
  3. exit 101 "No database type defined" (B-3): once custom settings exist, the dotted DB keys are ignored; set
     custom settings `DTAPMode` D, `DatabaseType` HSQLDB, `DatabaseName`, `ApplicationRootUrl`.
  4. Port in use shows only as a CRITICAL at runtime start, after the full build (B-4): give each project its own
     `runtimePortNumber`/`adminPortNumber` in the Default configuration.
  **Who fixes it:** in a harness arm (arm H) the harness `blank-fix.sh` already did 1-4: do NOT redo it. A project
  made by `bin/init-project.sh --blank` gets 1-3 from init. **What you do:** after every constant change and every
  Marketplace import, send `bin/mendix-constants.sh body` through `apply` (it uses the harness
  `tools/mfconst-sync.scm` when present), then `(save!)` alone, or the next start exits 104 again.
- **`start-app!` exists only in MCP server mode**, not in `mendix lisp run` (B-6). The shell route is
  `mendix app run --project app/App.mpr` (prints the URL, runs until Ctrl-C) = `bin/app-run.sh`.
- **`(start-app! 'keep-data)` is the normal start** (lead only): the first start builds (~10-20 s on a blank app),
  later ones reload or restart with the data kept. It needs the saved project: `(save!)` first. It returns the
  sign-in accounts WITH PASSWORDS: summarise the result (URL, applied), never paste it into a file, report or commit.
  `(application-status)`, `(app-log 'error)`, `(stop-app!)`. Run dir and log: `.mendix-cache/cli/run/`. (V 11.16)
- `bin/app-run.sh` (= `mendix app run`) is the fallback when the MCP route is down: full build each start, empty
  database each start, same port as `start-app!`, so never both. (V 11.16 for the build; ready line see script)
- **Constants leak in logs**: the runtime may log constant values as "Unknown configuration setting" warnings, and
  `MicroflowConstants` holds values in plain text. Read custom settings by name only; filter the Configuration node
  out of an `app-log` read before you quote it. (rc.10)
- **Page bundles lost after a warm rebuild**: rc.10 `check-build` or `start-app!` on a running app rewrote
  `deployment/web` with only `dist/index.js`, so every page failed "An error occurred" (404 `dist/pages/M.P.js`).
  After every start curl one `dist/pages/<Module.Page>.js` for 200; if 404: `(stop-app!)`, move `deployment/web`
  aside (not all of `deployment/`), `(start-app! 'keep-data)`. (rc.10, 18 losses in one run)
- **Two enabled scheduled events stop the runtime** (HOCON "Key … may not be followed by token" in StudioPro.conf):
  keep at most one enabled for local runs. (rc.2)
- **Trial runtime licence**: 6 concurrent sessions; Playwright runs that skip sign-out leak them → HTTP 560 at
  sign-in. The journey lib signs out; a jam is cleared by a restart (`keep-data`). (rc.10)
- A project-root `package.json` with `"type": "commonjs"` breaks MxBuild's web bundle: keep Playwright in `tests/`
  with its own package.json. (rc.10)

## Building

- **`mendix app build --output` next to the project can delete the project folder** (B-8: SharpZipLib exception,
  project folder gone, output in the project's parent). Always `bin/mendix-gate.sh build`: output in a fresh `mktemp -d` outside the project, zip
  (~370 MB) deleted after a pass, project presence checked after every build. (rc.10 incident; V 11.16 build ok in
  a separate dir, 86 s blank app)
