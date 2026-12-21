---
name: mendixcli-gotchas
description: Mendix CLI 11.16 (formerly HAM) traps met in practice, each with its fix. Read before the first row of Stage 5, before dispatching a build helper, and when a Mendix CLI call or an app start fails in a way the server skills do not explain.
---

# Mendix CLI gotchas (11.16.1, CLI at ~/Mendix/engine/mendix-cli/mendix)

Status per line: **V 11.16** = reproduced on Mendix CLI 11.16.0 + Studio Pro 11.16.0 Beta on 2026-11-05 (blank app);
**V 11.16.1 model** = checked on 11.16.1 through `run-lisp`, `check` and MCP only; **UNVERIFIED 11.16.1** = needs a build or run, which this Mac cannot do yet (no MxBuild 11.16.1 for macOS arm64, see the toolchain section); an entry tagged only V 11.16 was seen on 11.16.0 and is not re-checked;
**rc.10** = seen on HAM rc.10 (Oct 2026), not yet re-checked on 11.16: treat as likely, verify when it bites.
**B-n** = entry n of `HAM-BUGS.md` (the night log kept outside this repo, with proof). A trap that a release
fixes is deleted here, with a line in CHANGELOG-HAM.md. Ported from
the author's private ham-gotchas notes and the example-app HAM run findings.

## The binary and the toolchain

- **Use the CLI by full path**: `~/Mendix/engine/mendix-cli/mendix` (11.16.1; `MENDIX_ENGINE_DIR` moves the folder). Never
  `~/.local/share/mendix-ham` (old rc.10, command `ham`) or `~/.local/share/mendix-cli`. The project scripts
  resolve it through `bin/mendix-bin.sh`: `MENDIX_BIN`, then that engine-dir path, then `mendix` on PATH; `bin/mendix-bin.sh` alone
  (or `bin/doctor.sh`) prints the resolved binary and its version. (V 11.16.1)
- **MxBuild comes from Studio Pro**: `MENDIX_STUDIO_PRO_ROOT=/Applications/Mendix Studio Pro 11.16.0 Beta.app`; the
  project scripts find it. A staged rc.10 toolchain (`MENDIX_TOOLCHAIN=…/toolchain-11.16-rc10`) builds but its
  `app run` fails "Specified 'target' is invalid": don't use it (B-9). Java 25:
  `/Library/Java/JavaVirtualMachines/temurin-25.jdk/Contents/Home`. (V 11.16)
- **0.0.11-beta put every command in a group, with no aliases** ("unknown command check"): `app check|create|build|run|test`,
  `script run|check|repl|format`, `mcp serve`, `skills list|show|search`, `legacy <mx command>` (`show-java-version`,
  `merge`, `module-import`, `convert`, ...), `engines`. `MENDIX_ENGINE`/`--engine` replace `MENDIX_METAMODEL`/`--metamodel`,
  which 0.0.11 ignores without a word. Gone: `--legacy`, `--rich`, `MENDIX_OUTPUT`, `--ham-codes`, `export-skills`,
  `show-conversion-diagnostics`. The bin/ scripts pick either form (`mendix_cmds` in `bin/mendix-bin.sh`). Scheme:
  `diagnostics-of` is `diagnostics`, `allow-page!`/`allow-microflow!` are `allow!`, `branch!`/`merge!` are
  `create-branch!`/`merge-branch!`, `replace-microflow!` is `set-microflow!`, `(projects)` is `(apps)`, `load-project` is
  `open-app!`; the MCP argument `project` is `app`; a save ends `(saved #t)`, not `(saved saved)`. Lines below keep the
  command names of the version they were verified on. (V 0.0.11-beta, 2026-12-16)
- **Mendix 11.18 (new apps) needs nothing new**: JDK 25 as 11.16/11.17, MxBuild `toolchain download 11.18.0`. An 11.17 app
  is not upgraded: the CLI picks its engine from the app, and a save keeps 11.17.1. (V 0.0.11-beta, 2026-12-21)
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
- **Linux host (x64 or arm64): JDK 25 is mandatory.** Without it `check` fails `CE6208 ... Java 25` and packaging fails `System Java 25 is required`.
  Fix: `apt-get install openjdk-25-jdk-headless`; the scripts find it through `bin/mendix-java.sh` (the major per app, see Server and sessions). (V 11.16.1 Linux x64, L-18)
