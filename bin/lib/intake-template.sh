#!/usr/bin/env bash
# intake-template.sh — THE intake.md template. One copy, sourced by both writers.
#
# WHY THIS FILE EXISTS. bin/init-project.sh WRITES intake.md and bin/sync-project.sh REPAIRS
# it, so both need to know what the current template says. That was two copies, kept in step
# by a comment reading "MUST stay byte-identical to Q9 in bin/init-project.sh's intake heredoc"
# — the same arrangement that let bin/lib/skill-routing.tsv and bin/lib/install-manifest.sh
# exist, and for the same reason: hand-kept copies drift, and the drift is silent because both
# halves still look right on their own. sync's copy of Q9 carrying a false-green marker after
# init's was fixed is exactly that failure, one commit wide.
#
# Q9 STAYS AT NUMBER 9, with its exact heading. "## 9." is hardcoded as the locator for the
# interview-mode question in gate-check.sh, sync-project.sh and four places across tests/wave2/.
# Renumber it and sync stops finding it, concludes it is missing, and appends a SECOND copy.
# Add new questions at 1-8, or after 9; never renumber 9.
# Q11 (exec approval) is retired: its script is cut. The number stays free, because kickoff.sh, sync-project.sh
# and poc-build.md read Q12-Q16 by number; never reuse 11 (an older intake still holds the old question there).
# Q16 KEEPS ITS HEADING ("... or POC?") although people now read "small-app mode" in its body: sync-project.sh compares
# headings, so a new one reads as a missing question, and --repair-intake would append a second copy (Stage P FAIL).
#
# NO ANSWER MARKERS in the bodies. "_Not yet asked._" normalises (check_stage_P strips leading
# [ \t>*_-]) to something matching no marker branch, so a fresh scaffold does not pass Stage P:
# PENDING while nothing was done in the project, else FAIL naming every section. "Unverified — how to verify: ..." is a legitimate ANSWER — the question was
# asked, the answer is pending — and putting it in the template made the generator manufacture
# the gate's own pass condition. See init-project.sh's comment above the intake block.

