# Dispatching — override four harness defaults on every call
**Applies to:** any mxcli project where the lead (main session) starts subagents.
**Purpose:** *How* to word a dispatch. *When* to dispatch and on which tier is
`conversion-runbook.md` §1c; setting agents up is `agent-roles.md`.

**Trigger:** you are about to start a subagent, send one a fix round, or are reading an
agent-stop notice.

**Harness note.** Forks, resumes, task notices and per-call model naming are Claude Code concepts.
On other harnesses (Copilot, Cursor, Windsurf) the equivalent of every override below is **a fresh
session per task**, opened with a written brief, on the model you chose for it.

Every default below is what the harness does when the call says nothing; what each cost in an
89-subagent run is in `dispatching-detail.md` § "What the four defaults cost".

1. **Name the model on every call.** A stub carries `model:` in its frontmatter
   (`sync-project.sh --pin-models` repairs drift in a completed one); an ad-hoc call carries
   nothing and silently runs at the lead's price. Pick the tier from §1c's tier table and write
   it on the call. Read-only planning, judging, root-cause reading and drafting a PR or report
   are **mid**: their output is checked by the lead or a gate. Transcriptions and `SHOW` dumps
   followed by a check are **cheap**. Only §1c's strong rows get the most capable model. Running a named gate or fixture and returning its lines verbatim is a `check-agent` (haiku) brief — rule in §1c, "Claude Code names for the three tiers".
2. **Scans start fresh, with a written brief — never as a fork.** A fork carries everything the
   lead has read; a scan needs a question, the paths to read and the file to write, in the
   brief below. If you cannot write the brief without
   the conversation, a fact the scan needs lives only in chat — write it into `PROJECT.md`
   first, then dispatch.
