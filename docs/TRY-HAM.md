# Try HAM

A short guide for your first run. The times, sizes and question count here were **measured** on a first-time tester
run (2026-12-22, Linux x64, fresh home folder, a small app). Your own time is not in them: the run's agent answered its
own questions.

## 1. What HAM is

HAM is an enterprise harness for AI coding agents that build Mendix apps with the Mendix CLI. It gives the agent
gates it cannot skip, keeps a record of every step in git, and stores what each build learns as reviewed rules,
like code.

## 2. What you need

- **A machine:** Linux x64 is the proven platform. macOS and Windows (Git Bash) have install scripts but no field
  run yet ([Support matrix](../README.md#support-matrix)).
- **An AI coding agent:** Claude Code is the one HAM is tested with. `mendix agents setup` also registers the CLI's
  MCP server with Codex, Copilot, Gemini and Claude Desktop, but HAM has not been run on those.
- **JDK 25.** Mendix 11.16 and later build and run on Java 25; JDK 21 is not enough. Install it before
  `init-project.sh`: [`ham/INSTALL-CLI.md`](../ham/INSTALL-CLI.md) shows a JDK 25 install for Linux (Ubuntu 24.04 has no
  package for it).
- **Tools:** git, curl, Python 3 and Node.js (for the Playwright journeys).
- **Disk:** about 2.7 GB measured: MxBuild 11.18 1.6 GB (an 816 MB download), the JDK 0.4 GB plus its 0.2 GB archive,
  the CLI 0.2 GB, then the app and its build output. Keep 3 GB free.
- **No Docker on Linux.** The CLI builds and runs the app itself, on its built-in database. On macOS there is no
  MxBuild download: install Studio Pro 11.18, or use the container route (`bin/mendix-container.sh`, which does
  need Docker).
- **A Mendix account** only if you want Marketplace modules: you download those by hand from the Marketplace.

## 3. Install (a few minutes)

These are the README's commands, pinned to Mendix CLI 0.9.0-beta:

```sh
curl -fsSL https://artifacts.rnd.mendix.com/mendix-cli/channels/install.sh | sh -s -- --version 0.9.0-beta
export PATH="$HOME/.local/bin:$PATH"                 # the installer edits your shell profile; this shell needs it now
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

**Time (measured):** on the tester run, a small app (one entity, two pages, three microflows, two roles) took
**11.5 minutes** from opening the README to the app running on `localhost:8080`, and **12 minutes** to its journeys
passing (2 of 2). The agent asked **about 34 questions**, 16 of them at kickoff, and answered them itself; you answer
them, and read the design and the build plan, so add your own time (not measured). A bigger app runs for hours: the
smallest field build, a 2-module approval app, took 4 to 9 hours of agent time.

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
