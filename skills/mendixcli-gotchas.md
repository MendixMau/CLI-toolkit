---
name: mendixcli-gotchas
description: Mendix CLI 11.16 (formerly HAM) traps met in practice, each with its fix: toolchain, server, app start, build, and the field traps HAM's own skills do not state. Read before the first row of Stage 5, before dispatching a build helper, and when a Mendix CLI call or an app start fails in a way the server skills do not explain.
---

# Mendix CLI gotchas (11.16.1, CLI at ~/Mendix/engine/mendix-cli/mendix)

HAM's own skills (`(skill 'mendix)` and those it names) are the manual for forms and platform rules; an entry they now
state is removed here. Status per line: **V 11.16.1** = seen on 11.16.1 (*probe* = the CLI probe of 2026-11-26, its
output file named; *build1* = the field build of 2026-11-26, its FINDINGS F-n); **V 11.16** = seen on 11.16.0 +
Studio Pro 11.16.0 Beta, not re-checked; **rc.10** = HAM rc.10 (Oct 2026), not re-checked; **UNVERIFIED** = recorded,
never run. **B-n** = entry n of `HAM-BUGS.md` (the night log kept outside this repo). A trap a release fixes is deleted,
with a line in CHANGELOG-HAM.md.

## The binary and the toolchain

- **Use the CLI by full path**: `~/Mendix/engine/mendix-cli/mendix` (`MENDIX_ENGINE_DIR` moves the folder). Never
  `~/.local/share/mendix-ham` (rc.10, command `ham`) or `~/.local/share/mendix-cli`. The scripts resolve it through
  `bin/mendix-bin.sh` (`MENDIX_BIN`, then the engine-dir path, then PATH); `bin/doctor.sh` prints it. (V 11.16.1)
- **CLI folder moved (Wave 0):** container mode mounts `$MENDIX_ENGINE_DIR/mendix-cli-linux-<amd64|arm64>` with its
  toolchain state in `$MENDIX_ENGINE_DIR/mx-home-linux`; an `mx-home-linux` in the old folder is NOT picked up (an empty
  one is made, the toolchain downloads again): move it too, or set `MENDIX_BIN` / `MENDIX_ENGINE_DIR` / `MENDIX_LINUX_CLI`. (kit rule)
- `mendix <command> --help` documents every command; `mendix show-skill <name>` prints one HAM skill (probe
  03-show-skill). 11.16.1 names: `run-lisp MPR [SCRIPT] [-e forms]` (project positional; `--project`/`-p` gone; `-n` =
  `--dry-run`), `check-lisp SCRIPT --mpr-file MPR`, `format-lisp`, `run-mcp-server MPR [--http --port N]`, `run-app MPR`,
  `create-portable-package MPR -o x.zip`, `export-skills <dir>`, `show-toolchain|find-toolchain|set-toolchain`,
  `download-toolchain`. Documented exits 0, 100, 111, 200, 300, 400, but `run-lisp` exits **44** on every script error
  (probe 03-run-lisp-exit); `check` returns a bitmask (1 errors, 2 warnings, 4 deprecations, 8 best practice) of the
  severities it SHOWS, so a warning counts only with `-w` (probe 02-positive-control); the gate uses `--gnu --fail-on error`. (V 11.16.1)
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

## Server and sessions

- **One client at a time: NOT reproduced on 11.16.1.** A second HTTP session initialised, read and applied while the
  first stayed open without a DELETE; both writes landed (revisions 9, 10, 11) (probe 09-concurrency-409,
  09-concurrency-two-sessions). History: on 11.16.0 a client that left without a DELETE made every later one get HTTP
  409 "already has an agent connected". `bin/mcp-call.py` still DELETEs its session.
- **Definitions are per HTTP session** (probe 09-concurrency-definitions): a helper on its own session does not see the
  lead's `define`; subagents on the lead's connection share every name. Pass `project`, `branch` and `agent` on every
  call (HAM mendix-project SKILL.md:13-20). Rule: `mendixcli-lisp-rules.md` rule 6.
- **The server holds the project open for writing.** Beside it a writable `mendix run-lisp` is refused, exit 44,
  "already open in another process (PID)"; `run-lisp -n` and `mendix check` work, exit 0, on the SAVED files (V 11.16.1,
  probe 09b-writer-beside-server); so do the gate's `check` and `build` (`ham/SMOKE-LINUX-11.16.1.md` step 10). So save
  before a gate, and stop the server (`bin/mendix-serve.sh stop`, save first) for a writable `run-lisp`. `run-app`
  beside a server: UNVERIFIED 11.16.1.
- **The token** comes from `--token`, `MENDIX_MCP_TOKEN` or `mcp-token` in `MENDIX_HOME`, and is never printed on
  11.16.1 (11.16.0 printed it in the log). `bin/mendix-serve.sh` keeps its log 0600 and redacts. (V 11.16.1)
- **Defer to a running server.** In a harness arm the server belongs to the harness; `bin/mendix-serve.sh` sees the
  port answer and does nothing. Never start a second server on the project, never kill one this kit did not start. (kit rule)
- **`.mcp.json` is a stdio launcher** (`{"type":"stdio","command":"sh","args":["bin/mendix-mcp.sh"]}`, issue #30): it
  runs `bin/mendix-serve.sh start` and relays; initialise, `tools/list` (read, apply) and a `read` answered through it
  against the real 11.16.1 server (V 11.16.1, probe 10-stdio-launcher); plain `run-mcp-server` on stdio exits on EOF
  (probe 10-stdio). Tools missing: `bin/mendix-serve.sh status`, then the launcher's stderr in `/mcp`. In interactive
  `claude` the project server shows "Pending approval" until approved once. `bin/mcp-call.py` needs
  `eval "$(bin/mendix-serve.sh env)"`. HAM asks before the first write: an unattended prompt must state the decisions.

## Writing the model

- **`(save!)` and `(merge! …)` are not rolled back when a later form fails** (V 11.16.1, probe 07-save-mid-apply;
  `mendixcli-lisp-rules.md` rule 10).
- **`(element …)` printed `(association (broken))` for a valid association index**: check with `(exists? 'M.Assoc)`
  or `entity-view`. (rc.10)
- **Marketplace import**: download with `~/.local/bin/mxcli marketplace download <id>` (needs a PAT); import with
  `mendix module-import <file.mpk> <App.mpr>` (mpk first; own exit codes 111, 112, 114, 117, 119, 121, 125, 126, 129, 208,
  303, 308, 313, 314) or HAM's `(import-module! "path/M.mpk")` in its own apply (HAM mendix-integrations
  marketplace-modules.md:3-10). Dependencies first (UserCommons alone leaves 18 errors: it needs CommunityCommons). Then
  `(update-widgets! 'Module)` and `(update-design-properties! 'Module)` (clears CE6087), `(save!)`. 11.16.1 `check`
  reports CE0463/CE6087 (11.16.0 did not); keep `bin/mendix-gate.sh build`. (V 11.16.1 model; build UNVERIFIED)
