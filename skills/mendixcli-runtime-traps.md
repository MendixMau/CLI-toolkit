---
name: mendixcli-runtime-traps
description: Mendix 11.16 runtime, portable-package and session traps met while running CLI-built apps (request handlers, trial licence, constants in a package run, Basic auth, stale runtimes, setup). Load when a running app, a package run or a custom Java handler misbehaves in a way mendixcli-gotchas.md does not explain.
---

# Mendix CLI runtime and package traps (11.16.0 / 11.16.1)

**Applies to:** any Mendix CLI project, Stages 5-7, once the app runs (dev start, `run-app` or a portable package).
**Purpose:** the runtime side of the gotcha ledger. `mendixcli-gotchas.md` (baseline) covers the CLI, the model
writer and the first start; this file covers what bites after that. Read the row that matches the symptom, apply
the fix, and do not debug the app first.

Status tags as in `mendixcli-gotchas.md`: **V 11.16.0** = seen on CLI 11.16.0 with the Studio Pro 11.16.0 Beta
runtime (macOS arm64); **V 11.16.1** = seen on CLI 11.16.1 (Linux x64 or arm64). A row seen on one version only is
not re-checked on the other. "Unverified" means the source itself could not confirm it.

## Custom request handlers

| Symptom | Cause | Fix | Version |
|---|---|---|---|
| `Core.addRequestHandler("rest/myapi/v1/", h)` logs "Added request handler" with no warning, then every call answers an empty 404; the handler is never invoked | The runtime matches a request handler on the **first path segment only**; the platform's own `rest/` handler wins | Register on one segment (`rest/`) and dispatch on the full request URI inside your handler | V 11.16.0 |
| A custom `p/` handler added from the after-startup flow never answers; `curl -i /p/<page>` still gives the platform's 301 to `/#/<page>` | The web client registers its own `p/` (`PageUrlRequestHandler`) after the after-startup flow and replaces yours; the log shows both "Added request handler 'p/'" lines | Register again from a daemon thread about 10 s after startup (one run added a second re-registration at 60 s to be safe); check which handler answers with `curl -i` | V 11.16.0 |
| An unknown path under a published REST service answers 404 and no audit or log microflow runs | The runtime answers an unknown path of a published service before any microflow | Accept it as a platform limit, or put a proxy in front. A `rest/` Java handler would have to take over every valid call too | V 11.16.1 |

## Sessions and the trial licence

| Symptom | Cause | Fix | Version |
|---|---|---|---|
| After `Core.logout(s)` the session still shows in `Core.getActiveSessions()`, still counts toward the 6-session cap, and joining it loops on redirects | `Core.logout` on a session that still has a request in flight leaves a zombie | Remember ended session ids, never hand them out again, and call `Core.logout` on them a second time when you need room: the second call clears it | V 11.16.0 |
| Each refused deep link (403 on a page the role may not open) costs one more trial seat; an authorisation-matrix walk fills all 6 and then every Basic-auth REST call answers 401 ("Maximum number of sessions exceeded") | `/p/<page>` becomes `/#/<page>`, `/xas/` answers 403, the client goes to `login.html?messageCode=403`, a new OIDC sign-in starts and the old session is orphaned until it times out | Send a 403 after such a load to an access-denied page in the same session (client side, page access rules unchanged); in test harnesses delete orphan session rows between cells and run journey processes one at a time | V 11.16.1 |
| The app stops by itself after about 3 h 20 min with no earlier warning; log: "LicenseService: Maximum run time exceeded, framework is now terminating" | The trial licence caps runtime duration | Restart before the limit in long unattended runs and plan for in-flight work (workflow tasks were mid-execution when it fired) | V 11.16.0 |
| Signing in to one app on `localhost` signs another app out | All apps share one host and therefore one `XASSESSIONID` cookie. The package's `etc/variables.conf` maps the documented env var `RUNTIME_PARAMS_COM_MENDIX_CORE_SESSIONIDCOOKIENAMEKEY` to `com.mendix.core.SessionIdCookieNameKey`, which the runtime does not read | 11.16.0: add `"com.mendix.core.SessionIdCookieName" = "XASSESSIONID_<APP>"` (no `Key`) to the unzipped package's `etc/variables.conf` and check `Set-Cookie` per port. 11.16.1: the `...Key` form is "Unknown configuration setting" as a model custom setting, a quoted conf key and through the env mapping; the non-`Key` line was not re-tried. **Recheck on your version**; the fallback that worked is one browser cookie jar per app in tests | V 11.16.0 (fix), V 11.16.1 (`Key` refused) |

## Constants and configuration in a package run

