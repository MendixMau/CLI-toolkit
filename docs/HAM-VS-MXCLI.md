# The Mendix CLI route versus the MDL route (mxcli)

Measured on 2026-12-15. This page compares the two ways this toolkit's Stages 5 to 7 can drive a Mendix model:

- **The Mendix CLI route**, this harness: the vendor **Mendix CLI** (`mendix`) is the engine, with model changes written in Scheme and sent through the
  CLI's MCP server (`read` dry-runs a change, `apply` writes it in one transaction). The field numbers below were
  measured on **0.0.7-beta**. The kit now pins **0.9.0-beta**. 0.0.11-beta renamed the commands into groups
  (`check` → `app check`, `create-portable-package` → `app build`, `run-app` → `app run`, `run-mcp-server` →
  `mcp serve`; the full map is in `ham/INSTALL-CLI.md` § Upgrading), and 0.9 keeps those names. 0.9 has a field run on a
  copy of one app (`ham/CLI-0.9-DIFF.md`), not a field build. Command names below are 0.9's, with 0.0.7's in brackets
  where a number was measured with it.
  **[A §n], [B §n], [C §n]** cite the 2026-12-24 probe of 0.9.0-beta: the reports
  [A](https://github.com/MendixMau/ham-toolkit/blob/main/docs/research/cli-matrix-2026-12-24/A-docs-and-releases.md),
  [B](https://github.com/MendixMau/ham-toolkit/blob/main/docs/research/cli-matrix-2026-12-24/B-model-authoring.md) and
  [C](https://github.com/MendixMau/ham-toolkit/blob/main/docs/research/cli-matrix-2026-12-24/C-check-runtime-merge.md).
- **The MDL route**: the upstream `mxcli-project-toolkit` on the open-source `mxcli` (MDL scripts, `exec.sh`, Docker
  runtime). It is not run in this fork; its numbers come from the upstream repository.

Rules for this page: measured numbers only, each with its source; "not measured" where nobody measured; and a
**not comparable** note wherever the two numbers come from different apps, machines or toolkit versions. Most of
them do. No same-app, same-week A/B of the two routes exists on this toolkit version. One near pair: #686's field run
built a crew-rostering PWA, the same kind of app as build B and possibly from the same brief (not verified),
but at another scope: about 10 modules and an 80-row plan on Mendix 11.16.1, against B's 6 modules on 11.12.8.

## Sources

The Mendix CLI route's field builds live in private build repositories. They are named here by letter. Each path is inside that
build's repository, read at the commit given.

| Build | What was built | Mendix | Commit read |
|---|---|---|---|
| A | 6-module packing-log app, migrated from a Next.js + PostgreSQL source, Thai locale | 11.17.0 | `4b80f24e` |
| B | 6-module mobile-first shift-rostering app, from a slide deck and an OpenAPI contract | 11.12.8 | `6b2da839` |
| C | 2-module purchase-request approval app, from a one-line idea | 11.17.0 | `19d54779` |
| D | chargeback orchestration lab: 5 apps talking REST | 11.17.0 | `447e3059` |
| E | offline-capable ship maintenance app with a mocked ERP integration, 4 modules | 11.17.0 | `28a9c7ec` |
| F | supplier request-for-quotation portal, 5 modules | 11.17.0 | `ac6b1081` |
| G | shop-floor slice (exception, hold, four-eyes release), from a requirements corpus | 11.17.0 | `db9446cb` |
| H | lean-toolkit A/B rebuild of C, from the same seed | 11.17.0 | `3a12c9c2` |

Per build: `docs/progress/GATE-LOG.tsv` (one line per gate run with its seconds), `docs/progress/STATUS.md`,
`docs/progress/TOOLKIT-FINDINGS.md`, `docs/progress/STAGE6-CLOSE.md`, `docs/RELEASE-NOTES.md`, and
`docs/judge/REPORT.html` where the judge's report was committed (E, F, G, H).

MDL-route sources are in the upstream repository, MendixMau/mxcli-project-toolkit (`master`, fetched 2026-12-15 at
`75d3c932`). Paths written `upstream/<path>` are files there:
- issue #686, "Stage 5 per-row cost";
- `upstream/docs/RELEASE-PROCESS.md` § Per-row budget;
- `upstream/docs/releases/2026-11-11-toolkit-2.md` ("Toolkit 2 notes" below);
- `upstream/process/roadmap.md` RM-02;
- `upstream/process/workflow-probe-plan-2026-09-03.md`;
- `upstream/CHANGELOG.md`.

"Audit" below is the internal harness audit of 2026-12-11 over builds A to D, which read the same build files. It is
not in this repository; every audit number it gives here can be re-derived from those build files.

## 1. Performance

### Gate times (machine time per gate run)

Mendix CLI route numbers: every line of the 8 `GATE-LOG.tsv` files above, 978 gate runs.

| Gate | Mendix CLI route, measured | MDL route, measured | Comparable? |
|---|---|---|---|
| Model check after a row | `mendix check`: median **10 s**, p90 14 s, max 23 s (588 runs) | `exec.sh` whole chain (gate, exec, check, lint, score): **~18 s** per exec, 163 execs in ~50 min (#686) | Partly. Same job (refuse a broken row), different machines and chain contents |
| Full build | MxBuild via `create-portable-package`: median **37 s**, p90 46 s, max 118 s (298 runs) | pre-push `verify-model.sh`, one full mxbuild: **1–2 min** (#686) | Partly. Different apps and machines |
| Package start (does the release start) | median **18 s**, p90 22 s (92 runs) | not measured | — |
| Idempotence of a row | not needed: `read` dry-runs every change before `apply` | `mxcli diff` **1.7 s**, which replaced a second gated exec of 35–120 s (Toolkit 2 notes) | No. Different mechanisms |
| All gates, whole build | 13.5 min (H) to 86 min (D, 5 apps); 5.2 h over 8 builds | ~50 min of `exec.sh` in ~11 h of Stage 5 (#686) | Partly |

On both routes the gates are a small share of the time. #686 put `exec.sh` at about 8% of Stage 5 wall-clock. On
the Mendix CLI route the largest gate total was build D's 86 minutes, for 5 apps. The audit of 2026-12-11 counted 383 check and build
runs and about 2.6 h of gate time across builds A to D at that date. It also found 11 build FAILs and 57 check FAILs
caught before commit (audit § 4).

**`mendix check` is fast, but it does not see everything.** On this route, MxBuild found 17 CE0161/CE0117 errors that
`mendix check` read as 0 (`skills/mendixcli-build-loop.md`, Gates row). V-7 in `ham/VENDOR-ISSUES.md` is the CE1050
case. So the toolkit runs the 37-second build after every row that writes an access rule or an XPath, not only at
module close.

### Time per build-plan row

| | Mendix CLI route | MDL route |
|---|---|---|
| Measured | **Not measured per row.** No build transcripts exist (audit, Limits). What the gate logs show is throughput on the first pass. H: 13 plan rows had their first gate in 28 min (10:18–10:46). C: 12 rows in 14 min (12:08–12:22). Scripts may have been drafted earlier, and by helpers in parallel (A dry-ran all its layer scripts during Stage 4, STATUS row "4 → 5") | **19 min average, 41 min worst**, about 204k tokens per row, 17 row agents (#686, mxcli v0.30.0, Mendix 11.16.1, "high-quality" per-row proof: browser journeys at 390 and 1280 and screenshots on every row). After the Toolkit 2 pipeline modes: **3.25 min** (balanced), 4.65 (high-quality) and 2.05 (high-speed) per row net of module close, one run on one app (Toolkit 2 notes) |
| Not comparable because | gate-log intervals are not agent time | #686 proved every row in a browser; the Mendix CLI route proves journeys at module close |

A large part of the per-row difference is process, not CLI. This harness was built after #686 and does the per-module
proof that #686 recommended. Toolkit 2 then brought the same cadence to the MDL route.

### Build wall-clock

| Build | Measured | Source |
|---|---|---|
| C, first pass | seed to "every Stage 6 check passes except a person's confirmation": **2 h 02 min** (11:55 → 13:57). The RELEASE CANDIDATE line printed at 15:49, after a toolkit update | build C commit log |
| C, total agent time | **≈ 8 h 50 min** by its STATUS time column: the first pass plus the independent QA fix round. A later visual round (07:41–10:25 on day 3) is not in that column | build C `STATUS.md` |
| H (lean A/B of C) | start to the final LOOK on the release package: **2 h 13 min** (10:07 → 12:20). The gate line still read "not a release candidate", because an assumed accepted divergence awaits a person. The first judge verdict followed at 12:36 | build H `STATUS.md`, commit log |
| A | ≈ 6.9 h to the first RELEASE CANDIDATE, then ≈ 13.75 h of independent QA and visual rounds; 26 h 11 min in total by its STATUS time column | build A `STATUS.md` rows 6–22 (audit § 0) |
| E | ~10 h 20 min build, plus ~3 h on release day | build E `STATUS.md` |
| F | ~7 h, plus a release morning | build F `STATUS.md` |
| Agent time, one definition | the sum of each build's STATUS time column, first pass plus every later round: A 26 h 11 min, C ≈ 8 h 50 min, E ≈ 13 h 20 min, F ≈ 7 h plus a release morning, H 4 h 10 min; B, D, G not recorded in that form. (`ham/RELEASE-2026-12-15.md` gives 6.7–17.5 h for A–G on another, unstated basis; this page does not use it) | each build's `STATUS.md` |
| MDL route, #686 | ~11 h of Stage 5 wall-clock for ~50 of 80 rows | issue #686 |
| MDL route, cook-off run 2 | the mxcli arm (C) was stopped by the user after **10 h 50 min**, at row 121 of 147, with no acceptance test. The comparison arm finished **137 of 137 rows and 12 of 12 acceptance tests in 602 min**; the source does not name its tool, so this is not a Mendix CLI figure. Arm C used 2,878 model calls and 399 M input tokens | `upstream/process/roadmap.md` RM-02 |
| MDL route, cook-off run 3 | after the fixes (arm D): Test 2 at 12 of 12 in **322 min**, 0.48 scripts per row | `upstream/CHANGELOG.md` (#581 line) |
| MDL route, plan size | two Stage 4 plans of the same BRDs (137 and 246 rows): about 11 h and about 40 h | `upstream/CHANGELOG.md` (build-plan row line) |

**The lean A/B (H against C).** H reached its comparable point in 2 h 13 min. C reached the same point in 2 h 02 min.
So the A/B shows **no speed-up to the first release candidate**. The "about 9 h" of C is its total, including the QA
round that came after. The arms also differ:
- H ran fewer journey steps: 29, against 40–41 in C's first pass and 67 after C's visual round.
- H did more at release: a final unhappy pass, a monkey run, 6 demo videos, the judge.
- The toolkits differ: H a trimmed baseline (`4b79d0b1`), C the field-start kit.
- One run per arm.

**The cook-off is the only same-app comparison of whole builds.** (#686 and build B are the same kind of app at
different scopes, Mendix versions and toolkits; their numbers are not set side by side here for that reason.) It ran in October 2026, before this toolkit
release, and the MDL arm then got the run-3 fixes. **Which tool the comparison arm used is not recorded in the source.** The cook-off's
protocol names Studio Pro's MCP server with Concord as the other arm; `ham/DB-PERSISTENCE.md` mentions an arm on this CLI in the same month.
Until the run's own record is found, read it as "another arm finished its 137-row plan in about 10 h where the unfixed MDL route did
not". It says nothing about the speed of the Mendix CLI route.

### Cost per build

**Not measured** on the Mendix CLI route. The build repositories hold no token or cost figures, and no transcripts. The MDL route has
token counts for the cook-off arm above (399 M input tokens), and dollar costs only for Stage 0–4 runs on synthetic
fixtures ($0.64–$1.03 per run, `upstream/process/token-path-ab-2026-09-09.md`). No full-build cost was measured on
either route in a file this page can cite.

## 2. Richer on the Mendix CLI route

Each row was checked against `mendix --help` and the subcommand help of 0.0.7-beta on Linux x64, and against the
skill or field build named. The 0.0.11-beta names come from the verified rename map of PR #90; 0.9.0-beta keeps them.

| Capability | Mendix CLI route | MDL route |
|---|---|---|
| **Several Mendix versions from one CLI** | One `mendix` holds the 11.12, 11.16, 11.17 and 11.18 engines; the engine follows the app, and `--target-version` on `app create` and `app convert` picks one (0.9 dropped `--engine`, `engines` and `MENDIX_ENGINE`) [A §2]. New apps are 11.18, and its MxBuild downloads [B]. An app older than 11.12 opens read-only, and its first save converts it [B §9]. Build B ran on 11.12.8, the rest on 11.17.0 | mxbuild per version through `mxcli setup mxbuild`; not compared further |
| **Build and run with no Studio Pro or Docker** | `app build` (MxBuild; 0.0.7: `create-portable-package`) and `app run` (`run-app`) on Linux. The release build strips dev settings and dev passwords and starts the package as production. 298 builds and 92 package starts across 8 builds, with no Docker daemon in the build environment (build H, release notes, Waivers) | mxbuild plus a Docker runtime (`mxcli docker`). In cook-off run 2 `docker reload` failed on every call (`upstream/process/roadmap.md` RM-02) |
| **Toolchain and conversion** | `toolchain download` fetches MxBuild (11.17.0: 8 s, ~820 MB). `convert` upgrades an app (a 58-module app to 11.17 in 23 s). `diff` and `merge` are built in (`legacy diff`, `legacy merge` on 0.0.11), and merge exit codes were re-verified (`ham/INSTALL-CLI.md`, `CHANGELOG-HAM.md` 2026-12-11) | `mxcli setup mxbuild`; merge needs mxcli 0.30+ |
| **Change through MCP, dry-run first** | The `mcp serve` (0.0.7: `run-mcp-server`) tools `read` (dry run on a dropped branch) and `apply` (one transaction). Scheme forms are checked by `script check` (`check-scheme`) (`skills/mendixcli-build-loop.md`) | an MDL script per exec, snapshot and rollback by `exec.sh` |
| **Native Workflow** | Written by the vendor's model engine: user tasks, `complete-task`, abort (`skills/mendixcli-idioms.md`). Builds C and H shipped native approval workflows that passed check, MxBuild and journeys | `mxcli check` was wrong on 5 of 12 workflow constructs in the 2026-09-03 probe, and one construct left the `.mpr` unopenable (mxcli v0.20.0, `upstream/process/workflow-probe-plan-2026-09-03.md`). Later mxcli versions were not re-probed there |
| **The CLI teaches its own forms** | `skills list`, `skills show` and `skills search` (0.0.7: `export-skills`, `show-skill`) serve the CLI's skills, and `agents setup` installs the `mendix` skill; the build loop loads them per row | the toolkit's MDL skills (cut in this fork) |
| Also in the CLI | `agents setup` (MCP registration for coding agents), `translate`, `export-security-overview`, `dump-mpr`, `module-import`, `create-module-package` (seen on 0.0.7-beta; the mx commands sit under `legacy` on 0.0.11) | partly, through other mxcli commands |

## 3. Missing or weaker on the Mendix CLI route

| Gap | What the toolkit does instead | Source |
|---|---|---|
| **No Marketplace search or download, no auth** [A §4] | Download the `.mpk` from the Marketplace website by hand, or by script from the Marketplace API with your own access token [B §4], then `(import-module! …)`. Build H waived Workflow Commons and Charts for this reason | `skills/mendixcli-gotchas.md` (Marketplace import), `ROUTING-MENDIXCLI.md` |
| **No custom lint rules** (mxcli lint and its Starlark rules) | `bin/mendix-gate.sh lint` (Mendix's own warnings and best practices, plus five mxcli rules where mxcli is installed), `mendix app check`, MxBuild, the server's `review-view`, and the independent LOOK | `HAM-PORT.md` § What was cut |
| **Unit tests: native testflows only, Mendix 11.18 and later** | `bin/mendix-gate.sh test` (`mendix app test`) and `bin/warm-app.sh test` run testflows. Tests of the Unit Testing module do not run from the CLI, and there is no end-to-end command: Playwright journeys prove behaviour | [C §8], `skills/mendixcli-gotchas.md` |
| **No page-audit, no design-audit port** | The LOOK and wireframe-match by an independent reviewer | `skills/build-judge.md` parity table, `ROUTING-MENDIXCLI.md` (module-review row) |
| **No OTel trace rung** | The database rung is there: `(app-query …)` reads any stored row (`skills/e2e-harness-base.md`). `(app-trace N)` returns at most the newest 50 traces | `skills/mendixcli-gotchas.md`, V-15 |
| **PostgreSQL needs a server of your own, and data reset does not work on it** | A run configuration makes `app run` and `(start-app!)` use PostgreSQL; the portable package does too (`bin/mendix-postgres-run.sh`). Snapshot restore and `'fresh-data` report success on PostgreSQL and change nothing. The field builds ran on HSQLDB | [C §4, §5], `skills/mendixcli-gotchas.md`, `ham/DB-PERSISTENCE.md` |
| **`mendix app check` misses some MxBuild-only errors** (`System.owner` in an XPath, CE1050, Java; most XPath faults are reported on 0.9) | A build gate after every access-rule, XPath or Java row | [C §1], V-7, `skills/mendixcli-build-loop.md` |
| **A merge with a conflict passes `check`** (still so on 0.9) | The gate fails while a merge marker sits beside the `.mpr` | [C §2], V-16, `project-bin/mendix-gate.sh` |
| **`module-import` with missing dependencies exits 0** (still so on 0.9) | Import dependencies first, then check | [C §3], V-18 |
| **No view of what a branch changed** (0.9 added the claims view, `(claims)`, and snapshot delete, `(remove-app-data! …)`) | The lead merges and compares step counts | [C §11], V-1 |
| **Several apps in one system** | Works (build D: 5 apps). One toolkit project per app beside a system folder; `bin/contract-check.sh` compares publisher and reader with one contract file. No gate for the whole system, one verdict per project root | `skills/multi-app-system.md` |
| **Beta CLI** | Pin `--version 0.9.0-beta` with Mendix's published install script. The 18 vendor observations were re-run on 0.9.0-beta: 4 fixed, 4 changed, 10 still present [C §11]. Mendix's public tracker: <https://github.com/mendix/mendix-cli/issues> | `ham/INSTALL-CLI.md`, `ham/VENDOR-ISSUES.md` |

## 4. What the toolkit adds on top of either CLI

Neither CLI decides whether an app is done. These pieces did that in the field builds, and they are route-neutral.

| Piece | What it caught | Where |
|---|---|---|
| **Stage gates P to 7** and the RELEASE CANDIDATE line | All 8 builds ended on a mechanical gate line, with the ✋ decisions listed for a person | `bin/gate-check.sh`, `skills/conversion-runbook.md` |
| **Obligations** (look, sweep, journeys, coherence, skeleton, workflow-count, design-reaches-app, final-look, prototype-look, must-haves, brief) | A pass nobody did reads PENDING, never green. A LOOK went STALE after 10 model commits and forced a re-LOOK (build A) | `bin/lib/obligations.tsv` |
| **Brief obligation** | Before it, 11 of 19 modules were built without a brief (audit § 4); after it, F reports briefs 4 of 4 | `skills/module-brief.md` |
| **Independent LOOK** with a fixed bar | QA after green gates found 7 Blockers and 24 Majors in builds A to D (audit § 0). A to D then reached demo-ready, 0 P1 | `skills/module-review.md` |
| **Wireframe-match** | An unaccepted structural divergence fails the look obligation. It came from a home page that kept diverging through several passes | `skills/module-review.md` 4d |
| **Build judge** (fresh agent, own runtime) | It found a separation-of-duties P1 in H that every gate, 29 journeys, 14 unhappy cases and 5 LOOK rounds had missed | `skills/build-judge.md`, `agents/judge-agent.md`, `project-bin/judge-*.js` |
| **Demo seed and demo mode** (app rule 8) | Demo users and passwords only behind a runtime flag. A committed demo password was found and rotated in A | `skills/mendixcli-app-rules.md` § 8 |
| **Field-proven gotchas and idioms** | 72 gotcha entries and a 130-line idioms file, each line marked with the version it was verified on | `skills/mendixcli-gotchas.md`, `skills/mendixcli-idioms.md` |

## 5. Bottom line

- **Speed.** The Mendix CLI route's gates are cheap: a 10 s check and a 37 s build per row. Its build pass is fast: a 2-module app reached
  all-green Stage 6 in about 2 h. That beats the 19 min per row of #686, but #686 is the same kind of app as
  build B at a larger scope, on an older cadence and a different toolkit. The one same-app run (the cook-off) does not settle it: its
  source does not name the tool of the arm that finished, and the MDL arm has since been fixed. A fair current A/B has not been run.
- **Time goes after the gates.** Independent review rounds took longer than the first build: ≈ 13.75 h after A's
  first release candidate. More gate speed will not shorten that. Better review bars will.
- **Gaps that matter for a real project:** no Marketplace download in the CLI, no custom lint rules beyond five borrowed from mxcli, no data reset on
  PostgreSQL, a beta CLI (field-built on 0.0.7-beta; the pinned 0.9.0-beta has a field run and a probe), and only Linux field-proven.
