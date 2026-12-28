# Mendix CLI translations for upstream files, and the cut list

**Applies to:** Stages 5-7 on the Mendix CLI route. On demand only.
**Purpose:** The two reference sections moved out of `ROUTING-MENDIXCLI.md` on 2026-12-16 (lean baseline trim), so
that the router every Stage 5-7 session reads carries the routing and this file carries the lookup tables. The text is
verbatim; "below" and "above" in it now mean this file, and "§1" / "Each build row" / "PROVE and RUN rows" / "Every
session" mean `ROUTING-MENDIXCLI.md` §1. Open it when a file not routed in `ROUTING-MENDIXCLI.md` §1 names mxcli, MDL,
exec.sh or `SHOW MODULES`, or when you look for a file that may have been cut.

## 1b. Upstream files that still name mxcli, MDL or exec.sh

These files are upstream text and are not rewritten here (merges stay cheap). Each row translates the instructions an
agent meets in them on this route. "MDL script" anywhere means a Scheme row script, `scripts/<row>.scm`, sent through
`read` then `apply` (skills/mendixcli-build-loop.md); "mdl-agent" means build-agent; "`mxcli check`" means
`bin/mendix-gate.sh check`; "mxbuild gate" means `bin/mendix-gate.sh build`; "SHOW MODULES" means `(review-modules)`
through `read`. A row that says **not available** has no Mendix CLI form: do the "instead", or record a waiver in
PROJECT.md (`Waived <item>: no Mendix CLI equivalent`), never improvise a command. Commands below were checked against
`mendix --help` and `(describe ...)` on 0.0.7-beta (2026-12-09).

