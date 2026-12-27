# Linux smoke, Mendix CLI 11.16.1 (2026-11-18)

Issue #12 (plus the seed-data route). Linux x64 container, CLI from the `cli-11.16.1-linux-x64` release asset (SHA-256 verified), JDK 25 from apt,
MxBuild 11.16.1 from `mendix download-toolchain`, a scratch app made by `bin/init-project.sh --blank`, Claude Code 2.1.327. Kit scripts were those of PR #17
(plus the one-line `init-project.sh` deny fix in this PR). PASS / FAIL / REFUSED per step; the log below is the raw output (paths and temp names shortened,
sign-in passwords never printed).

| # | Step | Verdict | Evidence |
|---|---|---|---|
| 1 | `mendix-serve.sh start`, status 0 | PASS | `listening on http://127.0.0.1:<port>/mcp ... toolchain auto`. (First try FAILED: `mendix-bin.sh` used a bash-only expansion under `/bin/sh`: "Bad substitution". Fixed in PR #17 before this run.) |
| 2 | Claude Code `claude -p` over `.mcp.json`, env expansion of URL and Bearer | PASS (summarised; raw output not kept) | `read` answered `(project KitApp (current) ... (unsaved 0))`; plain `claude -p` needs no `--mcp-config` |
| 3 | Claude Code: `read` dry run, then `apply` entity + access, microflow, `(save!)` | PASS (summarised from Claude's own report of each call; raw transcript not kept) | `(apply (revisions 0 1) ... (created MyFirstModule.Item))`, `(apply (revisions 1 2) ... (saved saved))`; one apply of Claude's own was refused `MML0007` (`display` not allowed), nothing applied, it fixed it itself |
| 4 | `(branch! 'h-two)`, write on the branch, `(merge! 'h-two 'check)`, `(merge! 'h-two)`, `(save!)` | PASS | `(branched h-two (from main))`, `(mergeable h-two)`, `(merged h-two ...)`, `(saved saved)`; entity present on `main` afterwards (`entity-view`). My first try had a wrong `add-entity!` form (MML1003), an empty merge still worked mechanically |
| 5 | `(start-app! 'keep-data)` | PASS | `(app running (url "http://localhost:8080/") (applied start) (security CheckEverything) (sign-in (administrator "MxAdmin") (demo ...)))`, 32 s first start; no passwords in the result |
| 6 | `start-app! 'keep-data` keeps data across stop/start | PASS (with control) | Assert flow `finished` after restart with `'keep-data`; `failed ... found` after `(start-app!)` without it |
| 7 | One journey (Playwright, `tests/lib.js`, demo user) | PASS (result line is in the raw log under the "journey (Playwright T-01)" header; screenshot opened by hand, not kept) | `T-01 smoke signed-in-not-on-login PASS` |
| 8 | `mendix-gate.sh check` (server stopped) | PASS | `0 errors, 31 warnings, 0 deprecations, 4 notes`, 1.6 s |
| 9 | `mendix-gate.sh build --keep` (server stopped) | PASS | `GATE build PASS (37s)`, package printed |
| 10 | `mendix-gate.sh check` and `build` beside a running server and app | PASS | `0 errors, 32 warnings`; `build PASS (36s)`; model saved (`unsaved 0`) |
| 11 | `(run-microflow! 'MyFirstModule.SeedItem)` | PASS | `(finished (ms 18.65))` |
| 12 | `mendix-postgres-run.sh` boot 1 / boot 2, same database (issue #11) | PASS | recorded by the PR for #11 (`ham/DB-PERSISTENCE.md`) |

Not run: interactive Claude Code approval of the project server; `merge!` with a conflict; `app-run.sh`; macOS. (cut in this fork)

## Learnings L-16..L-25

The ids that `skills/mendixcli-gotchas.md` and `project-bin/mendix-postgres-run.sh` cite. **V** = verified in this run,
**U** = claimed, not verified here. Salvaged from the learnings record of PR #13; kept as recorded on 11.16.1.

| # | Learning | Status |
|---|---|---|
| L-16 | Linux CLI release zip verifies (sha256 matches SHA256SUMS); `download-toolchain 11.16.1` = 820 MB download, 1.6 GB on disk, 33 s. | V |
| L-17 | MCP works on Linux: `run-mcp-server <mpr> --http --port <p>` with `MENDIX_MCP_TOKEN`; tools `read`/`apply`; entity, microflows, published REST, page, security applied first time, <0.1 s per call. stdio not tested; Claude Code over `.mcp.json`: step 2 above. | V |
| L-18 | JDK 25 is a hard prerequisite: check fails `CE6208 ... Java 25`, packaging fails `System Java 25 is required`. Linux fix: `apt-get install openjdk-25-jdk-headless`. | V |
| L-19 | `run-app` ignores `MX_*` / `MXRUNTIME_*` DB settings and always uses HSQLDB. PostgreSQL worked only by editing `etc/configurations/Default.conf` in the unzipped portable package and running `bin/start`. | V |
| L-20 | `include file("etc/Default")` in the package config is silently ignored (no logs, no admin user; errors `560`, "Security level should be set to CHECKEVERYTHING"). | V |
| L-21 | `create-portable-package` refuses an existing output file; package 372 MB, 41-43 s. `mendix check` 1.4 s on a small app. | V |
| L-22 | `set-security-level!` wants lowercase `'off` (else `MML2002`); demo passwords need 12+ characters (`CW8465`); the trial licence caps sessions (`402`). | V |
| L-23 | The single-opener rule holds on 11.16.1: stop the MCP server before `check`, `run-app` and packaging (step 10 above saw both gates pass beside a server on a saved model: when in doubt, stop it). | V |
| L-24 | `start-app!` / `run-microflow!` through MCP were not exercised in the first pass; superseded by steps 5 and 11 above. | U, then V |
| L-25 | `mendix-container.sh` / `mendix-linux` assume macOS + arm64 (colima, fixed IP); on Linux bypass them with `MENDIX_BIN` pointing at the CLI. | V |

## Raw log

The log joins several runs, named by the `===` lines. The `revisions` counters restart whenever the MCP server restarts (runs A/C share one server; later runs started a new one). Sections are in the order they were run.

```
=== run A: server start 1 (Claude Code session before this; branch/merge first attempt) ===
### apply (branch! 'h-one)
(apply (revisions 2 2) (value (branched h-one (from main))))
rc=0
### apply --branch h-one (add-entity! 'MyFirstModule.Extra) (add-attribute! 'MyFirstModule.Extra.Label 'string)
(apply (revisions 2 2) (errors (error MML1003 #f "'add-entity!' takes 2 arguments, and this call passes 1; the form is (add-entity! domain-model name)" (line 1) (column 1)) (error MML1003 #f "'add-attribute!' takes 3 arguments, and this call passes 2; the form is (add-attribute! entity name kind)" (line 1) (column 36))))
rc=1
### read (project-info)
(read (dry-run) (revisions 2 2) (errors (error MML1011 #f "'project-info' isn't bound; did you mean project-of?; (skill 'mendix-project) teaches it" (line 1) (column 2))))
rc=1
### apply (merge! 'h-one 'check)
(apply (revisions 2 2) (value (mergeable h-one)))
rc=0
### apply (merge! 'h-one)
(apply (revisions 2 3) (value (merged h-one)))
rc=0
### apply (save!)
(apply (revisions 3 3) (saved saved))
rc=0
### read (list (entity-attributes 'MyFirstModule.Extra))
(read (dry-run) (revisions 3 3) (errors (error MML1011 #f "'entity-attributes' isn't bound; did you mean entity-view or entity-access-view or entity?; (skill 'mendix-domain-model) and (skill 'mendix-security) teach them" (line 1) (column 8))))
rc=1
=== run C: branch/merge, second attempt (same server, counters continue) ===
### apply (branch! 'h-two)
(apply (revisions 3 3) (value (branched h-two (from main))))
rc=0
### apply --branch h-two (add-entity! (unit 'DomainModel 'MyFirstModule) 'Extra) (add-attributes! 'MyFirstModule.Extra '((Label String)))
(apply (revisions 3 4) (value #<ref MyFirstModule.Extra.Label>) (difference ((DomainModel MyFirstModule) (created MyFirstModule.Extra))) (diagnostics (new (diagnostic warning CW8437 #<ref MyFirstModule.Extra> #f "The entity 'MyFirstModule.Extra' has no access rule, and the project checks security for everything, so no role can read it. Add an access rule for the roles that use it."))))
rc=0
### read --branch main (modules-entities)
(read (dry-run) (revisions 4 4) (errors (error MML1011 #f "'modules-entities' isn't bound; did you mean modules?; (skill 'mendix \"references/reading-and-selectors.md\") teaches it" (line 1) (column 2))))
rc=1
### read --branch main (domain 'MyFirstModule)
(read (dry-run) (revisions 4 4) (errors (error MML1011 #f "'domain' isn't bound" (line 1) (column 2))))
rc=1
### read --branch h-two (domain 'MyFirstModule)
(read (dry-run) (revisions 4 4) (errors (error MML1011 #f "'domain' isn't bound" (line 1) (column 2))))
rc=1
### apply (merge! 'h-two 'check)
(apply (revisions 4 4) (value (mergeable h-two)))
rc=0
### apply (merge! 'h-two)
(apply (revisions 4 5) (value (merged h-two (diagnostics (new (diagnostic warning CW8437 #<ref MyFirstModule.Extra> #f "The entity 'MyFirstModule.Extra' has no access rule, and the project checks security for everything, so no role can read it. Add an access rule for the roles that use it."))))))
rc=0
### apply (save!)
(apply (revisions 5 5) (saved saved))
rc=0
### read (domain 'MyFirstModule)
(read (dry-run) (revisions 5 5) (errors (error MML1011 #f "'domain' isn't bound" (line 1) (column 2))))
rc=1
### read --branch main (entity-view 'MyFirstModule.Extra)
(read (dry-run) (revisions 5 5) (value (entity MyFirstModule.Extra (attributes (Label String 200)) (associations))))
rc=0
### apply (start-app! 'keep-data)
(apply (revisions 5 5) (value (app running (url "http://localhost:8080/") (applied start) (security CheckEverything) (sign-in (administrator "MxAdmin") (demo "demo_administrator") (demo "demo_user")))))
rc=0
### read (app-status)
(read (dry-run) (revisions 5 5) (value (app running (url "http://localhost:8080/") (version "11.16.1") (health unknown) (license unlicensed))))
rc=0
### read (apropos "query")
(read (dry-run) (revisions 5 5) (value (add-database-query! QueryOptions QueryParameter QueryParameterUsage QueryParameterMapping QueryBasedRemoteEntitySource OqlQuery DatabaseQuery ExecuteDatabaseQueryAction OptionalQueryParameterUsage RequiredQueryParameterUsage query queryOptions queryParameter queryParameters queryParameterMappings queryParameterMappingsRuntime dynamicQuery useQuerySegment ignoreErrorsInQuery)))
rc=0
### read (apropos "oql")
(read (dry-run) (revisions 5 5) (value (oql-version-2? OqlQuery OqlViewValue OqlDataSetSource OqlViewEntitySource OqlViewAssociationSource oql oqlRuntime useOQLVersion2)))
rc=0
### apply (run-microflow! 'MyFirstModule.SeedItem)
(apply (revisions 5 5) (value (finished (ms 18.65))))
rc=0
=== run B: server stopped; PostgreSQL up, gate runs, packaged BOOT 1 / BOOT 2 ===
16  main    5432 online postgres /var/lib/postgresql/16/main /var/log/postgresql/postgresql-16-main.log
### mendix-gate.sh check smoke-01
GATE check PASS: mendix check: diagnostics: 0 errors, 31 warnings, 0 deprecations, 4 notes (warnings and notes not shown; -w and --info show them).
### mendix-gate.sh build smoke --keep
GATE build PASS (37s)
package: <mktemp dir>/app.zip
### BOOT 1
mendix-postgres-run: wrote ../pkg.run/etc/configurations/Default.conf (db localhost:5432/persist as mx, admin MxAdmin, no include file())
mendix-postgres-run: answering on http://127.0.0.1:8080/ (HTTP 200, pid 19406)
-- after boot 1
7036874417766549|boot|1
### BOOT 2 (same package dir, same database)
mendix-postgres-run: wrote pkg.run/etc/configurations/Default.conf (db localhost:5432/persist as mx, admin MxAdmin, no include file())
mendix-postgres-run: answering on http://127.0.0.1:8080/ (HTTP 200, pid 19745)
-- after boot 2
7036874417766549|boot|1
7036874417779368|boot|1
=== keep-data persistence on run-app (built-in HSQLDB) ===
### apply (start-app! 'keep-data)
(apply (revisions 1 1) (value (app running (url "http://localhost:8080/") (applied start) (security CheckEverything) (sign-in (administrator "MxAdmin") (demo "demo_administrator") (demo "demo_user")))))
rc=0
### apply (run-microflow! 'MyFirstModule.SeedItem)
(apply (revisions 1 1) (value (finished (ms 4.78))))
rc=0
### apply (run-microflow! 'MyFirstModule.AssertItemsAtLeast3)
(apply (revisions 1 1) (value (finished (ms 17.89))))
rc=0
### apply (stop-app!)
(apply (revisions 1 1))
rc=0
### apply (start-app! 'keep-data)
(apply (revisions 1 1) (value (app running (url "http://localhost:8080/") (applied start) (security CheckEverything) (sign-in (administrator "MxAdmin") (demo "demo_administrator") (demo "demo_user")))))
rc=0
### apply (run-microflow! 'MyFirstModule.AssertItemsAtLeast3)
(apply (revisions 1 1) (value (finished (ms 16.45))))
rc=0
### apply (stop-app!)
(apply (revisions 1 1))
rc=0
=== control: start WITHOUT keep-data ===
### apply (start-app!)
(apply (revisions 1 1) (value (app running (url "http://localhost:8080/") (applied start) (security CheckEverything) (sign-in (administrator "MxAdmin") (demo "demo_administrator") (demo "demo_user")))))
rc=0
### apply (run-microflow! 'MyFirstModule.AssertItemsAtLeast3)
(apply (revisions 1 1) (value (failed "Failed to evaluate expression, error occurred on line 1, character 1\nparseInteger('Assertion failed: expected at least 3 Item objects, found ' + toString($ItemCount))\n^\n\tat MyFirstModule.AssertItemsAtLeast3 (CreateOrChangeVariable : 'Raise error')\n\nAdvanced stacktrace:" (ms 30.91))))
rc=0
### apply (stop-app!)
(apply (revisions 1 1))
rc=0
### apply (add-demo-user! 'journey_user "<password>" 'Administration.Account 'Administration.Administrator) (save!)
(apply (revisions 1 1) (errors (error MML5009 add-demo-user! "The project security has no user role Administration.Administrator." (line 1) (column 1))))
rc=1
### apply (start-app! 'keep-data)
(apply (revisions 1 1) (value (app running (url "http://localhost:8080/") (applied start) (security CheckEverything) (sign-in (administrator "MxAdmin") (demo "demo_administrator") (demo "demo_user")))))
rc=0
### read (user-roles-with 'Administration.Administrator)
(read (dry-run) (revisions 1 1) (value (Administrator)))
rc=0
### apply (add-demo-user! 'journey_user "<password>" 'Administration.Account 'Administrator) (save!)
(apply (revisions 1 2) (difference (#<ref Security$ProjectSecurity> (changed (document ((demoUsers 3) created))))) (saved saved))
rc=0
(apply (revisions 2 2) (value (app running (url "http://localhost:8080/") (applied restart) (security CheckEverything) (sign-in (administrator "MxAdmin") (demo "demo_administrator") (demo "demo_user") ...[truncated for this record]
=== journey (Playwright T-01) ===
{"row":"T-01","scenario":"smoke","step":"signed-in-not-on-login","result":"PASS","evidence":"docs/progress/snapshots/scenarios/T-01-smoke-signed-in-not-on-login-pass-CP-2.png","defect":""}
### gate check WHILE server+app run
GATE check PASS: mendix check: diagnostics: 0 errors, 32 warnings, 0 deprecations, 5 notes (warnings and notes not shown; -w and --info show them).
rc=0
### gate build WHILE server+app run
GATE build PASS (36s)
```
