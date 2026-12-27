# Close the Loop — filing what a finished task produced

**Applies to:** any agent-driven build session that produces knowledge faster than it
**Requires:** bash and Python 3 — this skill runs toolkit shell scripts. Run `bin/doctor.sh` once on a new machine; it names anything missing and how to get it. Windows: use Git Bash, and see the Prerequisites section of `conversion-runbook.md`.
writes it down. Written 2026-07-30 after a session in which every durable output —
a token audit, five model pins, three hooks, six traps — existed only in the
conversation at the moment compaction was requested.

**Companions:** `tool-output-is-not-ground-truth.md` (why unverified claims must not be
filed as fact), `coverage-ledger.md` (the same append-and-drain shape, applied to scope).

---

## The failure mode

Work finishes. The next thing starts. Nothing is written, because writing feels like
overhead at exactly the moment the knowledge is freshest and therefore feels safest to
carry in your head.

Then one of three things happens: the session is compacted and the summary keeps the
narrative but drops the specifics; the session is cleared and the knowledge goes with it;
or the session survives but at 500k context, where every subsequent tool call re-reads
the whole undigested prefix at cost.

**All three failures are the same failure**: state that should have been a file was left
as conversation. Conversation is the most expensive and least durable storage available.

---

## The routing rule

The instinct is to route by topic — "this is about security, so it goes in the security
doc." That is wrong and it is why filing stalls: most real findings are about three
topics at once.

**Route by lifespan and audience.** Two questions settle almost every case:

1. **Is this still true in a repo that isn't this one?** → yes: toolkit skill. no: project file.
2. **Does it describe the app, or how we work on the app?** → app: build log / build plan /
   `PROJECT.md`. how we work: memory or skill.

### Destinations

