# Agent Roles: Discover / Design / Build / Gate / Test / Review Split for Mendix CLI Projects
**Applies to:** Mendix CLI 11.16.
**Requires:** bash and Python 3 — this skill runs toolkit shell scripts. Run `bin/doctor.sh` once on a new machine; it names anything missing and how to get it. Windows: use Git Bash, and see the Prerequisites section of `conversion-runbook.md`.
**Purpose:** How to generate a project's `.claude/agents/*.md` subagent definitions so discovery, architecture, Lisp drafting through MCP, post-apply verification, and UI testing are separate agents with separate tool rights — instead of one agent doing everything, including unreviewed writes to the model or unowned interview gates.
**Upstream:** `bootstrap-project.md` — run that first if the project's `CLAUDE.md` doesn't exist yet or hasn't been checked against Baseline routing; this skill's Step 1 ("read the target project first") depends on that being reliable.
**Companion skills:** `conversion-runbook.md` (the stage/gate discipline `ba-agent` and `architect-agent` exist to run), `iterative-build-loop.md` (the gate/build/test discipline the build-phase trio makes executable), `query-the-model.md` (the lookup-before-ask rule every agent below follows), `mendixcli-idioms.md`, `mendixcli-gotchas.md`, `test-app.md`, `ui-preflight-pages.md` (mandatory design cross-reference before building any page or snippet)
**Source:** The build-phase trio (build/gate/test) generalized from three project-specific agents built for a live Mendix project (a Java/Angular analysis project). `ba-agent` and `architect-agent` were added because Stages 0–4 had no owner, which was the mechanical reason interview gates never happened. `review-agent` was added because `module-review.md` stage 4 had no owner either, which was the mechanical reason the LOOK never happened.

---

## When to Use This Skill

- You're starting a new Mendix CLI based project and want repeatable dev-loop discipline from day one, not something you back into after a mutation mistake.
- You're asked to "set up agents for this project" or "create dev-process agents" on a fresh repo.
- An existing project's agents feel ad hoc or over-permissioned (e.g. one agent can both write model changes and save them).

**This is a generation guide, not a copy-paste template.** The example bodies (in `agents/README.md`) are illustrative shapes — read the target project's own CLAUDE.md and skills first, then write agent files that match *that* project's actual commands, paths, and tooling. A gate-agent pointed at the wrong `.mpr` filename or a stale compile-gate command silently verifies nothing.

**Discharging the `dispatch` obligation:** the build-agent logs every dispatch per Workflow step 8a. The log line, path and format are in `agents/README.md` step 8a; one line per dispatch, no denominator owed.