| File (where it names mxcli) | Translation on this route |
|---|---|
| skills/architecture-blueprint.md (Step 1, Step 3 "created via `CREATE ASSOCIATION` in mxcli", Step 5 OI-2/OI-4) | Cross-module associations are written with `add-association!` (or `add-domain!`) in the owning module's row script. OI-4 "mxcli known bugs" = skills/mendixcli-gotchas.md; `bug-logs/mxcli-bugs.md` is cut |
| skills/architecture-blueprint.md Step 4 (fit-gap: `SHOW MODULES`, "Workaround (mxcli limitation)", `mxcli marketplace search/install`) | Module name of a Buy = as `(review-modules)` or `(marketplace-modules)` lists it after import. Workaround verdict = a Mendix CLI limitation (gotchas line or "not available" here). Search: **not available**; look the module up on the Marketplace website and record its name and version in the row. Install: Step 0 of brd-to-build-plan.md (next row) |
| skills/brd-to-build-plan.md Step 0 (import confirmed Marketplace modules); line "`mxcli --version` is 0.30 or later (`mxcli git merge`)" | The CLI has no download: get each .mpk from the Marketplace website, or by script with the person's own token (gotchas "Marketplace import"), dependencies first, then `(import-module! "path/x.mpk")` through `apply`, or with the server stopped `mendix legacy module-import <x.mpk> <App.mpr>` (0.0.7: `mendix module-import`). Then `(update-widgets! 'Module)`, `(update-design-properties! 'Module)`, `(save!)`, `bin/mendix-gate.sh check`, and `bin/mendix-constants.sh body` (gotchas). A widget .mpk goes to `widgets/`. Parallel slices: condition 4 = `(create-branch! 'x)` / `(merge-branch! 'x 'check)` on one server (gotchas "Helper branch flow"; 0.0.7: `branch!`, `merge!`); `mendix legacy merge BASE MINE THEIRS` merges .mpr files |
| skills/marketplace-catalogue.md (`mxcli marketplace search "<name>"`) | **Not available**: confirm each name on the Marketplace website and write "checked on the site, <date>" in the row; the catalogue's names stay UNVERIFIED until then |
| skills/architecture-blueprint.md 7b A ("per `multi-app-system.md`"), skills/marketplace-catalogue.md sso-oidc row (`multi-app-system.md` for role mapping) | Back since 2026-12-28, rewritten: `skills/multi-app-system.md`, `multi-app-release.md`, `rest-between-mendix-apps.md`, `multi-app-example.md` and `bin/contract-check.sh`. Build each app as its own toolkit project beside a system folder. **One verdict per project root still holds (issue #9)**: gate-check, the Stage 6 proof, the obligations, `tests/lib.js` and `bin/mendix-serve.sh` see one app. For a project that already has `apps/<App>/<App>.mpr` in one root, the way of working (`MENDIX_PROJECT`, a server per app, the ASSUMED line, the close row) is in `skills/multi-app-system.md` §1; a field build used the ports MCP 7340+n, runtime 8080+n, admin 8090+n. Each app's own `architecture/integration-contracts.md` (Stage 3) names the `contracts/` file instead of copying the fields; owner of each shared record and cross-app sign-in go in `SYSTEM.md` |
| skills/checkpoints/checkpoint-build.md (Q1 "MDL layer strategy", "exec.sh mxbuild gate + SP reopen") | Q1 asks the same question about row scripts; record it as `Row script strategy:`. The gate per phase = `bin/mendix-gate.sh check` per row and `bin/mendix-gate.sh build` at module close; no SP reopen (no Studio Pro on this route) |
| skills/checkpoints/checkpoint-template.md, checkpoint-architecture.md, checkpoint-design.md, checkpoint-scope.md ("no MDL before CAC-5", "Phase 7 MDL generation") | Read MDL as row scripts; the gates are unchanged |
| skills/checkpoints/checkpoint-cutover.md (`bin/file-bugs.sh`, "toolkit/mxcli bugs") | Back since 2026-12-28 for the Mendix CLI and this toolkit, as a draft only: a person sends (`skills/upstream-feedback.md`) |
| skills/design-artifacts.md (`mxcli theme create <name> --from <css>`) | Theme: no one command; port the CSS as SCSS per server skill `mendix-ui-design`, then `(start-app! 'keep-data)` compiles it; check with project-bin/check-design-reaches-app.sh |
| skills/platform-link.md (`mxcli fix hashes`, `./bin/exec.sh` replay, `mxcli git merge teamserver/main`, `mx diff`) | `fix hashes`: **not available**; after a checkout run `bin/mendix-gate.sh check` and report a refusal as a finding. Replay = re-`apply` the kept `scripts/<row>.scm`. Model-aware merge = `mendix merge BASE MINE THEIRS` (.mpr files) or MCP `merge!` between branches; `mx diff` = `mendix diff BASE MINE [out.json]` |
| skills/learned-constants-and-secrets.md | See its row under "Each build row" (PAT section included) |
| skills/e2e-harness-base.md | See its row under "PROVE and RUN rows" (stack bring-up included) |
| skills/dispatching.md | See its row under "Every session" (project facts, restarts included) |
| skills/report-schema.md (`SHOW MODULES`, `.mxcli/catalog.db`, `mxcli run --local` identity, "no `mxcli exec` without approval") | Module names from `(review-modules)`. Catalog reads = MCP views (`usages`, `documents`, `entity-view`); no catalog.db. Port identity = the URL `start-app!` returned for this project. `needsApproval` holds for any `apply` |
| skills/review-checklists.md (`mxcli diff-local`) | `mendix legacy diff BASE MINE out.json` (two .mpr files), or `bin/review-branch.sh` for a git branch, in words. `(view-branch 'b …)` reads a name on a branch of a CLI session, not of git, and lists no changes |
| skills/mendix-service-seam.md (published OData/REST, "passes mxcli", `impact`/`refs`) | Writing: server skill `mendix-integrations` (`(skill 'mendix-integrations)`); published REST: the repair row in mendixcli-idioms.md. `impact`/`refs` = `(usages 'M.E.A)`. The "grep the MDL" count = grep `scripts/*.scm` and `(microflow-view ...)` |
| skills/rest-integration-first-time-right.md (`mxcli test` runner) | The text already says what to do; shorter route: `(run-microflow! 'M.Test)` through `apply` on an app the lead started, `finished` vs `failed` (gotchas) |
| skills/small-project-tier.md (Stages 5-6 "unchanged: exec.sh, gate-agent after every exec") | The Stage 5-6 loop is skills/mendixcli-build-loop.md: gate-agent after every merge |
| skills/brd-generation.md, skills/kb-generation.md ("From BRD to MDL", `CREATE PERSISTENT ENTITY` / `CREATE MICROFLOW` / `CREATE PAGE`) | The BRD is read the same way; its layers become row scripts with `add-entity!`/`add-domain!`, `create-microflow!`, `create-page!` (server skills `mendix-domain-model`, `mendix-microflows`, `mendix-pages`) |
| skills/bootstrap-project.md (`mxcli init` ordering, mxcli invocation style, `mxcli setup mxbuild`, mxcli's bundled `.ai-context/skills/`) | `bin/init-project.sh` replaces `mxcli init` (HAM-PORT.md). Invocation style = the `mendix` binary `bin/mendix-bin.sh` prints. MxBuild = `mendix toolchain list|download` (gotchas). Bundled skills = the server's `(skill 'mendix)` family, `mendix export-skills <dir>` to read them offline; Oracle Forms and K2/Nintex sources = server skill `mendix-migration` |
| agents/README.md (upstream agent set: mdl-agent drafts MDL, `mxcli check`, never `mxcli exec`) | The agents installed on this route are `agents/*.md` (build, gate, test, review, check, ba, architect), §3 below; build-agent replaces mdl-agent |
| agents/ba-agent.md, agents/architect-agent.md ("never run `mxcli exec`", domain MDL pointers) | Their banner applies: read "never `apply`"; domain names come from `(entity-view 'M.E)` or the brief, not a domain MDL file |
| Files that only say "Applies to: any mxcli project" (gate-check-file-locations.md, image-transcription.md, qa-loop-goal-pattern.md, wizard-walkthrough.md, review-checklists.md, report-schema.md) | Any project on this route |

## 2. Cut from this fork (not on any route)

Removed because they run or teach mxcli, MDL, catalog.db, `.mxcli/` or Studio Pro live edit. Do not look for them;
a skill that still names one: follow its method, use the translation above.

- MDL: learned-mdl-preflight, bin/mdl-rules.sh, bin/mdl-scan.sh, learned-microflow-patterns, mdl-cookbook-*,
  build/mdl/, learned-page-patterns, oneshot-page-structure-patterns, learned-mdl-cannot-express, learned-dg2-patterns,
  learned-datagrid-customcontent-binding, learned-workflow-patterns, learned-detection-gaps,
  project-bin/check-page-shell.sh, project-bin/page-fidelity.js. Server skills `mendix-pages`, `mendix-workflows`,
  `mendix-microflows` cover the writing.
  Back since 2026-12-27, rewritten for the Mendix CLI and on their own route: learned-microflow-patterns (with the
  microflow cookbook), learned-page-patterns (with learned-dg2-patterns), oneshot-page-structure-patterns,
  learned-detection-gaps, and learned-workflow-patterns as learned-workflow-runtime (2026-12-28).
  The upstream texts keep the MDL listings.
- mxcli runners: bin/exec-approval.sh, project-bin/exec.sh, context-pack.sh (cut, no successor),
  verify-module.sh, app-facts.sh (now `bin/app-map.sh`), conformance-check.sh, graph-sweep.sh, test-stack-up.sh, lint-gate.sh,
  constants-audit.sh (now `bin/mendix-constants.sh list`), coherence-cadence.sh, build-plan-status.sh, lint-that-actually-runs, unit-test
  (now `skills/unit-test.md`, for testflows), harness-architecture, learned-db-assertions (now "DB assertions" in
  `skills/e2e-harness-base.md`), bin/run-hub.sh, preview-over-hub-tunnel (its
  lessons are in skills/deploy-to-sandbox.md).
- Defect ledger: bug-logs/mxcli-bugs.md, bin/bug-lookup.sh. (`bin/file-bugs.sh` is back, for the Mendix CLI.) Mendix CLI defects go to
  `docs/progress/FINDINGS.md` and a gotchas line.
- Studio Pro and Docker: mpr-corruption-and-sp-load-errors (its lessons are in skills/teamserver-alignment.md), restart-sp-reopen-and-hang-detection,
  scriptable-sp-verification, learned-local-db-confusion, snapshot/restore-mpr.
- The mxcli wiring: bin/init-agents.sh (agents are installed by bin/init-project.sh).

- Lean kit (branch kit-lean): migration and existing-app skills, company brain, demo video, multi-app, GenAI agent skills,
  tests/ except the HAM-relevant fixtures, bug-logs, pipelines, evals, contrib. See LEAN.md. Rows for them are gone from the tables above.
  Restored 2026-12-27, adapted: ten migration skills and three pipelines (LEAN.md, "Restored"). `pipelines/mendix-mpr` stays cut, it needs mxcli.
  Also restored 2026-12-27: existing-app-change, existing-app-assurance, change-review (without its script).
  Also restored 2026-12-28, rewritten: multi-app-system, multi-app-release, rest-between-mendix-apps, bin/contract-check.sh.
  Also restored 2026-12-28, rewritten: full-harness-audit, sandbox-ab-tool-defect-probe, retesting-learned-rules, mendix-best-practices-index.
  Also restored 2026-12-28, rewritten: mendix-agents, mendix-agent-ui, mendix-agent-setup, with `skills/agents-examples/` in Scheme.

The full list with reasons is in HAM-PORT.md.