# The full template body, exactly as init-project.sh writes it.
mxtk_intake_template() {
  cat <<'MXTK_INTAKE_EOF'
# intake.md — Stage P Kickoff Interview

Replace each "_Not yet asked._" line below with a real answer, in one of three forms:

  Answered (CONFIRMED): ...          the question was asked and answered
  Unverified — how to verify: ...    the question WAS asked, the answer is not known yet,
                                     and this line says how it will be established
  Assumed (auto-mode): ...           Interview mode: auto only — the recommended default;
                                     the full record goes in PROJECT.md

All three pass gate-check's Stage P (keep the colon right after the parenthesis).
"_Not yet asked._" passes nothing, deliberately: this
file is generated before the interview happens, and a scaffold must never be able to certify
an interview that never took place. Per conversion-runbook.md's interview protocol, every
question is asked in chat and the turn ends to wait for the answer; unknowns the user hands
back ("you decide") are recorded as ASSUMED in PROJECT.md rather than blocking Stage P.

Question 16 (which kind of build) is asked FIRST, before Q1, at project birth; a project already past kickoff is not asked it.
There is no question 11.

**These are the questions only the human can answer.** Anything derivable — where the source
sits, what documents exist, which Mendix version the .mpr targets, whether prior analysis is
present — is the agent's homework, brought back as "I found X, confirm?" rather than asked
here. Do that homework FIRST: it is what turns each question below into a recommendation
with evidence instead of a blank prompt.

**Access check, after Q16 and the source question, before the kickoff message is closed.** Try each repository, mock or test
service, key, package source and sign-in the work needs once, as each party that will need it: the builder, the reviewer and the
judge (a fresh session without your logins). Only tries that change nothing and cost nothing: clone, `git push --dry-run` (it does
not test branch protection), one free read-only call, a sign-in with the test user you were given. A try that writes, costs money
or reaches outside is not made: it goes on the approval list. A name in a document is not access. Write
`docs/progress/ACCESS.md`, first line `access: N of M tried, K missing`, one row each: what, who needs it, tried with, result.
Then ask ONCE, in the kickoff message: every missing access, and every approval you expect later (merge, push, deploy, a paid or
external call, an app registration), each with what it is for, what waits for it, and what happens
without an answer: the work that needs it is not done, a stand-in is used where one exists, and the rest goes on. No answer is never
a yes. The list counts as one of the message's three questions. Something new turns up later: add its row and ask the same day.
Never put a key in the file. Failure: a build waited about 18 hours on one person for access nobody had tried at the start.

## 1. Entry mode: migration, requirements-driven or change an existing app?

_Not yet asked._ The agent proposes with evidence and the user confirms — never a silent
inference (conversion-runbook.md "Entry Modes"; classification rules apply in order, first
match wins: a live Mendix `.mpr` you are adding to or altering, not rebuilding →
change an existing app (existing-app-change.md; read mendixcli-existing-app.md before opening
the `.mpr`); else any legacy source →
migration; else specs/BRDs/wireframes, or just an idea for a real app → requirements-driven,
the conversation as the source; a small app or a demo is Q16's small-app mode. There is no greenfield
mode: retired 2026-11-17, because every mode now designs and plans). Auditing an app nobody is
changing is not a mode at all and skips the pipeline (existing-app-assurance.md). Getting this wrong skips whole stages:
real misrouting, 2026-07-14.

## 2. What is this project, and what is driving it?

_Not yet asked._ Sets stakes, urgency and the default for Q3 in one answer. (a) POC/demo —
prove feasibility, throwaway output, speed over completeness. (b) Production replacement with
a hard date — licence expiry, platform EOL, contract; fidelity and speed win, improvements
deferred. (c) Production replacement, open-ended — modernisation is part of the goal. Only
the user knows; record the date itself if there is one.

## 3. Fidelity: port as-is, or improve as we go?

_Not yet asked._ Default inherited from Q2 — (b) implies as-is, (c) licenses redesign — so
put the inherited default to the user and ask what to override. This decides whether every
Stage 3 fit-gap finding is a gap to close or an opportunity to take.

## 4. What are we working on: the whole application, or a part of it — and what else does that touch?

_Not yet asked._ Name the topic in plain words — a feature, a flow, a module, a fix, or the
whole app. Say what else it touches, and name what is explicitly OUT — "out" is the half that
gets forgotten and rebuilt anyway. A module-sized source is the common case and is easy to
mistake for a whole app. Also ask whether there are input documents — user stories, tickets,
a spec: they go in `sources/`, and "none, the app plus my description" is a fine answer. For
an existing app this is settled at Stage 0b, after the map, so
`Unverified — how to verify: named when the change request arrives (Stage 0b)` is a legitimate
kickoff answer.

## 5. Of what we touch, what must stay exactly as it is?

_Not yet asked._ Integrations, data contracts, external URLs, scheduled jobs, reports other
systems consume. These are the constraints that invalidate an architecture late and cheaply
if found now; they are rarely visible in the source, because they live in its consumers. For
an existing app the default is that nothing beyond the ask changes — this question names the
things the change must not break.

## 6. Are there licence/security constraints on storing this client's source in this workspace?

_Not yet asked._ How to verify: ask the human; not inferable from the code.

## 7. Is an SME available — who, and at what cadence?

_Not yet asked._ Availability is not the useful half: an SME who exists but answers in two
weeks reshapes the plan as much as no SME at all. Ask who, for which class of decision, and
what the realistic turnaround is.

## 8. Anything else — scope, priorities, or worries?

_Not yet asked._ The standing open-floor question the runbook requires at every checkpoint
(§1). Closed questions capture decisions; they never surface what the user wanted to say
unprompted. "Nothing further" is a valid answer — but it has to be the user's, not assumed.

## 9. Interview mode: attended (default) or unattended?

_Not yet asked._ How to verify: ask the user; default is `steering`. Record it as
`Interview mode:` in PROJECT.md: `steering` = every gate question is asked in chat and the agent
waits; `assist` = questions batched at gates, low-consequence ones assumed and reported; `auto`
(opt-in only, explicit request required) = nothing blocks, positions recorded as ASSUMED for
reconciliation. `attended` / `unattended` are accepted aliases for `steering` / `auto`.

## 10. Is any of this already done outside the toolkit — and where does the pipeline pick up?

_Not yet asked._ Only relevant when the project did not start here: a build already underway,
analysis that lives in Confluence, a design system someone else owns. Name the stage the toolkit
picks up at and record it — `bin/gate-check.sh <project> --adopt <stage> --reason "..."` — so the
earlier stages report WAIVED instead of a red row nobody can ever clear. Answer "starting from
scratch here" and nothing is waived, which is the right answer for most projects. Do NOT infer
this from what happens to be on disk: a missing artifact and an artifact produced elsewhere look
identical, and guessing wrong either nags forever or waives a stage that genuinely still matters.

## 12. Claude Code permissions: `project` (default), `wrappers`, or `full`?

_Not yet asked._ How to verify: ask the user; default is `project`. `wrappers` = only the
toolkit's safe wrappers run without a prompt. `project` = those plus edits inside this folder and
the everyday test/npm/docker/git-commit commands. `full` = everything, on this person's machine
only (`.claude/settings.local.json`); force-push, `git reset --hard`, `git clean` and `sudo`
still prompt. Record it as `Permission profile:` in PROJECT.md, then run
`bin/install-harness-permissions.sh <project> --profile <answer>`; `bin/doctor.sh <project>`
shows what is in effect.

## 13. Unit tests: project default `no` (default; journeys prove behaviour) or `yes` (native testflows, Mendix 11.18+)?

_Not yet asked._ How to verify: ask the user; default is `no`. Every module already gets UI
journeys and data assertions. Agents ran unit tests everywhere when no default was set
(toolkit issue #274). With `no`, a module
still flips to `yes` in its brief when it has calculation, mapping or date/money logic, calls Java or REST, or had a bug fixed in that flow (`testing-shape.md` §2). Record it as
`Unit tests default:` in PROJECT.md.

## 14. Will this project use Marketplace modules — and if so, who downloads them (or can you create a Mendix PAT now)?

_Not yet asked._ On this Mendix CLI route the build imports a Marketplace module from its `.mpk`
(`mendix legacy module-import`). The `.mpk` comes either from a person who downloads it from the Marketplace,
or from `mxcli marketplace download <id>`, which needs a Mendix Personal Access Token
(`skills/mendixcli-gotchas.md`, Marketplace import). A confirmed Stage 3 "Buy" that waits for either at
build time tends never to get installed. If yes or maybe, name who downloads them, or create the PAT
now. "No Marketplace modules expected" is a fine answer; it is revisited at the Stage 3 fit-gap.

## 15. Pipeline mode: `high-speed`, `balanced` (default) or `high-quality`?

_Not yet asked._ How to verify: ask the user; default is `balanced`. The trade-off, in plain words:
- **high-speed**: fastest; pages are only looked at when the module closes, so mid-module pages are roughest.
- **balanced**: each changed page gets one quick look and one run of the journeys that reach it;
  less time per build row than checking every page after every change; pages are reviewed at
  module close.
- **high-quality**: checks every page after every change; slowest, maximum polish while building.
Record it as `Pipeline mode:` in PROJECT.md (no line = balanced). The table is
`skills/iterative-build-loop.md` section "Pipeline mode".

## 16. Which kind of build — full (default) or POC?

_Not yet asked._ Ask this FIRST, before Q1, at project birth only; the question is "Which kind of build?"
Recommend one, by the first line that fits, and say why; the user chooses:
- **Full build (normal mode)**: the staged pipeline with its gates. Recommend it for migration of existing code, when
  stage sign-offs or an audit trail are required, or for several apps sharing a platform module.
- **Small-app mode** (`poc`; called "POC build" before): design first, one approval stop, a short must-have list; skips
  the stage gates and the heavier checks, but an independent judge still checks the app before hand-over; hands over what a full build needs next (`skills/poc-build.md`).
  Recommend it for a new app from a spec or a conversation.

What each produces and skips: `skills/conversion-runbook.md`, "Which build mode".

Record it as `Build type: full | poc` in PROJECT.md, `CONFIRMED` (`ASSUMED` = full, only when the user said "you
decide"; `Interview mode: auto` never picks `poc`). On `poc`: open `skills/poc-build.md` and follow it; the other
intake questions are not asked (its Skipped list). A project already past kickoff is not asked: no line = `full`; if
`--repair-intake` appended this question there, answer it `Unverified — how to verify: began before this question; no line = full`.
MXTK_INTAKE_EOF
}

# Just the question texts, "## N. " stripped. This is the unit sync-project.sh compares against
# a project's intake: the NUMBER is not part of a question's identity. Old Q2 ("licence/security
# constraints") is current Q6 with identical wording, and a number-sensitive comparison would
# report it missing and append a duplicate of a question the user already answered.
mxtk_intake_question_texts() {
  mxtk_intake_template | sed -n 's/^## [0-9][0-9]*\. //p'
}

# One question's full section, by its text (not its number), trailing blanks stripped.
mxtk_intake_question_section() {
  mxtk_intake_template | awk -v want="$1" '
    /^## [0-9]+\. /{ t=$0; sub(/^## [0-9]+\. /, "", t); insec = (t == want) }
    insec { print }' \
  | awk '{a[NR]=$0} END{last=NR; while(last>0 && a[last]~/^[ \t]*$/) last--;
          for(i=1;i<=last;i++) print a[i]}'
}
