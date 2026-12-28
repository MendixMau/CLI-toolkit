# HAM port: the Mendix CLI fork of mxcli-project-toolkit

> **Names.** The toolkit is **Mendix Agent Harness**, the harness layer. HAM is the former name of the engine, now Mendix CLI.
> File, folder and repository names that contain `ham` are unchanged, so existing projects keep working.

Branch `ham` of a local clone of mxcli-project-toolkit, forked at `7d7594b0` (2026-11-05). Caught up with upstream master `80e5a41` on 2026-12-04 and `75d3c932` on 2026-12-15 (see CHANGELOG-HAM.md). The first catch-up's merge commit was lost to a squash merge, so the histories still shared no commit; the 2026-12-15 merge commit has upstream as its second parent, and only a merge that keeps it (not a squash) lets the next sync be an ordinary `git merge`. It has no `origin` and
is never pushed. The engine for Stages 5 to 7 is **Mendix CLI** (formerly HAM, command `mendix`; pinned to 0.9.0-beta and Mendix 11.18 since 2026-12-21, `ham/CLI-0.9-DIFF.md`; this paragraph describes the 11.16.1 port):
`~/Mendix/engine/mendix-cli/mendix` (resolved by `project-bin/mendix-bin.sh`: `MENDIX_BIN`, then `MENDIX_ENGINE_DIR` default, then PATH), Java 25. Build and run need
MxBuild 11.16.1 or a later 11.16 patch: Studio Pro 11.16.0 Beta is refused, and on macOS arm64 `download-toolchain` has no
package (see CLI-11.16.1-DIFF.md). Kit round 4 is the port to these names; round 3 targets 11.16.0.
First user: arm H of the first build experiment (night of 2026-11-05).

## What stayed

- Stages P to 4 are unchanged, except that the lean cut (`LEAN.md`) removed skills those stages named; the requirements-driven Stage 0-1 set (`document-discovery`, `kb-generation`, `image-transcription`, `bootstrap-project`) is restored verbatim from the fork point. The migration set (ten skills, `pipelines/outsystems`, `pipelines/java-angular`, `pipelines/node-express-react`) is restored too, adapted to this route; see `LEAN.md`, "Restored". So are changing an existing app, its audit route and change review. Still absent: the Mendix-to-Mendix rehost pipeline, which needs mxcli. `bootstrap-project.md` still describes the mxcli-init ordering; on this fork `bin/init-project.sh` replaces `mxcli init`, so skip that step. Runbook, interview protocol, checkpoints, templates, gate-check stages 0-4, the
  ba and architect agents. Only references that assumed mxcli were fixed: the fork banner, intake Q13 (no
  `.test.mdl`), and the build plan's module close row (see below).
- Method skills used in Stages 5 to 7 (iterative-build-loop, walking-skeleton, ui-loop, module-review,
  testing-shape, journey-proof, wiring-sweep and the rest) stay. Their mxcli commands are translated row by row in
  `ROUTING-MENDIXCLI.md`. The skill text itself was not rewritten.

## What changed, and why