- **Linux host with the native CLI: skip the container.** `MENDIX_BIN=<cli>/mendix`; `mendix-container.sh up` then does nothing. The container route was written for macOS + colima; it is proven on Linux x86_64 only (macOS/colima and arm64 unproven). (V 11.16.1, L-25)
- A Mac cannot use `~/.mxcli/mxbuild/11.16.0` (Linux ELF), and 11.16.1 has no macOS arm64 MxBuild download. Linux CLI zips exist (x64, arm64) for a cloud container. (B-10)

- **CLI folder moved (Wave 0):** the scripts look for the CLI at `$MENDIX_ENGINE_DIR/mendix-cli/mendix` (default `~/Mendix/engine/mendix-cli/mendix`) and container mode mounts `$MENDIX_ENGINE_DIR/mendix-cli-linux-<amd64|arm64>` with its toolchain state in `$MENDIX_ENGINE_DIR/mx-home-linux` (an existing `mx-home-linux` in the old folder is NOT picked up: `mkdir -p` makes an empty one, so the toolchain downloads again; move it too). A CLI still in an older folder is not found: move it or set `MENDIX_BIN` / `MENDIX_ENGINE_DIR` / `MENDIX_LINUX_CLI`. (kit rule)

## Server and sessions

- **A cloud session that is already running never gets the `mendix` MCP tools** (#30): `.mcp.json` is read when Claude Code
  starts, before `bin/mendix-serve.sh start`. Use `python3 bin/mcp-call.py read|apply '<forms>' --project <App>` from the shell,
  the data-keeping start included; it reads `.mendix-port` and the token file itself (no `eval`) and closes its session, so
  the next call is not refused with 409 (V 0.0.7-beta, 2026-12-09).
- **An 11.12 app needs JDK 21** (CE6208, "needs Java 21"); 11.16+ needs 25. `bin/mendix-java.sh` reads
  `mendix show-java-version` and picks it (V 0.0.7-beta, 2026-12-09).

- **The MCP server serves ONE client.** A client that leaves without an HTTP DELETE of its session blocks the
  server: every later client gets HTTP 409 "already has an agent connected". Claude Code closes its session; a curl
  probe does not. Script probes only through `bin/mcp-call.py` (always DELETEs), and only when no Claude session is
  connected. Fix for a stuck server: `bin/mendix-serve.sh stop && bin/mendix-serve.sh start` (unsaved changes lost,
  so save after every merge). (V 11.16)
- **The server holds the project open for writing.** While it runs, a writable `mendix script run` on the .mpr fails
  "already open in another process (PID)". These still work, on the SAVED files: `mendix app check`, `script run --dry-run`,
  `app build`, `app run` (11.16.0 verified; on 11.16.1 `mendix-gate.sh check` and `build` both PASSED beside a live server and a running app, saved model, Linux 2026-11-18, but L-23 below says stop the server: when in doubt stop it). So the gates (`bin/mendix-gate.sh`) and the context pack run beside the
  server; a change must be saved before a gate sees it. (V 11.16)
- **11.16.0: the server log printed the token. 11.16.1 does not** ("Token: the one MENDIX_MCP_TOKEN gives."): the token
  comes from `--token`, `MENDIX_MCP_TOKEN` or the `mcp-token` file in `MENDIX_HOME`. `bin/mendix-serve.sh` still keeps the
  log 0600 and redacts. (V 11.16.1)
- **Defer to a running server.** In a harness arm the MCP server belongs to the harness (arm H: its `serve.sh`,
  port 7363, server name `mendix`, token from the harness). `bin/mendix-serve.sh` sees that the port answers and
  does nothing: start is a no-op, status exits 0, stop leaves it alone. Never start a second server on the project
  and never kill one this kit did not start. (kit rule)
- **Subagents share the lead's MCP connection.** All definitions live for the connection and are shared: prefix your
  helper names, check `(definitions)` first. Pass `project` and `branch` on every call (server skill
  `mendix-project`). (from the 11.16 server skills)

## Writing the model

- **`(save!)` and `(merge-branch! …)` are not rolled back when a later form in the same apply fails.** Verified: an apply
  `(add-entity! …) (save!) (car '())` returned the error AND left the entity saved on disk. Rule: `(save!)` is only
  ever the LAST form of an apply, or alone; one `merge-branch!` per apply, then read back. (V 11.16)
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
- **Marketplace import** (model side verified on 11.16.1 with UserCommons.mpk): Mendix CLI cannot search or download
  the Marketplace: download the .mpk from the Marketplace website by hand. Import with `(import-module! "x.mpk")` through
  `apply` (0.0.7-beta `describe`, not run: it saves), or with the server stopped `mendix legacy module-import <file.mpk> <App.mpr>`
  (mpk first, project second; own exit codes 111, 112, 114, 117, 119, 121, 125, 126, 129, 208, 303, 308, 313, 314).
  Import dependencies first (UserCommons alone leaves 18 errors, it needs
  CommunityCommons). Then `(update-widgets! 'Module)` per module (named) and `(update-design-properties! 'Module)`
  (clears CE6087), then `(save!)`: 0 errors. On 11.16.1 `check` DOES report CE0463 and CE6087 (11.16.0 showed 0 errors
  while MxBuild had 61 CE0463), so the diagnostic gap is closed, but keep `bin/mendix-gate.sh build`. A widget-only .mpk
  cannot be imported (exit 117): copy it to `widgets/`. (V 11.16.1 model; build side UNVERIFIED)
- **`create-published-rest-service!` strips every operation microflow parameter's `variableType`** (CE7701 "The
  required property variableType holds nothing") and publishes `System.HttpRequest` as a query parameter (CE0847).
  Repair in the same apply: `set-microflow!` per operation microflow, remove the HttpRequest operation parameter;
  form in `mendixcli-idioms.md`. The service answers at `/<location>/...`, no `/rest/` added. (V 0.0.7-beta, 2026-12-09)
- **The CLI's checks are not MxBuild's.** CE0117, CE2729, CE0495 were caught only by an MxBuild build. That is why
  `bin/mendix-gate.sh build` runs at module close and before every test start. (rc.10)
- **`mendix app check` does not check XPath or association paths**: row gates read 0 errors where MxBuild found 17 (CE0161
  `System.owner` without `hasOwner`, CE0117). `bin/mendix-gate.sh build` after every row that writes an access rule or
  XPath; the fix forms: build loop, "When MxBuild runs". (V 0.0.7-beta, 2026-12-09)
- First `check-build` after new microflows can report a false CE0108/CE0115; a second build with no change is clean.
  Rerun once before you fix. (rc.10)

- **Model secrets**: every password a row substitutes (demo users, a REST service account, constant defaults) is model
  content and is committed with `app/`; `(set-demo-users! #f)` leaves it (sampleappa: 10 commits). Before committing the
  app folder: real values out, `CHANGE-ME-*` placeholders in, grep proves 0 hits (dispute: 17 hits in 5 models, then a
  scrubbed snapshot). Build loop, "Demo passwords". (V 0.0.7-beta)
- **The template's `adminPassword` is a placeholder only**: the real MxAdmin password is `runtime.adminUser.password` per
  environment (sampleappa: runtime value 200, model value 401; V 11.17). A literal in ProjectSecurity ships to every deployment.
- **A probe that "refuses" needs a positive control.** 11.17 strict mode has no raw `commit`/`delete` client action (560),
  and a crafted /xas/ call without the CSRF token gets 401 for every role, so a test accepting 401/560 passed for all
  (sampleappa T-21, purchase-requests T-19). Replay a captured call in the same session as the RIGHT role first; it must succeed.
- **Options after `--` are file names**: `grep -rlF -- "$V" app/ --exclude-dir=x` exits 2, which `if grep` reads as "not
  found", so a leak scan passed with no check. Options before `--`; run every scan once on a value known to be there. (sampleappa)
- **Never `<cmd> | grep -q` under `set -o pipefail`**: grep exits on the first match, the writer dies of SIGPIPE, the
  pipeline fails and `set -e` stops the script mid-way (a demo script died after writing the secret, before clearing it).
  Capture, then match: `out=$(python3 bin/mcp-call.py apply ...); case "$out" in *saved*) ;; *) exit 1 ;; esac`. (2026-12-09)

## Running the app

- **A blank app from `create-project` cannot run** (V 11.16.0, `start-app!` and `app run` alike; on 11.16.1 a blank app made by `init-project.sh --blank` started with `(start-app! 'keep-data)` in 32 s on Linux, 2026-11-18, V 11.16.1; keep init's fixes):
  1. exit 111 "Security level should be set to CHECKEVERYTHING" (B-1): set it (above).
  2. exit 104 "Missing microflow constant definitions" (B-2): the runtime reads constants only from the Default
     configuration's custom setting `MicroflowConstants`, not the `Application.Constants` key the CLI writes.
  3. exit 101 "No database type defined" (B-3): once custom settings exist, the dotted DB keys are ignored; set
     custom settings `DTAPMode` D, `DatabaseType` HSQLDB, `DatabaseName`, `ApplicationRootUrl`. Dev only: the package
     copies them, its overrides and the model admin password; only `mendix-gate.sh build release` strips them (3 builds
     shipped DTAPMode D packages; the judge signed in with the 1-char dev admin password).
  4. Port in use shows only as a CRITICAL at runtime start, after the full build (B-4): give each project its own
     `runtimePortNumber`/`adminPortNumber` in the Default configuration.
  **Who fixes it:** in a harness arm (arm H) the harness `blank-fix.sh` already did 1-4: do NOT redo it. A project
  made by `bin/init-project.sh --blank` gets 1-3 from init. **What you do:** after every constant change and every
  Marketplace import, send `bin/mendix-constants.sh body` through `apply` (it uses the harness
  `tools/mfconst-sync.scm` when present), then `(save!)` alone, or the next start exits 104 again.
- **`start-app!` is also listed by `run-lisp` on 11.16.1** (MCP-only on 11.16.0, B-6); both refuse without MxBuild 11.16.1
  (MML2005); with it (`mendix download-toolchain`) `start-app!` works (V 11.16.1, Linux). Use MCP for the normal start. The shell route is `mendix app run app/App.mpr` (prints the URL, runs until
  Ctrl-C). (V 11.16.1 for the refusal)
- **The normal start keeps the data** (lead only). 0.0.11: `(start-app!)` (keeping data is the default; `'keep-data`
  is refused, MML2002), answering `applied reload` ~7 s, `restart` ~20 s, `styling` 0.4 s. 11.16.x: `(start-app! 'keep-data)`;
  a bare `(start-app!)` there empties the database (`ham/SMOKE-LINUX-11.16.1.md`). The first start builds (~10-60 s). It needs the saved project: `(save!)` first. It returned the
  sign-in accounts WITH PASSWORDS on 11.16.0 (on 11.16.1 the result lists only the user names, no passwords: V 11.16.1): summarise the result (URL, applied), never paste it into a file, report or commit.
  `(app-status)`, `(app-log 'error)`, `(stop-app!)`. Run dir and log: `.mendix-cache/cli/run/`. (V 11.16)
- `mendix app run <mpr>` is the fallback when the MCP route is down: full build each start, empty
  database each start, same port as `start-app!`, so never both. (V 11.16 for the build; ready line see script)
- **Constants leak in logs**: the runtime may log constant values as "Unknown configuration setting" warnings, and
  `MicroflowConstants` holds values in plain text. Read custom settings by name only; filter the Configuration node
  out of an `app-log` read before you quote it. (rc.10)
- **Page bundles lost after a warm rebuild**: rc.10 `check-build` or `start-app!` on a running app rewrote
  `deployment/web` with only `dist/index.js`, so every page failed "An error occurred" (404 `dist/pages/M.P.js`).
  After every start curl one `dist/pages/<Module.Page>.js` for 200; if 404: `(stop-app!)`, move `deployment/web`
  aside (not all of `deployment/`), start again (data-keeping form above). (rc.10, 18 losses in one run)
- **Two enabled scheduled events stop the runtime** (11.16.1: `set-scheduled-event!` accepts them with only info CI8436; whether the HOCON bug is fixed is UNVERIFIED, no run possible; keep one enabled until tested) (HOCON "Key … may not be followed by token" in StudioPro.conf):
  keep at most one enabled for local runs. (rc.2)
- **Trial runtime licence**: 6 concurrent sessions; Playwright runs that skip sign-out leak them → HTTP 560 at
  sign-in. The journey lib signs out; on 0.0.7-beta the seats survive a data-keeping restart: only an empty-database start
  (`(stop-app!)`, then `(start-app!)`) frees them (sampleappb). (rc.10)
- A project-root `package.json` with `"type": "commonjs"` breaks MxBuild's web bundle: keep Playwright in `tests/`
  with its own package.json. (rc.10) A preinstalled Playwright (cloud containers) is used as is: no `npm install`, which
  adds a version whose browsers are not installed (sampleappa); init and sync say which one node resolves.
- **A phone on an offline profile**: every entity its pages read needs an offline entity config, else the page calls the
  server offline (sampleappb, nothing flagged it). On 11.12 `index.html?profile=Responsive` is ignored while a cached
  offline session exists (`localStorage.session`): give the phone user a way into the online app and a journey at 390 px.
- **`(app-trace N)` returns at most the newest 50 traces, whatever N** (V 0.0.7-beta and 11.16.1: 110 runs, then
  `(length (app-trace 500))` = 50). A before/after count of `M.F` over a full window stays flat (50 of 50 before and
  after one more run): a flat count proves nothing then; read the newest trace (`(app-trace 1)`) right after the step.
- **Demo users do not exist in a release package** (DTAPMode P after the gate's strip, HSQLDB): journeys and the demo
  walkthrough there need real accounts, e.g. created by the admin (sampleappb). (V 0.0.7-beta)
- **A REST Basic-auth service user has `WebServiceUser` false** (API role only): with true, every call is 401 (dispute).
- **Anonymous access + the template home page**: an anonymous API role makes "Welcome to your homepage" the landing page
  at `/` (dispute: 4 of 5 apps). Make the default home page the sign-in, or not viewable by the anonymous role.

## Building

- **`mendix app build` (`create-portable-package` on 0.0.4 to 0.0.7) next to the project can delete the project folder** (B-8: SharpZipLib exception,
  project folder gone, output in the project's parent). Always `bin/mendix-gate.sh build`: output in a fresh `mktemp -d` outside the project, zip
  (~370 MB) deleted after a pass, project presence checked after every build. (rc.10 incident; V 11.16 build ok in
  a separate dir, 86 s blank app)

## Found in arm H (2026-11-06)

- **FIXED on 11.16.1 (model side): JSON structure, import/export mapping, Send REST request.** `create-json-structure!`,
  `create-import-mapping!`, `create-export-mapping!`, `create-consumed-rest-service!` with `send-rest`, and
  `create-published-rest-service!` exist and ran clean in `run-lisp` (published REST: repair it, see Writing the model); prefer them to the Java route below, which was the
  11.16.0 workaround (runtime behaviour UNVERIFIED 11.16.1). Old text: a working route is a Java
  action pair written on disk (`javasource/<module>/actions/X.java`, class `extends UserAction<T>`, constructor
  `(IContext context, java.lang.String _param)`) declared with `create-java-action!`: one does the HTTP GET, one flattens
  JSON into a non-persistent row entity. MxBuild compiles them (gate build PASS). (V 11.16)
- **Login widgets are refused on web pages**: LoginIdTextBox, PasswordTextBox, ValidationMessage, LoginButton give
  CE0572 (React client) and CE6086. The sign-in screen is `theme/web/login.html`; keep its element ids
  (usernameInput, passwordInput, loginButton, loginMessage); the runtime's login_i18n.js re-labels it ("Aanmelden"). (V 11.16)
- **`mx.data.get` is disabled in Strict Mode**: a Playwright data probe through the client API fails; prove entity
  access on a page that lists the data, as the role. (V 11.16)
- **`bin/row.sh dry` reads the SAVED model**: after a merge or apply that is not saved yet, a dry run of the next row
  fails on documents only the unsaved state has (MML5009 "#f is not an element selector" for a missing folder). Save
  first, or dry-run through `mcp__mendix__read`. (V 11.16)
- **Shared-connection definitions**: `define` of a name twice in one script is MML1007; a helper's definitions stay
  on the connection, so prefix them per row. (V 11.16)
- **An enabled scheduled event does not run locally** (B-11; 11.16.0 only: on 0.0.7-beta with an 11.12 app a plain
  enabled event ran every minute under `start-app!`, sampleappb T-03): "Synchronizing scheduled events: None" in the start log.
  Custom settings `ScheduledEventExecution` SPECIFIED + `MyScheduledEvents` make the runtime run them, BUT then every
  MxBuild package build fails "Argument_AddingDuplicateWithKey, ScheduledEventExecution" (or MyScheduledEvents) (B-12).
  Working route: no such custom settings; a Java action timer (`java.util.concurrent.ScheduledExecutorService`,
  `Core.microflowCall(name).execute(Core.createSystemContext())`) started from the after-startup, one per microflow
  (arm H, a planner-start microflow); keep the scheduled-event documents disabled for the portal. (V 11.16)
- **Unquoted `[%CurrentDateTime%]` inside an XPath passes `mendix app check` but fails MxBuild** (CE0161 "Error(s) in XPath
  constraint"): write `[RevertibleUntil > '[%CurrentDateTime%]']`. Run `bin/mendix-gate.sh build` after any XPath with a
  token. (V 11.16, arm H rows 52, 62, 64)
- **MxBuild regenerates the Java action skeleton** (keeps imports and the USER/EXTRA CODE blocks): an `(Object E)` or
  `(List E)` parameter becomes a proxy field (`voortoets.proxies.Toetsing`), so user code uses `Param.getMendixObject()`;
  a hand-written `IMendixObject` field breaks the compile. (V 11.16, row 38)
- **A Java action that writes for a microflow must use the caller's transaction**: `Core.createSystemContext()` is a new
  transaction and cannot see what the calling microflow committed (FK violation "foreign key no parent"); use
  `getContext().createSudoClone()` for all-rights reads/writes in the same transaction. (V 11.16, row 48)
- **`complete-task` (a `SetTaskOutcomeAction`) refuses a task not assigned to the current user** ("de taak is niet aan jou toegewezen"):
  set `System.WorkflowUserTask_Assignees` to a list holding `$currentUser` (change + commit) first. (V 11.16, row 50)
- **A one-to-one association with owner Both to another module's entity makes that entity's access rules stale**
  (CE0066 in the other module after the merge): `(for-each update-access-rules! (map (lambda (r) (owner-of r 'Entity))
  (stale-access-rules (unit 'DomainModel 'M))))`. (V 11.16, row 47)
- The "first build after new microflows reports a false CE0108" line above is reproduced on 11.16 (row 40: 20 CE0108,
  clean on the rebuild with no change).

## Found in arm H fix round 1 (2026-11-06)

- **The MCP server leaks LMDB reader slots (B-37).** After ~100 read/apply calls (lead + 2 helpers) all 126 slots of
  `app/.mendix-cache/cli/cache/*/lock.mdb` belong to the live server PID and `(save!)` fails "MDB_READERS_FULL". Count
  them before a long session and before each save: read lock.mdb as 64-byte slots from offset 128, `<QI` = txnid, pid.
  `unload-project!` and moving the cache dir aside do NOT free them (the server keeps its env object); only a server
  restart does, and in a harness arm the server is not yours. **Route that worked:** the failed `(save!)` had already
  written main (check with `mendix script run --dry-run` + `mendix app check`); for the rest, copy the model files to
  `build/work-app/` (rsync without deployment, .mendix-cache, theme-cache, App.mpr.lock), run the row script there with
  `mendix script run build/work-app/App.mpr <file>` + `(save!)` last, gate the copy, rsync `mprcontents/` and
  `App.mpr` back (`--delete`), gate the project. Run the app with `mendix app run` (empty database). Keep every change in a
  script file so a lost in-memory branch can be replayed. (V 11.16, B-37)
- **`bin/mendix-gate.sh build` rewrites the project's `deployment/web`.** A runtime that is still running the previous
  model then answers new page bundles with "Executing runtime operation failed for security reasons". Restart the app
  right after a build gate before any browser test. (V 11.16)
- **A Marketplace module refuses writes** ("updating it replaces this change"): wrap one deliberate change in
  `(allow-marketplace-writes ...)` and record that a module update drops it. (V 11.16)
- **`set-microflow!` (0.0.7: `replace-microflow!`) drops every step the notation leaves out, silently.** A build helper "gated" the after-startup flow
  on a demo constant by writing a new body from an older script and lost the roster start-up, the rule-value seed and all
  four planner timers; check, build and five journeys stayed green, only a backend-down test exposed it (no `Scheduler:` line
  in the start log). Rule: a change to an existing flow starts from its CURRENT `microflow-view` and edits that; the lead
  compares step counts of every replaced flow against the last commit before merging (a git worktree of that commit +
  `mendix script run --dry-run --value -e "(microflow-view 'M.F)"`), and reads the start log for the after-startup's own log
  lines after every start. (V 11.16, arm H fix round 1)

## Found on Linux x64 (smoke run 2026-11-18, 11.16.1; learnings L-19..L-23)

- `(set-security-level! 'Off)` fails `MML2002`; it wants the lowercase symbol `'off`. (V 11.16.1, L-22)
- A demo-user password under 12 characters fails `CW8465`: use 12+. `bin/mendix-postgres-run.sh` refuses a short `MX_ADMIN_PASSWORD` for the same reason. (V 11.16.1, L-22)
- The trial licence caps concurrent sessions; the app answers HTTP `402` once the cap is hit: restart the runtime, do not retry in a loop. (V 11.16.1, L-22)
- `app build` (`create-portable-package`) refuses an output file that exists: `bin/mendix-gate.sh build` uses a fresh `mktemp` dir; delete or rename the file when calling it by hand. (V 11.16.1, L-21)
- Stop the MCP server before `app check`, `app run` or packaging when the same `.mpr` is involved: the single-opener rule holds on 11.16.1 (`bin/mendix-serve.sh stop`; save first). (V 11.16.1, L-23)
- `app run` is HSQLDB only; it ignores `MX_*` / `MXRUNTIME_*` database settings. For PostgreSQL package with `app build`, then `bin/mendix-postgres-run.sh <app.zip>`. Never `include file("etc/Default")` in `Default.conf`: silently ignored (no logs, no admin user, errors `560` / "Security level should be set to CHECKEVERYTHING"). (V 11.16.1, L-19/L-20; the helper ran a blank app on PostgreSQL 16 on Linux x64: login page and admin login worked; persistence across a restart: see the next row)
- **Seed data and run a microflow on a running app (V 11.16.1, Linux 2026-11-18).** `(run-microflow! 'Mod.Flow)` through `apply`, microflow with no parameters, runs as the system user and answers `(finished (ms 18.65))` or `(failed "message" (ms n))`. Seed with a seed microflow plus that call. It returns no data: to read data back, write an assert microflow that fails (`parseInteger('...found ' + toString($n))` in a branch; an error end event straight after a decision is CE0710, it must sit in an error-handling branch) and read `finished` vs `failed`. Only on an app started by `start-app!` (tracing agent); the packaged app from `bin/start` has none: seed that one with an after-startup microflow (RuntimeSettings `afterStartupMicroflow`) or psql. Evidence: `ham/SMOKE-LINUX-11.16.1.md`.
- **`.mcp.json` from `init-project.sh` works with Claude Code** (2.1.327, V 11.16.1): `${MENDIX_MCP_URL}` and the Bearer header expand from the environment (`eval "$(bin/mendix-serve.sh env)"; export MENDIX_MCP_URL MENDIX_MCP_TOKEN`), and plain `claude -p` in the project reads `read`/`apply` with no `--mcp-config`. In interactive `claude`, `claude mcp list` shows the project server as "Pending approval" until it is approved once. The server's own skill makes the agent ask before the first write: an unattended prompt must state the decisions (module, access, names). `KitApp` (the project name) is not a module: the blank app's modules are Administration, MyFirstModule and the Marketplace ones.
- **Helper branch flow works** (V 0.0.11-beta, 2026-12-16): `(create-branch! 'h-x)` answers `(branch-created h-x (from main))`, `apply --branch h-x` with `(add-entity! 'Mod 'E)` `(add-attributes! 'Mod.E '((Label String)))`, `(merge-branch! 'h-x 'check)` answers `(branch-merge-checked h-x (conflicts 0))`, `(merge-branch! 'h-x)` `(branch-merged h-x ...)`, then `(save!)` alone. 0.0.7 and 11.16.1: `branch!`, `merge!`, answers `(mergeable h-x)`. `add-entity!` with a bare symbol is MML1003.
- **`mendix toolchain download [<version>]`** (`download-toolchain` on 11.16.1) is the Linux route to MxBuild: ~820 MB into `~/.local/share/mendix-cli/toolchain/`. After a build a Gradle daemon (java, from that folder) stays running: `kill $(pgrep -f gradle-daemon-main)` when done (the project settings deny `pkill`). (V 11.16.1)
- **Data survives a restart on 11.16.1, on both routes (issue #11, V 11.16.1, Linux 2026-11-18).** PostgreSQL package route: row id and `System.User` ids identical after stop/start (`bin/mendix-postgres-run.sh` twice on the same package dir and database). Dev route: `(start-app! 'keep-data)` keeps the built-in database; an empty one needs `(stop-app!)`, then `(start-app!)` (on 0.0.7-beta a plain `(start-app!)` on a running app is a restart that keeps the data: sampleappb, purchase-requests). Evidence and limits: `ham/DB-PERSISTENCE.md`. (Observed once, Linux x64, PostgreSQL 16; macOS and other Postgres majors not tested.)
