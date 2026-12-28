# Contributing to this toolkit

Every rule in this toolkit was paid for by a real project hitting a real wall. If your project hit one (a bug, a
workaround, a pattern that saved a day, a toolkit script you had to patch locally), **we want it, in whatever shape you
have it.** The bar for getting something in the door is low on purpose: *it happened and you wrote it down.* Review and
polish are the maintainers' job, not the contributor's.

Why so eager: the same bug in one script was found and patched locally in **two different projects, weeks apart**,
because sending it back felt like a chore. A lesson that stays in your project helps one project; here it reaches all
of them on the next `git pull`.

## Something in the toolkit or the Mendix CLI is wrong

Log it in your project with `bin/file-bugs.sh --add ...`; the rest is in `skills/upstream-feedback.md`. The script drafts
a redacted report and a link to the new-issue form. It has no code to send one: a person reads it and sends it.

## Three lanes, by friction

**Lane 1, the inbox (the default).** Copy `contrib/inbox/TEMPLATE.md` to a new file in `contrib/inbox/`, fill in the
lines at the top, paste what you have (a bug-log entry, a diff, three sentences, terminal output) and open a PR. No
quality bar: nothing loads an inbox file and no skill routes to it, so a wrong entry cannot hurt a project. Triage moves
an item into `skills/` or `bin/`, where the review happens, and deletes the inbox file in the same commit. The inbox is
a queue, never an archive; `bin/triage.sh` lists what is in it. No GitHub account: mail the draft to the person who gave you
this toolkit.

**Lane 2, the harvest script.** From your toolkit clone:

    bin/harvest-learnings.sh <project-root>

It collects what gets lost otherwise (bug-log entries, promotion tables in `PROJECT.md` and `CLAUDE.local.md`, local
patches to installed scripts) and writes inbox files. Read them, commit, open a PR. Run it at least at project wrap-up;
the wrap-up checkpoint asks for it.

**Lane 3, direct PRs.** If you know the target file, change it. Then the full bar holds: for `bin/` and `project-bin/`
the rules in `CLAUDE.md` "Shipping an instrument"; for a guide, `CLAUDE.md` "Adding new skills", including the routing row.
A new rule names the command that would prove it wrong; a changed script brings the test that fails without the change.
A plan for later says three things: what exists already, what starts it, and how you know it is done.

## Two rules in every lane

1. **No client data.** No client or vendor names, codenames, person names, internal hosts, real local paths. Write
   `ClientX` and `/path/to/project`. `bin/check-no-client-data.sh` runs in CI, and as a pre-commit hook once you have run
   `bin/install-hooks.sh` in your clone. It cannot know your client: read your own diff. Replace a name by hand, line by
   line: a search-and-replace leaves sentences that still point at the client, and breaks code that shares the word.
2. **Say where it happened.** Name the field context, what you saw, and the verbatim output for a bug. "I think" is fine
   to send, but label it a hypothesis, not a finding (`skills/tool-output-is-not-ground-truth.md`).

## What happens to your PR

CI runs the mechanical checks and the fixtures. An agent or person who did not write it reviews it (`CLAUDE.md`
"Merging a PR"). Its size, the Impact table and the tests it owes are in `docs/RELEASE-PROCESS.md`. It is always merged as
ONE squashed commit: the repository is public, and an earlier commit on the branch can still hold a name that a later one
took out. A direct PR brings its own line in `CHANGELOG-HAM.md`, and CI checks that it is there; for an inbox file the line comes when
the item is moved. The line credits your project: a project or team name, never a person's name. Projects get it with `git pull` and `bin/sync-project.sh`.