| Symptom | Cause | Fix | Version |
|---|---|---|---|
| `MX_<Module>_<Const>` or `MXRUNTIME_*` environment variables have no effect | Neither the raw runtime nor `run-app` reads them (that mapping belongs to the Cloud Foundry buildpack) | Put constants in `runtime.params.MicroflowConstants` in the unzipped package's `etc/configurations/Default.conf` (`bin/mendix-postgres-run.sh` takes them through `MX_CONF_EXTRA`; this replaces the model-written `MicroflowConstants` line, see the next row), never in the repo; secrets can also be read by Java from the environment | V 11.16.0, V 11.16.1 |
| A portable-package run on PostgreSQL stops at start: "Could not find value for constant '<Module>.<Const>'" (may first show as a workflow expression parse error) | The model's `MicroflowConstants` custom setting (written for `run-app` / `start-app!`, see the gotchas file) overrides the package's own constant object | Strip the model-written `MicroflowConstants` custom-setting line from the unzipped package's `Default.conf` before `bin/start` (`bin/mendix-postgres-run.sh` does not remove it), then supply any constant values through `MX_CONF_EXTRA` as in the row above; keep the custom setting in the model for `run-app` / `start-app!` | V 11.16.1 |

## Basic auth on published REST

| Symptom | Cause | Fix | Version |
|---|---|---|---|
| A user with `WebServiceUser = true` gets 401 "username-password combination is invalid" on Basic auth to a published REST service, with the right password and role | That flag breaks the built-in Basic check here (proved by flipping it in the database: 401 to 200) | Keep the integration user a normal local user (`WebServiceUser = false`) with its API role | V 11.16.1 |
| After three wrong-password calls every integration call and reset answers 401 | Mendix blocks an account after 3 consecutive wrong passwords, and a Basic check that calls `Core.login` for any name counts each failed call | Clear `System.User.Blocked` by hand; in tests put one valid call after each wrong one (a success resets the counter). Lockout versus rate limit is a security decision: raise it, do not pick silently | V 11.16.1 |
| Parallel calls by one Basic-auth user: some answer 403 "not allowed to access this resource" although credentials are right | Concurrent `Core.login` + logout per call for the same user race | Have the caller retry with backoff, or serialise calls per technical user | V 11.16.1 |

## Processes, ports and the server

| Symptom | Cause | Fix | Version |
|---|---|---|---|
| After a restart `/health` answers 200 but the app behaves like the old model; the new start logged "Admin port ... already in use" or failed to bind | A stale runtime kept the port; killing a wrapper pid left the java process alive | Kill the pid in `<package>.run/log/start.pid` (the java pid) before starting; check the model version, not only `/health` | V 11.16.1 |
| `bin/mendix-serve.sh start` or `bin/mendix-gate.sh` started from a tool shell: the server is "not running" right after | The process dies when the tool shell exits | Start them with `setsid` (`setsid bin/mendix-serve.sh start`) | V 11.16.1 |
| The MCP server process dies during `(check-build)` ("Bundling the app...") after about 100 minutes and 100 calls; the app runtime it started keeps its port | Unknown; long sessions only (compare the LMDB reader-slot leak in the gotchas file) | `bin/mendix-serve.sh start` again; kill the orphan runtime on the app port; save often so nothing is lost | V 11.16.1 |

## Java and the client API

| Symptom | Cause | Fix | Version |
|---|---|---|---|
| MxBuild: "package com.fasterxml.jackson... does not exist" in a Java action | Jackson is on the runtime classpath but not on the project's compile classpath | Parse JSON by hand (a small helper class) or ship your own JSON library in `userlib/` | V 11.16.0, V 11.16.1 |
| `git diff` of a `javasource/**` file shows a whole-file change | The CLI / MxBuild rewrites the file with CRLF line endings | Review with `git diff --ignore-space-at-eol` | V 11.16.1 |
| A Playwright probe cannot call a microflow through `mx.data.action` | `mx.data.action` is disabled in Strict Mode, like `mx.data.get` | Prove behaviour through the UI as the role; set rows through the database (or a seed microflow) for looks | V 11.16.1 |

## Setup

| Symptom | Cause | Fix | Version |
|---|---|---|---|
| The first `bin/mendix-gate.sh build` on a fresh Linux host fails "No MxBuild toolchain" | `init-project` does not run `mendix download-toolchain` | Run `mendix download-toolchain` once after init (Linux; macOS arm64 has no download, see the gotchas file) | V 11.16.1 |
| In a cloud or fresh session the `mendix` MCP tools are missing ("INVALID_CONFIG: 'url' is not a valid URL") | `.mcp.json` reads `${MENDIX_MCP_URL}`, and the session started without it set | Export it before starting Claude Code (`eval "$(bin/mendix-serve.sh env)"`), or give `.mcp.json` a default `${MENDIX_MCP_URL:-http://127.0.0.1:<port>/mcp}` plus a `headersHelper` script that starts the server and prints the Bearer header (the kit does not ship that script, the project writes it; one server serves one project) | V 11.16.1 |
| Importing the OIDC SSO Marketplace module (5.0.0) leaves errors | It depends on CommunityCommons, Encryption, MxModelReflection and UserCommons | Import those first; `import-module!` through MCP imports without stopping the server; then `(update-widgets! 'Module)` per module clears CE0463 | V 11.16.1 |
