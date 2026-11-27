# Dispatching — override four harness defaults on every call
**Applies to:** any Mendix CLI project where the lead (main session) starts subagents.
**Purpose:** *How* to word a dispatch. *When* to dispatch and on which tier is
`conversion-runbook.md` §1c; setting agents up is `agent-roles.md`.

**Trigger:** you are about to start a subagent, send one a fix round, or are reading an
agent-stop notice.

**Harness note.** Forks, resumes, task notices and per-call model naming are Claude Code concepts.
On other harnesses (Copilot, Cursor, Windsurf) the equivalent of every override below is **a fresh
session per task**, opened with a written brief, on the model you chose for it.

Every default below is what the harness does when the call says nothing; each cost tokens in a run that overrode none
(#288: 15 of 21 top-tier agents by inheritance, resumes 3.1M each; `dispatching-detail.md`).

1. **Name the model on every call.** A stub carries `model:` in its frontmatter
   (`sync-project.sh --pin-models` repairs drift in a completed one); an ad-hoc call carries
   nothing and silently runs at the lead's price. Pick the tier from §1c's tier table and write
   it on the call. Read-only planning, judging, root-cause reading and drafting a PR or report
   are **mid**: their output is checked by the lead or a gate. Transcriptions and model view dumps
   followed by a check are **cheap**. Only §1c's strong rows get the most capable model.
2. **Scans start fresh, with a written brief — never as a fork.** A fork carries everything the
   lead has read; a scan needs a question, the paths to read and the file to write. The brief
   says: the question, the files or globs, the output file and its shape, the model, and "you are
   a dispatched helper: skip the session-start ritual". If you cannot write the brief without
   the conversation, a fact the scan needs lives only in chat — write it into `PROJECT.md`
   first, then dispatch.
3. **A fix round goes to a fresh, narrow fixer — not the resumed implementer.** Its brief is the
   review file (each finding with file and line), the commit range (`git diff <base>..<head>`),
   the module brief, and the gate to re-run. *What is lost:* the implementer's discarded
   attempts and any reason it never wrote down. *How the brief covers it:* the review file
   carries the evidence, the diff carries the work, and the implementer's returned report must
   list every choice the brief did not dictate — require that line in every implementer brief.
   **Every brief that drives the app or its tests also says:** "read the Wiring block of `CLAUDE.local.md` first" (from `bin/init-project.sh`: .mpr, MCP server, gates, `tests/lib.js`).
   Resume only when a finding needs the implementer's unwritten reasoning, and say why in the
   dispatch. A fresh fixer has not been measured head-to-head against a resume yet; the first
   run that does both records the numbers in `docs/progress/METRICS.md`.
4. **Coalesce notices per lane; a notice that needs nothing gets no turn of reply.** Dispatch a
   lane's independent units in one message as parallel foreground calls, so N results arrive in
   one turn instead of N notices. With background agents, a notice whose result the next step
   does not need yet gets no reply; read the lane's files when its last unit lands. Never send a
   message to an agent that has already reported — that restarts it at its full context.
   A report ending in `question` blocks always needs its turn: render the blocks for the user per
   `interview-protocol.md` §3 → "Asking from a subagent" (`AskUserQuestion` on Claude Code), then
   end the turn — never relay them as prose. A question returned in prose instead (an older stub)
   gets the same treatment: build the options from it.

**Parallel by default for work that never touches the model**, as one batch:
wireframes (one agent per screen, after the design system exists), BRD drafts (`bin/facts-lock.sh`,
`brd-generation.md`), journey drafts, follow-up docs, page review and defect diagnosis against the
running app (read-only), and ready-set row scripts as text, `scripts/<row>.scm`.

**Model writes: HAM's several-agents model** (`(skill 'mendix-project "references/several-agents.md")`, read it
before you split work). This file is the kit's single source for it; every other file defers here.
- **Ownership by module** ("a module's domain model is one document", HAM). The lead owns navigation, project
  security, project settings, any domain model several helpers depend on, the theme/SCSS and seed data. A helper that
  needs a change there asks the lead; it never writes "someone else adds it".
- **Dependency layers** (HAM's order: what is referred to exists first). One layer's helpers run in parallel; the lead
  merges the layer; the next layer branches from the result.
- **One branch per helper, made by the lead** from main in one apply, `(branch! 'agent-<module>)`. Each helper passes
  its `agent`, `project` and `branch` on every call and prefixes the names it defines (HAM `mendix-project`).
- **Merge: the lead, in dependency order.** `(view-branch 'b (diagnostics-of 'M '(error warning)))`, then
  `(merge! 'b 'check)` in its own apply, then `(merge! 'b)`. A `(conflicts b n ...)` answer is resolved by the lead with
  `'ours` or `'theirs` after reading both sides; never `'keep-both` blindly (probe 2026-11-26: refused, `MML5004`, on
  an attribute-type conflict). Before merging a branch that used `replace-*!`, compare old and new step counts of each
  replaced flow (`mendixcli-lisp-rules.md` rule 3).
- **Never `claim-document!`.** It is not a lock: after a claim every whole-branch merge is refused (`MML5004 …
  ClaimedUnit`, `'ours`/`'theirs` too) and the branch ends in `'discard`. Ownership by module plus `(merge! b 'check)`
  is the protection (V 11.16.1; `dispatching-detail.md`).
- **Never a git merge of the model**: the binary `.mpr` conflicts, and either side taken dropped the other's
  documents (0 microflows, 0 pages) while `mendix check` said 0 errors (V 11.16.1; `dispatching-detail.md`). Merge
  with `merge!` on the server; git records the saved result.
- **After the last merge:** `(project-diagnostics 'error)` on main, one `(save!)`, then `bin/mendix-gate.sh build`
  (HAM: the build "found a defect that three branches and their diagnostics had missed").
- Only the lead merges, saves and starts the app, and it keeps the critical path (`mendixcli-build-loop.md`, "Who
  does what": measured, a lead that only dispatches waited 287 of ~500 minutes).

**Proven on 11.16.1:** a second MCP session beside the first, a real conflict merged with `'check`/`'ours`/`'theirs`,
three helpers applying at once (0 failed calls). **Not proven:** that over a whole build. Numbers: `dispatching-detail.md`.

**Fallback** when a project's server shows the old faults (HTTP 409 for a second client, `MDB_READERS_FULL` on save):
helpers only draft `scripts/<row>.scm` and dry run it with `read`; the lead applies one row per apply, `(save!)`, gate.

- Pages built to a wireframe or design land one at a time: a branch is not in the running app (the launcher builds the
  saved project), so the lead merges, saves, starts it and does the LOOK before the next. Other rows: `iterative-build-loop.md`.
- Read-only agents on the running app log out after each login — `ui-loop.md`.

*Old route (#732):* parallel pages took 40 min against 16 serial; first journey run 10/31 (`dispatching-detail.md`).

Done when: every module and each lead-owned document has 1 named owner; N of N helper branches made by the lead and
merged by it, each after a `'check`; 0 `'keep-both`; 0 replaced flows merged without a step-count compare; one
`(save!)` and one build after the last merge; N of N app starts by the lead.

**App starts: the lead only**, `(save!)` then `(start-app! 'keep-data)`. Every helper brief says:
"Never start or stop the app (no `start-app!`, `mendix run-app`, `pkill`). Stale behaviour or app
down: report `BLOCKED NEEDS_RESTART` with what you saw."

**STOP: a per-row brief carries only the per-row checks of the project's `Pipeline mode:`**
(balanced: `bin/mendix-gate.sh check <row>`; on a page row one 1280 LOOK and one run of the journeys
that reach it). The full journey
set, second personas and the 390 + 1280 LOOK go in the module-close brief. Measured on the old route: journey-demanding
row briefs took 36–41 min; a batch brief without one applied two rows in ~10 min (#686).

**Stub check.** Before the
first dispatch of an agent run `bin/check-stubs-filled.sh <project-root> [agent]`: exit 3 names the
unfilled `{{...}}` slots, and the stub refuses its first row until they are filled (a dispatch that
skipped this burned 125k tokens on the refusal). It only reads, so filling the stub is never blocked.

**Prefix you do not control.** Every subagent turn also carries the harness's skill listing,
tool and MCP notes and the instruction chain — 47–48k tokens in that run before the brief was
read, about 40% of subagent volume. Each installed skill and plugin adds to it on every turn of
every subagent: disable the ones a project does not use. The toolkit keeps its own share short
(`CLAUDE.local.md`'s session-start ritual is main-session only and does not repeat what
`gate-check.sh` prints).

**Done when**, for each dispatch batch: N of N calls name a model; 0 scans started as forks;
every fix round names its review file and commit range; 0 messages sent to agents that already
reported. After a run, `bin/context-audit.sh --project <dir>` section 1 gives the subagent start
size (median, p90, max): a p90 near the lead's own context means a fork slipped through.
