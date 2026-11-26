# Dispatching — override four harness defaults on every call
**Applies to:** any Mendix CLI project where the lead (main session) starts subagents.
**Purpose:** *How* to word a dispatch. *When* to dispatch and on which tier is
`conversion-runbook.md` §1c; setting agents up is `agent-roles.md`.

**Trigger:** you are about to start a subagent, send one a fix round, or are reading an
agent-stop notice.

**Harness note.** Forks, resumes, task notices and per-call model naming are Claude Code concepts.
On other harnesses (Copilot, Cursor, Windsurf) the equivalent of every override below is **a fresh
session per task**, opened with a written brief, on the model you chose for it.

Every default below is what the harness does when the call says nothing. In a 20-task,
89-subagent UX-fix run (2026-10-12, 663.6M tokens, #288) none was overridden, and each one
shows up in the bill:

| Harness default | What it cost in that run | Override |
|---|---|---|
| The subagent inherits the lead's model | 15 of the 21 subagents on the most capable model got it by inheritance alone: read-only lint planners, a severity judge, a root-cause investigator, a PR drafter. 48.1M tokens, 7.2% of everything | 1 |
| A scan is started as a fork | 6 forks started at 178–210k tokens of inherited context: 37.5M, 7.7% of subagent tokens. Three read-only scan forks made 2–7 tool calls each | 2 |
| A fix round resumes the implementer | 15 resumes cost 46.6M (9.5%), 3.1M each, because a resumed agent re-reads its 120–215k context on every turn. The narrow re-reviews in the same run cost 0.2–1.2M each | 3 |
| Every notice gets a turn | 130 task notices to the lead: 96 of the turns after them made no tool call, 19.9M. 20 notices reached subagents that had already reported | 4 |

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
  replaced flow: on 11.16.1 it still drops omitted steps silently (probe).
- **After the last merge:** `(project-diagnostics 'error)` on main, one `(save!)`, then `bin/mendix-gate.sh build`
  (HAM: the build "found a defect that three branches and their diagnostics had missed").
- Only the lead merges, saves and starts the app, and it keeps the critical path (`mendixcli-build-loop.md`, "Who
  does what": measured, a lead that only dispatches waited 287 of ~500 minutes).

**Proven by us on 11.16.1** (probe 2026-11-26): a second HTTP MCP session worked while the first stayed open (no 409)
and each read the other's apply; 150 reads leaked no reader slot (1024 slots); a real conflict merged with `'check`,
`'ours`, `'theirs`; `(drop-branch! b 'discard)` worked. **Not proven by us:** several agents applying at the same
moment over a long run; the first project that does it records it in `docs/progress/FINDINGS.md`.

**Fallback** when a project's server shows the old faults (HTTP 409 for a second client, `MDB_READERS_FULL` on save):
helpers only draft `scripts/<row>.scm` and dry run it with `read`; the lead applies one row per apply, `(save!)`, gate.

- Pages built to a wireframe or design land one at a time: a branch is not in the running app (the launcher builds the
  saved project), so the lead merges, saves, starts it and does the LOOK before the next. Other rows: `iterative-build-loop.md`.
- Read-only agents on the running app log out after each login — `ui-loop.md`.

*Measured on the old route (#732):* 4 wireframe-built pages from parallel authors who could not run their page, plus one executor,
took 40 min against 16 serial; first journey run 10/31 (two microflows with no access grant, one
reserved widget name chosen twice, three pages broken on screen that passed the model check).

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
