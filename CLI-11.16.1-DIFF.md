# Mendix CLI 11.16.0 to 11.16.1: what changed, and what the kit does about it

Measured 2026-11-14 on this Mac (macOS arm64) with the 11.16.0 CLI and the 11.16.1 dev CLI. Kit round 3 targets 11.16.0,
kit round 4 (this branch) targets 11.16.1. Tags: **VERIFIED** = run here, **UNVERIFIED** = could not be run here.

## The blocker

Build and run need MxBuild 11.16.1 or a later 11.16 patch. This Mac has Studio Pro 11.16.0 Beta only, and
`mendix download-toolchain` ends with exit 44 on macOS arm64 ("The Mendix CDN has no MxBuild for osx-arm64, only for
Linux and Windows"). The README says a dev build ships its own toolchain archive, installed with
`install.sh --toolchain <folder>`; we do not have that archive. So `create-portable-package`, `run-app`,
`(check-build)` and `(start-app!)` are all refused (MML2005) and every runtime claim below was UNVERIFIED on that Mac. On Linux x64 `mendix download-toolchain` provides MxBuild 11.16.1 and the build and start rows pass (see `ham/SMOKE-LINUX-11.16.1.md`, 2026-11-18).
A project created or saved by the 11.16.1 CLI is also refused by the 11.16.0 CLI. Projects in the system temp folder
are treated as temporary by MxBuild and removed after a build (README), so build outside /tmp.

## Renames

| 11.16.0 | 11.16.1 |
|---|---|
| `app build --output x.zip --project P` | `create-portable-package MPR -o x.zip` |
| `app run --project P` | `run-app MPR` |
| `mcp [--project P] --http --port N` | `run-mcp-server MPR --http --port N [--token T]` |
| `lisp run [--project P] file` | `run-lisp MPR [SCRIPT] [-e forms]` (project positional; `--project`/`-p` gone) |
| `lisp run --check` | `run-lisp -n` / `--dry-run` (exit 300 when it would add errors) |
| `lisp check --project P` | `check-lisp SCRIPT... --mpr-file MPR` |
| `lisp repl` | `run-lisp-repl` |
| `toolchain ...` | `show-toolchain`, `find-toolchain`, `set-toolchain` |
| `skills write DIR` | `export-skills DIR` |

New verbs: `download-toolchain`, `check-lisp`, `format-lisp`, `export-skills`, `show-skill`, `module-import` (as before, new codes).

## Exit codes and flags

- Most commands: 0 ok, 100 bad arguments, 111 project not found, 200 output not writable, 300 failed (script error,
  refusal, failed build), 400 unsupported version.
- `check` is a bitmask (1 errors, 2 warnings, 4 deprecations, 8 best practice); with `--fail-on <level>` it returns 0 or 1.
  `--severity` is gone. New: `--gnu` (one finding per line), `-w`, `-d`, `-b`, `--info`, `--ham-codes`, `--sarif`, `--codes`,
  `--module-names`. Summary line is now "The app contains: N errors." (with `--gnu -w` the old "mendix check: diagnostics" line appears).
- `module-import MPK MPR` (mpk first): own codes 111, 112, 114, 117, 119, 121, 125, 126, 129, 208, 303, 308, 313, 314.
- Observed: `run-lisp --dry-run` on a script with an unbound name and a bad import returned exit 44, not the 300 the help
  promises (one sample; treat the exit code as unreliable and read the `(errors ...)` output).
- MCP server: the token is never printed ("Token: the one MENDIX_MCP_TOKEN gives."). It comes from `--token`,
  `MENDIX_MCP_TOKEN` or an `mcp-token` file in `MENDIX_HOME`. The "is listening at" ready line is kept. A second opener of a
  project gets "already open in another process (PID)". VERIFIED.
- `MENDIX_HOME` (default `~/.local/share/mendix-cli`) holds `toolchains.txt`, shared by both CLI builds (key `11.16=`). Use a
  separate `MENDIX_HOME` when testing, or the live build's toolchain choice changes. `MENDIX_TOOLCHAIN` beats `MENDIX_STUDIO_PRO_ROOT`.

## Lisp API (apropos on a blank project)

Procedures 703 to 757. Types (914), properties (1002) and syntax (33) unchanged.

**Removed (23):** add-access-rule!, add-to-user-role!, app-counts, claim!, credentials-with-defaults, describe-or-false,
element-named, flow-counts, folder-at, folder-named, force-store!, insert-user-role!, insert-widget!,
module-entities-without-access-rules, module-flow-counts, module-layout-counts, module-rings, naming-review, posture,
property-or, remove-rule-role!, review-module-names, translation-of.
Kit impact: `folder-named`/`folder-at` became `(folder ...)`, `naming-review` became `naming-view`, `element-named` became a
`locate`/`descendants` selector in the idioms table. `application-status` is not in either API list; `(app-status)` answers
over MCP (returned `(app not-running)`), so the skills now say `(app-status)`.

**Added (77), the ones that matter:**
- App runtime: start-app!, stop-app!, app-status, app-log, app-log-level!, app-log-nodes, app-requests, app-statistics,
  app-threads, app-trace, app-users, app-data-snapshots, app-database-changes, save-app-data!, restore-app-data!,
  check-build, run-microflow!, interrupt-request!. `start-app!` is now also bound in `run-lisp` (was MCP-only, B-6); it
  refuses with the toolchain message. VERIFIED (refusal only).
- Debugging: breakpoints, add-breakpoint!, remove-breakpoint!, step!, continue!, paused, wait-for-pause.
- Integrations: create-json-structure!, create-import-mapping!, create-export-mapping!, create-published-rest-service!,
  create-consumed-odata-service!, set-scheduled-event!, set-task-queue-threads!.
- Security and demo users: add-demo-user!, set-demo-users!, set-security-level!, set-anonymous-access!, set-password-policy!.
- Model and layout: add-index!, add-event-handler!, add-module-roles!, add-navigation-profile!, create-snippet!,
  copy-document!, move-element!, layout-domain-model!, set-properties!, set-documentation!, set-pwa!, folder, naming-view,
  posture-view, best-practice-check, code-measures.
- Design properties and Java: design-properties, update-design-properties!, rename-design-properties!, duplicate-widget!,
  sync-java-dependencies!. Export: export-module!, export-package!, store-defaults!.

## Skills, plugin and hooks

- `export-skills` vs `skills write`: `mendix-app-testing` is folded into `mendix-app-run/references/testing.md` and a
  debugging reference is added; the `pitfalls.md` files are gone; new `(batch ...)` form for many writes; new rules
  "platform first, Java last" and "ask before you build"; `(start-app! 'background)`, `'full`; names may be symbols.
- Plugin payload: `.mcp.json` args `mcp` became `run-mcp-server`; `hooks.json` and `plugin.json` are identical. New codex,
  copilot and pi packages and an `install.sh`. The base SKILL.md is shorter. The new inspector app serves MCP on 127.0.0.1:7337.

## Gotchas in skills/mendixcli-gotchas.md

| Gotcha | Status on 11.16.1 |
|---|---|
| Blank-app start exit 111 / 104 / 101 | UNVERIFIED (no run possible). Init's fixes stay; re-test first when MxBuild 11.16.1 is available |
| No JSON structure, import mapping, Send REST form | FIXED on the model side. create-json-structure!, create-import-mapping!, create-export-mapping!, create-consumed-rest-service! + send-rest and create-published-rest-service! ran clean in run-lisp; `check` showed only errors from my test script's missing roles. Runtime UNVERIFIED |
| Published REST | create-published-rest-service! exists and ran. Runtime UNVERIFIED |
| Scheduled events | set-scheduled-event! accepts two enabled events (info CI8436 only). The runtime HOCON bug is UNVERIFIED |
| Marketplace import not checked by CLI | PARTLY FIXED. `check` now reports CE0463 and CE6087 after module-import (verified on CommunityCommons then UserCommons: 14 errors; update-widgets! then update-design-properties! then save: 0). MxBuild side UNVERIFIED |
| "No Marketplace download" | WRONG, rewritten: `mxcli marketplace download <id>` (PAT) then `mendix module-import` or `mxcli marketplace install --file` |
| start-app! MCP-only | CHANGED: also in run-lisp |
| Server log prints the token | FIXED |
| start-app! result shows passwords | UNVERIFIED (11.16.1 skill text says not) |
| B-8 project deleted by build, deployment/web rewrite, run-settings.scm still needed | UNVERIFIED |
| Gates beside a running server, LMDB slot leak B-37 | UNVERIFIED on 11.16.1 |

## What the kit changed

Commit 1 (scripts): `mendix-serve.sh`, `mendix-gate.sh`, `app-run.sh`, `row.sh`, `mendixcli-pack.sh`, `init-project.sh` use the new
verbs; default engine is the 11.16-1113 CLI with `MENDIX_BIN` as override; Studio Pro is exported only if installed and
`MENDIX_TOOLCHAIN` is unset. Later commits: skills, ROUTING, agents, HAM-PORT, gotchas (names, tags, toolchain section).
Not ported: `project-bin/run-settings.scm` is kept as is, marked "not re-verified on 11.16.1"; `download-toolchain` is not
wired in because it fails here.

## Benchmark (seconds, fresh blank app, one after the other)

Old = CLI 11.16.0 + kit round 3. New = CLI 11.16.1 + kit round 4 (isolated MENDIX_HOME). "refused" = exit 1 in about 2 s with
the MxBuild-version message, so no timing exists.

| step | old r1 | old r2 | new r1 | new r2 |
|---|---|---|---|---|
| init (blank app, security, settings) | 3.8 | 24.2 | 3.8 | 4.7 |
| row apply 01 (with check gate) | 2.7 | 2.0 | 2.4 | 2.0 |
| gate check 01 | 0.2 | 0.2 | 0.2 | 0.3 |
| gate build 01 | 171.4 | 68.5 | refused | refused |
| MCP server start | 1.2 | 1.2 | 1.1 | 1.2 |
| first start-app! keep-data | 45.3 | 16.1 | refused | refused |
| row 02 apply + save (MCP) | 0.2 | 0.1 | 0.1 | 0.2 |
| start-app! hot (restart) | 12.6 | 8.5 | refused | refused |
| stop app | 0.7 | 0.6 | 0.1 | 0.1 |
| MCP server stop | 1.6 | 1.1 | 0.1 | 0.1 |

Model-only steps are the same speed. Old r1 vs r2 differences are cold vs warm MxBuild (and one disk-noise init). The
build and start rows cannot be compared until MxBuild 11.16.1 exists here; rerun `/tmp/cli-diff/bench/bench.sh`-style steps then.