**Mechanical scaffolding exists:** `bin/init-project.sh` writes stub versions of all **seven** agents (from the toolkit's `agents/` folder) into the project's `.claude/agents/`: the Stage-P pair (ba/architect) and the Stage-5 set (build/gate/test/**review**/check). The stubs are safe by construction: each refuses to run while `{{PLACEHOLDER}}`s remain, so "downloaded but never configured" fails loudly instead of verifying nothing. Your job after scaffolding is Steps 1–4 below: fill every placeholder from the *actual* project, including the **Domain context** block.

> **The count is load-bearing. It is seven (six roles plus `check-agent`).** Failure when this file said "five": sessions left
> `review-agent` an inert stub, and a module review ran journeys, DB assertions and the monkey pass
> but never looked at a single page (2026-08-20, `process/baseline-incident-history.md` §AR1).

---

**When to dispatch, in what batch, on which tier:** `conversion-runbook.md` §1c is the single source. **How to dispatch** — the four harness defaults to override on every call — is `dispatching.md`. This file is the setup.

The `model:` line of every completed agent is pinned to the shipped stub at `agents/<name>-agent.md` (never inherited) — see `conversion-runbook.md` §1c for the tiers.

## Dispatching

Moved to `dispatching.md` (2026-10-13).

## Why split into six roles

A single do-everything agent has no natural place to stop before mutating the real `.mpr`, and no natural place to stop before making a decision that's the user's to make. Splitting by role makes both boundaries structural instead of a hope:

| Role | Job | Applies or saves to the model? | Can write files? |
|------|-----|---------------------|-------------------|
| **ba-agent** | Owns discovery and the interview gates (`conversion-runbook.md` Stages P, 0–2, 7): runs the proposal-and-question loop, maintains `PROJECT.md`, chases `openQuestions` to closure, conducts the SME interview (Path C), turns answers into BRD enrichment | No | Yes — `PROJECT.md`, `intake.md`, `assessment.md`, `triage.md`, KB/BRD files, stage HTML surfaces, via `Bash` (no `Write`/`Edit` tool) |
| **architect-agent** | Owns Stages 3–4: modularize → blueprint → fit-gap → build plan. Hard rule: never touches the model through MCP. | No, never | Yes — `architecture/`, `design/`, `.mx-brd.json`, via `Bash` |
| **build-agent** | Draft one build-plan row as `scripts/<row>.scm`, dry run it with MCP `read`, then `apply` on its own branch. Never merges, never `(save!)` | `apply` on its own branch only; never `(save!)` | Yes, but only script files under `scripts/`, via `Bash` |
| **gate-agent** | Run the project's gates (`bin/mendix-gate.sh check`, diagnostics, review views) *after* the lead has merged and saved a row | No | No — read-only/verification-only |
| **test-agent** | Walk UI test scenarios against the running app, cross-check against the database | No | No — read-only/verification-only |
| **check-agent** | Mechanical tier (`model: haiku`, `conversion-runbook.md` §1c): runs the one command it is given — a gate stage, a named fixture, a count, a leak scan — returns the lines verbatim plus the exit code, escalates anything needing judgment. Nothing to complete: no project slots | No | No — read-only |
| **review-agent** | Owns `module-review.md` — the one pass that closes a module. Stage 3's model-side instruments (`bin/review-module.sh`: conformance + graph sweep) **and stage 4, the LOOK**: every page in the module assessed against wireframe, design system and plain design judgement. Diagnostic only — never fixes what it finds | No — never | Yes, but only its own report under `design/ui-reviews/`, via `Bash` |

**Who records a change, who flushes it.** A mid-build change or decision is *marked* by the lead: the `PROJECT.md` `## Change log` row, the decision row, any `[sync:]` marker. `build-agent` and `gate-agent` report it and never write `PROJECT.md`. `ba-agent` flushes BRDs and module briefs, and `architect-agent` flushes wireframes and `architecture/`. The single source is the Owners section in `change-intake.md`.

**The one rule that matters more than any other: only the lead (the session talking to the user) merges a row branch and runs `(save!)`.** The build-agent applies on its own branch only. Subagents get `tools: Read, Grep, Glob, Bash`, never `Write`/`Edit`; the shipped `agents/build-agent.md` adds `Write` and the two MCP tools `mcp__mendix__read` and `mcp__mendix__apply`, and nothing else does. Agents that need to produce files (`ba-agent`, `architect-agent`, `build-agent`) do so via `Bash` (shell redirection/heredoc), not the `Write` tool — that keeps "can this agent silently overwrite something outside its lane" a visible, auditable choice in its tool list rather than an assumption.

**A second rule specific to `ba-agent` and `architect-agent`: they never skip the interview protocol to save time.** A gate that "completes" because the agent picked a reasonable default without surfacing it is exactly the failure `conversion-runbook.md` §1 exists to prevent — unknowns get `ASSUMED` and recorded, they don't get silently decided.

**Neither can ask the user itself** — see `interview-protocol.md` §3 → "Asking from a subagent".

This mirrors `iterative-build-loop.md`'s gate discipline (0 errors + happy path + full field coverage, verified *after* every row) and keeps the human-in-the-loop confirmation on merge and save that the lead already provides — subagents draft, decide-with-the-user, and verify; they don't get to skip those checkpoints.

---

## How to generate these for a new project

1. **Read the target project first**: its `CLAUDE.md`, `ROUTING-MENDIXCLI.md`, and whatever it uses for build verification (`bin/mendix-gate.sh check`, `(diagnostics-of 'M 'error)`), UI testing (Playwright integration, demo users), and business-rule source (BRDs, a requirements doc, or none yet). Don't guess any of this — if the project has no test setup yet, say so instead of inventing one.
1b. **Fill the Domain context block** (ba/architect/build agents) from the Stage-P intake: customer industry, the app's one-sentence purpose, a 5–10 term glossary (source-system name = meaning), the SME, and pointers to where the truth lives (KB/BRD/`PROJECT.md` paths). Keep it *short and pointer-shaped*: the agent should know the customer's **language** and **where the truth lives** — never memorize the truth itself. Use cases, business rules, and open questions stay in `PROJECT.md`/KB/BRDs and are read fresh each run; baking them into the agent file means it silently goes stale as understanding evolves.
2. **Scaffold all seven stubs** (`bin/init-project.sh`), then **complete the ones whose stage is live**: `ba-agent.md`/`architect-agent.md` at Stage P–4 (discovery/architecture underway), `build-agent.md`/`gate-agent.md`/`test-agent.md`/`review-agent.md` at Stage 5 (`check-agent.md` has no slots: it is ready as installed) (Build) kickoff — adapting the shapes below and substituting every project-specific detail (mpr filename, exact gate commands, skill file names, BRD/spec location, demo user, known gotchas, `PROJECT.md` path) for the real ones you just read. Uncompleted stubs stay inert by design.
   **Paths are centralized in the `## Wiring` block of `CLAUDE.local.md`** — not per-agent. Agents read that block at task start and resolve every path (MPR, briefs, wireframes, design system, gallery, architecture, build plan) from it. At Stage 5 kickoff your job is to confirm the Wiring block is correct and every path in it resolves (the `build-ready` gate checks this), not to fill six placeholders in each agent. This removes the drift risk of six agents each carrying their own path copies.
3. **Preserve the tool scoping exactly**: `tools: Read, Grep, Glob, Bash` on all of them, and an explicit line in each stating it never merges or saves the model; only the build-agent applies, and only on its own branch. `ba-agent` and `architect-agent` additionally never skip the interview protocol (`conversion-runbook.md` §1) to reach a decision faster.

   **One deliberate exception:** `test-agent` also carries `Write, Edit`, because it authors test
   specs rather than only walking a scenario list someone else wrote. Its boundary is therefore
   stated by *directory*, not by tool: it may write under the project's test directory and the
   journey directory and nowhere else, and the never-apply/never-save rule binds it exactly
   as it binds the others. Nothing fills `{{TEST_DIR}}` for you: set it to the directory the
   project's specs actually live in (`tests/e2e/` where `install-tests.sh` installed the engine;
   check, don't assume). Journeys go to `journeys/` at the project root, never under
   `{{TEST_DIR}}` and never relocated (`fixture-manifest.sh` reads only `journeys/`): a
   test-agent that wrote them to `tests/e2e/journeys/` left the Stage-6 journey row owed until
   the project symlinked `journeys/` (#359).
   Do not widen any other agent's tools by analogy — this one is scoped by what it produces.
4. **Report back** which files you wrote, and flag any assumption you had to make because the project didn't document something (e.g. "assumed the demo user is X — couldn't find one specified, confirm").

---

## Getting improvements back OUT of a project

Distribution only ever flowed downhill. `sync-project.sh` refreshes a **pure stub**, but the
moment an agent is completed it is never touched again — and there was no way to see what it had
learned. In practice a rewritten agent, a working lint rule and two new instruments all sat in
one project for a week, invisible to the toolkit, because nothing surfaced the divergence.

```bash
bin/sync-project.sh <project-root> --diff-completed
```

Report-only, in both directions, for every completed agent:

- **template-only lines** — the project is missing a template improvement it never received.
- **project-only lines** — a candidate for promotion upstream.

Expect placeholder-substitution noise on project-fact lines (glossary, paths, commands). What
matters is **protocol that exists on one side only**.

**Promoting is a split, not a copy.** A completed agent is a mixture of transferable protocol and
project fact. Move only the protocol into the template, and leave a `{{PLACEHOLDER}}` where the
fact was — the same discipline as the Domain context block in step 1b. If you find yourself
pasting a module name, an mpr filename or a demo user into `agents/`, you are promoting the wrong
half.

Run this before a toolkit review, and after any session that meaningfully changed how an agent
works.

---

## Template shapes (adapt, don't copy verbatim)

The illustrative body for each of the six roles — frontmatter, ground rules, workflow, report-back —
is in **`agents/README.md`**; read it when completing a stub (step 2 above). The shipped stubs
`agents/<name>-agent.md` are the live templates and win where the two disagree. The rules every
completed agent must keep regardless of shape are in this file: the tool scoping (step 3), the one
rule on `.mpr` mutation, and the anti-patterns below. ba-agent works in two modes — **extraction**
(Stages P–2: produce BRDs via the interview protocol) and **translation** (Stage 4: turn BRDs into
module briefs, just-in-time, module N after N−1 gates); having BRDs does not mean its job is done.

---

## Anti-patterns to avoid

- **Don't give any of these agents `Write`/`Edit` beyond the shipped stubs.** File writes happen via `Bash` so the mutation boundary stays visible in the tool list, not buried in a general-purpose write permission.
- **Don't let gate-agent or test-agent call MCP `apply`, ever.** They exist to check work the lead already merged and saved.
- **Don't let ba-agent or architect-agent skip the interview protocol to move faster.** A boundary or role model decided without the proposal-and-question loop in `conversion-runbook.md` §1 is exactly the failure this split exists to prevent — it just moves the unowned-decision problem into a subagent instead of fixing it.
- **Don't copy the template shapes (`agents/README.md`) verbatim into a new project.** A gate-agent checking the wrong `.mpr` filename, a test-agent logging in as a demo user that doesn't exist, or a ba-agent pointed at the wrong `PROJECT.md` path will report false confidence instead of failing loudly.
- **Scaffold all seven on day one; don't *complete* an agent before its stage starts.** The stubs are inert (refuse-to-run while placeholders remain), so having all seven in `.claude/agents/` from kickoff is safe and avoids the "where's my build-agent?" confusion. The discipline moves to completion time: fill ba/architect at Stage P, build/gate/test/review at Stage 5 kickoff — completing a gate-agent before any build exists means filling its commands from guesses, which is exactly the false-confidence failure the placeholders exist to prevent. (A build adopted at Stage 5 may simply never complete ba/architect — that's fine, they stay inert.)
