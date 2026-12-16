# Dispatching — the measurements behind the rules
**Applies to:** any Mendix CLI project where the lead starts subagents.
**Purpose:** The evidence `dispatching.md` points at: what each harness default cost, the
prefix every helper pays, the parallel-pages run, and the helper-start count. Open it when you
argue with one of its rules, not on every dispatch.

## What the four defaults cost

In a 20-task, 89-subagent UX-fix run (2026-10-12, 663.6M tokens, #288) none of the four
defaults was overridden, and each one shows up in the bill:

| Harness default | What it cost in that run | Override |
|---|---|---|
| The subagent inherits the lead's model | 15 of the 21 subagents on the most capable model got it by inheritance alone: read-only lint planners, a severity judge, a root-cause investigator, a PR drafter. 48.1M tokens, 7.2% of everything | 1 |
| A scan is started as a fork | 6 forks started at 178–210k tokens of inherited context: 37.5M, 7.7% of subagent tokens. Three read-only scan forks made 2–7 tool calls each | 2 |
| A fix round resumes the implementer | 15 resumes cost 46.6M (9.5%), 3.1M each, because a resumed agent re-reads its 120–215k context on every turn. The narrow re-reviews in the same run cost 0.2–1.2M each | 3 |
| Every notice gets a turn | 130 task notices to the lead: 96 of the turns after them made no tool call, 19.9M. 20 notices reached subagents that had already reported | 4 |

A fresh fixer (rule 3) has not been measured head-to-head against a resume yet; the first run
that does both records the numbers here.

## The prefix

Every subagent turn also carries the harness's skill listing, tool and MCP notes and the
instruction chain: 47–48k tokens in that run before the brief was read, about 40% of subagent
volume (the lean-2 LOOK helper below started at 47.3k tokens too). Each installed skill and
plugin adds to it on every turn of every subagent. The toolkit keeps its own share short
(`CLAUDE.local.md`'s session-start ritual is main-session only and does not repeat what
`gate-check.sh` prints).

## Parallel page authors (#732)

4 wireframe-built pages from parallel authors who could not run their page, plus one executor,
took 40 min against 16 serial (25 min with a private app copy per author); first journey run
10/31 (two microflows with no access grant, one reserved widget name chosen twice, three pages
broken on screen that passed `mxcli check`).

## Helper start: one LOOK helper, both ways

The lean-2 proof build (PurchaseRequests, 2026-12-15), first LOOK helper. Its brief (438 words)
said "Read: module-review.md, ui-loop.md, must-haves.md, interaction-model.md, wireframes/*.html,
target-ui.md". The transcript shows it read them all before its first screenshot: context grew
from 47.3k to 75.3k tokens in 8 calls, before any page was opened.

The same task as a `templates/helper-brief.md` brief (285 words): READ target-ui and
interaction-model, open each wireframe when judging that page; SKILLS module-review.md
§ Stage 4 and § Stage 5, must-haves.md; ui-loop.md dropped (the brief names `tests/look.js`).
Words at start, each side counting the brief, the project's `CLAUDE.local.md` and the
review-agent stub:

| Start context | Before | After |
|---|---|---|
| Brief + skills + project files, wireframes read per page | 12,644 | 7,664 (−39%) |
| Same, all 15 wireframes read up front on both sides | 15,786 | 10,806 (−32%) |
| Start pack against the old brief as dispatched | 15,786 | 7,664 (−51%) |

The 47k-token harness prefix is the same on both sides and is not in these counts.

## Waiting on helpers (lean-2)

The lead's 8.46 h wall clock: model time 1.21 h, tool exec 7.24 h. Of the exec time, waiting
and polling on helpers took 263 min (52% of wall clock) in 43 calls such as
`timeout 590 bash -c 'while pgrep -f "model opus"; do sleep 15; done'` and
`until ! pgrep -f "You are the build judge"; do sleep 20; done`. Each lead call re-read
370–470k cached tokens, so a poll is a full context re-read that produces nothing. In the earlier
run B3 the lead spent 287 of ~500 minutes waiting (`mendixcli-build-loop.md`).
