# Mendix Agent Harness

[![Checks](https://github.com/MendixMau/ham-toolkit/actions/workflows/checks.yml/badge.svg?branch=main)](https://github.com/MendixMau/ham-toolkit/actions/workflows/checks.yml)

**The harness layer for AI coding agents that build Mendix apps. The Mendix CLI is the engine; this toolkit is the harness on top of it: from requirements to
a tested, reviewed app, with gates an agent cannot skip and a record an auditor can open.**

**Who it is for:** every Mendix builder who works with an AI coding agent, on your own or in a team. It is open source
([MIT](LICENSE)). Latest release: [v2026.12.30](docs/releases/v2026.12.30.md). Linux x64 is the only platform on which apps were built so
far; macOS and Windows have only an automatic smoke run ([Support matrix](#support-matrix)).

> **Agents: this README is orientation, not the spec.** The executable authority is `skills/conversion-runbook.md`
> (stages, gates, interview protocol) for Stages P to 4 and `skills/mendixcli-build-loop.md` for Stages 5 to 7.
> Load those before you produce anything.

## Why a harness, even as models get better

Models change every few months. What an enterprise has to own is the app: who approved the design, which rules the
build followed, and whether the next change breaks it. A chat transcript answers none of those questions. A harness
does.

```mermaid
flowchart LR
  subgraph SK["Skills and agent repos"]
    direction TB
    s1["📄 skill = advice"] --> s2["🤖 the agent decides<br/>whether to follow it"]
  end
  subgraph HA["Mendix Agent Harness"]
    direction TB
    h1["📄 skill = advice"] --> h2["🚦 gate = a check<br/>the agent cannot skip"] --> h3["🗂️ a record in git<br/>an auditor can open"]
  end
  SK ~~~ HA
```

**A skill is advice. A gate is a check the agent cannot skip.** Skills make building cheaper. A harness layer makes
owning cheaper. The harness gives you three things:

1. **Accountable.** A named person approves the design and the build plan before anything is built. Every decision
   lands in one register, `PROJECT.md`, marked `CONFIRMED` (a person said so) or `ASSUMED` (a person delegated it).
2. **Provable.** Every step leaves a record an auditor can open: the register, every gate run, every review report,
   every model change as a script, all in git.
3. **Repeatable.** Every app and every change goes through the same steps (analyse, plan, build, validate) and the
   same gates, whichever model runs it. The agent that builds never grades its own work.

**Learnings are reviewed like code.** A trap found in one build becomes a rule, a fixture or a gate here, through a
pull request with an independent review, credited in [`CHANGELOG-HAM.md`](CHANGELOG-HAM.md). It is not lost in a
chat.

**The harness gets leaner as models improve.** A gate that stops catching defects is moved out or removed. The lean
cut of this fork took the tracked files from 1,423 to 284 and the skills from 151 to 81. That cut also took things that were not
mxcli-specific, such as the migration guides, the three extraction pipelines and the change-an-existing-app mode. Those are back and are
read only when needed, so the kit is larger again ([`LEAN.md`](LEAN.md), "Restored"). The
text every session loads has a word budget that `bin/render-routing.sh --check` enforces: a ratchet that is lowered
as text moves out and never raised ([`CLAUDE.md`](CLAUDE.md), "Always-loaded skill text"). Detail loads only when its
trigger happens.

## Where it comes from

Mendix Agent Harness is the Mendix CLI edition of the open-source
[mxcli project toolkit](https://github.com/MendixMau/mxcli-project-toolkit), which Mendix partners and teams use
worldwide to build and migrate apps with AI agents. The process, the gates and the decision register are the same.
What changed is the build: Stages 5 to 7 run on Mendix's own CLI, which writes the model with Mendix's own engine,
builds and runs the app (on Linux with no Studio Pro and no Docker), and covers several Mendix versions from one binary. The
measured trade-offs are in [Mendix CLI route versus mxcli](docs/HAM-VS-MXCLI.md); what the fork changed is in
[`HAM-PORT.md`](HAM-PORT.md).

## How it works

```mermaid
flowchart LR
  subgraph AN["Analyse"]
    direction TB
    P["P · kickoff<br/>intake"] --> S0["0 · triage ✋"] --> S1["1 · analysis"] --> S2["2 · requirements<br/>BRDs"]
  end
  subgraph PL["Plan"]
    direction TB
    S3["3 · architecture<br/>and design ✋"] --> S4["4 · build plan ✋"]
  end
  subgraph BU["Build"]
    direction TB
    S5["5 · build<br/>row by row"]
  end
  subgraph VA["Validate"]
    direction TB
    S6["6 · test<br/>and judge"] --> S7["7 · release<br/>and cutover ✋"]
  end
  AN --> G1{{"gate"}} --> PL --> G2{{"gate +<br/>owner"}} --> BU --> G3{{"gate"}} --> VA --> G4{{"gate +<br/>owner"}} --> APP[("✅ app")]
  VA -. "learnings:<br/>reviewed like code" .-> KIT["🧰 this toolkit:<br/>rules and gates for<br/>the next project"]
```

Every stage ends on a mechanical gate, `~/Mendix/ham-toolkit/bin/gate-check.sh <project> <stage>`, that reports `PASS`, `PENDING`,
`FAIL` or `WAIVED`. ✋ marks an owner gate: the agent asks, waits and records the answer. Nothing before Stage 5
touches the app's model, because a wrong module boundary is cheaper to fix in a diagram than in a built app.

In Stage 5, each model change is a small script in Scheme (the Mendix CLI's scripting language), sent to the CLI's
model server. It is dry-run before it is applied, and `mendix app check` plus a full MxBuild compile gate it. Three
reviewers who did not write the app check it:
- the **gate** agent runs the scripts;
- the **review** agent compares every page with its wireframe (the visual review, called LOOK here);
- the **build judge**, a fresh agent with its own copy of the app, scores UI, architecture, whether it works,
  testing, a demo video and security, and prints `DEMO-READY` or `NOT DEMO-READY`.

| Start from | Entry mode | Stages |
|---|---|---|
| Legacy source code | Migration | P, 0 to 7 |
| Specs, a slide deck, wireframes or an API contract | Requirements-driven | P, 0 to 6, then release |
| Just an idea for a real app | Requirements-driven, with the conversation as the source | P, 0 to 6, then release |
| A live Mendix app you want to change | Change an existing app (`skills/existing-app-change.md`) | P, 0 to 6, over the change |
| A Mendix app to audit or test, nothing to change | None: `skills/existing-app-assurance.md` | none |
| A new app without stage sign-offs, or a demo | Small-app mode (`Build type: poc`) | a shorter route ([`skills/poc-build.md`](skills/poc-build.md)) |

The agent proposes the mode at kickoff, and you confirm it. Small-app mode is recommended for a new app from a spec or a
conversation; normal mode for a migration, for stage sign-offs or an audit trail, or for several apps on one platform
module. No answer means normal mode. What each produces and skips: "Which build mode" in
[`skills/conversion-runbook.md`](skills/conversion-runbook.md).

## What you get

Every artifact is a file in your project's git repository. `~/Mendix/ham-toolkit/bin/gate-check.sh` reports the ones a stage owes and has not produced yet.

| Artifact | Stage | What it is for |
|---|---|---|
| `PROJECT.md` | P onward | The decision register: every answer `CONFIRMED` or `ASSUMED`, with who and why |
| `intake.md` | P | The kickoff questions and their answers |
| `triage.md` | 0 | Every source file, what is extracted from it and what is not |
| BRDs (`knowledge-base/brd/*.brd.json`) and their validation report | 2 | Use cases, entities, rules, business invariants, open questions |
| Architecture blueprint (`architecture/blueprint.html`, `fit-gap.md`) | 3 | Modules, integrations, security, Marketplace fit-gap |
| Design system and wireframes (`design/design-system.html`, `design/wireframes/`) | 3 | The UI the build is measured against, frozen at sign-off |
| Build plan (`architecture/build-plan.md`) and coverage ledger | 4 | Ordered rows, a brief per module; every requirement claimed by a row |
| Row scripts (`scripts/<row>.scm`) | 5 | Every model change as a Scheme script, committed with the model |
| Gate log (`docs/progress/GATE-LOG.tsv`) | 5 to 6 | Every check and build gate, with its result and time |
| Journeys and test results (`docs/progress/TEST-PLAN.md`, `tests/results.jsonl`) | 5 to 6 | One journey per requirement, run as every role, per-run results |
| Visual (LOOK) reports (`design/ui-reviews/`) | 5 to 6 | Each page against its wireframe at desktop and phone width |
| Integrity report (`docs/progress/integrity.txt`), on demand | 6 | Every write action sent a second time: replays, races, wrong owner |
| Judge report (`docs/judge/REPORT.html`) | 6 | The independent verdict, with screenshots, video and evidence |
| Release package and close-out (`docs/progress/STAGE6-CLOSE.md`) | 6 to 7 | A production-clean portable package that starts once as production would, and the proof behind it |
| Cutover checklist | 7 | Migrations only: data, rollback, who cuts over and when |
| Dashboard (`index.html`) | every gate run | Gate status per stage and per module, regenerated from the real files; commit it |

## Proof so far

- **11 apps in 8 unattended field builds** (9 to 15 December 2026), from a one-line idea, a slide deck with an API
  contract, a requirements corpus and a Next.js source. 10 of the 11 were rated demo-ready by an independent reviewer
  or the build judge. The gates ran 978 times; the model check took a median 10 s.
- **Two open-source Rails apps migrated and rated demo-ready by the independent judge:** EssentialsBank and CasaField,
  our demo apps, migrated from the MIT-licensed rubyforgood projects human-essentials and casa.
- **Visual review in about a minute per module** (fast-look, #93): 25 s of capture plus about 40 s of review for a
  13-page module, down from 35 to 50 minutes.
- **The data-integrity pack caught every serious (P1) defect the judge had found on earlier commits** of the two demo
  apps: 5 of 5, including a race and a replayed transfer that every journey and visual review had missed (#95).
- **Mendix 11.18 LTS on Mendix CLI 0.9.0-beta** (#97), with Mendix testflows as the unit-test gate and the full app
  check on every row: field-run on a copy of EssentialsBank (check 16 s, build 65 s).
- **Journeys run side by side** in lanes, within the 6 sessions of the trial licence (#100).
- **Not proven: a gain on a small app.** In a control test the plain CLI and this toolkit tied.

Honest limits: the CLI is a beta; apps were built on Linux x64 only; an unattended run ends at a release candidate that
a person confirms; Marketplace modules are added by hand. All of them: [Known limits](#known-limits).

## Take it for a spin

About a minute of typing on Linux x64. macOS and Windows have install scripts and an automatic smoke run, but nobody has
built an app there yet. **On macOS, install Studio Pro 11.18 first,** and after the CLI install run
`mendix toolchain find`: Mendix has no MxBuild download for macOS. Without Studio Pro you can
plan there (Stages P to 4) but not build. What a first
run needs (measured on a first-time tester run, 2026-12-22):

| Need | |
|---|---|
| Disk | about 3 GB free: MxBuild 1.6 GB, JDK 0.4 GB, CLI 0.2 GB, the app and its build output |
| Download | about 1.1 GB (MxBuild 816 MB, JDK 207 MB, the CLI) |
| JDK | 25 for Mendix 11.16 and later (21 is not enough). `doctor.sh --install` offers it on Linux and names the installer on macOS and Windows |
| Tools | git, curl, bash, jq, Python 3, Node, and Claude Code signed in. Playwright with Chromium for the journeys |
| Time | a few minutes to install; about 12 minutes of agent work to a small running app, plus your answers |
| Questions | about 34 for a small app, 16 of them at kickoff. Each one waits for you |
| Tokens | from about 40k output, 0.3M cache-write and 9M cache-read tokens (one small app, one session, no reviewers); a build with helper agents and reviewers costs more |

```sh
curl -fsSL https://artifacts.rnd.mendix.com/mendix-cli/channels/install.sh | sh -s -- --version 0.9.0-beta
export PATH="$HOME/.local/bin:$PATH"                 # the installer edits your shell profile; this shell needs it now
git clone https://github.com/MendixMau/ham-toolkit.git ~/Mendix/ham-toolkit
~/Mendix/ham-toolkit/bin/doctor.sh --install         # JDK 25, MxBuild and agent setup: prints its plan, then asks
git init -q ~/work/my-app                            # first, so that init can add the checks at commit and push
~/Mendix/ham-toolkit/bin/init-project.sh ~/work/my-app --blank MyApp
~/Mendix/ham-toolkit/bin/doctor.sh ~/work/my-app     # checks the machine and the new project
cd ~/work/my-app && claude
```

On Windows, install the CLI with this line in PowerShell instead of the `curl` line. Then open a new Git Bash window for the rest:

```powershell
& ([scriptblock]::Create((irm https://artifacts.rnd.mendix.com/mendix-cli/channels/install.ps1))) -Version 0.9.0-beta
```

The last line of the first block starts Claude Code, the only tool the harness has run in with a model. Other coding tools are wired up
too: `AGENTS.md` in the project is the entry
point for Codex, Copilot, Cursor, Gemini CLI, OpenCode, Kilo Code, Cline, Roo/Zoo Code, Windsurf and Aider, and init writes
the Mendix MCP server into each tool's own config (not Windsurf, Aider or Cline: those use `bin/mcp-call.py`). What was
run on a tool other than Claude Code, and what was not: [`docs/harness-field-run-2026-12.md`](docs/harness-field-run-2026-12.md).

> **Warning: Cline has no list of refused commands.** Its command line approves every command by itself: in the field
> run it ran all 6 commands that OpenCode and Kilo Code refused (force push, skipping the commit hooks, `pkill`). Start it
> with `--auto-approve false` and read each command before you allow it.

Then, in your coding tool, say where you start:

> *Start the toolkit pipeline. The requirements are in `sources/`.*

or *"Start the toolkit pipeline. I want an app where staff request purchases and a manager approves them."* The
agent reads the runbook, proposes an entry mode and asks its first gate questions. Step by step, with upgrades and
pinning: [Quickstart in detail](#quickstart-in-detail).

First time? [`docs/TRY-HAM.md`](docs/TRY-HAM.md) is a short guide: what you need, a first prompt, what to look at.

## We need your input

Take it for a spin on a real app and tell us what broke. Every finding makes the next build better, and the change
log credits it.

- **An issue.** Open one on [GitHub issues](https://github.com/MendixMau/ham-toolkit/issues): what you ran, what
  you expected, what happened.
- **A finding from a build.** Each build keeps a `docs/progress/TOOLKIT-FINDINGS.md`. Its rows become changes here,
  credited in [`CHANGELOG-HAM.md`](CHANGELOG-HAM.md). `~/Mendix/ham-toolkit/bin/harvest-learnings.sh <project-root>` drafts them at
  wrap-up.
- **A pull request.** Read [`CLAUDE.md`](CLAUDE.md) first:
  - field proof before merge: captured input, both layouts, one cited run;
  - an independent review before every merge;
  - scoped tests;
  - the word budget of the always-loaded skills (`bin/render-routing.sh --check`);
  - a `CHANGELOG-HAM.md` line in the same commit.
- **A CLI behaviour.** Re-run it on the pinned CLI and add it to [`skills/mendixcli-gotchas.md`](skills/mendixcli-gotchas.md)
  with the version it was verified on. If the CLI team should know, add it to `ham/VENDOR-ISSUES.md` with its
  reproduce steps. Mendix's public tracker is <https://github.com/mendix/mendix-cli/issues>: search it first; a person
  decides what to file there.
- **No client data.** Name no client, partner or person, no codename, internal host or real path. The leak guard
  (`bin/check-no-client-data.sh`) runs on every commit and in CI.

---

## Reference

The detail behind the sections above, then lookup material: the skill routing tables, the context cost, and how
projects consume the toolkit.

### About this fork

> **Mendix CLI fork of mxcli-project-toolkit (from 7d7594b0).** Stages P-4 run as written. Stages 5-7 run on the vendor Mendix CLI 0.9.0-beta and Mendix 11.18 (`mendix`, pinned; install with [`ham/INSTALL-CLI.md`](ham/INSTALL-CLI.md); engines 11.12/11.16/11.17/11.18, new apps on 11.18; MCP `read`/`apply` with Scheme, `mendix app check`, `mendix app build`): follow `skills/mendixcli-build-loop.md` and route with `ROUTING-MENDIXCLI.md`. Every mxcli/MDL/Studio Pro step below Stage 4 is replaced; what was cut and why is in `HAM-PORT.md`.

**AI coding agents build Mendix apps with the vendor's Mendix CLI, and this toolkit makes the result reviewable.**
The harness takes an app from an idea, a requirements pack or a legacy source to a release package. It gives the
agent a staged process: kickoff, triage, analysis, requirements, architecture and design, build plan, build, test,
cutover. Every decision lands in one register, marked `CONFIRMED` or `ASSUMED`. Every stage ends on a mechanical gate,
and every build ends with reviewers who did not write the app.

The model work runs on **Mendix CLI 0.9.0-beta** (Mendix 11.18), pinned. Changes are Scheme scripts sent through the CLI's MCP
server, and each one is dry-run before it is applied. `mendix app check` and MxBuild gate every row. A portable
package builds and starts on Linux with no Studio Pro and no Docker, and the release package is production-clean (no dev
settings, no dev passwords). The toolkit is a fork of the open-source
[mxcli-project-toolkit](https://github.com/MendixMau/mxcli-project-toolkit), which drives the same process through
`mxcli` and MDL. Why a fork: the vendor CLI writes the model with Mendix's own engine and covers four Mendix
versions from one binary. The trade-offs are measured in [Mendix CLI route versus mxcli](docs/HAM-VS-MXCLI.md).

Latest release: [**v2026.12.30**](docs/releases/v2026.12.30.md). The first tagged release was [v2026.12.23](docs/releases/v2026.12.23.md).

### Quickstart in detail

Linux x64 is the proven platform (see [Support matrix](#support-matrix)).

**1. Install Mendix CLI 0.9.0-beta, a JDK and MxBuild.** Follow [`ham/INSTALL-CLI.md`](ham/INSTALL-CLI.md). It
pins the version with Mendix's published install script (macOS and Linux; a PowerShell script for Windows), and
covers the JDK per app version (Java 25 for 11.16 and later, Java 21 for 11.12), `mendix toolchain download 11.18.0`
(on macOS: Studio Pro 11.18 instead) and upgrading a project from 0.0.11-beta or 0.0.7-beta (`~/Mendix/ham-toolkit/bin/doctor.sh --install` does these steps after printing its plan). Then check:

```sh
export PATH="$HOME/.local/bin:$PATH"   # or open a new terminal: the install script adds it to your profile
mendix --version     # must read 0.9.0-beta
mendix toolchain list  # MxBuild per engine; 11.18 must not say none
```

**2. Clone the toolkit once and scaffold a project.**

```sh
git clone https://github.com/MendixMau/ham-toolkit.git ~/Mendix/ham-toolkit
git init -q ~/work/my-app   # first, so that init can add the checks at commit and push
~/Mendix/ham-toolkit/bin/init-project.sh ~/work/my-app --blank MyApp   # MENDIX_ENGINE=11.12 makes it an 11.12 app
```

`init-project.sh` writes:
- the stage scaffolds (`intake.md`, `triage.md`, `PROJECT.md`);
- the session wiring (`CLAUDE.local.md`, with the routing table);
- eight agent stubs (ba, architect, build, gate, test, review, check, judge);
- `.mcp.json` for the project's Mendix CLI server, and the Stage 5-7 scripts in `bin/`.

`--blank` creates the app with `mendix app create` (`--target-version 11.18` unless `MENDIX_ENGINE` names another) and makes it
runnable. It checks the CLI, Python 3 and the JDK first and creates nothing when one is missing. If a later step
stops, run the same command again: it finishes that app. Without `--blank` an existing `.mpr` is left as it is. The
script is idempotent.

On Linux it also downloads MxBuild for the app's engine when the machine has none (~820 MB, once per machine;
`--no-toolchain` skips it).

**3. Start your agent in the project folder.**

```sh
cd ~/work/my-app && claude
```

Approve the project's `mendix` MCP server when Claude Code asks. It starts the model server on the first tool call, in
a cloud session too. That server keeps the app open for writing: `bin/mendix-serve.sh stop` before you open it in Studio Pro.

Then say where you start: *"Start the toolkit pipeline. The requirements are in `sources/`."* The agent reads the
runbook and proposes an entry mode: migration, requirements-driven or change an existing app. It then runs the kickoff interview
and asks its gate questions. For an unattended run, put `Interview mode: auto` in `PROJECT.md`: every decision is
recorded `ASSUMED`, and the run ends at a release candidate that a person confirms. In later sessions,
`~/Mendix/ham-toolkit/bin/status.sh <project-root>` is the first command.

**Upgrade** after reading the [release notes](docs/releases/v2026.12.30.md): `git -C ~/Mendix/ham-toolkit pull`, then `~/Mendix/ham-toolkit/bin/sync-project.sh <project-root>` for each project. Some checks got stricter: the notes say which ([Already using the toolkit?](docs/releases/v2026.12.30.md#already-using-the-toolkit)).

### What a build looks like

| Stage | What happens | Ends on |
|---|---|---|
| **P** Kickoff | Intake questions, entry mode, interview mode | `gate-check.sh <p> P` |
| **0** Triage ✋ | Every source file inventoried; what is extracted and what is not | `triage.md` signed off |
| **1** Analysis | Knowledge base from code, documents or an interview | extraction report; the source ledger (every source file names the artifact that used it) |
| **2** Requirements | BRDs: use cases, entities, rules, open questions | the BRD validator, 0 errors |
| **3** Architecture and design ✋ | Blueprint, fit-gap, design system, wireframes, prototype | design surfaces present |
| **4** Build plan ✋ | Ordered rows, a brief per module, coverage ledgers | coverage ledger clean |
| **5** Build | Per row: a Scheme script, `read` (dry run), `apply`, `mendix app check`. MxBuild after access-rule and XPath rows and at module close. Per module: journeys, one independent LOOK against the wireframes | the obligations, each "N of M" |
| **6** Test | Release package built and started, full journey suite once, final LOOK, then the **build judge** | `RELEASE CANDIDATE` line, then the judge's verdict |
| **7** Cutover ✋ | Migration only: cutover plan and rehearsal | a person signs |

✋ is a hard gate: the agent asks, waits and records the answer, or under `auto` records an assumption for a
person to confirm. Nothing before Stage 5 touches the model.

**Who checks what.** The builder never grades its own work:
- the **gate** agent runs the scripts;
- the **review** agent does the LOOK and wireframe-match;
- the **build judge**, a fresh agent with its own runtime, scores UI, architecture, works, testing, a demo video and
  security, and prints `DEMO-READY` or `NOT DEMO-READY`.

### Results so far

Eight unattended field builds ran between 9 and 15 December 2026, on Linux, with Mendix CLI 0.0.7-beta and
`Interview mode: auto`. Seven of them produced 11 apps. The eighth (H) rebuilt C with a trimmed toolkit as an A/B
test. The moves to 0.0.11-beta and then 0.9.0-beta + 11.18 came after these builds; 0.9 was field-run on a copy of one of these apps (gates, testflows, warm app, fast-look: `ham/CLI-0.9-DIFF.md`). Trial builds on Mendix 11.18 followed; what they taught is in the change log from 23 December, not in this table.

| Build | What | Mendix | Independent verdict (latest) |
|---|---|---|---|
| A | 6-module packing-log app, migrated from a Next.js + PostgreSQL source, Thai locale | 11.17 | LOOK: all 6 modules demo-ready, 0 P1. Judge: not demo-ready (0 P1, 12 P2); all 16 findings fixed, not re-judged |
| B | 6-module shift-rostering app, mobile-first, from a slide deck and an OpenAPI contract | 11.12 | LOOK round 6: demo-ready, 0 P1. Judge: not demo-ready (0 P1, 9 P2); findings fixed, not re-judged |
| C | 2-module purchase-request approval app, from a one-line idea | 11.17 | LOOK round 4: demo-ready, 0 P1, 0 P2 |
| D | chargeback orchestration lab, 5 apps over REST | 11.17 | LOOK pass 2: all 5 apps demo-ready, 0 P1 |
| E | offline-capable ship maintenance app with a mocked ERP | 11.17 | Judge: **not demo-ready** (2 P1, 6 P2) |
| F | supplier request-for-quotation portal | 11.17 | Judge: **demo-ready** (0 P1, 8 P2) |
| G | shop-floor exception-and-hold slice, from a requirements corpus | 11.17 | Judge: **demo-ready** (0 P1, 6 P2) |
| H | lean A/B rebuild of C | 11.17 | Judge #1: not demo-ready (2 P1, 4 P2); fix round done, not re-judged |

**10 of the 11 apps** were rated demo-ready by the independent LOOK reviewer or the judge. The judge alone rated
2 of 11 demo-ready (F, G) and 3 not demo-ready (A and B with 0 P1 but too many P2s, E with 2 P1). A and B were fixed
and re-reviewed demo-ready by the LOOK, but not re-judged. C and D (6 apps) had no judge run. Each build reached a
mechanical Stage 6 line, and each awaits a person's confirmation of its assumed decisions. The gates ran 978 times
across the 8 builds: `mendix check` (0.0.7-beta) took a median 10 s, MxBuild 37 s. Agent time, as each build's STATUS time column adds up (first pass plus every later round): A 26 h 11 min, of which
≈ 13.75 h were review rounds after its first release candidate; C ≈ 8 h 50 min; E ≈ 13 h 20 min; F ≈ 7 h plus a release
morning; H 4 h 10 min. B, D and G do not record it in that form. Evidence and sources: [Mendix CLI route versus mxcli](docs/HAM-VS-MXCLI.md#sources).

What the builds taught:
- **The judge earns its place.** In H it found a separation-of-duties P1 that every gate, 29 journeys and 5 LOOK
  rounds had missed.
- **First LOOKs ignore wireframes.** The wireframe-match rule now blocks the release until a divergence is fixed or
  accepted.
- **Secrets reach git** unless the scrub runs before every commit.

### The Mendix CLI route versus the MDL route

| | Mendix CLI route (numbers from 0.0.7-beta) | MDL route (mxcli) |
|---|---|---|
| Gate per row | `mendix check` median **10 s**; MxBuild median **37 s** | `exec.sh` chain **~18 s** per exec; full mxbuild 1–2 min. **Partly comparable** (other apps, machines) (cut in this fork) |
| Time per build-plan row | not measured per row (no transcripts) | **19 min** average, 41 max (one field run); 2–5 min after its pipeline modes. **Not comparable** |
| Same-app cook-off | no confirmed figure. The source credits **137/137 rows, 12/12 tests in 602 min** to "the comparison arm" and does not name its tool | stopped at row 121 of 147 after 10 h 50 min; 322 min after fixes. **Not comparable** with the current route |
| Cost per build | not measured | not measured for a full build |
| Mendix versions | 11.12, 11.16, 11.17, 11.18 from one binary | per mxbuild version |
| Build and run | `mendix app build`, `mendix app run`: no Studio Pro and no Docker on Linux; macOS needs Studio Pro 11.18 | mxbuild + Docker runtime |
| Model writes | Scheme through MCP `read`/`apply`, native workflows | MDL scripts, `exec.sh` snapshot and rollback (cut in this fork) |
| Marketplace | **by hand** (no search or download) | `mxcli marketplace` |
| Lint, unit tests | `bin/mendix-gate.sh lint <Module>` (the CLI's warnings and best practices, at module close; runs `model-checks` too: missing indexes N of M, commits and queries in loops; and `risk-checks`: what an outside role may write, buttons that delete without a question; and five mxcli rules if mxcli is installed); native testflows (`bin/mendix-gate.sh test`, 11.18+) | `mxcli lint`, `mxcli test` |
| Page-audit, trace and DB-assertion rungs | page checks in `bin/fast-look.sh` (accessibility, titles, demo data; report only); stored rows through `(app-query ...)`; **no trace rung** | yes |
| Runtime DB | HSQLDB by default; PostgreSQL through a run configuration or the package | Docker + PostgreSQL |

Most of these numbers come from different apps and toolkit versions. The full page marks each one, cites its
source and separates CLI speed from process speed: [docs/HAM-VS-MXCLI.md](docs/HAM-VS-MXCLI.md).

### Known limits

- **A beta CLI.** The kit pins 0.9.0-beta; the field builds ran on 0.0.7-beta, and 0.9 has a field run on a copy of
  one app, not a field build (`ham/CLI-0.9-DIFF.md`). New apps use 11.18; the field builds ran on 11.17 and 11.12. 18
  observations for the CLI team, re-run on 0.9.0-beta (4 fixed, 4 changed, 10 still present), are in
  [`ham/VENDOR-ISSUES.md`](ham/VENDOR-ISSUES.md); Mendix's public tracker is <https://github.com/mendix/mendix-cli/issues>. The ones that shape the build:
  - `mendix app check` misses some MxBuild-only errors (`System.owner` in an XPath, CE1050, Java);
  - a merge with a conflict passes `app check` (still so on 0.9);
  - `module-import` with missing dependencies exits 0;
  - traces cap at the newest 50.
- **An unattended run ends at a release candidate.** A person confirms the assumed decisions before a formal release.
- **UI quality takes several independent review rounds.** First passes ignore wireframes. The judge and the
  wireframe-match rule exist for this.
- **Secrets reached git or a package in at least 4 builds** ([`ham/RELEASE-2026-12-15.md`](ham/RELEASE-2026-12-15.md)). Prevention is a gotcha, a release build that
  strips dev settings and dev passwords from the package, and since v2026.12.23 a git hook that refuses a commit holding a secret value from
  the project's own `.env` files. Values under 8 characters, well-known default passwords and a secret that stands nowhere else are not recognised.
- **Marketplace modules are downloaded by hand**, or by script from the Marketplace API with your own access token; the CLI has no download. There is no custom lint rule set of our own (five mxcli rules run where mxcli is installed), no OTel trace rung, and only
  part of the design audit (accessibility, titles and demo data in `bin/fast-look.sh`).
- **PostgreSQL has a probe, not a field build.** On 0.9 `app run` and `(start-app!)` use PostgreSQL through a run
  configuration ([`skills/mendixcli-gotchas.md`](skills/mendixcli-gotchas.md)); the field builds ran on HSQLDB. Data snapshots and `'fresh-data` do nothing on
  PostgreSQL, though they report success.
- **A startup flow that creates accounts from a placeholder constant fails the release package start** unless an
  `MXTK_PKG_ENV` file supplies the production constants: the package starts as production now.
- **One app per project.** Several apps in one system work with one toolkit project per app beside a system folder
  (`skills/multi-app-system.md`; `~/Mendix/ham-toolkit/bin/contract-check.sh` compares both sides with the contract). The gate still gives one
  verdict per project root and none for the system.
- **macOS needs Studio Pro 11.18 to build.** There is no MxBuild download for macOS. Without Studio Pro you can plan (Stages P to 4) but not build.
- **The JDK follows the app's own Java setting.** New 11.18 apps are set to 25 (CE6208 without it); 11.12 apps need
  JDK 21.
- **Text from the upstream toolkit.** Many method skills still name mxcli commands. `ROUTING-MENDIXCLI.md` translates
  them; an untranslated command is not used.

### Support matrix

| | Linux x64 | macOS | Windows (Git Bash) |
|---|---|---|---|
| Mendix CLI install (0.9.0-beta pinned) | proven (0.0.7-beta field builds; 0.9.0-beta field run on a copy) | install script exists; not field-run | PowerShell install script exists; not field-run |
| check, MxBuild, package, app run | proven on 0.0.7-beta (8 field builds, [`ham/SMOKE-LINUX-0.0.7-beta.md`](ham/SMOKE-LINUX-0.0.7-beta.md)); 0.0.11-beta smoke on blank 11.17 and 11.18.0 apps; 0.9.0-beta field run on an 11.18 copy of one app | needs Studio Pro 11.18; not field-run | not field-run |
| MCP `read`/`apply` with Claude Code | proven | not field-run | not field-run |
| Playwright journeys, judge video | proven | not field-run | not field-run |
| Mendix 11.18 / 11.17 / 11.12 apps | blank-app smoke / proven / proven (build B) | — | — |
| Mendix 11.16 apps | engine present, earlier smoke on 11.16.1 ([`ham/SMOKE-LINUX-11.16.1.md`](ham/SMOKE-LINUX-11.16.1.md)) | — | — |

On macOS, an earlier CLI (0.0.4-beta) was tried on 2026-12-04 for convert, check and module import only; no build
ran there.

**Latest automatic smoke run** ([what it covers](ham/CI-CROSS-PLATFORM.md)): Linux, macOS (Intel) and Windows passed on 2026-12-29
([run 52490163082](https://github.com/MendixMau/ham-toolkit/actions/runs/52490163082), on commit `5cf31ff72`). The smoke run proves the scripts, not a build
of a real app: nobody has built a full app with this toolkit on macOS or Windows. On macOS it does not build or start a real release package, and Apple silicon is not in it. CI also checks the
scripts for macOS and Git Bash assumptions (`bin/check-portability.sh`); that is not a field run.

### Links

- [Release notes v2026.12.30](docs/releases/v2026.12.30.md), before it [v2026.12.23](docs/releases/v2026.12.23.md) and
  [the note of 15 December](ham/RELEASE-2026-12-15.md),
  and the change log [`CHANGELOG-HAM.md`](CHANGELOG-HAM.md)
- [Mendix CLI route versus mxcli](docs/HAM-VS-MXCLI.md): performance, features, gaps, with sources
- [`HAM-PORT.md`](HAM-PORT.md): what the fork changed and cut; [`LEAN.md`](LEAN.md): the lean cut
- [`ROUTING-MENDIXCLI.md`](ROUTING-MENDIXCLI.md): Stage 5-7 file router; [`ROUTING.md`](ROUTING.md): per-role routing
- [`skills/mendixcli-build-loop.md`](skills/mendixcli-build-loop.md), [`skills/mendixcli-gotchas.md`](skills/mendixcli-gotchas.md), [`skills/mendixcli-idioms.md`](skills/mendixcli-idioms.md)
- [`skills/build-judge.md`](skills/build-judge.md): the judge and its parity table against the mxcli route
- [`ROADMAP.md`](ROADMAP.md)
- Upstream: [mxcli-project-toolkit](https://github.com/MendixMau/mxcli-project-toolkit) and [mxcli](https://github.com/mendixlabs/mxcli)
- License: [MIT](LICENSE)

### Context cost

A month's token allowance, 20% of it gone in three days: about **2x the sustainable rate**. The
cause was not carelessness. Measured across 10,855 main-loop calls on one project:

| model | calls | median ctx | p90 | max | over 200k |
|---|---:|---:|---:|---:|---:|
| Sonnet 4.6 — 200k window | 2,416 | 104k | 147k | 166k | **0%** |
| Opus 5 — 1M window | 8,439 | 296k | 689k | 907k | **70%** |

**89% of cache-read spend ($1,276 of $1,437) came from context above 200k** — territory that was
*structurally impossible* on the older model.

The 200k window was a **cost governor disguised as a limitation**. It was experienced as friction
— "I have to compact constantly" — while doing the budgeting for free, on every call. The 1M
window did not make sessions cheaper; it removed the thing that was making them cheap and handed
the job to you, with no meter and no alarm. A habit that had been enforced became optional, and
optional habits decay.

Two things people reach for that do not fix it:

- **A cheaper model.** Sonnet 5 is also a 1M window. It cuts the *rate* ~40% and leaves the 89%
  untouched. Per call: Opus@341k $0.17, Sonnet@341k $0.10, **Opus@100k $0.05**. Context discipline
  is a 3.4x lever; model tier is 1.67x.
- **Just remembering to `/clear`.** The cost is on the other side. After a `/clear`, rediscovering
  state from `PROJECT.md` + checkpoints + progress + handoffs cost **100k tokens** — and whatever
  a session reads at startup rides in its prefix and is re-read on *every subsequent call*. ~$10,
  paid ~300 times. That is what `RESUME.md` exists to prevent; see
  `skills/close-the-loop.md`.

On this toolkit: what a session loads at startup rides in every later call. The always-loaded (baseline) skill set
has a word budget that `bin/render-routing.sh --check` enforces, and it is lowered as text moves out, never raised
(`CLAUDE.md`, "Always-loaded skill text"). Load the situational skills below only when their trigger happens.

### Consuming this toolkit

Clone once and point projects at it. Project output never lives here: `analysis/`, `sources/`, `knowledge-base/` and
`*.mpr` are gitignored. Each project keeps its own `PROJECT.md`, build plan, scripts and app in its own repository.
`~/Mendix/ham-toolkit/bin/sync-project.sh` refreshes what was copied into a project: new intake questions, untouched agent stubs and the
routing blocks of `CLAUDE.local.md`. Company conventions stay in your own repositories (a private company brain), never here.

### When to use which skill

<!-- Generated from bin/lib/skill-routing.tsv by bin/render-routing.sh.
     Do not hand-edit between the markers: add or change the ROW, then re-render. -->
<!-- ROUTING:BEGIN readme-situational -->

**Spine — what am I doing, who decides, how do I ask**

| Task | Skill to load |
|---|---|
| The whole runbook, on demand — a cross-stage question the slice does not answer (Entry Modes, the stage matrix, §1 interview protocol, §3b drift-sync, §4), or moving a project between stages. Every session reads its slice instead: bin/runbook-slice.sh <stage> (§1b + that stage's section); gate-check.sh prints the same line spans | `skills/conversion-runbook.md` |
| Script or skill? Before writing any .js or bash/.sh for a check, checker, linter, gate or report, or adding a rule or regex to an existing one — judgement goes in a skill, code only fetches facts a reader cannot | `skills/skills-over-scripts.md` |
| Any pass whose input is missing, stale or unresolvable — before recording UNMEASURED, N/A or a silent skip: name what was missing, say what you assessed against instead, still deliver a verdict | `skills/degrade-to-judgement.md` |
| Wanting a worked example of a gate question (the two-option shape, typical user-only questions) or arguing with an IP-n incident in interview-protocol.md: the examples and full incident prose moved out of the baseline file | `skills/interview-protocol-detail.md` |
| Applying or proving a change request (CR row), a change whose class, size or status is unclear, or a "Change log:" gate line to explain: full class/size/ask tables, the wrong-vs-right example, apply and prove steps, the owners table and what the warn-only gate check counts | `skills/change-intake-detail.md` |
| "Interview me", "grill me": deep, adaptive interview on one topic, on demand, when a checkpoint's 2+1 or a single question batch isn't enough | `skills/grill-mode.md` |
| CAC-1, closing Stage 0 in EVERY entry mode — scope IN: full scope or a slice, and in what order. Opens with a brainstorm, not options | `skills/checkpoints/checkpoint-scope.md` |
| CAC-1b, after Stage 1 — scope OUT: is what extraction produced what you meant. No gate stops you; run it late against the BRDs if it was skipped | `skills/checkpoints/checkpoint-extraction.md` |
| CAC-2, after BRD scaffolding and before enrichment — capability grouping and enrichment order | `skills/checkpoints/checkpoint-brd.md` |
| CAC-3, after BRD validation and before architecture locks — the hidden business rules that are expensive to discover later | `skills/checkpoints/checkpoint-architecture.md` |
| CAC-4, after rearchitect sign-off and before any design artifact — branding and UI direction. Opens with a brainstorm | `skills/checkpoints/checkpoint-design.md` |
| CAC-5, after design sign-off and before the build plan — build order and slice boundaries. Opens with a brainstorm | `skills/checkpoints/checkpoint-build.md` |
| Going live / cutover: CAC-6, after Stage 6 passes and before any cutover or old-data migration step — migration mode only, and a hard gate: every answer lands CONFIRMED, no ASSUMED defaults | `skills/checkpoints/checkpoint-cutover.md` |
| An agent stub still has {{...}} placeholders (gate-check, status.sh, sync-project.sh and check-stubs-filled.sh name it), or adding or changing a project's dev-process subagents — init-project.sh already writes all six stubs, so this is setup, not every session | `skills/agent-roles.md` |
| Arguing with a dispatching.md rule or one of its numbers: what each harness default cost, the helper prefix, the parallel-pages run, the LOOK helper start count, the lead's time spent polling helpers | `skills/dispatching-detail.md` |
| Stage 0 sign-off when the inventory is at or under 1 module / 8 screens / 25 use cases, or the user says the app is small — also when they ask whether all the stages are needed: declare the tier, then apply its per-stage caps and the three artifact waivers | `skills/small-project-tier.md` |
| Deciding who answers a question — before putting any batch to the user. gap/conflict/choice/user-only is what keeps a gate batch at four questions instead of 127 | `bin/question-kinds.sh` |
| Cutover and retrospective — promoting proven patterns back into the toolkit; hand-over in either build mode: write the trace table docs/trace.md | `skills/close-the-loop.md` |
| Any review pass that runs more than once — module-review, coherence, monkey, wiring-sweep: findings accumulate across runs, a per-run report cannot show a trend | `skills/improvement-register.md` |
| Any question before asking the user or writing anything — query the model, then read the source, then ask the human, in that order | `skills/query-the-model.md` |
| Before citing ANY behavioural claim about the harness, the Mendix runtime or a test tool as evidence, or counting tokens from transcripts — a claim not in the register may not be cited | `skills/measured-claims.md` |
| Generating a new project's CLAUDE.md — baseline routing plus project-specific facts | `skills/bootstrap-project.md` |
| The work runs in a container that does not last (Claude Code on the web or phone, a Codespace): setting a project up there, or a session starts and yesterday's files or tools are gone | `skills/cloud-dev-environment.md` |

**Source — reading a legacy system (migration entry mode)**

| Task | Skill to load |
|---|---|
| Rendering a filled triage.md for review — the triage.html surface Stage 0 names. Renders only; the Stage 0 verdict stays with gate-check and the judgement with source-triage.md | `bin/triage-report.sh` |
| Reviewing what the extraction actually produced — the Stage 1 surface, and the file the Stage 1 gate looks for. Renders a code-extracted and a document knowledge base alike, so a requirements-driven project gets the surface too; prints no zero that a second record does not agree with | `bin/extraction-report.sh` |
| Stage 0, filling triage.md: deciding whether to extract at all (migration mode, or a corpus with extractable structure), before any BRD gets generated — the triage.md scaffold and gate-check's Stage 0 line both point here | `skills/source-triage.md` |
| Assessing or planning a migration up front, before any pipeline is chosen | `skills/assess-migration.md` |
| Running the extraction pipeline | `skills/migration-pipeline.md` |
| Migrating from a stack that has no dedicated pipeline | `skills/migrate-general.md` |
| Migrating an OutSystems app | `skills/migrate-outsystems.md` |
| Understanding OutSystems 11 source | `skills/source-os11.md` |
| Reading the OutSystems XML export schema | `skills/os-xml-schema.md` |
| Understanding Node/Express+React source, its layout assumptions and its gaps | `skills/source-node-express-react.md` |
| Validating an extractor's output before its BRDs are trusted | `skills/extractor-quality-loop.md` |
| The spec is screenshots, scans or photos, or images to read are listed by images-to-md or the documents index — describe each unique picture once, into its own file, before Stage 2 closes | `skills/image-transcription.md` |
| Scanning or classifying an unstructured document folder | `skills/document-discovery.md` |
| Extracting Excel/Word/PDF specs into a knowledge base | `skills/kb-generation.md` |

**Requirements — what must be built**

| Task | Skill to load |
|---|---|
| Reviewing what the BRDs actually say — the Stage 2 surface, for BRDs from any source. Reads every knowledge base at once, and keeps a section that is absent-because-not-applicable apart from one that is absent-because-expected | `bin/brd-report.sh` |
| Validating a new stack pipeline's extraction quality | `skills/qa-loop-goal-pattern.md` |
| Writing a BRD JSON from requirements, or enriching one | `skills/brd-generation.md` |
| Is this BRD complete and correct? Validating BRDs against the code and document KB | `skills/brd-validation.md` |
| Turning BRDs plus architecture into a numbered, dependency-ordered build plan | `skills/brd-to-build-plan.md` |
| Building the Stage 4 coverage ledger — every requirement either claimed by a build-plan row or catalogued with a reason, never invisible | `skills/coverage-ledger.md` |
| Checking a coverage ledger against its BRD — every scalar leaf CLAIMED, LEDGERED, UNCLAIMED, PHANTOM or DOUBLE-CLAIMED, so coverage is measured rather than remembered | `bin/coverage-check.sh` |
| Writing or fixing a journey in tests/journeys.js, its positive control, or a row/fill selector that matches nothing in a list view or grid row — a seed value, a span claim — a worked journey, piece by piece, for the contract journey-proof.md argues for | `skills/journey-examples.md` |
| Extracting structured requirements from a large delivered document corpus into per-scope knowledge-base files | `skills/corpus-extraction-integrity.md` |

**Architecture — how it is shaped**

| Task | Skill to load |
|---|---|
| Placing any document in a module — before the first `create`. Feature group, then Pages/Microflows/Services/Resources; the path comes from the brief's folder plan, and the table says which types mxcli can actually place | `skills/module-folder-convention.md` |
| Deciding how many modules an app gets, before the blueprint or the first new module: candidates from the business capabilities, five criteria, over- and under-split signals, one module plus folders as fallback | `skills/modularize-domain.md` |
| Diagramming target architecture — module defs, wiring, fit-gap, marketplace, security, NFRs, integrations | `skills/architecture-blueprint.md` |
| Writing a fit-gap row, or about to build your own pluggable widget, or to hand-build an LLM call, AI agent, embeddings, SSO, Kafka/events, PDF, Excel import/export, encryption, chart or e-mail capability: which Marketplace component covers it and when Build is acceptable | `skills/marketplace-catalogue.md` |
| Writing down what an existing or inherited Mendix app is and what was decided about it (`architecture/app-dossier.md`), or bringing that file up to date after the model changed: what nobody read is a fault, decisions stay | `skills/app-analysis.md` |
| Which module depends on which in an existing Mendix app, a tangle or a wrong layer, or how far a change to one module reaches: after bin/app-map.sh, before the scope or a finding is written | `skills/module-dependencies.md` |
| Someone wants to split a running Mendix app into two or more, or to take a module out into an app of its own: before a module is exported or a second app is created, also when the answer may be not to split | `skills/decompose-app.md` |

**Design — how it looks, before any MDL**

| Task | Skill to load |
|---|---|
| Building any page or snippet — before the first widget. Wireframe, tokens, gallery reuse, cross-check; no wireframe means STOP | `skills/ui-preflight-pages.md` |
| Building or using the in-app design gallery | `skills/learned-stylegallery.md` |
| Before porting ds.css into SCSS, and at the Stage-3 gate — greps the stylesheet for rules that cannot match the HTML Mendix emits (rem against the real root, table/th/td selectors, positional row selectors). mx check, mxcli check and mxcli lint are all blind to CSS | `project-bin/check-design-portability.sh` |
| After every wireframe edit: assembles design/wireframes/*.html into design/prototype.html, one hash-routed page a stakeholder can click through instead of twenty separate files. Generated, never edited (design-artifacts.md Step 3). Before the Stage 3 sign-off question, review-agent LOOKs at its output at 390/360/320/1280 px (design-artifacts.md Step 3d, obligation prototype-look) | `project-bin/assemble-prototype.js` |
| Before wireframes pass to the build loop, and with --brd before a BRD is signed off: dead #/route links, orphan screens, controls with no data-bind and no data-cut, BRD routes no screen has, screens no use case walks (design-artifacts.md Step 3c, brd-validation.md check 8) | `project-bin/check-prototype-links.js` |
| Designing the brand and ONE ANNOTATED WIREFRAME PER SCREEN before building pages — the design system alone is half the deliverable | `skills/design-artifacts.md` |
| Stage 2 close, before the open questions are raised (pass 1), and Stage 3 after the wireframes (pass 2): draw the process map. Required, both gates stay PENDING without it: one swimlane map per process, each step on its wireframe, every open question and ASSUMED decision pinned to a step (project-bin/process-map.js validate, anchor, build) | `skills/process-map.md` |
| Stage 3, after the screen inventory and BEFORE DRAWING A WIREFRAME — and whenever use cases are thin ("shows all records"), or which page type, primary action, empty/error state or screen list is undecided: gap questions, object-action-role trace, one brief per screen | `skills/screen-brief.md` |
| Stage 3, after the role model is CONFIRMED and BEFORE THE FIRST WIREFRAME — and any time a page shows ONE object, a menu item or home page is added, or a data source retrieves the current/first record: role homes, inboxes, and per page how it is reached and which object it takes as parameter | `skills/interaction-model.md` |
| A CSS/SCSS or style change that appears to have done nothing (a colour or class that won't show), a focus ring or outline that paints on every page landing or load, or an app still grey after a design port every instrument called green — the three ways a correct rule paints nothing (matches nothing / matches chrome / loses the cascade), the two reads that tell them apart, and the class that arrived in the stylesheet and is bound to no widget | `skills/learned-css-that-never-applied.md` |

**Build — the loop itself**

| Task | Skill to load |
|---|---|
| Validating the module-review loop itself (seeded-defect pass, recall/precision), choosing an improvement-register defect class, or arguing with an MR-n incident in module-review.md: the full narratives and the twelve-row anti-pattern table | `skills/module-review-detail.md` |
| The review standard for any Mendix change: correctness, security (IDOR, over-permissive access), quality, UI, performance, docs and tests, config and logging, merge hygiene, ranked by ~8,500 real peer-review remarks; cite the section (C1, S1...) on every finding | `skills/review-checklists.md` |
| A guard, gate or lock refused a write or a commit, or building a module row by row: what to do on a refusal, Pipeline mode, coverage checklist | `skills/iterative-build-loop.md` |
| Adding a second language, a language picker or a translation script — and the moment a language picker errors, shows a blank label or changes nothing: an app in two or more languages, source language, enabled languages, the user's starting language, a switch a non-admin role can use | `skills/learned-multilingual-app.md` |
| Stage 5 start, before the first module of any entry mode — one entity, flow, page, nav, demo user, journey and screenshot proven in the running app, so build/run/look/test are known to work before a module depends on them | `skills/walking-skeleton.md` |
| Installing or updating the Mendix CLI, or a script says "mendix CLI: NOT FOUND" | `ham/INSTALL-CLI.md` |
| The user wants to add to, alter or restructure a Mendix app that already exists (Entry mode: Change an existing app), or a change request arrives for one — map the live model, prove what works today, scope what the change touches, build it, re-run the baseline | `skills/existing-app-change.md` |
| Opening an .mpr you did not just create, merging two copies of an app, moving a module between apps, or a project on another Mendix version — STOP rows for merge exit 2 / modeler-merge-marker, the one-way upgrade save and module import order | `skills/mendixcli-existing-app.md` |
| At project birth (before the first build script) and any time a model needs a platform home: creating the Team Server app, adopting an existing GitHub-born model into it without rewriting history, or deploying; also when the Platform SDK returns 403, git rejects the PAT, a deploy cannot be triggered from a PAT, or the app turns out to be a Free App | `skills/platform-link.md` |
| The code host and Mendix Team Server drift apart: a session starts on an app that has both, before an agent writes a model a colleague also opens in Studio Pro, before each push to Team Server, or git there says 403, non-fast-forward or shallow — fetch both, take the outside commit in, push, read the ref back | `skills/teamserver-alignment.md` |
| Before the first deploy to a free or sandbox environment or cloud node, somebody needs a public link, or the app works on my laptop and is blank, silent or half broken there — what a free app cannot do, who sets each constant, proof that the running build is yours, one real call per integration | `skills/deploy-to-sandbox.md` |
| A finished app leaves the session it was built in: somebody will open it in Studio Pro, demo it or take it over, or it runs empty on their machine — the hand-over page docs/handover.md: constants, accounts, what does not travel, known gaps | `skills/handoff-to-studio-pro.md` |
| PROJECT.md says Build type: poc, or choosing small-app mode at kickoff (Q16); POC, proof of concept, demo, pilot or quick build asked for, something clickable to show (designed first, one human stop, not the nine stage gates) | `skills/poc-build.md` |

**Build · MDL — the language and tool reference**

| Task | Skill to load |
|---|---|
| Writing a microflow with any loop, a retrieve/commit/call inside a loop, nested or multiple loops, >20 activities counting loop bodies, or a list built from a list — post the checklist before the first MDL line | `skills/microflow-preflight.md` |
| Reading what loop bodies do (LOOP_TQ, deferred commit, nested loop, REST in loop, transaction control per item, scheduled-event reachability) from described MDL; the catalog holds top-level activities only and cannot see inside a loop | `skills/microflow-loop-antipatterns.md` |
| Writing or reviewing a microflow that commits, validates, imports rows (keep the good ones), handles an error, stores who acted, or runs without a signed-in user (REST, a schedule) — five answers before the first form | `skills/learned-microflow-patterns.md` |
| Writing a popup page's microflow with a retry/validation-failure branch that re-shows the same popup — missing close page stacks duplicate dialogs | `skills/learned-popup-navigation.md` |
| Writing ANY microflow behind a button that commits, completes a workflow task, or triggers a backend flow — popup or full page: it owes the user a message, a close, and a control that stops offering the action once done | `skills/learned-popup-feedback-pattern.md` |

**Build · Pages — page-building patterns**

| Task | Skill to load |
|---|---|
| Building or auditing a collapsible sidebar nav — Atlas Core's collapsed state needs icons assigned per menu item or it silently clips label text | `skills/learned-sidebar-collapse-icons.md` |
| Writing or fixing a page with a list, a data grid or inputs: an input nobody can type in, a page nobody can open, rows without an order, a button above a grid, a grid cut off on a phone | `skills/learned-page-patterns.md` |
| A page looks like a stack: texts run together, buttons stack beside filters in a row, blocks do not stand apart — or before the first container of a new page | `skills/oneshot-page-structure-patterns.md` |

**Build · Agents — Mendix AI agents, tools, knowledge bases, chat UI**

| Task | Skill to load |
|---|---|
| The app gets an AI agent, a copilot or a "why?" button: before you write a tool microflow, an agent's JSON, a knowledge base load or a call to a model; and when the build is green but the agent does nothing, invents rows, or an edited prompt does not land | `skills/mendix-agents.md` |
| A chat or copilot panel goes on a page; or the panel stays empty, shows two input bars, hides the answer or the Confirm button, or answers without knowing which record is open | `skills/mendix-agent-ui.md` |
| Installing the GenAI or Agent Commons modules, importing a GenAI key, binding a model to an agent, or proving that an agent answers; and any 400 or "no models" from an agent | `skills/mendix-agent-setup.md` |

**Build · Workflow**

| Task | Skill to load |
|---|---|
| Building a workflow with approve, decline or send back, or a workflow that builds but misbehaves: blank task page, task not in the inbox, button does nothing, "assigned to someone else", case failed or stuck — one complete example that ran, and the run-time rules | `skills/learned-workflow-runtime.md` |
| Designing or reviewing a Workflow's SHAPE before or after it is written — where a path may end, boundary event vs event sub-process, parallel-split limits, outcome minimums, targeting from the sentence, multi-user decision methods, which edits break running instances; which constructs a Mendix CLI form writes; and any CE6689/CE1844/CE6682/CE6686 from the check | `skills/workflow-structure-rules.md` |

**Build · Integration**

| Task | Skill to load |
|---|---|
| Building a REST integration (consumed or published) for the first time on a project — the checks that avoid a rebuild after the first live call | `skills/rest-integration-first-time-right.md` |
| Writing the script of a REST call, an import mapping or its error branch: one complete Mendix CLI example that ran (call, mapping, message, test, page), to copy from | `skills/rest-call-example.md` |
| Adding a constant, installing a marketplace module, deploying to a new environment, or needing a Mendix PAT — where an encryption key, API credential, endpoint or access token gets its value, why a free node has only one channel, and why a token missing from the files you grepped is not missing | `skills/learned-constants-and-secrets.md` |
| Wiring a service seam between two Mendix apps — one app's OData or REST consumed by another, replacing a stub by an external entity, joining data that lives in the other app, or choosing keys and auth for an app-to-app service | `skills/mendix-service-seam.md` |
| Several Mendix apps are planned as one system: before the first intake; or a second Mendix app joins the project, or sessions build two or more apps of one system: before the next app's first script, where each app, the contracts and the shared decisions live, and one sign-in for all apps | `skills/multi-app-system.md` |
| One of your own Mendix apps is about to read another's data over REST, or its copy shows old, empty or contradicting data: before the contract, the publisher or the reader is built, and to choose the cross-app tests | `skills/rest-between-mendix-apps.md` |
| Writing the row script for a published REST service with a sign-in, or for the app that reads it: two apps and one contract that ran, to copy | `skills/multi-app-example.md` |
| A change touches a contract, a shared module or reference data that more than one Mendix app uses: before the first app is changed or the order to deploy publisher and consumers is written | `skills/multi-app-release.md` |
| Tracing a numbered failure in rest-between-mendix-apps.md back to what happened | `skills/rest-between-mendix-apps-register.md` |

**Verify — does it work**

| Task | Skill to load |
|---|---|
| Closing a module's LOOK or re-checking pages after a fix round on Mendix CLI: bin/fast-look.sh <Module> (warm app, parallel capture, dom-check, one tile per page) for an independent reviewer in about a minute; --changed for fix rounds only | `skills/fast-look.md` |
| Standing up or extending the Playwright e2e harness; reading a stored row in a test (app-query, psql names); breaking the line to another system on purpose | `skills/e2e-harness-base.md` |
| Writing or fixing a testflow, choosing which flow deserves a unit test, or a testflow is green and nobody has seen it red, or it passes once and fails on the second run | `skills/unit-test.md` |
| Seed data, test data, demo data or fixtures are needed, or pages come up empty — BEFORE a journey run. Explore the data structure, choose rows by use case, scan for reset/delete actions, derive and measure, interview only the residue, never seed from inside the harness | `skills/fixture-seeding.md` |
| Wording an unhappy case from a case class (required, length, duplicate, cancel, wrong state, backend down, concurrency, empty result, security posture), or a case that must prove something did NOT happen inside a time window, or a test that would wait for a deadline, retry or age limit | `skills/unhappy-path-reference.md` |
| A BRD rule the business relies on (never negative, only its own, one open per parent, "set to counted") at Stage 2; at Stage 6 on demand, for an app with a shared balance (stock, money, seats): every write action's second request (a double click that creates it twice, Back or stale tab after posting, reopen after the final state, a peer of the same role, two sessions at once, a page opened and left), result docs/progress/integrity.txt | `skills/data-integrity-pack.md` |
| A journey suite takes minutes, or you are about to run journeys (browser tests) in parallel, side by side, or over several processes, or a sign-in says only "Sign in failed." (HTTP 560, trial cap 6 sessions), or a killed run left the app refusing sign-ins: lanes by declared touches, one session per user, session budget 5, seed snapshot, dev session timeout | `skills/parallel-journeys.md` |
| On demand, before a public demo or a cutover: running the fuzz/crash net (about 50 actions per role) — and reading the result, which is NOT evidence the app works | `skills/monkey-test.md` |
| Building a new report, or a second page over the same results: which verdicts exist (ran, failed, did not run) and how a page must show them; also when an older project still holds docs/report.json | `skills/report-schema.md` |
| On demand: checking whether the whole journey hangs together rather than each piece — finds correctly-built components nothing reaches, which per-element conformance and UI tests both miss | `skills/process-coherence-pass.md` |
| Turning an already-rigorous run into a narrated proof a stakeholder can trust without running anything | `skills/e2e-evidence-report.md` |
| The first module's first screens work and more are about to copy them, an app is finished, or "ready" is near: a fresh agent that did not build the app checks its controls, journeys, access and outages against the spec, never against the builder's tests; own tests green while an outside check fails | `skills/independent-check.md` |
| A build reached RELEASE CANDIDATE, Stage 6 or 7 closed, small-app mode is about to hand over, or someone asks to judge the build or whether it is demo-ready: start a FRESH judge-agent (never the builder); in normal mode the build is not done until its verdict is DEMO-READY | `skills/build-judge.md` |
| Every module with a page: list each field, button, link and dialog the spec names and look it up on the running page by role and exact name, before the module is called done ("Named controls"); also when a finding says a control cannot be filled or found. On demand: buttons, links or actions that do nothing when clicked, or a module with pages no journey opens — does every clickable thing actually do something; run AFTER the happy-path journey is green, never before | `skills/wiring-sweep.md` |
| Closing any module with pages, any build type — empty states, friendly refusals, active nav on first landing, list caps, 1280 and 390, every region the design shows; the floor owed even when planning was skipped | `skills/must-haves.md` |
| End of any build+test cycle, once tests/results.jsonl and reports/test-report.html are there — did the testing itself hold up, not just get filed; one level up from finding-disposition | `skills/test-result-audit.md` |
| Tracking scope delta between the BRD and the built state | `skills/learned-skill-scope-delta.md` |
| Any report from a test/review run is about to be published — no report ends without a disposition for every finding | `skills/finding-disposition.md` |
| Starting Stage 5 from a supplied spec and prototypes, writing a brief for helpers, a gate line reading "nothing owed", or about to write READY / close a fix round — process traps of the HAM build runs: unopened prototypes, a brief that contradicts the spec, own gates narrower than the acceptance, stubs hiding cross-app defects, fix checks that do not reproduce the failure | `skills/learned-ham-runs.md` |
| Audit, understand or regression-test an existing Mendix app nobody is changing yet, or record what it does today before an upgrade, a refactor or a change | `skills/existing-app-assurance.md` |
| Someone asks for a full test, "test everything" or "does everything work", or doubts a report that says end to end: the card to fill before a big run, the order of the checks, the line the report must open with | `skills/full-harness-audit.md` |
| Review one change request, round or branch on an app people already rely on, before it is pushed or merged — a fresh reviewer, the model diff against the base, REVIEW.md with a verdict | `skills/change-review.md` |
| Load, performance or stress testing a page ("will it hold 1000 users", concurrent users, k6, JMeter) — record the real /xas/ calls with Playwright and replay them instead of correlating tokens by hand, and report what the number does NOT prove (requests vs users, empty data, whose limit was hit) | `skills/load-test.md` |
| Somebody asks for a demo film, a video of the app or a walkthrough recording, or a film came back with "nothing happens at the start", "you do not explain the steps" — script, captions, and each claim checked against its frame | `skills/record-demo-video.md` |
| Writing the recording script of a demo film, or it looks jerky, the scroll jumps, nobody sees where it clicks, a zoom makes people dizzy — bin/demo-polish.js | `skills/demo-recording-polish.md` |
| A demo in a room or a call that must not depend on somebody clicking right: a script plays the app while you present, and the presenter can take over; also one-press sign-in buttons for demo users on this machine | `skills/live-demo-autopilot.md` |
| A guide, screenshots, a film or a quick start is about to go to somebody outside the project — it has to work without your folder and give nothing away | `skills/share-demo-package.md` |

**Diagnose — something is broken and it may be the tooling**

| Task | Skill to load |
|---|---|
| An e2e rung reports a UI defect (widget never appeared, click did nothing, screen contradicts the data, fixture count wrong) — check the locator before blaming the app: :visible, click order, poll, derived fixtures | `skills/e2e-locators-that-lie.md` |
| Any refused, denied or blocked command, or a permission prompt on every call — BEFORE rewriting a permission rule and before telling the user a tool is blocked. A rule matches the START of the command line, so an allowlisted tool prefixed with cd matches nothing | `skills/agent-permission-friction.md` |
| A page/grid/list/combobox renders or shows empty ('0 to 0 of 0', blank cells, zero rows, zero options) during UI review or an e2e run — before assuming a single cause (seed, access rule, datasource, binding) | `skills/empty-widget-triage.md` |
| Check and build are green and the running app is wrong, or you are about to call something verified on a green check — which step catches it first | `skills/learned-detection-gaps.md` |
| A rule here costs you a detour ("not supported, do it another way") and its version stamp is older than your CLI or missing: probe it first, then correct the rule in place | `skills/retesting-learned-rules.md` |
| You are about to write "this is a CLI bug" or to change the CLI version, or a probe could damage the model: two copies, one difference | `skills/sandbox-ab-tool-defect-probe.md` |
| gate-check.sh reports a Stage 0 file not found that plainly exists — ANALYSIS_BASE falls back to project root until Stage 1; move the file, do not debug the script | `skills/gate-check-file-locations.md` |
| A Mendix CLI write, check or build returns a code the gotchas and idioms do not explain (CE0548, CE0582, CE5601, CE0148, CE2729, CE7710, CE7801, CE7811, CE7812, CE7813, CE6686, MML2002, MML5009), or a running app misbehaves: handler 404, zombie or orphan sessions, trial shutdown, Basic-auth 401/403 after wrong passwords or in parallel, one app signing another out | `skills/mendixcli-traps.md` |
| Any time an exit code, a tool's output or a subagent's report is about to become a stated finding, and before you believe a clean result (a check or lint with 0 findings, "all tests passed") — verify before you conclude | `skills/tool-output-is-not-ground-truth.md` |
| "The toolkit is slow", "can this be faster on my machine", or a request to update the toolkit and run doctor — measure, one fix, measure again | `skills/speed-setup.md` |
| bin/doctor.sh prints FAIL or WARN and you are about to fix it, wave it away or ask a colleague — is the machine wrong, the check, or does it not matter here | `skills/doctor-triage.md` |
| The Mendix CLI, or a guide, gate or script of this toolkit, turns out to be wrong and its maker should know — log it, prove it, draft it; a person sends | `skills/upstream-feedback.md` |

**Reference — lookup tables, not method**

| Task | Skill to load |
|---|---|
| Arguing with a false-green register row or a §4a/§5 rule in testing-shape.md, or wanting its worked example: the full incident behind each TS-n tag (logout helper, 403 sign-out, clipped chat panel, Docker localhost, the landing-guard code) | `skills/testing-shape-detail.md` |
| A journey step fails oddly (combobox commits a neighbour, CSS.escape, DEMO_SPEED, admin-API curl), or arguing with a JP-n incident in journey-proof.md: the measured traps table and the full field cases behind the suite-setup and green-suite rules | `skills/journey-proof-detail.md` |
| Asked for a Mendix best practice or what Mendix recommends (performance, security), or about to state one from memory, or an MXP or MXS code needs its reason | `skills/mendix-best-practices-index.md` |
| An app made for one customer (client) will be shown to others, at a conference or without their logo or data, or used in a public film or repository — nothing in it may lead back to that customer | `skills/anonymize-client-app-for-demo.md` |
| Stories or epics have to be read from or put on the Mendix Epics board, or kept in step with the build plan | `skills/mendix-epics-api.md` |
| Testing this toolkit itself: does its text carry a first-time reader through a real source — driver, persona, grader, friction log | `skills/field-run.md` |
<!-- ROUTING:END -->

#### Baseline routing

The table above is situational. These rows apply on every session of their stage and role, and every consuming
project needs them where an agent reads them first: `bin/init-project.sh` renders them into the project's
`CLAUDE.local.md` and `bin/sync-project.sh` keeps them current. Copy this table into `CLAUDE.md` only on a project
with no `CLAUDE.local.md` convention.

<!-- Generated from bin/lib/skill-routing.tsv by bin/render-routing.sh.
     Do not hand-edit between the markers: add or change the ROW, then re-render. -->
<!-- ROUTING:BEGIN readme-baseline -->
Each row is a trigger, not a reading list: open a row's file when the first column happens in this session, and only rows whose Stage(s) cell says *every stage* or names the stage the register (PROJECT.md) says you are in. Do not read the table ahead — a build session that only writes pages never opens the microflow rows.

Then filter by Role(s). A helper dispatched with a role stub (ba, architect, mdl, gate, test, review) reads only rows that say *every role* or name its role — its stub lists the same files, and it never opens another role's rows. The main session is **lead**: *every role* and lead rows, plus the rows of any role whose work it does itself instead of dispatching.

| Always relevant for | Reference this | Stage(s) | Role(s) |
|---|---|---|---|
| Any pipeline work at all — every session, every role (lead included), before producing any stage artifact: run the toolkit's bin/runbook-slice.sh <stage>, which prints §1b plus your stage's section of the conversion runbook, the gate-verdict table and §3b ownership; open skills/conversion-runbook.md whole only for a cross-stage question | `bin/runbook-slice.sh` | P,0,1,2,3,4,5,6,7 | every role |
| Putting a question TO the user — any gate, any stage: ask in chat not in a file, each with its context, two options and your recommendation, at most three at a time then end the turn | `skills/interview-protocol.md` | P,0,1,2,3,4,5,6,7 | lead, ba, architect |
| The user gives feedback or asks for a change mid-project — "change X", "it also needs Y" (a field, a column, a button), a remark on a screenshot or the running app, a stakeholder's ask relayed in chat: log a CR row in PROJECT.md ## Change log BEFORE any edit, size it, then edit the highest artifact it alters (BRD, decision, architecture, wireframe), never the MDL first | `skills/change-intake.md` | 2,3,4,5,6,7 | lead, ba |
| Any stage transition — the 2+1 format every CAC uses, and the one-register rule (answers land in PROJECT.md, never in a separate state file). The seven CACs themselves are routed per stage in the situational table | `skills/checkpoints/checkpoint-template.md` | 0,1,2,3,4,6,7 | lead, ba, architect |
| Starting a subagent, sending it a fix round, or reading an agent-stop notice — name the model, fresh not fork, fresh fixer not resume, coalesce notices | `skills/dispatching.md` | P,1,2,3,4,5,6 | lead |
| Taking in a new source — before generating anything from it. Grades what the source can support; nothing else in this toolkit reads a source | `bin/source-sufficiency.sh` | 0,1 | ba |
| Closing Stage 1, or adding files to a source folder — every inventoried file must name the artifact that consumed it (text AND embedded diagrams), or carry a waiver; blocks Stages 1–2 until it does | `bin/source-ledger.sh` | 0,1,2 | ba |
| HTML in the source corpus — convert once before anyone reads it: `bin/html-to-md.sh <project>` writes each page as Markdown under analysis/knowledge-base/text/ (3–10× fewer tokens than the raw export; inline images decoded to files; section list with line numbers as the read's denominator) plus documents-index.md over EVERY file (the denominator; never a ledger artifact). A session that opens a .html itself has skipped this | `bin/html-to-md.sh` | 0,1 | ba |
| Pictures in the source corpus — decks, Word files, PDFs, screenshots: one worklist of unique images with context, one description file each, coverage checked | `bin/images-to-md.sh` | 0,1,2 | ba |
| Writing BRDs, especially several in parallel — "build" before the fan-out, "check" before any BRD is called done | `bin/facts-lock.sh` | 2 | ba |
| Building any module — before the first script. The mdl-agent's single per-module input | `skills/module-brief.md` | 4,5 | ba, build |
| Writing or reviewing any page or snippet — the spacing scale (8/16/24/32/48), section rhythm, and the page-header scaffold every full page starts with; sections at 0px apart and pages with no H1 are the defects it retires | `skills/design-spacing.md` | 5 | review (build: on demand) |
| After every page-building script, and any time the UI looks wrong — the cheap repeatable look during the build: one page, one screenshot, four questions, scored when a wireframe exists. Feeds Gate: UI, never replaces it | `skills/ui-loop.md` | 5 | review (build: on demand) |
| After the FIRST build that follows any design-system port, and before any page is built on it — reads the BUILT stylesheet and reports how many framework knobs point at a design token, how many tokens arrived, how many component classes arrived, each with its denominator. Measured on a real run: 55 tokens ported correctly into the right file, 0 of 35 knobs bound and 0 of 20 classes present, two build phases shipped in the framework's default blue with mx check, mxcli lint, the MDL suite and two e2e journeys all green | `project-bin/check-design-reaches-app.sh` | 3,5 | architect, build, gate, review |
| Is the module done? Reviewing any module before calling it done — the ONE pass, the once-over: build, gate, prove, LOOK (is it logical, does it look right, does it match our design, over every page not just the tested ones), confirm with the denominator stated | `skills/module-review.md` | 5,6 | review, test (build: on demand) |
| Before calling any module tested, or before re-running tests after a change — what testing a module means, which re-runs a change owes (UI-only vs logic lane), and the false-green register of confirmed ways a test reports green over a broken feature | `skills/testing-shape.md` | 5,6 | test, gate, review |
| Stage 5 when writing TEST-PLAN rows (one journey per requirement, each with a named positive control), and Stage 6 for every module: prove the journey end to end as each actor; use whenever an instrument is green and you cannot say what would have made it red. Its result is a line in docs/progress/STAGE6-CLOSE.md (gate-check 6 needs it) | `skills/journey-proof.md` | 5,6 | lead, test, review |
| Stage 5 start, writing TEST-PLAN.md: one row per fault class (wrong input, double submit, wrong role or owner via /xas/, stale tab, two sessions on a rule marked concurrent, browser Back, empty database, bad input to a skip rule, forbidden URL, delete scope), once for the whole app, never per module; a separate pass on the release package is on demand. Every case cites a requirement or a house rule | `skills/unhappy-path-testing.md` | 6 | lead, test, review |
| Stage 5, every time you create an entity or call a module security-ready: entity and grants land in the same apply, and ready means (role-matrix M) plus (access-view M) prove it, not a later security script | `skills/security-is-not-a-later-script.md` | 5 | lead, build, gate, review |
| The first command of every session, and any time someone asks "where are we" or "what next" — one screen: stage, done/overdue, the ONE next action, from the instruments, never from memory | `bin/status.sh` | P,0,1,2,3,4,5,6,7 | every role |
| Stage 5 start and every build row: the Mendix CLI loop (row script, read/apply, merge, save, gates, app start); claiming READY or done: close a module and Stage 6 with docs/progress/STAGE6-CLOSE.md, never a bare READY line (gate-check Stage 6 FAILs on it) | `skills/mendixcli-build-loop.md` | 5,6,7 | lead, build, gate, test, review |
| Stages 5-7 on Mendix CLI, before opening any other skill there: which toolkit file fires when, and the Mendix CLI translation of a skill that names mxcli or MDL | `ROUTING-MENDIXCLI.md` | 5,6,7 | lead, build, gate, test, review |
| Before the first row, before a helper, when a Mendix CLI call or app start fails oddly | `skills/mendixcli-gotchas.md` | 5,6,7 | lead, build, gate, test, review |
| Stage 5 start for every flow that changes shared state, records who acts, uses REST, works offline or shows a calendar or time-based feed; its PROOF rows at Stage 6 close, rules 1, 8 and 9 are gate rows | `skills/mendixcli-app-rules.md` | 5,6 | lead, build, test, review |
| Before writing any Scheme form (11.16 builds: Lisp) for the Mendix CLI server | `skills/mendixcli-idioms.md` | 5,6 | lead, build |
<!-- ROUTING:END -->
