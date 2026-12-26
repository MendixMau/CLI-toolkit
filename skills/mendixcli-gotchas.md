---
name: mendixcli-gotchas
description: Mendix CLI (formerly HAM; pinned 0.9.0-beta, Mendix 11.18) traps met in practice, each with its fix. Read before the first row of Stage 5, before dispatching a build helper, and when a Mendix CLI call or an app start fails in a way the server skills do not explain.
---

# Mendix CLI gotchas (0.9.0-beta, Mendix 11.18; the CLI bin/mendix-bin.sh resolves)

Status per line: **V 11.16** = reproduced on Mendix CLI 11.16.0 + Studio Pro 11.16.0 Beta on 2026-11-05 (blank app);
**V 11.16.1 model** = checked on 11.16.1 through `run-lisp`, `check` and MCP only; **UNVERIFIED 11.16.1** = needs a build or run, which this Mac cannot do yet (no MxBuild 11.16.1 for macOS arm64, see the toolchain section); an entry tagged only V 11.16 was seen on 11.16.0 and is not re-checked;
**rc.10** = seen on HAM rc.10 (Oct 2026), not yet re-checked on 11.16: treat as likely, verify when it bites.
**B-n** = entry n of `HAM-BUGS.md` (the night log kept outside this repo, with proof). A trap that a release
fixes is deleted here, with a line in CHANGELOG-HAM.md. Ported from
the author's private ham-gotchas notes and the example-app HAM run findings.
**[A §n], [B §n], [C §n]** = section n of the 2026-12-24 probe of 0.9.0-beta on Mendix 11.18, Linux x64, pinned at commit 9347531e:
[A](https://github.com/MendixMau/ham-toolkit/blob/9347531e/docs/research/cli-matrix-2026-12-24/A-docs-and-releases.md),
[B](https://github.com/MendixMau/ham-toolkit/blob/9347531e/docs/research/cli-matrix-2026-12-24/B-model-authoring.md),
[C](https://github.com/MendixMau/ham-toolkit/blob/9347531e/docs/research/cli-matrix-2026-12-24/C-check-runtime-merge.md).
A CLI defect not listed here: search Mendix's public tracker, <https://github.com/mendix/mendix-cli/issues>, and add it to
`ham/VENDOR-ISSUES.md`; a person decides whether to file it there (public: no customer names, no model content).

## The binary and the toolchain

- **Use the CLI by full path**, the one `bin/mendix-bin.sh` prints: `MENDIX_BIN`, then `~/Mendix/engine/mendix-cli/mendix`
  (`MENDIX_ENGINE_DIR` moves that folder), then PATH, then the official install, `~/.local/share/mendix-cli/cli` linked as
  `~/.local/bin/mendix` ([A §5]). An old build left in the engine folder wins over a new install. Never
  `~/.local/share/mendix-ham` (rc.10, command `ham`).
- **MxBuild comes from Studio Pro**: `MENDIX_STUDIO_PRO_ROOT=/Applications/Mendix Studio Pro 11.16.0 Beta.app`; the
  project scripts find it. A staged rc.10 toolchain (`MENDIX_TOOLCHAIN=…/toolchain-11.16-rc10`) builds but its
  `app run` fails "Specified 'target' is invalid": don't use it (B-9). Java 25:
  `/Library/Java/JavaVirtualMachines/temurin-25.jdk/Contents/Home`. (V 11.16)
- **The kit is pinned to Mendix CLI 0.9.0-beta and Mendix 11.18** (V 0.9.0-beta, field run 2026-12-21). Detail, timings, and
  the 0.0.11 and 11.16.1 command maps that stood here: `ham/CLI-0.9-DIFF.md`. Commands are 0.0.11's groups; the bin/
  scripts pick per version (`mendix_cmds`). `--engine`, `engines` and `MENDIX_ENGINE` are gone: `mendix --engine 11.17
  toolchain list` is `error: unknown command --engine` (exit 2), and `MENDIX_ENGINE=11.17` is ignored without a word, so
  the app's own engine runs. A version is chosen only by `app create|convert --target-version 11.18` (convert was `--to`).
  11.18 needs nothing new (JDK 25 as 11.16/11.17); an existing 11.17 app is not upgraded: a save keeps 11.17.1.
- **A script run's exit 0 is not clean.** A saved transaction that adds errors exits 0 (they sit in `(diagnostics (new ...))`);
  removing an entity's last access rule gave only `warning CW8437`, dry run exit 0, while `app check` and MxBuild report 21
  `CE2729`. The verdict is `bin/mendix-gate.sh check` (the full `app check`) after every row.
- **A save can convert an old app.** An app older than 11.12 opens read-only; a write is refused (MML5012), but a bare `(save!)`
  converts it to **11.12.9, not 11.18** (backup in `.mendix-cache/cli/upgrade/`); 11.13 to 11.15 go to 11.16.1. Reading never
  converts. Choose the version yourself, with the next line ([B §9], [A §4]). A 9.24 app's `CE6208` is its Java 11 setting, which a
  convert keeps.
- **Upgrade with `bin/mendix-gate.sh upgrade 11.18`**: `app convert -p`, then it deletes `.mendix-cache/cli/cache`. Without
  that, the first write after the convert failed `MML5008 "Catalog is an imported module"` on the app's own module.
- **`app build` exits 9 on MxBuild errors** (`error: MxBuild failed with exit code 3`; its help says 64) and writes
  `<out>.errors.json`; exit 12 is no MxBuild (`mendix toolchain download 11.18.0`, 816 MB, ~11 s; the 11.17 workaround is
  obsolete). A first build can die `Component Host failed to start within the expected time` (exit 64): the gates retry
  once. `DENO_NO_UPDATE_CHECK=1` (set by `bin/mendix-bin.sh`) did not stop Deno calling dl.deno.land.
- **Testflows are the unit rung**: `bin/warm-app.sh test <Module>` during the build (~3 s with a reload, 1 s fresh);
  `bin/mendix-gate.sh test <Module>` (`mendix app test --json`, ~60 s a call) with no app up: beside a warm app it exits
  64, `The runtime port 8080 is already in use`. A bare `(run-tests!)` runs the model the app SERVES: a rule broken and
  saved after the last start still read `(status passed)`; `warm-app.sh test` reloads first. After a git pull under a running MCP server that server keeps its old model (new testflows are skipped; a start still serves the files on disk; `(save!)` answers MML5011 only with an unsaved edit, else `(saved #t)`): `bin/mendix-serve.sh stop`, then start again. What a testflow commits
  stays in the warm app's database (82 rows, then 83). (V 0.9.0-beta) Exit 0 with
  `No testflows found in the app` is PENDING, never PASS; exit 3 `The app has no testflow named '...'` is a fault. Form:
  `(create-microflow! 'M '(testflow M.TEST_x (1 assert "1 + 1 = 2" "Expected 2, got {1}" "toString(1 + 1)") (2 end)))`.
- **One writer.** An open app (`mcp serve`, Studio Pro) holds `<App>.mpr.lock`; a second writer gets `is already open in
  another process (5181)`, exit 7. `row.sh apply` and `mendix-gate.sh layout|upgrade` refuse before that.
- **Module protection is partial**: a write to an imported module is `MML5008`, exit 64 (report its two remedies; never
  wrap in `allow-marketplace-writes` unasked); a private entity used from another module is only `info CI8487`; a call to
  a private microflow, nothing; `(add-attribute! 'System.User ...)` is accepted (a bug).
- **A second CLI install gets its own `MENDIX_HOME`**: `toolchains.txt` there is shared, so a side-by-side test changes what the live build uses. (V 11.16.1, 0.9.0-beta)
- **Linux host (x64 or arm64): a JDK of the app's Java version is mandatory**, 25 for a blank 11.18 app ([A §5]). Without it `check` fails `CE6208 ... Java 25` and packaging fails `System Java 25 is required`.
  Fix: `apt-get install openjdk-25-jdk-headless`; the scripts find it through `bin/mendix-java.sh` (the major per app, see Server and sessions). (V 11.16.1 Linux x64, L-18)
- **Linux host with the native CLI: skip the container.** `MENDIX_BIN=<cli>/mendix`; `mendix-container.sh up` then does nothing. The container route was written for macOS + colima; it is proven on Linux x86_64 only (macOS/colima and arm64 unproven). (V 11.16.1, L-25)
- A Mac cannot use `~/.mxcli/mxbuild/11.16.0` (Linux ELF), and 11.16.1 has no macOS arm64 MxBuild download. Linux CLI zips exist (x64, arm64) for a cloud container. (B-10)

- **CLI folder moved (Wave 0):** the scripts look for the CLI at `$MENDIX_ENGINE_DIR/mendix-cli/mendix` (default `~/Mendix/engine/mendix-cli/mendix`) and container mode mounts `$MENDIX_ENGINE_DIR/mendix-cli-linux-<amd64|arm64>` with its toolchain state in `$MENDIX_ENGINE_DIR/mx-home-linux` (an existing `mx-home-linux` in the old folder is NOT picked up: `mkdir -p` makes an empty one, so the toolchain downloads again; move it too). A CLI still in an older folder is not found: move it or set `MENDIX_BIN` / `MENDIX_ENGINE_DIR` / `MENDIX_LINUX_CLI`. (kit rule)

## Server and sessions

- **No `mcp__mendix__*` tools?** (#30) `.mcp.json` is read once, when Claude Code starts, so a session older than the
  project's init lacks them. `bin/mendix-serve.sh start`, then `python3 bin/mcp-call.py read|apply '<forms>' --app <App>`
  is the accepted fallback and loses nothing. `script run` + `app check` is only for no server at all: no `(start-app!)`,
  no helper branches. (V 0.9.0-beta)
- **The JDK follows the app's own Java setting**: an 11.12 app needs 21 (CE6208, "needs Java 21"); 11.16+ takes 21 or 25, and
  a blank 11.18 app is set to 25 ([A §5]). `bin/mendix-java.sh` reads `mendix show-java-version` and picks it (V 0.0.7-beta, 2026-12-09).

- **One server per app, several clients** (0.9.0-beta): sessions opened beside each other all work, each writing on a branch of
  its own ([A §5], [C §6]). Branches live in the server's memory: `(unmerged-branches)` lists them, and a save names what it
  leaves out, `(left-out xp1)`. Two branches that set one property: `(merge-branch! 'x 'check)` answers `(conflicts 1)`, a plain
  merge is refused (MML5004), `'theirs` takes the branch's value. **Before 0.9: ONE client**: one that leaves without an HTTP
  DELETE blocks the server (409 "already has an agent connected"); script probes only through `bin/mcp-call.py` (always
  DELETEs) and only when no Claude session is connected; fix: `bin/mendix-serve.sh stop && bin/mendix-serve.sh start` (unsaved changes lost, so save after every merge). (V 11.16)
- **The server holds the project open for writing.** While it runs, a `mendix script run` on the .mpr fails
  "already open in another process (PID)", exit 7, also when the script only reads: add `--dry-run` ([C §6]). These still work, on the SAVED files: `mendix app check`, `script run --dry-run`,
  `app build`, `app run` (11.16.0 verified; on 11.16.1 `mendix-gate.sh check` and `build` both PASSED beside a live server and a running app, saved model, Linux 2026-11-18, but L-23 below says stop the server: when in doubt stop it). So the gates (`bin/mendix-gate.sh`) and the context pack run beside the
  server; a change must be saved before a gate sees it. (V 11.16)
- **11.16.0: the server log printed the token. 11.16.1 does not** ("Token: the one MENDIX_MCP_TOKEN gives."): the token
  comes from `--token`, `MENDIX_MCP_TOKEN` or the `mcp-token` file in `MENDIX_HOME`. `bin/mendix-serve.sh` still keeps the
  log 0600 and redacts. (V 11.16.1)
- **Defer to a running server.** In a harness arm the MCP server belongs to the harness (arm H: its `serve.sh`,
  port 7363, server name `mendix`, token from the harness). `bin/mendix-serve.sh` sees that the port answers and
  does nothing: start is a no-op, status exits 0, stop leaves it alone. Never start a second server on the project
  and never kill one this kit did not start. (kit rule)
- **Subagents share the lead's MCP connection.** Definitions are kept per client name and `agent` name, whatever the server
  skill says about sharing ([C §11] V-12): prefix your helper names, check `(definitions)` first. Pass `project` and `branch`
  on every call (server skill `mendix-project`).

## Writing the model

- **`(save!)` and `(merge-branch! …)` are not rolled back when a later form in the same apply fails.** Verified: an apply
  `(add-entity! …) (save!) (car '())` returned the error AND left the entity saved on disk. Rule: `(save!)` is only
  ever the LAST form of an apply, or alone; one `merge-branch!` per apply, then read back. (V 11.16; still so on 0.9.0-beta, where `(undo!)` and then `(save!)` takes it
  back while the server runs, [C §7])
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
- **Marketplace import**: the CLI cannot search or download ([A §4]). Get the .mpk from the Marketplace website, or by script from
  the Marketplace API with the person's own access token: `GET https://marketplace-api.mendix.com/v1/content/<id>/versions`,
  header `Authorization: MxToken <PAT>`, then the item's `downloadUrl` ([B §4]). The token stays out of chat, scripts and git.
  Import with `(import-module! "x.mpk" '(marketplace (version "1.2.3")))` through `apply`, or with the server stopped
  `mendix legacy module-import <file.mpk> <App.mpr>` (mpk first, project second; own exit codes 111, 112, 114, 117, 119, 121, 125,
  126, 129, 208, 303, 308, 313, 314). A widget-only .mpk imports too, no exit 117 ([B, Toolkit gotchas]).
  **Import dependencies first and check after every import**: one with missing dependencies exits 0 with no warning, on both
  routes, and only `app check` shows the CE7710s ([C §3]); UserCommons alone leaves 18 errors, it needs CommunityCommons.
  Then `(update-widgets! 'Module)` per module (named; `#f` = nothing to do) and `(update-design-properties! 'Module)`
  (clears CE6087), then `(save!)`: 0 errors. `check` reports CE0463 and CE6087 since 11.16.1 (11.16.0 showed 0 errors
  while MxBuild had 61 CE0463); keep `bin/mendix-gate.sh build`.
- **Module update**: `(import-module! "new.mpk" 'update "old.mpk" '(marketplace (version "...")))` needs the old package and keeps your
  own changes to the module; `'replace` drops them; no mode on a module that is there is `MML5007` ([B §4]).
- **`CE8739 Widget ID ... already occurred` after a widget import**: the import keeps the file name, so `Badge-3.2.3.mpk` lands beside
  `Badge.mpk` in `widgets/`. Name the new file like the old one, or delete the old one ([B, Toolkit gotchas]).
- **`create-published-rest-service!` can strip an operation microflow parameter's `variableType`** (CE7701 "The
  required property variableType holds nothing") and publish `System.HttpRequest` as a query parameter (CE0847). On 0.9.0-beta a
  primitive path parameter came out right first time ([B §2]); object, list and `HttpRequest` parameters were not re-tested.
  On CE7701 or CE0847 repair in the same apply: `set-microflow!` per operation microflow, remove the HttpRequest operation parameter;
  form in `mendixcli-idioms.md`. The service answers at `/<location>/...`, no `/rest/` added. (V 0.0.7-beta, 2026-12-09)
- **OData**: a published entity's `(key Code)` is `CE6624` until the attribute has a unique rule (`add-validation-rule! ... 'unique`). A consumed
  service needs its `$metadata` passed as text, and its form has no authentication clause: `transform!` its `httpConfiguration` ([B §2]).
- **`CE7710` on `(set Code ...)` in a microflow, though the save exits 0**: on an entity made in the same script the short name is
  written as an association. Write the full name, `(set Module.Entity.Code ...)` ([B, Toolkit gotchas]).
- **The CLI's checks are not MxBuild's.** CE0117, CE2729, CE0495 were caught only by an MxBuild build. That is why
  `bin/mendix-gate.sh build` runs at module close and before every test start. (rc.10)
- **`mendix app check -b --gnu` drops every best-practice finding** without a word (V 0.9.0-beta: 3 MXP006 without `--gnu`, 0 with it), and
  `--module-names <typo>` answers "no errors", exit 0. Use `bin/mendix-gate.sh lint <Module>`, which avoids both.
- **`mendix app check` misses `System.owner`, CE1050 and Java** (0.9.0-beta, [C §1]). It now does report an unknown attribute (CE6713), an unknown
  association (CE6709) and an unquoted token (CE7802) in an XPath. Still 0 errors, exit 0, where MxBuild fails: `System.owner` in
  a retrieve or access rule on an entity without `hasOwner` (CE0161), a create that sets `System.owner` (CE1050), a Java syntax
  error. So gate every row with `bin/warm-app.sh check` (MxBuild on the warm server); an access-rule, XPath or Java row gated by
  `bin/mendix-gate.sh check` instead also owes `bin/mendix-gate.sh build`: its row gates read 0 errors where MxBuild found 17 (CE0161
  `System.owner`, CE0117; V 0.0.7-beta); the fix forms: build loop, "When MxBuild runs".
- **A wrong XPath in an access rule shows nowhere while security is Off**, not in `app check` and not in MxBuild; it appears when the
  level goes to Production ([C §1]). Set the level before you trust a gate on an access-rule row.
- **An `advice` text can be wrong**: some hold unfilled placeholders ("did you mean 'closest'?"), and CE8541's names a form
  `change-association!` refuses. The form that works: `'(child-delete-behavior delete-me-if-no-references "message")` ([C §9, §11] V-14).
- First `check-build!` (`check-build` on 11.16.1 and rc.10) after new microflows can report a false CE0108/CE0115; a second build with no change is clean.
  Rerun once before you fix. (rc.10)

- **Model secrets**: every password a row substitutes (demo users, a REST service account, constant defaults) is model
  content and is committed with `app/`; `(set-demo-users! #f)` leaves it (sampleappa: 10 commits). Before committing the
  app folder: real values out, `CHANGE-ME-*` placeholders in, grep proves 0 hits (sampleappe: 17 hits in 5 models, then a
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

- **A blank 11.18 app runs as created** on 0.9.0-beta: no exit 111, 104 or 101, security Off, no constants sync ([B §7], [C, Toolkit
  text that is now stale]). A new or changed constant, or a `set-configuration-value!`, is read at the next start, and an older
  synced copy does not win ([B §7]; also seen on a raw 11.12.9 app).
  **11.16 and 11.17 apps were not re-tested: keep the old route there** (V 11.16.0): exit 111 "Security level should be set
  to CHECKEVERYTHING" (B-1): set it (above); exit 104 "Missing microflow constant definitions" (B-2): that runtime reads constants
  only from the Default configuration's custom setting `MicroflowConstants`, not the `Application.Constants` key the CLI writes, so after every constant
  change and Marketplace import send `bin/mendix-constants.sh body` through `apply`, then `(save!)` alone; exit 101 "No
  database type defined" (B-3): once custom settings exist, the dotted DB keys are ignored, so set the custom settings `DTAPMode` D, `DatabaseType` HSQLDB, `DatabaseName`, `ApplicationRootUrl`. The script names
  secret and private constants (`secrets-left-empty`) and never copies their value. (`mendix-gate.sh build release` strips the
  synced setting from the package; that package was not part of the 2026-12-24 probe.)
- **`init-project.sh --blank` still writes those settings** (plus short session timeouts, which free trial seats). Dev only: the package
  copies them, its overrides and the model admin password; only `mendix-gate.sh build release` strips them (3 builds
  shipped DTAPMode D packages; the judge signed in with the 1-char dev admin password). In a harness arm (arm H) the harness
  `blank-fix.sh` did this: do NOT redo it.
- **Port in use shows only as a CRITICAL at runtime start**, after the full build (B-4): give each project its own
  `runtimePortNumber`/`adminPortNumber` in the Default configuration.
- `start-app!` in `run-lisp` on 11.16.0/11.16.1 (B-6): moved to `ham/CLI-0.9-DIFF.md` ("Moved here").
- **The normal start keeps the data** (lead only). 0.x (0.0.11, 0.9): `(start-app!)` (keeping data is the default; 0.0.11 refuses `'keep-data`,
  MML2002; both empty it with `'fresh-data`, ignored while the app runs), answering `applied reload` ~7 s, `restart` ~20 s, `styling` 0.4 s. 11.16.x: `(start-app! 'keep-data)`;
  a bare `(start-app!)` there empties the database (`ham/SMOKE-LINUX-11.16.1.md`). The first start builds (~10-60 s). It needs the saved project: `(save!)` first. It returned the
  sign-in accounts WITH PASSWORDS on 11.16.0 (on 11.16.1 the result lists only the user names, no passwords: V 11.16.1): summarise the result (URL, applied), never paste it into a file, report or commit.
  `(app-status)`, `(app-log 'error)`, `(stop-app!)`. Run dir and log: `.mendix-cache/cli/run/`. (V 11.16)
- `mendix app run <mpr>` is the fallback when the MCP route is down: full build each start, same port as `start-app!`, so never
  both. On 0.9.0-beta it keeps the data between runs; `--fresh-data` is documented to empty it (not run) ([C §4]).
- **On PostgreSQL, data snapshots and `'fresh-data` do nothing, and say they worked**: `(restore-app-data! 'x)` answered
  `(app-data-restored x)` with the deleted row still gone, and a start with `'fresh-data` after a stop kept the old row
  ([C §4]). Reset with `psql` or a new database; a journey run's seed restore is no reset there. On the built-in database
  both work, and `(remove-app-data! 'x)` frees a name (a save never replaces one, MML5008).
- **Constants leak in logs**: the runtime may log constant values as "Unknown configuration setting" warnings, and
  `MicroflowConstants` holds values in plain text. Read custom settings by name only; filter the Configuration node
  out of an `app-log` read before you quote it. (rc.10)
- **Page bundles lost after a warm rebuild**: rc.10 `check-build` or `start-app!` on a running app rewrote
  `deployment/web` with only `dist/index.js`, so every page failed "An error occurred" (404 `dist/pages/M.P.js`).
  After every start curl one `dist/pages/<Module.Page>.js` for 200; if 404: `(stop-app!)`, move `deployment/web`
  aside (not all of `deployment/`), start again (data-keeping form above). (rc.10, 18 losses in one run; reported again on 0.9.0-beta with 11.18, trigger not recorded)
- **Two enabled scheduled events stop the runtime** on an 11.16 app (HOCON "Key … may not be followed by token" in StudioPro.conf):
  keep at most one enabled for local runs there. (rc.2) Fixed on 11.18: two enabled events both ran (V 0.9.0-beta).
- **Trial runtime licence**: Mendix documents that an unlicensed runtime stops after 2 to 4 hours, whatever the activity ([A §3]; the page does
  not name `app run`), so a long run that dies may be that. 6 concurrent sessions; Playwright runs that skip sign-out leak them → HTTP 560 at
  sign-in. The journey lib signs out; on 0.0.7-beta the seats survive a data-keeping restart: only an empty-database start
  (`(stop-app!)`, then 0.0.11 and 0.9: `(start-app! 'fresh-data)`; 11.16: `(start-app!)`) frees them (sampleappb). (rc.10)
- A project-root `package.json` with `"type": "commonjs"` breaks MxBuild's web bundle: keep Playwright in `tests/`
  with its own package.json. (rc.10) A preinstalled Playwright (cloud containers) is used as is: no `npm install`, which
  adds a version whose browsers are not installed (sampleappa); init and sync say which one node resolves.
- **An offline test needs a second online load** before the network goes off: the service worker first fills its cache, and a reload too soon
  after the first sign-in gave an empty page. Test it on the built package: a local run disables that cache ([B §5], [A §4]).
- **Native profile on a blank 11.18 app**: `add-navigation-profile!` refuses `'native` (MML2002): append a
  `Navigation$NativeNavigationProfile` with `transform!` (form in [B §5]) and address it by reference afterwards. It then gives
  `CE4271 ... 'NanoflowCommons' is not compatible` until Nanoflow Commons 8.0.1 is imported with `'replace`; a home page on
  `NativePhone_Default` must be in the bottom bar (`CE6108`), or use `NativePhone_TopBarOnly`. Shorter: start from the Blank
  Native Mobile App .mpk. No CLI command makes the JS bundle, an APK or an IPA ([B §6]).
- **A phone on an offline profile**: every entity its pages read needs an offline entity config, else the page calls the
  server offline (sampleappb, nothing flagged it). On 11.12 `index.html?profile=Responsive` is ignored while a cached
  offline session exists (`localStorage.session`): give the phone user a way into the online app and a journey at 390 px.
- **`(app-trace N)` returns at most the newest 50 traces, whatever N** (V 0.0.7-beta and 11.16.1: 110 runs, then
  `(length (app-trace 500))` = 50). A before/after count of `M.F` over a full window stays flat (50 of 50 before and
  after one more run): a flat count proves nothing then; read the newest trace (`(app-trace 1)`) right after the step.
- **Demo users do not exist in a release package** (DTAPMode P after the gate's strip, HSQLDB): journeys and the demo
  walkthrough there need real accounts, e.g. created by the admin (sampleappb). (V 0.0.7-beta)
- **A REST Basic-auth service user has `WebServiceUser` false** (API role only): with true, every call is 401 (sampleappe).
- **Anonymous access + the template home page**: an anonymous API role makes "Welcome to your homepage" the landing page
  at `/` (sampleappe: 4 of 5 apps). Make the default home page the sign-in, or not viewable by the anonymous role.

## Building

- **Keep an app out of the system temp folder**: the CLI's README says MxBuild treats an app there as temporary and removes it
  after a build ([A §5]). It may explain B-8 below (not proven).
- **`mendix app build` (`create-portable-package` on 0.0.4 to 0.0.7) next to the project can delete the project folder** (B-8: SharpZipLib exception,
  project folder gone, output in the project's parent). Always `bin/mendix-gate.sh build`: output in a fresh `mktemp -d` outside the project, zip
  (~370 MB) deleted after a pass, project presence checked after every build. (rc.10 incident; V 11.16 build ok in
  a separate dir, 86 s blank app)

## Found in arm H (2026-11-06)

- JSON structure, mappings and Send REST request work on 11.16.1+ (the 11.16.0 Java-action route): `ham/CLI-0.9-DIFF.md` ("Moved here").
- **Login widgets are refused on web pages**: LoginIdTextBox, PasswordTextBox, ValidationMessage, LoginButton give
  CE0572 (React client) and CE6086. The sign-in screen is `theme/web/login.html`; keep its element ids
  (usernameInput, passwordInput, loginButton, loginMessage); the runtime's login_i18n.js re-labels it ("Aanmelden"). (V 11.16)
- **`mx.data.get` is disabled in Strict Mode**: a Playwright data probe through the client API fails; prove entity
  access on a page that lists the data, as the role, and by id through `/xas/` (`unhappy-path-reference.md`). (V 11.16)
- **`bin/row.sh dry` reads the SAVED model**: after a merge or apply that is not saved yet, a dry run of the next row
  fails on documents only the unsaved state has (MML5009 "#f is not an element selector" for a missing folder). Save
  first, or dry-run through `mcp__mendix__read`. (V 11.16)
- **Shared-connection definitions**: `define` of a name twice in one script is MML1007; a helper's definitions stay
  on the connection, so prefix them per row. (V 11.16)
- **An enabled scheduled event does not run locally** (B-11; 11.16.0 only: on 0.0.7-beta with an 11.12 app and on
  0.9.0-beta with an 11.18 app a plain enabled event ran every minute; a new one is off without `'enabled`, idioms table): "Synchronizing scheduled events: None" in the start log.
  Custom settings `ScheduledEventExecution` SPECIFIED + `MyScheduledEvents` make the runtime run them, BUT then every
  MxBuild package build fails "Argument_AddingDuplicateWithKey, ScheduledEventExecution" (or MyScheduledEvents) (B-12).
  Working route: no such custom settings; a Java action timer (`java.util.concurrent.ScheduledExecutorService`,
  `Core.microflowCall(name).execute(Core.createSystemContext())`) started from the after-startup, one per microflow
  (arm H, a planner-start microflow); keep the scheduled-event documents disabled for the portal. (V 11.16)
- **Quote a token in an XPath**: `[RevertibleUntil > '[%CurrentDateTime%]']`. Unquoted, `mendix app check` reports CE7802 with the fix in
  its text on 0.9.0-beta ([C §1]); on 11.16 only MxBuild caught it (CE0161, arm H rows 52, 62, 64). An XPath row still owes a build
  (`System.owner`, above).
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

## Found on Linux x64 (smoke run 2026-11-18, 11.16.1; L-n: `ham/SMOKE-LINUX-11.16.1.md`)

- `(set-security-level! 'Off)` fails `MML2002`; it wants the lowercase symbol `'off`. (V 11.16.1, L-22)
- A demo-user password under 12 characters fails `CW8465`: use 12+. `bin/mendix-postgres-run.sh` refuses a short `MX_ADMIN_PASSWORD` for the same reason. (V 11.16.1, L-22)
- Trial session cap: HTTP `402` once it is hit; only an empty-database start frees the seats (Trial runtime licence, above), never retry in a loop. (V 11.16.1, L-22)
- `app build` (`create-portable-package`) refuses an output file that exists: `bin/mendix-gate.sh build` uses a fresh `mktemp` dir; delete or rename the file when calling it by hand. (V 11.16.1, L-21)
- Stop the MCP server before `app check`, `app run` or packaging when the same `.mpr` is involved: the single-opener rule holds on 11.16.1 (`bin/mendix-serve.sh stop`; save first). (V 11.16.1, L-23)
- **PostgreSQL runs through a run configuration** (0.9.0-beta, PostgreSQL 16, [C §5]): `(add-configuration! "Pg" '(databaseType PostgreSql) '(databaseUrl "localhost:5432") '(databaseName "app") '(databaseUserName "mx") '(databasePassword "...") '(runtimePortNumber 8085) '(adminPortNumber 8095))`, `(save!)`, then `(start-app! '(configuration "Pg"))` or `mendix app run <mpr> --configuration Pg`. The password is stored in the model: a local throwaway database only. Probed on a raw `app create` app, not on an `init-project.sh --blank` one. Not tested: whether `app run` still ignores `MX_*` / `MXRUNTIME_*` database settings as on 11.16.1.
- The release package on PostgreSQL: `app build`, then `bin/mendix-postgres-run.sh <app.zip>`. Never `include file("etc/Default")` in `Default.conf`: silently ignored (no logs, no admin user, errors `560` / "Security level should be set to CHECKEVERYTHING"). (V 11.16.1, L-19/L-20; the helper ran a blank app on PostgreSQL 16 on Linux x64: login page and admin login worked; persistence across a restart: see "Data survives a restart" below)
- **Seed data and run a microflow on a running app (V 11.16.1, Linux 2026-11-18).** `(run-microflow! 'Mod.Flow)` through `apply`, microflow with no parameters, runs as the system user and answers `(finished (ms 18.65))` or `(failed "message" (ms n))`. Seed with a seed microflow plus that call. It returns no data: to read data back, write an assert microflow that fails (`parseInteger('...found ' + toString($n))` in a branch; an error end event straight after a decision is CE0710, it must sit in an error-handling branch) and read `finished` vs `failed`. Only on an app started by `start-app!` (tracing agent); the packaged app from `bin/start` has none: seed that one with an after-startup microflow (RuntimeSettings `afterStartupMicroflow`) or psql. Evidence: `ham/SMOKE-LINUX-11.16.1.md`.
- **`.mcp.json` from `init-project.sh` works with Claude Code** (2.1.357, V 0.9.0-beta): its `mendix` entry runs `bin/mendix-serve.sh mcp`, which starts the server on the first tool call, and plain `claude -p` in the project reads `read`/`apply` with no `--mcp-config`. In interactive `claude`, `claude mcp list` shows the project server as "Pending approval" until it is approved once. The server's own skill makes the agent ask before the first write: an unattended prompt must state the decisions (module, access, names). `KitApp` (the project name) is not a module: the blank app's modules are Administration, MyFirstModule and the Marketplace ones.
- **Helper branch flow works** (V 0.0.11-beta, 2026-12-16): `(create-branch! 'h-x)` answers `(branch-created h-x (from main))`, `apply --branch h-x` with `(add-entity! 'Mod 'E)` `(add-attributes! 'Mod.E '((Label String)))`, `(merge-branch! 'h-x 'check)` answers `(branch-merge-checked h-x (conflicts 0))`, `(merge-branch! 'h-x)` `(branch-merged h-x ...)`, then `(save!)` alone. 0.0.7 and 11.16.1: `branch!`, `merge!`, answers `(mergeable h-x)`. `add-entity!` with a bare symbol is MML1003.
- **`mendix toolchain download [<version>]`** (`download-toolchain` on 11.16.1) is the Linux route to MxBuild: ~820 MB into `~/.local/share/mendix-cli/toolchain/`. After a build a Gradle daemon (java, from that folder) stays running: `kill $(pgrep -f gradle-daemon-main)` when done (the project settings deny `pkill`). (V 11.16.1)
- **Data survives a restart on 11.16.1, on both routes (issue #11, V 11.16.1, Linux 2026-11-18).** PostgreSQL package route: row id and `System.User` ids identical after stop/start (`bin/mendix-postgres-run.sh` twice on the same package dir and database). Dev route: `(start-app! 'keep-data)` keeps the built-in database; an empty one needs `(stop-app!)`, then `(start-app!)` (on 0.0.7-beta a plain `(start-app!)` on a running app is a restart that keeps the data: sampleappb, purchase-requests). Evidence and limits: `ham/DB-PERSISTENCE.md`. (Observed once, Linux x64, PostgreSQL 16; macOS and other Postgres majors not tested.)