3. **A fix round goes to a fresh, narrow fixer — not the resumed implementer.** Its brief is the
   review file (each finding with file and line), the commit range (`git diff <base>..<head>`),
   the module brief, and the gate to re-run. *What is lost:* the implementer's discarded
   attempts and any reason it never wrote down. *How the brief covers it:* the review file
   carries the evidence, the diff carries the work, and the implementer's returned report must
   list every choice the brief did not dictate — require that line in every implementer brief.
   **Every brief that drives the app or its tests also says**, by hand: the MCP server port (`.mendix-port`, not the app's port), the app URL (from the `start-app!` result), the `bin/` script names, `tests/lib.js`; a helper never starts or stops the app.
   Resume only when a finding needs the implementer's unwritten reasoning, and say why in the
   dispatch.
4. **Coalesce notices per lane; a notice that needs nothing gets no turn of reply.** Dispatch a
   lane's independent units in one message as parallel foreground calls, so N results arrive in
   one turn instead of N notices. With background agents, a notice whose result the next step
   does not need yet gets no reply; read the lane's files when its last unit lands. Never send a
   message to an agent that has already reported — that restarts it at its full context.
   A report ending in `question` blocks always needs its turn: render the blocks for the user per
   `interview-protocol.md` §3 → "Asking from a subagent" (`AskUserQuestion` on Claude Code), then
   end the turn — never relay them as prose. A question returned in prose instead (an older stub)
   gets the same treatment: build the options from it.

**The helper brief: six keys, not a reading list.** `bin/plan-render.sh` writes
ROW, CLAIMS, READ, SKILLS to `docs/briefs/<row>.md`; you add the rest (`templates/helper-brief.md`): ROW; CLAIMS (what it may
write, what it must not touch); READ (named files, by section or line range); SKILLS (at most 3,
each with its section); DONE-CHECK (the exact command and the line it must print, or the
denominator line the output starts with); REPORT (the output file and its shape, and the final
reply). Never "read these N skills" or "read the
toolkit": upstream helpers read ~109k tokens at start and needed 15–20k; the lean-2 LOOK brief
named three whole skills (worked count: `dispatching-detail.md` § "Helper start").

**Wait by notification, never by polling.** A helper the lead runs alongside its own work (Stage-5
side work) starts in the background (an `Agent` call with `run_in_background`, or `claude -p … > out`
through Bash with `run_in_background: true`); a lane of independent units with nothing else to do
is still rule 4's one foreground batch. The lead does not stop to wait: it builds the next
critical-path row. When its own work runs out, it ends the turn and the completion notice wakes it;
it reads the helper's report or the tail of its output file. In headless (`-p`) runs that depends on
`CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS=0` (`mendixcli-build-loop.md`). No `sleep`, no
`until …; do sleep`, no `pgrep`/`ps`/`ls` checks between notices. Cost: the lean-2 lead spent 263 of
505 minutes (52%) waiting in 43 poll calls, and each call re-read 370–470k cached tokens.

**A run you must wait for in the foreground** (a helper has no lead's notice to wake it), in one tool call with
timeout 600000 and a new log for each run: `nohup <cmd> > <log> 2>&1 & bin/wait-for.sh <log> --pid $! --done-text '<its last line>' --stall 300`.
It returns when the run ends, dies or goes quiet; `RUNNING` names the pid: call it again. Exit 0 means ended,
not passed: read the verdict, never chain with `&&`. No `sleep N`, no loop that only greps.

**"Agent … is waiting for permission"**: a chat message does not answer the prompt. Tell the user once. If the step
is not needed, or your own permitted tools may do it, stop the helper (TaskStop) and do that. Never get a refused
step done another way. Cost: a helper waited 71 minutes in an unattended session until the lead did just this.

**Keep the lead's context for conclusions.** A log, transcript, screenshot set or full test output
goes to a helper (or a `check-agent`) that writes its conclusion to a file; the lead reads the
conclusion. The lead reads files by range (`grep -n` first, then `sed -n a,bp` or Read with
offset/limit) and command output by `tail` or `grep`, never whole. Every later call re-reads what
one call pulled in.

**Parallel by default for work that never touches the model; one writer per `.mpr`.**
Dispatch these as one batch, not one after another: wireframes (one agent per screen, after the
design system exists), BRD drafts (`bin/facts-lock.sh`, `brd-generation.md`), journey drafts,
follow-up docs, page review and defect diagnosis against the running app (read-only), and row
scripts for the ready set drafted as text (wireframe-built pages excepted, below). Exactly one agent per `.mpr` applies scripts to it (`bin/row.sh apply`) and owns
its running app (a multi-app project has one writer per app); parallel authors hand over scripts,
never a model.
- Shared parts (access grants, navigation, theme/SCSS, seed data) get one named owner before the
  batch starts; authors list what they need in a notes file and never write "someone else adds it".
- Pages built to a wireframe or design are drafted and applied one at a time: the author must run
  and look at its own page before handing over, and parallel authors cannot. Simple CRUD pages in
  the low-risk ready set, and non-page rows (entities, microflows, security), follow "draft the
  ready set in parallel, apply one at a time" in `iterative-build-loop.md`.
- Read-only agents on the running app log out after each login — `ui-loop.md`.

Done when: the batch names its N drafts; each of the 4 shared parts (access grants, navigation,
theme/SCSS, seed data) has 1 named owner; there is 1 writer per `.mpr`.

**App restarts: the implementer restarts its own app, through one script only.** Write this into
every implementer brief: "After a model change, or when
behaviour looks stale, run `bin/warm-app.sh up` yourself and carry on; never
stop or start an app another way (no `pkill`, no second server) or touch another lane's
app." It restarts only when the saved model moved. Why the old lead-only rule went: `upstream/process/baseline-incident-history.md` § DP1. If the
app does not come back (exit 1), or another client holds the server (exit 4, nothing started), the implementer reports
`BLOCKED NEEDS_RESTART` with its output, as before.

**STOP: a per-row brief carries only the per-row checks of the project's `Pipeline mode:`**
(balanced: the exec gate; on a page row one 1280 LOOK and one run of the journeys that reach it;
`.test.mdl` only when the module's Unit is yes and the `Every change` row opts in). The full journey
set, second personas and the 390 + 1280 LOOK go in the module-close brief. Journey-demanding
row briefs took 36–41 min; a batch brief without one applied two rows in ~10 min (#686).

**Stub check.** Before the
first dispatch of an agent run `bin/check-stubs-filled.sh <project-root> [agent]`: exit 3 names the
unfilled `{{...}}` slots, and the stub refuses its first row until they are filled (a dispatch that
skipped this burned 125k tokens on the refusal). It only reads, so filling the stub is never blocked.

**Prefix you do not control.** Every subagent turn also carries the harness's skill listing, tool
notes and instruction chain: disable the skills and plugins a project does not use (measured cost:
`dispatching-detail.md` § "The prefix").

**Independent look before READY (unattended).** Under `Interview mode: auto`, a module is not
closed without `docs/progress/look-reviews/look-review-<Module>.md` from an agent that did
not build the pages. Dispatch a fresh reviewer, never the builder resumed. Its brief carries only
pairs: each page's screenshot and its target (wireframe, or the mapped prototype screen), never the
builder's verdict, notes or fidelity score. It writes `Reviewer:` and `Builder:` (different names),
`Reviewed: <UTC ISO time>`, then a table `| Page | Screenshot | Target | Score | Note |`, one row
per page, Score 1–5 against the target. A page below 4, or rebuilt after its review, blocks the module close.
Failure this prevents (field run, 2026-11): every look was the builder judging its own screens.

**Done when**, for each dispatch batch: N of N calls name a model; 0 scans started as forks;
every fix round names its review file and commit range; every brief has the six keys and at most 3
skills; 0 sleep or poll calls; 0 messages sent to agents that already reported. After a run, a subagent start size (p90) near the lead's own context means a fork slipped through.