- **The CLI's checks are not MxBuild's** (HAM says so too): CE0117, CE2729, CE0495 were caught only by MxBuild, so
  `bin/mendix-gate.sh build` runs at module close and before every test start. (rc.10)
- **The first build after new microflows can report a false CE0108/CE0115**; a second build with no change is clean.
  Rerun once before you fix. (rc.10; V 11.16 arm H row 40: 20 CE0108, clean on the rebuild)
- **Unquoted `[%CurrentDateTime%]` inside an XPath passes `mendix check` but fails MxBuild** (CE0161): write
  `[RevertibleUntil > '[%CurrentDateTime%]']`, and build after any XPath with a token. (V 11.16, arm H rows 52, 62, 64)
- **A one-to-one association with owner Both to another module's entity makes that entity's access rules stale**
  (CE0066 there after the merge): `(for-each update-access-rules! (map (lambda (r) (owner-of r 'Entity))
  (stale-access-rules (unit 'DomainModel 'M))))`. (V 11.16, arm H row 47)
- **`replace-microflow!` drops every step the notation leaves out, silently** (V 11.16.1, probe 07-replace-microflow).
  Field case: a helper rewrote an after-startup flow from an older script and lost the roster start-up, a seed and four
  timers; check, build and five journeys stayed green, only a backend-down test showed it. Rule: start from the CURRENT
  `microflow-view`; the lead compares step counts of each replaced flow with the last commit (`mendix run-lisp --dry-run
  --value -e "(microflow-view 'M.F)"` in a worktree of it) and reads the after-startup's log lines after every start. (V 11.16)
- **`bin/row.sh dry` reads the SAVED model**: a dry run of the next row fails on what only the unsaved state has
  (MML5009 "#f is not an element selector" for a missing folder). Save first, or dry-run through `read`. (V 11.16)
- **List views show 10 rows, unsorted, unless told** (build1 F-11): "the 11th requisition was invisible to its owner;
  caught only because T-03/T-04 grew the data past 10". Every list view states `pageSize` and a sort
  (`mendixcli-idioms.md`). HAM mendix-pages SKILL.md:130 says the same. (V 11.16.1)

## Running the app

