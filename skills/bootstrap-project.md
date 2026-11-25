# Bootstrap Project — Assemble a New Project's Instructions
**Applies to:** any Mendix CLI project (migration, requirements-driven, greenfield).
**Purpose:** Say what `bin/init-project.sh` already wrote, and assemble the one file it does not write: the project's `CLAUDE.md`, a pointer to the generated routing plus that project's own facts — so a new project starts with the discipline an earlier project had to retrofit, because nothing had generated its routing table against a standard.
**Companion skills:** `agent-roles.md` (what the six agent stubs are for and how to complete them).

---

## When to Use This Skill

- Setting up a new project's instructions for the first time, right after `bin/init-project.sh`
- Auditing an existing project's `CLAUDE.md` after a toolkit `git pull` (with `bin/sync-project.sh`)
- Someone says "review the toolkit and build the CLAUDE.md" — that instruction alone is not enough; this skill is what makes it repeatable instead of improvised

**Ordering rule: init first, this skill second.** `bin/init-project.sh <project-root>` is idempotent: it never overwrites a file that exists, and it merges `.claude/settings.json` and `.mcp.json`. So a re-run is safe and a hand-written `CLAUDE.md` is never touched by it. There is no other init on this fork.

**A `CLAUDE.md` left by the old tool's init** (mxcli command tables, MDL statement rows, a skills index): none of it applies here, and following it is a dead end. `bin/sync-project.sh` only reports it. Replace it with the Step 2 pointer and the Step 1 facts, after the Step 4 sign-off.

---

## What init already wrote — do not write these by hand

List the project root and check each line; a missing one means init did not run or was interrupted: run it again.

| File | Content |
|---|---|
| `intake.md`, `triage.md`, `PROJECT.md`, `docs/progress/RESUME.md` | Stage P-0 scaffolds; `PROJECT.md` is the decision register (stage, toolkit commit, interview, gate and pipeline mode) |
| `CLAUDE.local.md` | the Wiring block (every path an agent needs), the session ritual, the process rules, and the Baseline routing table between `ROUTING:BEGIN` / `ROUTING:END` markers |
| `.claude/agents/` | six stubs: ba, architect, build, gate, test, review, placeholders filled |
| `.claude/settings.json` | deny rules (push, pkill, secrets reads, edits to the toolkit, `--no-verify`) and the background-wait setting, merged |
| `.mcp.json` | the server `mendix`, written by init; merged, skipped when that server is already defined |
| `.mendix-port` | a free local port, only when no server URL or port was given |
| `bin/` | `mendix-serve.sh`, `mendix-gate.sh`, `row.sh`, `app-run.sh`, `mendix-constants.sh`, `mendixcli-pack.sh`, `mcp-call.py`, `run-settings.scm`, `mendix-bin.sh`, `mendix-java.sh`, `mendix-linux`, `mendix-container.sh`, `mendix-postgres-run.sh` |
| `tests/lib.js`, `tests/e2e/`, `scripts/`, `.gitignore` lines | the journey helpers, the e2e engine, the row-script folder |

`--blank <AppName>` also creates an app in `app/` and makes it runnable, only when the project has no `.mpr`. Without it the model is left exactly as it is. Init writes no `CLAUDE.md`.

---

## Core Principle

**Two different sources, don't conflate them.** The Baseline routing table is standardized — where it lands (`CLAUDE.local.md` or `CLAUDE.md`, see Step 2) is fixed by whether `CLAUDE.local.md` exists, never by preference; wherever it lands, don't rephrase it, don't selectively trim it. Everything else in a project's `CLAUDE.md` (source stack, communication preferences, where its inputs live) is **not** derivable from the toolkit at all — it has to come from asking the user or inspecting the actual project, every time, even if a similar project already has one. Never copy another project's `CLAUDE.md` as a shortcut starting point (see Anti-Patterns).

---

## Step 1: Gather Project-Specific Facts — Ask, Don't Assume

None of these live in the toolkit. Ask the user or check the project directly; don't infer from the project name or copy from memory of a different project:

| Fact | Why it matters | How to check |
|---|---|---|
| **Entry mode and source stack** | Decides which situational rows apply (Step 3) | Ask the user; `intake.md`; `source-triage.md` Step 1 if a migration is underway |
| **Communication style preferences** | E.g. "never show raw Lisp in chat, describe the change in plain language, then apply" — project-specific, never assume the default | Ask the user directly |
| **Input location** | Where BRDs, specs or architecture docs from an upstream analysis live | Ask the user |
| **The `.mpr` and the CLI** | Already in the `CLAUDE.local.md` Wiring block: point at it, do not copy it | Read the block. A `Project MPR` row that says "none yet" means no model exists: `--blank`, or the harness creates it. `bin/mendix-bin.sh` prints the resolved CLI and version |

**If this is an audit of an existing project rather than a fresh bootstrap**, also diff its current `CLAUDE.md` against what Step 1 would produce today — stale facts are exactly the drift this step exists to catch (the concrete case: a `CLAUDE.md` that named the wrong binary location, trusted by every session after it).