| Change | Why |
|---|---|
| `skills/mendixcli-build-loop.md` (new) | One page for the Stage 5-7 loop: pack, `scripts/<row>.scm`, MCP `read` then `apply`, lead merge, `(save!)` alone or last, `mendix check` gate, MxBuild at module close, `start-app!`, tests, close |
| `skills/mendixcli-gotchas.md` (new, from the private ham-gotchas notes) | Every trap marked V 11.16 (reproduced tonight) or rc.10 (older). HAM-BUGS B-1..B-10 folded in with their numbers |
| `skills/mendixcli-idioms.md` (new, from ham idioms) | The forms agents guess wrong. 11.16 table on top: security level, `add-entity!` with a symbol name, save last, import line, `-e --project` |
| `ROUTING-MENDIXCLI.md` (new, from an earlier HAM run, docs/toolkit-for-ham.md) | The file router for Stages 5 to 7, with a Mendix CLI translation per file. `mendix-model` became `mendix`, `ham-*` became `mendixcli-*`, the gate became `bin/mendix-gate.sh check` |
| `project-bin/mendix-serve.sh` | One MCP server per project. Status is an exit code. A single nohup start (no hanging subshell). The token is never printed. **Defers** to a server it did not start: one on the port (the harness serve.sh for arm H on 7363), or any `mendix run-mcp-server` process that holds this .mpr |
| `project-bin/mendix-gate.sh` | `check` runs `mendix check --gnu --fail-on error`. `build` runs `mendix create-portable-package -o` into a fresh mktemp dir outside the project (B-8 deleted a project once), checks the project still exists, then deletes the zip |
| `project-bin/row.sh` | The per-row script file: lint, dry run, `body` for MCP. `apply` works only when no server holds the project. The `(save!)` is appended last |
| `project-bin/mendix-constants.sh`, `run-settings.scm` | Write the MicroflowConstants custom setting again after a constant change (B-2). They use the harness `tools/mfconst-sync.scm` when it is present. `run-settings.scm` also adds the DB settings (B-3) for `--blank` projects |
| `project-bin/app-run.sh` | `mendix run-app` in the background as the shell route (B-6: `start-app!` was MCP-only on 11.16.0; 11.16.1 lists it in `run-lisp` too). Ready line checked: "Application ready: running at". Cut in lean-2 for `mendix run-app` (cut in this fork) |
| `project-bin/mcp-call.py` | Scripted MCP calls that always send DELETE for their session (otherwise the server answers every later client with 409) |
| `project-bin/mendixcli-pack.sh` (from ham-pack.sh) | Per-row context pack: brief, the server views and the inlined idioms. 0 of 7 builds used it (cut in this fork) |
| `project-bin/journeys-lib.js` (from ham journeys/lib.js) | Playwright helpers. Installed as `tests/lib.js` |
| agents: `build-agent` replaces `mdl-agent`; new `gate-agent`, `test-agent` (Sonnet) and `review-agent` (Opus) | Measured lesson: the lead lost 287 of about 500 minutes waiting on helpers. So the lead keeps the critical path, and Sonnet helpers do side work on their own branch and never merge, save or start the app |
| `bin/init-project.sh` rewritten | No `mxcli init`; other coding tools are wired by this fork's own `bin/wire-agents.sh` (2026-12-23). Writes the scaffolds, CLAUDE.local.md, the 6 agents (placeholders filled), settings.json (merged denies + BG wait 0), .mcp.json (`mendix`, `${MENDIX_MCP_URL}`, Bearer `${MENDIX_MCP_TOKEN}`, merged), .mendix-port, bin/, tests/lib.js, scripts/, .gitignore. `--blank <App>` creates and fixes a blank app. Idempotent |
| `bin/gate-check.sh` | build-ready checks for build-agent (not mdl-agent) and for the Mendix CLI script net (not snapshot/exec). The Stage 4 close row accepts `bin/mendix-gate.sh build <Module>`. The stage map is re-rendered |
| `bin/lib/skill-routing.tsv`, `bin/render-routing.sh` | Rows for cut files removed, agent token `mdl` became `build`, 3 new skills routed. README and ROUTING.md re-rendered |
| `ham/DB-PERSISTENCE.md`, `ham/BACKLOG.md` | Folded in from the private ham notes as reference (rc.10 era, re-check before use) |
| Project layout | Every script finds `MENDIX_PROJECT`, else `<root>/*.mpr`, else `<root>/app/*.mpr` (the harness arms use `app/App.mpr`), else the one `<root>/apps/<App>/*.mpr` (two or more: set `MENDIX_PROJECT`). One helper, `find_project_mpr` in `project-bin/mendix-bin.sh` |

## What was cut (72 files)