| What you have | Goes to | Test that it belongs there |
|---|---|---|
| A script was executed against the `.mpr` | `docs/BUILD-LOG.md` | Append-only. One entry per exec: what it did · exec result · mxbuild result · manual SP work after |
| A build-plan step is now done, blocked, or descoped | `architecture/build-plan.md` (+ the module's own plan) | A plan-only reader would redo or skip it |
| A gate answer — stage, entry mode, `CONFIRMED`/`ASSUMED`, waiver, opt-in | `PROJECT.md` | `gate-check.sh` reads it |
| Feedback or a change the user asked for — typed, relayed from a stakeholder, or said over a screenshot | `PROJECT.md` → `## Change log`, before any edit (`change-intake.md`) | `gate-check.sh` counts the rows not yet applied or proven |
| A decision a session learned — a pattern chosen and why, a disposition, an open question outside a gate, a slice requirement | `mxcli brain capture … -a @Module.Element`, then `promote` | Without the *why*, a future session could reasonably decide the opposite. Anchors into the model; `brain check` fails when they stop resolving, which `PROJECT.md` rows never do |
| A lesson that transfers to another Mendix project | the shared toolkit's `skills/` | Still true with a different client, different module, different .mpr |
| A confirmed, reproducible tool defect | `docs/progress/FINDINGS.md` | You could hand the repro to the tool's author |
| A P1/P2 finding from `module-review.md`, `process-coherence-pass.md`, `monkey-test.md`, or `wiring-sweep.md` | `docs/improvement-register.md` (`improvement-register.md`) | You need to know later whether this defect class recurred — a single pass's own report cannot answer that |
| Re-shot screenshots for some pages of a module whose LOOK report already exists | that report, as an appended addendum: its own `VALID AT:` and `PROOF-OF-LOOK:` lines for the re-shot pages only (`module-review.md` stage 5) | Editing the original section's stamp makes its untouched pages' shots "older than VALID AT", and the obligation check FAULTs the whole report: restore the original stamp if you bumped it |
| How the user wants me to work; project context not derivable from code | memory dir + one line in `MEMORY.md` | It's about the collaboration, not the codebase |
| Where we are, what's next, what's unfiled | `docs/progress/checkpoints.md` | It expires. Nobody will want it in a month |

### The three rules that keep it honest

- **A finding is not filed until it is verified.** An unverified claim written to
  `PROJECT.md` is worse than no claim, because the next session will treat it as settled.
  If it's load-bearing and unchecked, it goes in the checkpoint marked `UNVERIFIED:`, not
  in the register. See `tool-output-is-not-ground-truth.md`.
- **A committed script is not an executed script.** `BUILD-LOG.md` records execs, not
  commits. If the script is in `mdlsource/` but never ran, the log entry is a lie.
- **Nothing goes in two places.** If it's in a skill, `PROJECT.md` links to it. Duplicated
  knowledge diverges, and the stale copy is always the one someone reads.

### When it is genuinely unclear

It goes in the **checkpoint Narrative, prefixed `UNFILED:`**. That is the buffer, and it
already exists.

Do **not** create a `notes/`, `history/`, or `misc/` folder. An unclassified bucket has no
drain — writes accumulate, nobody reads them, and the appearance of having filed something
removes the pressure to actually file it. The checkpoint is a better buffer precisely
because it is *expected* to be drained: the next close-the-loop pass reads the `UNFILED:`
lines and routes them, or deletes them as no longer mattering.

Most `UNFILED:` lines should end up deleted. That is the correct outcome, not a failure.

---

## The trigger — when to run this

Not on a timer, and not only at a token threshold. **At a work boundary**, which is any of:

- a script executed against the `.mpr` and the gate came back
- a gate passed or failed conclusively
- a build-plan step finished, or turned out to be blocked
- the topic changed — the user moved from one part of the app to another
- a commit
- context crossed a threshold and the hook said so

The first three are visible in git: list the gates, `.mpr` commits and plan changes since the
last checkpoint entry (`git log --since=<last checkpoint>`). (The hook that kept a pending-writes
ledger for this, `work-boundary.sh` / `close-task.sh`, was cut in lean-2: 0 of 7 field builds (cut in this fork)
installed it.)

---

## The procedure

1. **List what is owed.** `git log --oneline` since the last `docs/progress/checkpoints.md`
   entry: every gate, model commit and plan change there owes a specific write.
2. **Route each item** through the table above. Write it. One place only.
3. **Drain the `UNFILED:` lines** from the previous checkpoint — route or delete.
4. **Checkpoint**: append a dated entry to `docs/progress/checkpoints.md` with the Narrative,
   including any new `UNFILED:` lines. This file is append-only history; `RESUME.md` is the
   resume source.
5. **`mxcli brain check -p <app.mpr>`** — `capture` and `promote` do not validate anchors;
   only `check` does. Exit 1 means a promoted entry points at something the model no longer
   has: fix the anchor or `brain drop` the entry before anything is committed.
6. **Overwrite `docs/progress/RESUME.md`** — see below. Done when `bin/gate-check.sh` prints
   `Obligation resume PASS`; `PENDING` means the starter text is still there. Then **commit**.
7. **`/clear`** — cheaper than `/compact` and leaves reviewable text. Safe only because
   steps 1–6 happened.

Step 6 before step 7 is not optional: nothing blocks `/clear` any more (the compaction guard
was cut with the hooks), so the commit in step 6 is the only thing that keeps the owed writes.

---

## The trace table (`docs/trace.md`), at hand-over

One file per app, both build modes. Write it once, after the last judge round, from the spec, the tests and
`git log`: whoever takes the app over sees where each requirement lives. It is not a build plan; do not keep it up
during the build.

| Requirement | Screens and microflows | Test step ids | Commit | Status |
|---|---|---|---|---|
| UC-04 Plan an inspection | `Inspection_Edit`, `ACT_Inspection_Plan` | T-10 | `1a2b3c4` | done |
| UC-25 Export to CSV | `Inspection_Overview` | none | `5d6e7f8` | known limit: no date filter |
| UC-31 Sign in through the company login | none | none | none | cut: stand-in chosen, `PROJECT.md` |

- **Rows**: every requirement of the BRDs, or of the requirements list in small-app mode, cut ones too; in small-app mode
  start from the build order of `docs/light-plan.md`. End with `N of N requirements`.
- **Names** come from the model (`(names (documents 'Page 'M))`), not from memory. **Commit**: the last one that changed
  the requirement's row scripts or screens (`git log --oneline -- scripts/<row>.scm`).
- **Status** is `done`, `known limit: <what>` or `cut: <why, who decided>`. `done` needs a test step that passed in the
  last run; no test is a `known limit`. This prevents a list copied from the plan that says done for a screen nobody built.

**Read by**: whoever continues the app (`conversion-runbook.md` → Entry Modes, rules 1 and 4;
`mendixcli-existing-app.md`) and the cutover (`checkpoints/checkpoint-cutover.md`).

---

## Resume cost — the hidden half of the bill

Filing state is only half the job. The other half is making it **cheap to pick back up**, and
that half is easy to miss because the cost lands in the *next* session.

Measured 2026-07-31: after a `/clear`, rediscovering project state cost **100k tokens** —
`PROJECT.md` (8k) + `checkpoints.md` (5.9k) + `PROGRESS-LIVE.md` (3.2k) + a handoff (6.4k) +
`build-plan.md` (7.4k), plus exploration on top. The read itself is not the problem. **The
residue is**: everything pulled in at resume sits in the context prefix and is re-read on every
subsequent call — 100k × ~300 calls ≈ 30M tokens ≈ $9–15. You pay for that orientation hundreds
of times.

The cause is a shape mismatch. `checkpoints.md` is append-only, so it grows without bound; a
resume document must stay small and current. **Those are opposite requirements and one file
cannot be both.**

So keep two:

| File | Shape | Read when |
|---|---|---|
| `docs/progress/checkpoints.md` | Append-only, unbounded | Auditing why a past claim was made. **Never to resume** |
| `docs/progress/RESUME.md` | **Overwritten**, hard cap ~60 lines | Always, and first, after `/clear` |

`RESUME.md` holds five things and nothing else: where we are (3–4 lines), the next actions in
order, `Waiting changes:` (agreed, unbuilt CR ids), do-not-lose, and a
**pointer table** — "read this larger file only if you are doing that specific thing." Pointers, not content. It replaces a 31k read
with a 1.5k one.

Wire it by putting the instruction in the project's `CLAUDE.md`, which is auto-loaded: *resuming?
read `RESUME.md` and nothing else yet.* A resume convention that lives anywhere else is a
convention nobody follows, for the same reason `gate-agent` never ran.

## Why this is a hook and not just this document

A previous version of this idea was a routing table in a document. Across 21 sessions the
`gate-agent` it routed to was invoked **zero times**, while 243 gate checks ran inline. A
document that is only read when you already remember to read it changes nothing.

What changes behaviour is `additionalContext` from a hook, because it reaches the model at
the moment of the boundary rather than at the moment of good intentions.
`systemMessage` reaches only the user — useful as a nudge, useless as a control.
