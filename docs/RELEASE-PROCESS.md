# How a change gets in, and how a release is made

For who maintains this toolkit or reviews a pull request. How to **send** something is in `CONTRIBUTING.md`; the review
itself, its verdicts and the `Review:` line are in `CLAUDE.md` "Merging a PR". This page holds the rest: what triage asks,
which test a change owes, the size of a pull request, the Impact table, the time a check may cost, and the release.

Everything goes to `main`, through a pull request. There is no release branch.

## 1. How something arrives

| Way in | What it must carry | What happens |
|---|---|---|
| **Inbox file** (`contrib/inbox/`, written by hand or by `bin/harvest-learnings.sh`) | the lines at the top of `contrib/inbox/TEMPLATE.md`; no client data | `bin/triage.sh` lists the files with their age and size. Triage moves the content to its place and deletes the file in the same commit |
| **Issue** | a bug: the exact command and output, and the `Toolkit release:` line of `bin/sync-project.sh`. An idea: the failure it prevents | it gets a pull request, a question, or a reason why not |
| **Pull request** | a finished change, the template filled in, its line in `CHANGELOG-HAM.md` | CI, an independent review, one squashed commit |

## 2. What triage asks

Read the text first, the diff second. If the text does not say it, ask; do not guess.

1. **Complete?** Every piece in the same pull request: the routing row of a new guide, the test, the step that makes a file somebody reads.
2. **Does it belong here?** Useful for any project, not one; nothing that reads a BRD sits in `pipelines/`; no second guide for a job that has one.
3. **Tested?** At the level of section 3.
4. **Seen in the field?** For a script: a real project it ran on, and what it measured (`CLAUDE.md` "Shipping an instrument").
5. **Clean?** No client data, one purpose, a changelog line.

A good idea in a poor shape becomes an issue that keeps the idea and its evidence. A pull request with client data is closed
and its branch deleted, never repaired in place.

## 3. Test tiers

| Tier | What | Who | Owed by |
|---|---|---|---|
| **T0 read** | read the test that covers the changed file and repeat its searches by hand | author | every pull request |
| **T1 scoped** | the tests that name the changed file, one by one; `bin/render-routing.sh --check` for a routing change | author, within the limits of `CLAUDE.md` "Testing this toolkit" | a change in `bin/`, `project-bin/` or a table under `bin/lib/` |
| **T2 field** | the script run on a real project: what it measured, on which release, without names | author | a new or changed check, a rule that blocks |
| **T3 all** | both suites, `tests/run-tests.sh` and `tests/wave2/run-all.sh` | CI, on every pull request | nobody by hand, unless the owner asks for it |

A changed line of prose or a routing row needs T0. A gate, a parser or an exit code needs T1 and T2. A template or a workflow
needs T0 and one try, with its output in the pull request. Write down what did **not** run.

CI runs more than T3: the cross-platform smoke on Linux when `bin/`, `project-bin/` or `tests/` changes (macOS and Windows on Mondays, or by hand),
and after a merge that touches the scripts the canary, which builds a small app. Look at the canary after your merge.

## 4. Size

At most **10 files and 400 changed lines**, without test input, captured output and `CHANGELOG-HAM.md`. Over it: split, or
stack the parts so that each is green alone. If it cannot be split, say in the text how large it is and why;
the reviewer may still ask for a split. One purpose per pull request: a guide, a script and an inbox file are three.

## 4a. The Impact table

Every pull request that changes more than the inbox fills the table of `.github/PULL_REQUEST_TEMPLATE.md`. The reviewer checks
every row against the diff and corrects it. "None" and "NOT RUN: <reason>" are answers, an empty row is not. Why: three
pull requests were once reviewed while nobody had said what they cost. One added a step for a person, one added 1 to 11 seconds to every
write; both were found by chance (2026-10-15, in the older toolkit).

1. **Process:** each new step for a person, gate, thing that can block, or file a stage must make.
2. **Dependencies:** each shared file, and for a file that is read, the step that always makes it.
3. **Context cost:** the output of `bin/render-routing.sh --check` before and after, when an always-loaded or routed file changes. An estimate is a finding.
4. **Behaviour:** did an agent do better with the text than without it? Expected for always-loaded text and agent files, useful for other guides, `n/a` for scripts only.
5. **Runtime:** measured seconds, or `n/a`. A new or wider check, gate, obligation or test step has a `Time cost:` line, for the budget below.

✗ "Small, a few lines in one guide." ✓ "Always-loaded words 50,611 before and after, `render-routing.sh --check` on both."

**Per-row budget:** what the toolkit makes one build-plan row pay. It may go down freely, up only on purpose.

| Measured in eight field builds, December 2026 | Median | 9 of 10 under |
|---|---|---|
| Model check after a row | 10 s | 14 s |
| Full MxBuild | 37 s | 46 s |
| Package start | 18 s | 22 s |

Source: `docs/HAM-VS-MXCLI.md` section 1, on Mendix CLI 0.0.7. The whole time per row, with the agent's own, was never measured here.

1. A change that makes a write or a row dearer says how much, and what it takes away or makes cheaper for it (`offset`), or it has the
   owner's yes. The merge's `Review:` line repeats which.
2. A check per module or per stage goes before a check per row.
3. The reviewer measures again, on the scripts that run in every row or gate: `project-bin/row.sh`, `project-bin/row-close.sh`,
   `project-bin/mendix-gate.sh`, `bin/gate-check.sh`.

## 5. Release

A release is a dated tag on `main`, `vYYYY.MM.DD`. There is no fixed day; the owner decides. The releases so far are in `docs/releases/`.

1. A pull request with the notes in `docs/releases/vYYYY.MM.DD.md` and, below the last change in `CHANGELOG-HAM.md`, the line
   `## vYYYY.MM.DD`. The release holds every line between it and the release line before.
2. The notes are for somebody who decides whether to upgrade: what is new, the steps, **what changes for an existing project after
   `bin/sync-project.sh`** (a gate that can now fail, another exit code, a renamed script), known limits. Each claim goes back to a
   changelog line or a pull request.
3. Before the merge: CI green on the last commit, the cross-platform smoke by hand on all three systems (`workflow_dispatch`), and
   `bin/check-no-client-data.sh` with the maintainer's own list of names, because CI does not know the names.
4. After the merge: tag the squashed commit, push the tag, make the GitHub release with the notes as its text.

A tag never moves and is never deleted. A bad release is repaired forward: revert the commit, add a changelog line, tag again.

**Which version is a project on?** `bin/sync-project.sh` prints `Toolkit release: vYYYY.MM.DD`, with `-3-g<sha>` when the clone is three
commits further. To upgrade: `git pull` in the toolkit, then `bin/sync-project.sh <project>`, after reading the notes. To stay on a
release: `git -C <toolkit> checkout vYYYY.MM.DD`.