The rule was: cut anything that runs or teaches mxcli, MDL, catalog.db, `.mxcli/`, Docker or Studio Pro live edit, so
that no route is left dead.
- **MDL skills:** learned-mdl-preflight, mdl-cookbook-microflows, learned-microflow/page/workflow/dg2 patterns,
  learned-datagrid-customcontent-binding, oneshot-page-structure-patterns, learned-mdl-cannot-express,
  learned-detection-gaps. (Back since 2026-12-27, rewritten for the Mendix CLI: learned-microflow-patterns,
  learned-page-patterns with dg2, oneshot-page-structure-patterns, learned-detection-gaps; since 2026-12-28 learned-workflow-patterns, as
  `learned-workflow-runtime`. See `LEAN.md`.)
- **mxcli test and lint:** unit-test (back 2026-12-28, rewritten for testflows), lint-that-actually-runs, harness-architecture, learned-db-assertions.
- **Studio Pro and local DB:** mpr-corruption-and-sp-load-errors, restart-sp-reopen-and-hang-detection,
  scriptable-sp-verification, learned-local-db-confusion, preview-over-hub-tunnel. (Since 2026-12-28 the lessons of the first and
  the last that are not mxcli are in skills/teamserver-alignment.md and skills/deploy-to-sandbox.md. See `LEAN.md`.)
- **project-bin (mxcli runners and their users):** exec.sh, context-pack, verify-module/model, app-facts (its map is now `bin/app-map.sh`), (cut in this fork)
  conformance-check, graph-sweep, test-stack-up, lint-gate/trend, describe-baseline, test-scratch, app-restart,
  restart/save-sp, check-sp-health, page-scope, page-fidelity, check-page-shell, constants-audit, snapshot/restore-mpr,
  reload, coherence-cadence, build-plan-status, affected-tests, metrics-ledger/trend, script-owners, model-scope,
  model-stamp, install-project-hooks, module-close, review-module, session-check, close-task, fixture-manifest, and
  the mxpatch/mxunit/wf-*/mf-canvas python helpers.
- **bin:** exec-approval, mdl-rules, mdl-scan, bug-lookup, file-bugs (back since 2026-12-28 for the Mendix CLI, drafts only), run-hub, the mxcli wire-agents, init-agents, and the
  bug-logs/mxcli-bugs.md ledger (cut in this fork).
- Kept although it names mxcli: `conversion-runbook.md`, with banners on Stage 5, 6, 7 and §4.
- Merged from upstream but inert on this route (catch-up 2026-12-15; do not cite them as active): the
  `look-ledger.sh` ledger and its Read hook
  (only exec.sh fed it) (cut in this fork);
  no skill names it and the hook is not installed since 2026-12-23, the gates still read an older project's ledger or summary, the `_common.sh` mxbuild multibyte fix
  (`mxtk_build_tree_unmap`, a build-tree path of the old exec script), the marketplace-ok cache key in `marketplace-check.sh`
  (the old exec script's install gate reads the cache), and journey-runner's `textPresentIn`/`textAbsentIn` (journeys run through
  `tests/lib.js`; `journey-proof.md` rung 2 carries the rule). The catch-up's `project-tests/e2e/` changes (design-audit,
  DEMO_PW-first login) went with the e2e engine (lean-2): review-agent judges 4c-4e unaided, and `project-bin/*.js`
  read `$DEMO_PW` only.

- **Back since 2026-12-28, without the e2e engine:** design-audit's axe run and check-page-shell's H1 check, plus page title and
  demo data, as the page checks of `bin/fast-look.sh` (`skills/fast-look.md` "Page checks"). They report and never block.

## Assumptions (ASSUMED, nobody to ask)

- The normal app start is MCP `(start-app!)` on CLI 0.0.11 and 0.9 (it keeps the data; 0.0.11 refuses `'keep-data`, MML2002) or
  `(start-app! 'keep-data)` on 11.16.x (a bare start empties the database), by the lead only, and `mendix run-app` is the fallback. Reason:
  it keeps the data, reloads fast and returns the URL. `mendix run-app` does a full build on every start and starts
  with an empty database.
