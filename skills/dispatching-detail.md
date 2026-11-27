# Dispatching — the measurements behind the rules

**Applies to:** read beside `dispatching.md` (the rules); this file holds the runs they came from.
**Purpose:** the evidence, moved out of the always-loaded file verbatim (2026-11-27 trim). Open it when arguing with
a dispatching rule, or when a run's numbers disagree with one.

## The four harness defaults (rules 1-4)

Every default below is what the harness does when the call says nothing. In a 20-task,
89-subagent UX-fix run (2026-10-12, 663.6M tokens, #288) none was overridden, and each one
shows up in the bill:

| Harness default | What it cost in that run | Override |
|---|---|---|
| The subagent inherits the lead's model | 15 of the 21 subagents on the most capable model got it by inheritance alone: read-only lint planners, a severity judge, a root-cause investigator, a PR drafter. 48.1M tokens, 7.2% of everything | 1 |
| A scan is started as a fork | 6 forks started at 178–210k tokens of inherited context: 37.5M, 7.7% of subagent tokens. Three read-only scan forks made 2–7 tool calls each | 2 |
| A fix round resumes the implementer | 15 resumes cost 46.6M (9.5%), 3.1M each, because a resumed agent re-reads its 120–215k context on every turn. The narrow re-reviews in the same run cost 0.2–1.2M each | 3 |
| Every notice gets a turn | 130 task notices to the lead: 96 of the turns after them made no tool call, 19.9M. 20 notices reached subagents that had already reported | 4 |

**The prefix you do not control** (moved from `dispatching.md`, 2026-11-27): in that run every subagent turn carried
the harness's skill listing, tool and MCP notes and the instruction chain, 47–48k tokens before the brief was read,
about 40% of subagent volume.

## Model writes on 11.16.1: what was proven

**Proven by us on 11.16.1** (probe 2026-11-26): a second HTTP MCP session worked while the first stayed open (no 409)
and each read the other's apply; 150 reads leaked no reader slot (1024 slots); a real conflict merged with `'check`,
`'ours`, `'theirs`; `(drop-branch! b 'discard)` worked. Three helpers, one module and one branch each, applying at the
same time on one server: 20 calls a round, 0 failed, up to 36 overlapping cross-agent call pairs (2026-11-27,
parallel probe 13-e1-overlap). **A whole build** (third field build, 2026-11-27, three modules, lead + two helpers):
two applies on two branches released at the same instant both ran (elapsed .490 / .493 s, revisions `5 6` and `5 7`);
the helpers' interleaved applies over ~5 min drew 0 refusals, 0 waits, 0 stale reads; the merged layer needed no edit
for layer 2; ~118 min wall clock for the whole build against 43 and 49 min for two smaller single-agent builds.
**Not proven:** applies at the same moment over a long run. Moved from `dispatching.md` (2026-11-27): "Proven on
11.16.1: a second MCP session beside the first, a real conflict merged with `'check`/`'ours`/`'theirs`, three helpers
applying at once (0 failed calls)"; `'keep-both` was refused (`MML5004`) on an attribute-type conflict (probe 2026-11-26).

**`claim-document!`** (parallel probe 14-e1r3-claim-resolve): its doc string is "Says the current branch is editing a
document, so a merge is refused when main changed it". After a claim, `(merge! 'agent-c 'ours)` and `'theirs` were
refused (`MML5004 … ClaimedUnit on None`); `'(documents …)` merges of the unclaimed documents went through; the claimed
one conflicted (`SingleChild on type; SingleChild on value`); the branch could not be merged whole and ended in
`(drop-branch! 'agent-c 'discard)`. The third field build claimed each helper's domain model and module security as
an ownership guard: the claim guards a branch only against MAIN's edits of that document, not a helper writing another
module (a branch that also wrote `Customers.TmpOutside` was `(mergeable …)`), and after a documents-only merge of the
claimed unit the same branch answered `(conflicts h-catalog 1 (claimed-unit …))` and could only be discarded (F3-3,
F3-11, F3-13). The detector that worked was a content diff, now `bin/branch-diff.py` (`several-agents.md` §4).
A claim alone does not refuse a merge: h-customers, its domain model and module security claimed (build3
`OWNERSHIP.md:14-15`), merged plainly after `(mergeable h-customers)` (`evidence/phase3-merge.txt:24-25`). The refusal
needs MAIN's change of the claimed document, as HAM documents it (mendix-project skill: `merge!` "refuses ... on a
claimed document the parent changed"); the h-catalog refusal above followed main's documents-only merge of that unit.

**A git merge of the model** (parallel probe 23-e2-gitmerge): three helpers' commits each changed `app/ParApp.mpr` and
`mprcontents/` units. `git merge agent-a` then `agent-b`: "Cannot merge binary files: app/ParApp.mpr", conflict.
`git checkout --ours` gave a model with 0 Stock microflows and 0 Stock pages, `--theirs` 0 Sales microflows and 0 Sales
pages; `mendix check` reported 0 errors for both.

## Pages in parallel (old route)

*Measured on the old route (#732):* 4 wireframe-built pages from parallel authors who could not run their page, plus one executor,
took 40 min against 16 serial; first journey run 10/31 (two microflows with no access grant, one
reserved widget name chosen twice, three pages broken on screen that passed the model check).