- **A blank app from `create-project` cannot run on 11.16.0** (`start-app!` and `app run` alike); on 11.16.1 a blank
  app made by `init-project.sh --blank` started with `(start-app! 'keep-data)` in 32 s (Linux, 2026-11-18). Keep init's fixes:
  1. exit 111 "Security level should be set to CHECKEVERYTHING" (B-1).
  2. exit 104 "Missing microflow constant definitions" (B-2): the runtime reads constants only from the Default
     configuration's custom setting `MicroflowConstants`, not the `Application.Constants` key the CLI writes.
  3. exit 101 "No database type defined" (B-3): once custom settings exist, the dotted DB keys are ignored; set custom
     settings `DTAPMode` D, `DatabaseType` HSQLDB, `DatabaseName`, `ApplicationRootUrl`.
  4. A port in use shows only as a CRITICAL at runtime start, after the full build (B-4): give each project its own
     `runtimePortNumber`/`adminPortNumber`.
  **Who fixes it:** in a harness arm the harness `blank-fix.sh` did 1-4: do NOT redo it; `bin/init-project.sh --blank`
  does 1-3. **What you do:** after every constant change and every Marketplace import, send `bin/mendix-constants.sh
  body` through `apply`, then `(save!)` alone, or the next start exits 104 again. A configuration constant with an empty
  value breaks that body: MML2002 "cadr: … it is a pair, (SharedValue)" (V 11.16.1, build1 F-12).
- **`(start-app! 'keep-data)` is the normal start** (lead only), after `(save!)`; plain `(start-app!)` starts with an
  empty database. Its options are `keep-data`, `full`, `background`, and it takes no configuration (build1 F-22). The
  result lists user names, no passwords, on 11.16.1 (it listed passwords on 11.16.0): summarise it (URL, applied), never
  paste it into a file. `(app-status)`, `(app-log 'error)`, `(stop-app!)`; run dir `.mendix-cache/cli/run/`. (V 11.16.1)
- **`start-app!` also runs from `run-lisp` on 11.16.1** (MCP-only on 11.16.0, B-6); both refuse without MxBuild 11.16.1
  (MML2005). The shell route `mendix run-app app/App.mpr` = `bin/app-run.sh`: the fallback when MCP is down, a full build
  and an EMPTY database each start, same port as `start-app!`, so never both. (V 11.16.1)
- **`run-microflow!` answers can be stale** (build1 F-5): calls a second or two apart returned the PREVIOUS result byte
  for byte, "assert `(failed ... (ms 22.73))`, seed `(finished (ms 19.03))`, assert again `(failed ... (ms 22.73))` (stale,
  the seed had run)", then "4 asserts in a row all `(finished (ms 3.96))`; after a 6 s pause a fresh `(ms 5.87)`".
  Compare the `ms` value with the previous reply; identical = repeat after ~5 s; one reply is never the measurement. (V 11.16.1)
- **Seed data and run a microflow on a running app:** `(run-microflow! 'Mod.Flow)` through `apply`, no parameters, as the system user,
  answers `(finished (ms n))` or `(failed "message" (ms n))`. Without a breakpoint it returns no data, so read back
  with an assert microflow that fails (`parseInteger('...found ' + toString($n))` in a branch; an error end event right
  after a decision is CE0710). With a breakpoint it returns `(paused … (variables …))` (HAM mendix-app-run
  debugging.md:29-32; not run here). Only on an app `start-app!` started; the packaged app from `bin/start` needs an
  after-startup seed or psql. (V 11.16.1, `ham/SMOKE-LINUX-11.16.1.md`)