- The gates run on the saved files beside the running server (verified on 11.16.0 for `mendix check`, `lisp run --check`,
  `app build` and `app run`; not re-verified on 11.16.1, which cannot build here). So a change must be saved before a gate sees it.
- In a harness arm, the harness owns the server, the blank-fix (B-1..B-4) and the ports. The kit defers and does
  not redo them. `init-project.sh` without `--blank` never touches the model.
- Sonnet for row, test and gate helpers, and Opus for the lead and the review-agent (user rule for subagents).
- The deny list in settings.json covers `~/.mxtk-secrets/**`, `~/.*-secrets/**` and `~/.mendix-mcp/**` reads. If an arm needs the
  token, the harness exports `MENDIX_MCP_TOKEN` before Claude starts.

## Smoke test (2026-11-06, a local smoke project)

All of these passed:
- `init-project.sh --blank KitApp`. A second run skipped everything (idempotent).
- `mendix-serve.sh start`, then status 0.
- curl: 401 without the token, 200 with it, then the session DELETE.
- Row script `scripts/smoke-01.scm`: MCP read, apply, `(save!)`, `mendix-gate.sh check` PASS. The entity was still
  there after the server stopped.
- `row.sh apply` was refused while the server ran.
- Defer worked by URL port and by a holder on another port.
- `app-run.sh` reached ready in 20 s with HTTP 200, then stopped. (cut in this fork)
- `mendix-gate.sh build` PASS in 35 s, project intact.
- gate-check build-ready: the wiring rows passed. The content rows failed, which is expected on a blank project.

The smoke caught one trap: `add-entity!` needs a symbol name (MML5009). It is now in the idioms.

## Not tested, open risks (updated 2026-11-18)

- **Proved on Linux x64, 2026-11-18** (issue #12; table and exact output in `ham/SMOKE-LINUX-11.16.1.md`): Claude Code 2.1.327
  over `.mcp.json` (read, apply, `(save!)`), `branch!` / `merge! 'check` / `merge!`, `start-app! 'keep-data` (11.16.1; 0.0.11 keeps data with a bare `(start-app!)`) (data kept across a
  restart, with a control), `run-microflow!`, one Playwright journey with `tests/lib.js`, `mendix-gate.sh check` and `build`.
- **Still not tested:** macOS (the 2026-11-06 smoke above was the last run there); the page bundle loss after a warm rebuild
  (rc.10) on 11.16; Claude Code **interactive** approval flow of the project server (only `-p` was run); a helper branch with a
  conflicting change (`merge!` with `'ours` / `'theirs` / `'keep-both`); `app-run.sh` on Linux. Git Bash / Windows. The claim that `Write()` deny rules are never matched comes from a Claude Code warning text seen once; it was not evidenced further, and the new `//abs` form of the `Edit()` rules was not tested against an edit attempt. (cut in this fork)
- **mendixcli-pack.sh with a real module brief:** only its no-brief exit was run.
- The rc.10 lines in the gotchas: Marketplace import checks, CE0108 false positives, the scheduled-event HOCON
  issue, the licence seats. All unverified on 11.16.
- Many method skills still name mxcli commands in their text. ROUTING-MENDIXCLI.md translates them, but an agent
  can still follow the text literally. The banners and CLAUDE.local.md say to keep the method and drop the command.
- The init denies edits to the toolkit's skills/, agents/, bin/, project-bin/ and ham/, not its root files. So the
  night run can append its self-heal lines to CHANGELOG-HAM.md, and a skill fix shows up there as a request.
- Remaining gate-check text and parts of README/CLAUDE.md still describe mxcli features (dashboards, stage 5 obligation
  ledgers that read exec.sh output). Those checks report MANUAL or PENDING, not a false PASS. (cut in this fork)
