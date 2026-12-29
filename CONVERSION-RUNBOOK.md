# Conversion Runbook — Start Here

This is the thin front door. The executable detail lives in **`skills/conversion-runbook.md`** — the stage matrix, the interview protocol every gate runs, and the done-checklist. This file only tells you how to start and what to expect.

**STOP before the first model script.** Requirements-driven does not mean "straight to Stage 5": Stages 0–4 (triage, BRDs, architecture, wireframes and design system, build plan) run first in every mode but small-app mode (`Build type: poc`). Run `bin/gate-check.sh <project-root> build-ready` until it passes. The project's `bin/row.sh` refuses `apply` and `body` for the first script until then, and names what is missing. The MCP route is covered when the script comes from `bin/row.sh body <row>`; a raw `mcp__mendix__apply` that skips it is not. *Failure: a four-app build read only this page, wrote no BRD, design or plan, and its first commit held the project setup and the first build code.*

**First time?** Read [`docs/TRY-HAM.md`](docs/TRY-HAM.md): what you need, the install, a first prompt, what to look at.

---

## How to start

```bash
git clone https://github.com/MendixMau/ham-toolkit.git ~/Mendix/ham-toolkit
~/Mendix/ham-toolkit/bin/doctor.sh --install     # Mendix CLI, JDK 25, MxBuild: prints its plan, then asks
git init -q <project-root>                       # first, so that init can add the checks at commit and push
~/Mendix/ham-toolkit/bin/init-project.sh <project-root> --blank <AppName>
```

`<project-root>` is your project's own folder (usually its git repo) — scaffolding, analysis output, architecture, and the `.mpr` all live **inside** it. Never create a sibling `analysis/<project>/` next to the project.

Then open your agent (Claude Code or equivalent) in `<project-root>` and say what you're starting from. The agent picks the **entry mode** (`skills/conversion-runbook.md` → "Entry Modes"):

| Starting from | Mode | Stages |
|---|---|---|
| Legacy source code | Migration | P, 0–7 |
| Requirements/specs only, no code | Requirements-driven | P, 1–6 |
| Just an idea — a real app | Requirements-driven, the conversation as the source | P, 0–6 |
| A new app from a spec or an idea, without stage sign-offs; or a demo | Small-app mode: `Build type: poc` (`skills/poc-build.md`; which mode when: `skills/conversion-runbook.md` → "Which build mode") | its own steps 0–9 |
| A live Mendix app you are changing | Change an existing app: the stages run over the change (`skills/existing-app-change.md`) | P, 0–6 |

## Running unattended — the kick-off brief

**The single source of the text an unattended run (`Interview mode: auto`) is started with.** A
project brief quotes it, verbatim, instead of writing its own; add the project's own goal and
sources under it, never a different definition of done.

```text
Follow the toolkit's process: skills/conversion-runbook.md, from Stage P, stage by stage.
1. Run bin/init-project.sh <project-root> first, before writing PROJECT.md or touching the model.
2. Ask the entry mode and build type at kickoff (intake Q16 first, then Q1); after the user answers,
   record them with bin/kickoff.sh <p> --mode <m> --build-type <b> --interview <i> --by <name>; never
   switch them later without a recorded decision (conversion-runbook.md → Entry Modes, "Mode changes
   are decisions").
3. Full build: Stage 5 only after stages 1-4 pass their gates and bin/gate-check.sh <p> build-ready
   passes. Build type: poc: follow skills/poc-build.md instead (no build-ready; Stage 5 is MANUAL).
4. Close every stage on a clean gate (bin/gate-check.sh <p> <stage>) and commit its output.
5. Stop at a gate that does not pass; report it, do not route around it.
"Done" is the declared mode's steps done and their gates clean — not only journeys passing.
```

*Failure it prevents (two field runs, 2026-11):* the project instructions said "follow the
runbook", but the brief the agent read first defined done as journeys passing under a time
budget and never mentioned stages. The agent built about 78 pages with no plan. Five earlier field
builds, whose briefs said in effect what the lines above say, followed the stages.

## Where you run this — detected, not asked

You do not pick an environment; `bin/doctor.sh` detects it from where the session started, and
the agent records it once in `PROJECT.md` (`Environment: cloud | devcontainer | local |
local-linux`). Every stage runs **headless**: the Mendix CLI creates, checks, builds and runs the
app, and Playwright tests it. Studio Pro is never on the critical path.

| Where the chat started | What that means for you |
|---|---|
| **Linux x64**, a terminal or a cloud session | The proven lane. `init-project.sh` downloads MxBuild. A cloud container is ephemeral, so the agent commits and pushes at every gate; its network policy must allow `artifacts.rnd.mendix.com`, `cdn.mendix.com` and `download.oracle.com` (the JDK). |
| **macOS or Windows (Git Bash)** | Scripts exist, no field run yet: `README.md` → *Support matrix*. macOS has no MxBuild download: a new app (11.18) needs Studio Pro 11.18. `bin/mendix-container.sh` is for an 11.16 app only, and not proven on a Mac. |

**Agents:** never conclude "this cannot be built here" from the absence of Studio Pro — run
`bin/doctor.sh` and let the detected lane decide (real misfire, 2026-09-03: a cloud session
announced Stages 5–7 impossible in its container before probing).

## What to expect

- The pipeline **interviews you** at every gate: the agent proposes 2–4 options with evidence from your actual source, states its assumptions, and asks you to correct it — it never asks what it can derive itself.
- If you don't know an answer, the run doesn't stall: the recommendation is applied and recorded as `ASSUMED` in `PROJECT.md` with the risk if wrong. Hard gates (`✋`) are the exception — those need an explicit `CONFIRMED` answer (under `Interview mode: auto`: `skills/interview-protocol.md` §"What `auto` obliges you to do").
- Every stage ends with `bin/gate-check.sh <project-dir> <stage>` — a mechanical check that required artifacts exist, which also regenerates your project dashboard (`index.html`).
- Verdicts: `PASS`, `PENDING` (not there yet — **not started is not failed**), `FAIL` (something *is* there and it is wrong), `WAIVED`, `MANUAL`.
- **Already underway when you wired this in?** Say so once — `bin/gate-check.sh <project-dir> --adopt <stage> --reason "..."` — and every earlier stage reports `WAIVED` instead of red. `--waive <stage>` does one stage. See the runbook's "What a gate verdict means" in §2.
- Every decision ends up in exactly one place: **`PROJECT.md`**, your project's decision register.

## The stages at a glance

```
P  Kickoff        → intake + workspace scaffold
0  Triage ✋       → extractor reuse-vs-build decision, scope ordering
1  Analysis       → code extractors + document extraction + SME interview
2  Requirements   → validated BRDs
3  Architecture ✋ → module boundaries, buy-vs-build, security, NFRs, branding
4  Build Plan ✋   → numbered, dependency-ordered script plan
5  Build          → working modules, gated (CE-error-free ≠ done)
6  Test           → Playwright journeys + data integrity (DB) checks + the build judge
7  Cutover ✋      → legacy data decision, rollback plan (migrations only)
```

Full detail, gates, owners and artifacts: `skills/conversion-runbook.md`.
