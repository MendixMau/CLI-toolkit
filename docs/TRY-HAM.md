# Try HAM

A short guide for your first run. The times and sizes here are **first estimates**: a fresh-install test is running
now, and this page will change with what it finds.

## 1. What HAM is

HAM is an enterprise harness for AI coding agents that build Mendix apps with the Mendix CLI. It gives the agent
gates it cannot skip, keeps a record of every step in git, and stores what each build learns as reviewed rules,
like code.

## 2. What you need

- **A machine:** Linux x64 is the proven platform. macOS and Windows (Git Bash) have install scripts but no field
  run yet ([Support matrix](../README.md#support-matrix)).
- **An AI coding agent:** Claude Code is the one HAM is tested with. `mendix agents setup` also registers the CLI's
  MCP server with Codex, Copilot, Gemini and Claude Desktop, but HAM has not been run on those.
- **Tools:** git, curl, Python 3, Node.js (for the Playwright journeys) and JDK 25 (Mendix 11.16 and later).
  [`ham/INSTALL-CLI.md`](../ham/INSTALL-CLI.md) shows a JDK 25 install for Linux.
- **Disk:** about 3 GB. The CLI is about 190 MB, MxBuild 11.18 an 820 MB download (about 1.6 GB on disk), plus the
  JDK and a Playwright browser.
- **No Docker on Linux.** The CLI builds and runs the app itself, on its built-in database. On macOS there is no
  MxBuild download: install Studio Pro 11.18, or use the container route (`bin/mendix-container.sh`, which does
  need Docker).
- **A Mendix account** only if you want Marketplace modules: you download those by hand from the Marketplace.

## 3. Install (about 5 minutes)

These are the README's commands, pinned to Mendix CLI 0.9.0-beta:

```sh
curl -fsSL https://artifacts.rnd.mendix.com/mendix-cli/channels/install.sh | sh -s -- --version 0.9.0-beta
git clone https://github.com/MendixMau/ham-toolkit.git ~/Mendix/ham-toolkit
~/Mendix/ham-toolkit/bin/doctor.sh --install         # MxBuild and agent setup: prints its plan, then asks
~/Mendix/ham-toolkit/bin/init-project.sh ~/work/my-app --blank MyApp
cd ~/work/my-app && bin/mendix-serve.sh start && eval "$(bin/mendix-serve.sh env)" && claude
```

`mendix --version` should then read `0.9.0-beta`. On Windows, install the CLI with the PowerShell line in
[`ham/INSTALL-CLI.md`](../ham/INSTALL-CLI.md); `bin/doctor.sh` prints it too. Run `bin/doctor.sh` again whenever
something looks wrong: it says in plain words what is missing.

## 4. Your first app

Paste this into Claude Code in the project folder:

> *Start the toolkit pipeline. I want a team leave-request app: employees request leave, managers approve or
> reject it, and HR sees an overview of who is off and when.*

What to expect:

- **The agent asks questions at the gates, and then waits.** Answering them is the point: you approve the design and
  the build plan before anything is built. If you say "you decide", it records the answer as `ASSUMED`.
- **The stages you will see:** kickoff (P), triage (0), analysis (1), requirements (2), architecture and design (3),
  build plan (4), then the build (5) and test and judge (6). Each one ends on `bin/gate-check.sh`.
- **The dashboard** is `index.html` in your project. Every gate run regenerates it from the real files. Open it in a
  browser.
- **The decisions** land in `PROJECT.md`, each marked `CONFIRMED` (you said so) or `ASSUMED` (you delegated it).

**Time (first estimate):** plan 30 to 60 minutes of your own time to get through the questions up to a signed build
plan. The build and test stages then run on their own for hours: the smallest field build, a 2-module approval app,
took 4 to 9 hours of agent time.

**Unattended:** put `Interview mode: auto` in `PROJECT.md`. The agent then records every decision as `ASSUMED`, and
the run ends at a release candidate for a person to confirm.

## 5. What to look at

All of these are files in your project's git repository:

| What | Where |
|---|---|
| Wireframes and design system | `design/wireframes/`, `design/design-system.html` |
| Build plan | `architecture/build-plan.md` |
| Every gate run, with result and time | `docs/progress/GATE-LOG.tsv` |
| Test plan and results | `docs/progress/TEST-PLAN.md`, `tests/results.jsonl` |
| Visual review (LOOK): each page against its wireframe | `design/ui-reviews/` |
| The build judge: an independent verdict, with screenshots and video | `docs/judge/REPORT.html` |

The judge prints `DEMO-READY` or `NOT DEMO-READY`. A `NOT DEMO-READY` with clear findings is the harness working.

## 6. Known limits

- **The Mendix CLI is a beta.** The kit pins 0.9.0-beta. Behaviour can change between releases.
- **The trial licence allows 6 sessions** on a local app. The journey runner keeps under that cap (one session per
  user, a budget of 5) so journeys can run in parallel ([`skills/parallel-journeys.md`](../skills/parallel-journeys.md)).
  If a sign-in fails with only "Sign in failed.", that cap is the likely cause.
- **Marketplace modules are added by hand.**
- **An unattended run ends at a release candidate**, not a release.

The full list: [Known limits](../README.md#known-limits).

## 7. Give feedback

Open a [GitHub issue](https://github.com/MendixMau/ham-toolkit/issues) with:

- your OS and architecture;
- your CLI version (`mendix --version`);
- the gate output (`bin/gate-check.sh <project>`), and what you ran before it.

We especially want to hear:

- **where you got stuck**: an install step, a question you could not answer, a stage that stalled;
- **what the gates caught**, and what they missed that you found yourself.

Please name no client, partner or person in an issue.