---

## Step 2: Route the Baseline Table to Where It Belongs — CLAUDE.local.md if It Exists, CLAUDE.md Otherwise

**Check for `CLAUDE.local.md` first.** `bin/init-project.sh` already writes it, carrying the Baseline
routing table rendered from `bin/lib/skill-routing.tsv`, refreshed on every `bin/sync-project.sh`
run. Pasting the same table into `CLAUDE.md` on top of that does not add coverage — it makes every
session load the identical block twice, and the copy in `CLAUDE.md` has no sync to keep it current,
so it starts drifting from the day it's written.

- **`CLAUDE.local.md` exists (the normal case for any project scaffolded with `init-project.sh`):**
  do **not** copy the Baseline table into `CLAUDE.md`. Instead add a short pointer block, 3–5
  lines, and nothing else:

  ```
  ## Toolkit wiring

  Session ritual, Baseline routing, and situational routing live in `CLAUDE.local.md`
  (generated by `bin/init-project.sh`, refreshed by `bin/sync-project.sh`). Read it every
  session. Do not copy its tables here.
  ```

- **`CLAUDE.local.md` does not exist** (a harness with no `CLAUDE.local.md` convention): copy this
  toolkit's `README.md` "Baseline routing" table as-is into `CLAUDE.md`. Do not trim rows because
  "this project probably won't need X" — Baseline means it applies regardless of task, and the
  point of this step is removing that judgment call, not re-making it per project.

---

## Step 3: Select Situational Rows for This Project's Actual Stack

**Same split as Step 2.** If `CLAUDE.local.md` exists, add the rows there, **outside** the
`ROUTING` markers (sync reverts any edit inside them; everything outside is the project's) —
`CLAUDE.md` gets no situational copy, the Step 2 pointer already covers it. If `CLAUDE.local.md`
does not exist, add them to `CLAUDE.md` directly.

From the toolkit's `README.md` "When to use which skill" table, include only the rows the entry mode confirmed in Step 1 needs:

- **Requirements-driven (specs, documents, SME input)** → `document-discovery.md`, `kb-generation.md`, `image-transcription.md`, `brd-generation.md`, `brd-validation.md`
- **Migration** → `source-triage.md`, plus the requirements-driven rows. No Mendix CLI equivalent in this fork for the source extractors (`pipelines/` and the per-stack source skills were cut, `LEAN.md`): fetch them from upstream if the migration needs them
- **Any entry mode that reaches Stage 3–4** → `architecture-blueprint.md`, `design-artifacts.md`, `brd-to-build-plan.md`
- **Stages 5–7** → no rows to add: `CLAUDE.local.md` already names `mendixcli-build-loop.md` and routes the rest through `ROUTING-MENDIXCLI.md`

Before adding a row, `ls` the skill file it names: a row for a cut file is a dead end. Don't include a row "just in case" — an unused situational row is noise.

---

## Step 4: Assemble and Get Sign-off Before Writing

Combine Steps 1–3 into the draft `CLAUDE.md`, then **show it to the user before writing the file** — a wrong fact here means every subsequent session inherits the mistake silently. Call out explicitly:

- Which facts came from Step 1 (so the user can correct any wrong assumption)
- Which situational rows you included and why, so an obviously-wrong stack guess gets caught immediately

Only write the file after confirmation.

**Done when:** every row of the init table exists in the project (N of N; a missing one named); `CLAUDE.md` holds the pointer and 0 copied routing rows; each Step 1 fact is marked asked or read, with its source; every situational row names a file that exists; the user confirmed the draft.

---

## Step 5: Hand Off to `agent-roles.md`

The six stubs under `.claude/agents/` already exist. Run `bin/check-stubs-filled.sh <project-root>` from the toolkit: exit 3 names the slots still unfilled; `agent-roles.md` says how to complete each stub.

---

## Anti-Patterns This Skill Prevents

- **Copying an existing project's `CLAUDE.md` as a starting template.** Carries over that project's stale, project-specific facts (the concrete case: a `CLAUDE.md` that said the binary was in the project root when it was a global install — that exact wrong instruction would silently propagate into any project bootstrapped from a copy of it).
- **Improvising the Baseline table from memory instead of taking the generated one.** Reintroduces the inconsistency-across-projects problem "Baseline routing" was written to eliminate.
- **Copying a skill's own table into `CLAUDE.md`.** A copy goes stale the day the skill changes; point at the skill instead. When `CLAUDE.local.md` exists, `CLAUDE.md` gets a pointer, never a second copy of anything the toolkit already owns.
- **Including every situational skill "just in case."** Produces a `CLAUDE.md` nobody reads closely.
- **Writing the file without a sign-off checkpoint.** A wrong assumption baked into `CLAUDE.md` on day one is expensive precisely because every later session trusts it.
- **Treating this as a one-time-per-project skill.** Run `bin/sync-project.sh` after every toolkit pull, and re-run Step 1–2 when it reports that `CLAUDE.md` or the routing went stale.
