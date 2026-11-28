---
name: mendixcli-gotchas
description: Mendix CLI 11.16 (formerly HAM) traps met in practice, each with its fix: server, sessions, writing the model, app start, build, and the field traps HAM's own skills do not state; install/toolchain traps are in mendixcli-gotchas-toolchain.md, Marketplace/Java/HAM-conflict traps in mendixcli-gotchas-modules.md. Read before the first row of Stage 5, before dispatching a build helper, and when a Mendix CLI call or an app start fails in a way the server skills do not explain.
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
- **Container mode, CLI folder moved:** `mendixcli-gotchas-toolchain.md`.
- `mendix <command> --help` documents every command; `mendix show-skill <name>` prints one HAM skill (probe
  03-show-skill). 11.16.1 names: `run-lisp MPR [SCRIPT] [-e forms]` (project positional; `--project`/`-p` gone; `-n` =
  `--dry-run`), `check-lisp SCRIPT --mpr-file MPR`, `format-lisp`, `run-mcp-server MPR [--http --port N]`, `run-app MPR`,
  `create-portable-package MPR -o x.zip`, `export-skills <dir>`, `show-toolchain|find-toolchain|set-toolchain`,
  `download-toolchain`. Documented exits 0, 100, 111, 200, 300, 400, but `run-lisp` exits **44** on every script error
  (probe 03-run-lisp-exit); `check` returns a bitmask (1 errors, 2 warnings, 4 deprecations, 8 best practice) of the
  severities it SHOWS, so a warning counts only with `-w` (probe 02-positive-control); the gate uses `--gnu --fail-on error`. (V 11.16.1)
- **Toolchain (MxBuild, Studio Pro), `download-toolchain`, JDK 25, Linux host:** `mendixcli-gotchas-toolchain.md` (MML2005, CE6208, a refused toolchain).

## Server and sessions

- **One client at a time: NOT reproduced on 11.16.1.** A second HTTP session initialised, read and applied while the
  first stayed open without a DELETE; both writes landed (revisions 9, 10, 11) (probe 09-concurrency-409,
  09-concurrency-two-sessions). History: on 11.16.0 a client that left without a DELETE made every later one get HTTP
  409 "already has an agent connected". `bin/mcp-call.py` still DELETEs its session.
- **Definitions are kept per client name and agent name, across sessions** (r7 probe-defs3; rule 6 of
  `mendixcli-lisp-rules.md`). Pass `project`, `branch` and `agent` on every call (`bin/mcp-call.py --agent`). Branch
  traps (revisions project-wide, `(unsaved 0)`, `exists?` on a shared name): `several-agents.md` §2, §5.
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
- **Marketplace import** (download, `module-import`, its exit codes, dependencies first): `mendixcli-gotchas-modules.md`.
- **The CLI's checks are not MxBuild's** (HAM says so too): CE0117, CE2729, CE0495 were caught only by MxBuild, so
  `bin/mendix-gate.sh build` runs at module close and before every test start. (rc.10)
- **The first build after new microflows can report a false CE0108/CE0115**; a second build with no change is clean.
  Rerun once before you fix. (rc.10; V 11.16 arm H row 40: 20 CE0108, clean on the rebuild)
- **Unquoted `[%CurrentDateTime%]` inside an XPath passes `mendix check` but fails MxBuild** (CE0161): write
  `[RevertibleUntil > '[%CurrentDateTime%]']`, and build after any XPath with a token. (V 11.16, arm H rows 52, 62, 64)
- **A one-to-one association with owner Both to another module's entity makes that entity's access rules stale**
  (CE0066 there after the merge): `(for-each update-access-rules! (map (lambda (r) (owner-of r 'Entity))
  (stale-access-rules (unit 'DomainModel 'M))))`. (V 11.16, arm H row 47)
- **`replace-microflow!` drops every step the notation leaves out, silently**: the rule, the compare and the field
  case are `mendixcli-lisp-rules.md` rule 3.
- **`bin/row.sh dry` reads the SAVED model**: a dry run of the next row fails on what only the unsaved state has
  (MML5009 "#f is not an element selector" for a missing folder). Save first, or dry-run through `read`. (V 11.16)
- **`(property 'M.Flow 'applyEntityAccess)` on a qualified symbol answers `#f` silently** (also for a set
  `allowedModuleRoles`); `(property (ref (element 'M.Flow)) …)` answers `#t`. Verify with a reference (V 11.16.1,
  build3 F3u-2; r7: `(#f #t #t)`).
- **`System.owner` set in a microflow's create step passes `mendix check`, fails MxBuild** with CE1050 "Member
  'System.owner' of create object activity … Unknown association 'System.owner'" (V 11.16.1, build3 F4-2; r7
  `check` PASS, `build` FAIL). Owner-scoped rows come from a UI step as that user (`fixture-seeding.md`).
- **A data view's name is not a variable in a visibility expression**: `$orderDataView/Status` is CE7823 "Unknown
  variable"; the page parameter `$Order/Status` works, in list view rows too (V 11.16.1, build3 F3-17).
