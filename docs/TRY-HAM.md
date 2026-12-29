# Try Mendix Agent Harness

A short guide for your first run. It is for every Mendix builder: you need no earlier knowledge of the harness and no access to anything
private. Current release: [v2026.12.30](releases/v2026.12.30.md).

The times, sizes and question count here were **measured** on a first-time tester
run (2026-12-22, Linux x64, fresh home folder, a small app). Your own time is not in them: the run's agent answered its
own questions.

Words such as gate, row, BRD and LOOK are explained in [Words used here](#7-words-used-here).

## 1. What it is

Mendix Agent Harness is the harness layer for AI coding agents that build Mendix apps. The Mendix CLI is the
engine: it writes, checks, builds and runs the app. The harness sits on top of it. It gives the agent
gates it cannot skip, keeps a record of every step in git, and stores what each build learns as reviewed rules,
like code.

What it does not promise: a better result on a small app. In a control test on one, the plain CLI and the harness tied.

## 2. What you need

- **A machine:** Linux x64 is the only platform on which apps were built. macOS and Windows (Git Bash) have install scripts and an
  automatic smoke run, but nobody has built an app there yet ([Support matrix](../README.md#support-matrix)).
- **On macOS, Studio Pro 11.18.** Install it first, and after the CLI install (section 3) run `mendix toolchain find`: Mendix has no MxBuild (the build tool) download for macOS. Without
  Studio Pro you can plan there (Stages P to 4), but not build.
- **An AI coding agent:** Claude Code is the one the harness is tested with. Your project also gets `AGENTS.md`
  and the Mendix server in the config of other tools (Codex, Copilot, Cursor, Gemini CLI, OpenCode and more), but no model has run the
  harness in those yet ([what was checked](harness-field-run-2026-12.md)).
- **JDK 25.** Mendix 11.16 and later build and run on Java 25; JDK 21 is not enough. On Linux,
  `~/Mendix/ham-toolkit/bin/doctor.sh --install` offers it (Oracle's build, checked against its sha256, into `~/.local/share/jdk25`; Ubuntu
  24.04 has no package for it); on macOS and Windows it prints the installer to use. `init-project.sh` checks for it
  first and creates nothing without it. [`ham/INSTALL-CLI.md`](../ham/INSTALL-CLI.md) has the steps by hand.
- **Tools:** git, curl, jq (from Stage 2 on the gates cannot check without it; `doctor.sh` looks for it and prints the install line), Python 3 and Node.js (for the Playwright journeys).
- **Disk:** about 2.7 GB measured: MxBuild 11.18 1.6 GB (an 816 MB download), the JDK 0.4 GB plus its 0.2 GB archive,
  the CLI 0.2 GB, then the app and its build output. Keep 3 GB free.
- **No Docker and no Studio Pro on Linux.** The CLI builds and runs the app itself, on its built-in database.
- **A Mendix account** only if you want Marketplace modules: you download those by hand from the Marketplace.

## 3. Install (a few minutes)

These are the README's commands, pinned to Mendix CLI 0.9.0-beta:

```sh
curl -fsSL https://artifacts.rnd.mendix.com/mendix-cli/channels/install.sh | sh -s -- --version 0.9.0-beta
export PATH="$HOME/.local/bin:$PATH"                 # the installer edits your shell profile; this shell needs it now
git clone https://github.com/MendixMau/ham-toolkit.git ~/Mendix/ham-toolkit
~/Mendix/ham-toolkit/bin/doctor.sh --install         # JDK 25, MxBuild and agent setup: prints its plan, then asks
git init -q ~/work/my-app                            # init makes no git repository; the records and commit checks need one
~/Mendix/ham-toolkit/bin/init-project.sh ~/work/my-app --blank MyApp
~/Mendix/ham-toolkit/bin/doctor.sh ~/work/my-app     # checks the machine and the new project
cd ~/work/my-app
claude                                               # approve the project's mendix MCP server when it asks
```

On Windows, install the CLI with this line in PowerShell instead of the `curl` line. Then open a new Git Bash window for the rest:

```powershell
& ([scriptblock]::Create((irm https://artifacts.rnd.mendix.com/mendix-cli/channels/install.ps1))) -Version 0.9.0-beta
```

On Linux, `init-project.sh` downloads MxBuild itself when `doctor.sh` did not (~820 MB, once per machine; `--no-toolchain`
skips it).

`mendix --version` should then read `0.9.0-beta`, and `doctor.sh` should say `Ready`. Run
`~/Mendix/ham-toolkit/bin/doctor.sh ~/work/my-app` again whenever something looks wrong: it says in plain words what is missing.
In a new project `gate-check.sh` reads PENDING at Stage P ("NOT STARTED") until the kickoff questions are answered. Nothing is broken then. It
reads FAIL when work begins without them.
The project's own `bin/` holds only the Stage 5-7 scripts (`mendix-serve.sh`, `mendix-gate.sh`, ...); `doctor.sh` and
`gate-check.sh` stay in the toolkit folder.

## 4. Your first app

Paste this into Claude Code in the project folder:

> *Start the toolkit pipeline. I want a team leave-request app: employees request leave, managers approve or
> reject it, and HR sees an overview of who is off and when.*

What to expect:

- **First it asks which build mode.** For a new app like this one it recommends small-app mode: one approval, on a clickable prototype
  and a one-page plan, then the build and one independent judge ([`skills/poc-build.md`](../skills/poc-build.md)). Normal mode has all the
  stages below, with your sign-off. No answer means normal mode.
- **The agent asks questions at the gates, and then waits.** At most three at a time, each with what it is about and what an answer changes. Answering them is the point: you approve the design and
  the build plan before anything is built. If you say "you decide", it records the answer as `ASSUMED`.
- **The stages you will see in normal mode:** kickoff (P), triage (0), analysis (1), requirements (2), architecture and design (3),
  build plan (4), then the build (5) and test and judge (6). Each one ends on `~/Mendix/ham-toolkit/bin/gate-check.sh <project> <stage>`.
- **The dashboard** is `index.html` in your project. `~/Mendix/ham-toolkit/bin/gate-check.sh <project>` without a
  stage number regenerates it from the real files (a run for one stage does not). Open it in a browser, and commit it: it links to the pages your project keeps in git
  and holds no path of your machine.
- **The decisions** land in `PROJECT.md`, each marked `CONFIRMED` (you said so) or `ASSUMED` (you delegated it).

**Time (measured on 22 December, with an earlier version, in normal mode):** on the tester run, a small app (one entity, two pages, three microflows, two roles) took
**11.5 minutes** from opening the README to the app running on `localhost:8080`, and **12 minutes** to its journeys
passing (2 of 2). That run did not close Stage 5, did not run the Stage 6 judge, started no reviewers and skipped
some checkpoints, so a complete run takes longer. The agent asked **about 34 questions**, 16 of them at kickoff, and answered them itself; you answer
them, and read the design and the build plan, so add your own time (not measured). A bigger app runs for hours: the
smallest field build, a 2-module approval app, took 4 to 9 hours of agent time.

**Unattended:** put `Interview mode: auto` in `PROJECT.md`. The agent then records every decision as `ASSUMED`, and
the run ends at a release candidate for a person to confirm.

**Start the app yourself.** In your project folder on Linux:

```sh
JAVA_HOME=~/.local/share/jdk25 mendix app run app/MyApp.mpr     # wait for "Application ready", then open http://localhost:8080
```

Ctrl-C stops it. That folder is where `doctor.sh --install` puts the JDK. If your JDK 25 is somewhere else, name its folder instead, or leave
`JAVA_HOME` out when `java -version` already says 25. `doctor.sh` prints the `export JAVA_HOME=` line for the JDK it installed. The agent may use port 8080 too: if it has the app running, just open the address.
A blank app shows only a sign-in page and has no demo users yet.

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

## 7. Words used here

- **Stage:** one of the nine steps from kickoff (P) to release (7).
- **Gate:** a script that checks whether a stage is finished. It prints `PASS`, `PENDING`, `FAIL`, `WAIVED` or `MANUAL`.
- **BRD:** business requirements document, one file with the use cases, data and rules of a part of the app.
- **Fit-gap:** a list that says, per need, whether Mendix has it, a Marketplace module covers it, or it must be built.
- **Wireframe:** a simple drawing of a page, made and approved before the page is built.
- **Row:** one line of the build plan, a small piece of work that is built and checked by itself.
- **Journey:** an automatic test that clicks through the running app as a user would.
- **LOOK:** the visual review, in which an agent that did not build the page compares it with its wireframe.
- **Judge:** a fresh agent that scores the finished app and says whether it is ready to demo.
- **MxBuild:** the Mendix build tool, which turns the model into an app that runs.

## 8. Give feedback

Open a [GitHub issue](https://github.com/MendixMau/ham-toolkit/issues) with:

- your OS and architecture;
- your CLI version (`mendix --version`);
- the gate output (`~/Mendix/ham-toolkit/bin/gate-check.sh <project>`), and what you ran before it.

We especially want to hear:

- **where you got stuck**: an install step, a question you could not answer, a stage that stalled;
- **what the gates caught**, and what they missed that you found yourself.

Please name no client, partner or person in an issue.