- **Data survives a restart** (issue #11): PostgreSQL package route (`bin/mendix-postgres-run.sh` twice, same ids) and
  `(start-app! 'keep-data)`. Linux x64, PostgreSQL 16, once (`ham/DB-PERSISTENCE.md`). (V 11.16.1)
- **`run-app` is HSQLDB only**; it ignores `MX_*` / `MXRUNTIME_*` database settings. For PostgreSQL:
  `create-portable-package`, then `bin/mendix-postgres-run.sh <app.zip>`. Never `include file("etc/Default")` in
  `Default.conf`: silently ignored (no logs, no admin user, `560`, "Security level should be set to CHECKEVERYTHING"). (V 11.16.1, L-19/L-20)
- **Session cap:** an unlicensed runtime caps concurrent sessions (HAM mendix-app-run SKILL.md:63: HTTP 560; 402 seen
  on 11.16.1, L-22): the journey lib signs out; restart (`keep-data`), never retry in a loop. A demo-user password under
  12 characters is CW8465; `bin/mendix-postgres-run.sh` refuses a short `MX_ADMIN_PASSWORD` too. (V 11.16.1)
- **Constants leak in logs**: the runtime may log constant values as "Unknown configuration setting" warnings, and
  `MicroflowConstants` holds plain text. Read custom settings by name only; filter Configuration out of an `app-log`
  read before you quote it. (rc.10)
- **Page bundles lost after a warm rebuild**: `check-build` or `start-app!` on a running app rewrote `deployment/web`
  with only `dist/index.js` (404 `dist/pages/M.P.js`, "An error occurred"). After every start curl one
  `dist/pages/<Module.Page>.js` for 200; on 404 `(stop-app!)`, move `deployment/web` aside, `(start-app! 'keep-data)`. (rc.10, 18 losses in one run)
- **`bin/mendix-gate.sh build` rewrites `deployment/web`**: a runtime still on the old model answers new bundles with
  "Executing runtime operation failed for security reasons". Restart right after a build gate. (V 11.16)
- **Two enabled scheduled events stopped the runtime** (HOCON "Key … may not be followed by token" in
  StudioPro.conf): keep at most one enabled for local runs until re-tested; 11.16.1 accepts two with info CI8436. (rc.2)
- A project-root `package.json` with `"type": "commonjs"` breaks MxBuild's web bundle: Playwright lives in `tests/`. (rc.10)
- **Sign-in screen** is `theme/web/login.html` (HAM mendix-pages SKILL.md:58-60): keep its ids (usernameInput,
  passwordInput, loginButton, loginMessage); the runtime's login_i18n.js re-labels it. (V 11.16)
- **`mx.data.get` is disabled in Strict Mode**: prove entity access on a page that lists the data, as the role. (V 11.16)

## Building

- **`mendix create-portable-package` next to the project can delete the project folder** (B-8: SharpZipLib, output
  in the parent). Always `bin/mendix-gate.sh build`: output in a fresh `mktemp -d`, zip deleted after a pass, project
  presence checked after every build. It refuses an output file that exists. (rc.10 incident; V 11.16.1, L-21)
- **MxBuild regenerates the Java action skeleton** (keeps imports and USER/EXTRA CODE): an `(Object E)` or `(List E)`
  parameter becomes a proxy field, so user code calls `Param.getMendixObject()`; a hand-written `IMendixObject` field
  breaks the compile. (V 11.16, row 38)
- **A Java action that writes for a microflow uses the caller's transaction**: `Core.createSystemContext()` cannot see
  what the caller committed (FK violation "foreign key no parent"); use `getContext().createSudoClone()`. (V 11.16, row 48)
- **JSON structure, mappings, consumed and published REST are model forms on 11.16.1** ("FIXED on 11.16.1", found in arm H; ran clean
  in `run-lisp`; runtime UNVERIFIED): build them per `(skill 'mendix-integrations)`. The 11.16.0 workaround, a Java
  action pair in `javasource/<module>/actions/` declared with `create-java-action!`, is the fallback only. (V 11.16.1 model)

## Reader slots (B-37): NOT reproduced on 11.16.1

`lock.mdb` holds 1024 slots; 10 were in use by the server before and after 150 reads, 11 after an apply with `(save!)`
(probe 09-reader-slots). History: on 11.16.0 ~100 calls filled all 126 slots and `(save!)` failed "MDB_READERS_FULL";
only a server restart freed them, and the rest was replayed from the row scripts on a copy. If it returns: count slots
(64-byte slots from offset 128, `<QI` = txnid, pid) before a long session.

## Conflicts with HAM's skills: re-test

Our field result and HAM's text disagree and nothing on 11.16.1 settled it. Test once, keep the winner, delete the other.

- **Scheduled events locally:** HAM mendix-app-run SKILL.md:39 "Enabled scheduled events run locally" (a new one is
  off until `'enabled`, mendix-resources scheduled-events-and-queues.md:18). Ours (V 11.16, B-11): an enabled event did
  not run ("Synchronizing scheduled events: None"); custom settings `ScheduledEventExecution` SPECIFIED +
  `MyScheduledEvents` ran it but broke every MxBuild package build ("Argument_AddingDuplicateWithKey", B-12); arm H used
  a Java `ScheduledExecutorService` timer from the after-startup. Conflict: re-test.
- **Widget-only .mpk:** HAM marketplace-modules.md:11 `(import-module! "path/Widget.mpk")` puts it in `widgets/`. Ours:
  `mendix module-import` refused one, exit 117; we copied it to `widgets/` (V 11.16.1 model). Conflict: re-test.
- **Secret constant default:** HAM mendix-resources constants.md:21-22 wants an empty default and reports a default on a
  credential-like name (CW8440). Ours (`learned-constants-and-secrets.md`): a `__SET_ME__` sentinel plus a guard.
  Conflict: re-test whether the sentinel trips CW8440.
- **List-valued property:** HAM reading-and-selectors.md:54 "`property` gives … the whole list for a list property such
  as `moduleRoles`". Ours (rc.10): `(property p 'allowedRoles)` gave one symbol for one item and `#f` for none, so we read
  `(assq 'allowedRoles (cdr (element p 1)))`. Conflict: re-test.