- **A button calling a microflow with a Decimal parameter:** no form; the workaround is `mendixcli-gotchas-modules.md`.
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
  empty database. On an unchanged model it does not restart, so a change to `app/.mendix-cache/cli/constants.json`
  alone needs `(stop-app!)` first (build3 F4-5); a Boolean there as the string `"true"` works (F3-16). Its options are `keep-data`, `full`, `background`, and it takes no configuration (build1 F-22). The
  result lists user names, no passwords, on 11.16.1 (it listed passwords on 11.16.0): summarise it (URL, applied), never
  paste it into a file. `(app-status)`, `(app-log 'error)`, `(stop-app!)`; run dir `.mendix-cache/cli/run/`. (V 11.16.1)
- **`start-app!` also runs from `run-lisp` on 11.16.1** (MCP-only on 11.16.0, B-6); both refuse without MxBuild 11.16.1
  (MML2005). The shell route `mendix run-app app/App.mpr` = `bin/app-run.sh`: the fallback when MCP is down, a full build
  and an EMPTY database each start, same port as `start-app!`, so never both. (V 11.16.1)
- **A `run-microflow!` reply read too early is the previous one** (build1 F-5): it reads the newest trace, readable
  ~1 s after a flow ends. Calls 65 ms apart returned the previous reply byte for byte though the work ran (trace 6 of
  6); 1.5 s apart all were fresh. Space calls 1.5 s. (V 11.16.1, probeC 41-44)
- **Seed data and run a microflow on a running app:** `(run-microflow! 'Mod.Flow)` through `apply`, parameterless flows only (wrap others), as the system user,
  answers `(finished (ms n))` or `(failed "message" (ms n))`. Without a breakpoint it returns no data, so read back
  with an assert microflow that fails (`parseInteger('...found ' + toString($n))` in a branch; an error end event right
  after a decision is CE0710). With a breakpoint it returns `(paused "<id>" … (variables …))`; `(paused-object "<id>" "Var")` gives
  every attribute; a list filled only by a Count aggregate shows `empty` (V 11.16.1, probeC 50). Only on an app `start-app!` started; the packaged app from `bin/start` needs an
  after-startup seed or psql. (V 11.16.1, `ham/SMOKE-LINUX-11.16.1.md`)
- **PostgreSQL, the package route, `run-app` HSQLDB only, data across restarts:** `mendixcli-gotchas-toolchain.md`.
- **Session cap: 6 concurrent sessions** (unlicensed); the 7th sign-in fails HTTP 560 "Maximum number of sessions
  exceeded", counting sessions, not users (V 11.16.1, probeC 100-103): the journey lib signs out;
  restart (`keep-data`), never retry in a loop. A demo-user password under
  12 characters is CW8465; `bin/mendix-postgres-run.sh` refuses a short `MX_ADMIN_PASSWORD` too. (V 11.16.1)
- **A `git merge` of the model dropped documents with `mendix check` at 0 errors; `claim-document!` blocked merges after
  main edits.** Neither, ever: `dispatching.md`. (V 11.16.1)
- **Gates beside a running app: measured safe for ONE case**, a build of the same saved model the app served: `check`
  2 s, `build` 32 s (419 files rewritten under `app/deployment`, 0 failed responses); the next `(start-app! 'keep-data)`
  a 1.9 s reload. A build of a changed model beside it is unmeasured: `start-app!` after it, before any test.
  (V 11.16.1, probeC 90-96)
- **An `app-log` answer over 18,000 characters is cut** (`(truncated 2) (size 18042) (limit 18000)`): filter inside
  Lisp. `mendix-serve.sh stop` then `start` refused for a few seconds once, on the old lock. (probeC 62, 80)
- **Sign-in screen** is `theme/web/login.html` (HAM mendix-pages SKILL.md:58-60): keep its ids (usernameInput,
  passwordInput, loginButton, loginMessage); the runtime's login_i18n.js re-labels it. (V 11.16)
- **`mx.data.get` is disabled in Strict Mode**: prove entity access on a page that lists the data, as the role. (V 11.16)

## Building

- **`mendix create-portable-package` next to the project can delete the project folder** (B-8: SharpZipLib, output
  in the parent). Always `bin/mendix-gate.sh build`: output in a fresh `mktemp -d`, zip deleted after a pass, project
  presence checked after every build. It refuses an output file that exists. (rc.10 incident; V 11.16.1, L-21)
- **Java actions (skeleton regeneration, the caller's transaction) and JSON/REST model forms:** `mendixcli-gotchas-modules.md`.

## On demand (moved)

- **Constants in logs, page bundles lost after a warm rebuild, a root `package.json`, scheduled events locally**
  (rc.10 and probeC entries): `mendixcli-gotchas-toolchain.md` "Moved from mendixcli-gotchas.md".
- **Reader slots (B-37)**, not reproduced on 11.16.1 (`MDB_READERS_FULL`): `mendixcli-gotchas-toolchain.md`.
- **Conflicts with HAM's skills, re-test** (widget-only .mpk, secret constant default, list-valued property): `mendixcli-gotchas-modules.md`.
