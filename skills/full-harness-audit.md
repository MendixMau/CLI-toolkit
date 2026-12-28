# Full audit: "does everything actually work?"

**Applies to:** a Mendix CLI project with a running app, Stage 5 or later, or an app you audit (`existing-app-assurance.md`).
**Purpose:** answer that question with every module and every role really walked, in one pass, and with a report that says what was not.

**When:** someone asks for "a full test", "test everything", "a click-through of the whole app", or doubts a report that says "end to
end". Not for one module (`module-review.md`), and not for the verdict on a finished release (`build-judge.md`, by a fresh agent).

**What it prevents.** One module was walked with a real browser, one action of a second was tried, four modules and three of the four
roles were never opened, and the report said "the e2e test". In the same project two checks stood in the gate's reading list and had
never produced a file. **Listed is not run.**

## 1. Before you start: the card

A big run that finds out halfway that a password or a record is missing has lost its tokens. Post this card first, at most 15 rows.
Check every row yourself that a command can check; ask the user only the rest, at most three per message, the one that blocks
most first, the way `interview-protocol.md` rule 2 says (what it is, why now, what happens without an answer).

| Row | Green when |
|---|---|
| App | it answers on its address, and it is built from the commit you will name |
| Roles | every role has a demo user that signs in: `N of M` |
| Data | the records the walk needs exist, and you know how to put them back |
| Inputs | the test plan, the wireframes and the last report exist, or the row says which does not |
| Scope | the numbers that "full" means: `N modules, M roles, K pages, P planned tests` |
| Done means | the file it ends in, and what counts as good enough, agreed with the user |
| Mode | attended or not, and until when |

A red row: solve it, or the user waives it with a reason, which goes into the report. Unattended, a red row that a command measured
stops the run; it is never assumed. One role without a demo user does not: the run goes on, and that role is reported as not walked. Small requests need no card.

## 2. Three checks that sound alike

| Check | Its question | What only it finds |
|---|---|---|
| The look, `module-review.md` stage 4 | Does this page look right and make sense? | a Save that failed without a message; a page nobody can read |
| `wiring-sweep.md` | Does everything you can press on this page do something? | a button without an action |
| `process-coherence-pass.md` | Do the pieces form the process the requirements describe? | a correct microflow that nothing calls |

None replaces another. In a normal build the second and third are on demand. In a full audit you run all three, for every module.

## 3. The run, in this order

1. **Read what is owed, then look for the files.** `bin/gate-check.sh <project> 5` and `6` name every owed check. For each one: does its file
   exist, is it newer than the last model change, does it say `N of M`?
2. **The mechanical checks:** `bin/mendix-gate.sh check`, `build`, `lint <Module>...` and `test`. Unit tests that do not exist are PENDING, not green.
3. **`process-coherence-pass.md`, before any clicking.** A walk through modules that do not connect proves little.
4. **Every planned journey:** `node bin/journeys-run.js`, all modules. Read each step's line in `tests/results.jsonl`, not only the total.
5. **Every page per role:** `bin/fast-look.sh`, then the look by a person or a fresh agent. `node bin/demo-coverage.js` for lists that are
   empty for one role.
6. **`wiring-sweep.md`** on every module.
7. **Each role with other rights signs in itself** and walks at least the journey that differs most for that role.
8. **What people do to data:** the integrity pack (`data-integrity-pack.md`) and the cases of `unhappy-path-testing.md`.
9. **Behind every "it works" stands a stored row or a log line:** `(app-query "…")`. Only seen on the screen: say so in that row.

The app does something wrong: write it down with the steps and go on. Do not walk around it in silence, and do not repair the app during
the audit. A check script that is itself broken is another matter: `finding-disposition.md`.

## 4. The report

`reports/test-report.html` holds the planned tests. Add one page for people with `e2e-evidence-report.md`: by role, then by journey. Its
first line is this one, filled in:

`<N> of <M> modules and <P> of <Q> roles walked in the running app, commit <sha>; <T> of <U> planned tests run; not done: <list, or none>`

- Without that line the report is **UNREVIEWED**, whatever its colour.
- "Full" and "end to end" only when N = M and P = Q. Otherwise name the part that was walked.
- **A finding that turns out to have another cause is corrected where it stands,** with the first text kept beside it: "first read as:
  …; it was: …". A second report with the right cause leaves two answers.
- Findings go to `docs/improvement-register.md`; `finding-disposition.md` ends the run, `test-result-audit.md` checks the testing itself.
