# Skill: build-judge — judge the finished app the way a demanding product owner would

**Applies to:** any project on the Mendix CLI route, after the release build (Stage 6 `RELEASE CANDIDATE`, or
Stage 7 package start PASS), and small-app mode before its hand-over (`poc-build.md` step 9). **Run by:** `agents/judge-agent.md`, a fresh agent that did not build the app.
**Purpose:** one verdict a product owner can trust: **DEMO-READY** or **NOT DEMO-READY**, per aspect, with evidence
this judge produced itself.

**Why it exists.** Four unattended builds printed `RELEASE CANDIDATE`. The owner then found pages that ignored
their wireframes, stock sign-in pages, a module brief for 1 of 6 modules, an operator who could write status and
decision fields, a purchase approval with no four-eyes check, anonymous REST APIs, and partial passes reported as
green. Every one of those was graded by the agent that built it.

## The rules

1. **Fresh and independent.** The judge did not build, test or review this app, and gets no builder verdict in
   its brief. Build files (`STATUS.md`, `RELEASE-NOTES.md`, `STAGE6-CLOSE.md`, ui-review reports, GATE-LOG) are
   **claims to check**, never evidence. Failure it prevents: "S6 security 26/27 entities" copied into the verdict
   while the 27th entity was the one the operator could write.
2. **Re-run, never read.** Every grade cites evidence made in this session: a screenshot under
   `docs/judge/shots/`, a command with its output in `docs/judge/evidence.log`, a results line of this run.
   Failure: "journeys PASS (tests/results.jsonl)" when the newest run is from before the last model change.
3. **Denominators.** Every check ends on `N of M` (pages looked at of pages that exist, TEST-PLAN ids run of ids
   planned, entities checked of entities). `NOT RUN: <reason>` is legal; silence is not. Failure: "UI looks good"
   over 4 of 20 pages.
4. **The real roles, from the real start.** Sign in as each role's demo user (never MxAdmin to make a step pass),
   start at the role's home page and tap through. A deep link proves nothing about navigation. Failure: a journey
   that opened the offer form by URL passed, while from the day card the form showed another date for every user.
5. **Every negative needs a positive control.** "Operator cannot write Status" counts only next to "operator
   CAN write a field the operator owns" in the same probe; "API refuses anonymous" only next to "API answers with
   credentials". Failure: a 401 that every request got because the URL was wrong.
6. **Read-only on the build.** Work in a copy or a worktree; never apply, save, commit or push the build's model.
   Test data you create lives only in your own runtime (rule 8); list the records you made. Failure: a judge's re-run
   of the build's suite rewrote `tests/results.jsonl` in the build tree, so the build's next gate read the judge's run.
7. **Never print a password.** Credentials come from the environment or a gitignored file, never from committed test
   state. A committed file holding a usable password (e.g. `tests/state-*.json`) is a P2 security finding.
   Failure: a judge re-ran a registration journey from committed test state and activated a real account on a shared preview.
8. **Your own runtime, built from the commit you judge.** Never judge, probe or write to a shared, preview or
   builder-started runtime. Build the package yourself and start it on free ports with its own database (next
   section). Failure: a judged preview had been rebuilt with demo users and a seed-on-start constant; 37 model units
   differed from the commit, lists were seeded and journeys failed, and the verdict was about another app.

## Scale

| Severity | Meaning | Examples |
|---|---|---|
| **P1** | Blocks the demo: a person in the room sees it fail, or a control the business needs is missing | process cannot finish; a role cannot complete its task on a page (bare, broken or missing); a role's main task page bare or stock where its wireframe designs a layout; stock sign-in; key page empty on demo data (`works`); a role writes a field it must not; a role reads data the BRD or its own screens deny it, also when only a record id or file address gets there; four-eyes or another BRD control not enforced; anonymous access to data or a published API; secret in the repo; demo users or demo mode live in the release package; TEST-PLAN id failing or never run |
| **P2** | A visible defect the audience notices | craft-checklist miss; a wireframe divergence not CONFIRMED in the register that makes a task harder; any other page bare or stock where its wireframe designs a layout; missing index on a filtered attribute; commit in a loop; parity gap with no waiver |
| **P3** | Polish | wording, 4 px misalignment, an icon; a wireframe divergence a person CONFIRMED, with a reason, in the register |

**Wireframe divergence: the P1/P2 line.** P3 only when a person CONFIRMED it with a reason in `PROJECT.md` (a
`CONFIRMED` decision; an auto-mode `ASSUMED` one is the builder accepting its own deviation, rule 1). Otherwise, if it
makes a task slower or less clear = P2. A page left bare or stock where its wireframe designs a layout is never below
P2, and P1 when it is a role's main task page (X1 judge J-01: request detail, approval task and editor ignored their
two-column cards and line-item table). P1 also when a role cannot complete its task. Failure it prevents: the same
stock grid filed P1 by one judge and P2 by two others (X2, 2026-12-16), so the UI grade flipped on the severity call.

**Rubric against spec.** Where a person CONFIRMED in `PROJECT.md` that the spec wins over a line here, grade by that
decision and cite it. An undecided conflict is graded by this rubric and named as one in the finding.

**Aspect grade** (the renderer enforces the ceiling; the judge may grade lower, never higher):

| Grade | Ceiling rule |
|---|---|
| poor | any P1 in the aspect |
| fair | 0 P1, but more than 3 P2, any P2 under `security`, or a required check `NOT RUN` |
| good | 0 P1, at most 3 P2 (none under `security`), every required check run |
| excellent | 0 P1, 0 P2, every check run |

**Verdict (owner's bar): DEMO-READY = all six aspects at least good AND 0 P1.** Anything else is
NOT DEMO-READY, with the blocking findings listed first. An aspect not judged is NOT DEMO-READY (unmeasured).

## The behaviour review (right after the first complete version, before polish)

**When:** every module's rows are built, the check gate is 0 errors and the smoke set is green. Before polish, `--module all`, the final LOOK
and the release build. Its plan row: `brd-to-build-plan.md` Step 5.
**Who:** one fresh agent that built nothing, on a review runtime the lead starts for it ("Split it", 2); it does not follow "Before you start", which is the judge's. Its brief names the commit, the requirements,
the role users and where the password is read from; never a status or a builder's verdict. More than one app, or more modules than one
agent gets through quickly: several, "Split it" below.
It is moment 2 of `independent-check.md` (and 3, in a one-app project): that file's rules hold here, the expectations written from the spec before the app is opened first of all.
**What:** behaviour only, no looks. Each line ends on N of M, `NOT RUN: <reason>` is legal:
1. The main process, start to finish, as the real roles, from their home pages.
2. Every rule that says never, only, once, final or per user: try the breach (a second time, as the wrong user, in a second tab), next to its positive control.
3. Access outside the screens: what each role can read, change, create and delete by id through the browser client and the API, next to its positive control (`unhappy-path-testing.md` case 3).
4. The attack cases, where the app has money, personal data or credentials (case 15).
5. Every total, balance and count a screen shows, worked out by hand from the rows behind it.
6. Outages: each integration with the other side stopped, slow and late: intermediate status, retries and recovery as the spec says. None: `outages: no integrations`.

**Output:** `docs/progress/behaviour-review.md`, first line
`behaviour-review: process 9 of 9, rules 12 of 14, access 8 of 8, attacks 5 of 5, totals 6 of 6, outages 3 of 3, 1 P1, 2 P2, commit 1a2b3c4`, then per finding: what,
where, how to repeat it, which requirement. The lead fixes the P1s and P2s, the page look's too, in one batch: one build, one retest, each fix with a test that failed first, and only then
starts polish and the full run. No second behaviour review: the final check looks at the changed areas only (pre-judge item 5).

*Failure (two large builds, 2026-12): this review came last, after screen polish and the full test run. One fresh agent, under USD 5, found
3 serious faults that every other layer had missed.*

**The page look starts at the same moment, on the same commit**: every module without a valid LOOK yet, plus the shell reviewer
(`fast-look.md`, "Beside the behaviour review"). It is those modules' own LOOK, moved forward, not an extra round; the final LOOK stays
where it is, on the release commit. The lead does not wait for either: it goes on with other rows, and
reproduces and sorts findings as they arrive. It applies fixes only once the review and the look have both reported: one batch.
*Failure (a four-app build, 2026-12): one agent reviewed all four apps while the lead mostly waited, and found 0 P1 and 0 P2. The page
look started only after it, took a fraction of that time and found the only P1 and 10 P2.*

**Split it** (several apps or a large module set): one fresh reviewer per app or functional area, plus one for the processes that cross
them, all at once. A small app keeps one reviewer. An app reviewed when it was finished (`independent-check.md`, moment 2) is not reviewed again: that report is its part, plus what changed since
(`git diff <its commit>..HEAD`); what is left is the cross-app part, moment 3.
1. **The lead writes the split first**, from the requirements: every process step, rule, read, attack case and total is on exactly one
   reviewer's list, and what crosses apps is on the cross-app list. The lists only divide the requirements: each reviewer writes
   its own expectations under them, from the spec (`independent-check.md`, rule 3), and those are its M. It may add a requirement, never drop one.
2. **One review runtime per app**, started from that commit, shared by the reviewers who need it. Each has its own role users and makes its own
   records, named after its part (`RV2-...`). Nobody resets data, restarts or changes a setting while another works there; a check that needs
   that runs last, when all others are done. A trial runtime has 6 sessions: at most 5 at once per app, the cross-app reviewer and every
   REST call with a password included, and sign out after each role (`parallel-journeys.md`).
   The lead writes each reviewer's seat share in its brief, together at most those 5. No seat free: report `BLOCKED: seats`; do not retry.
3. **A total or a "nothing happened" check counts only the reviewer's own records**, or runs last: another reviewer's order is no finding.
4. **One file.** Each reviewer writes `docs/progress/behaviour-review-<part>.md` with the same first line for its part. When all are in, the
   lead writes `docs/progress/behaviour-review.md`: the same first line with every N and M added up and the same commit, one line
   per part, then all findings as reported. The lead adds no verdict, drops nothing and lowers no grade; two reports of one fault are one finding that names both.
   A part that did not finish stays in M as `NOT RUN: <reason>`.

Small-app mode has no separate one: its judge round follows the journey (`poc-build.md` step 9).

## The pre-judge gate (the lead's, before release, video or polish)

**Real incident (2026-12-23).** A build reported "all green" and made a demo video; only then did a judge ask the
questions below. Video excellent; works, UI and testing poor; REJECT with 3 P1: the documented start left 38 of 54 lists
empty, a stock sign-in page the spec asked for broke this rubric, and three checks behind "all green" were failing.

**When the plan is written** (Stage 4, `brd-to-build-plan.md` Step 5): compare each of the six aspects below, and any
rubric the project was given, with the BRDs and the spec. A line on which they disagree is a decision row in
`PROJECT.md`, asked like any other. End with the line `Rubric vs spec: 6 of 6 aspects compared, <k> conflicts` in `PROJECT.md`.
Failure: the spec named the identity provider's own sign-in page, UI check 3 calls a stock page P1, and nobody saw it.

**Beside the full test run and the final LOOK** (same commit, own runtime), agents that did not build the app (test-agent, review-agent)
do this, in this order. They are the independent testers: split the roles between them, no tester round before or after.
1. Start the release package with the command the README documents, on an **empty** database.
2. Before any test: as each role, open the home page and every list its menu shows. An empty one is a P1 until it is seeded or
   has its line in `tests/demo-coverage-skip.tsv`; a decision row elsewhere is not that line (field: this gate let such lists pass, the judge did not)
   (many roles or lists: `node bin/demo-coverage.js --started <run-dir>` counts them). Tests fill lists, so a count after them proves nothing.
3. **works** (aspect 3): main-process steps done as the real role, of steps.
4. **ui** (aspect 1, checks 1 to 3): pages without a P1, of pages built: the final LOOK's count, not a second look.
5. **testing** (aspect 4, checks 1 to 3): the tests of the code that changed since they last ran, by id
   (`node bin/journeys-run.js T-12 T-31`), then the role probes and the race: checks passed, of checks.
   After a behaviour review (above) with 0 open P1: only the probes and races whose code changed since its commit (`git diff <its commit>..HEAD`),
   plus its own findings; with no change there is nothing to repeat. The judge stays independent and does its own.

Write one line in `docs/progress/STAGE6-CLOSE.md` (one per app in a multi-app project):
`pre-judge: works 9 of 9, ui 20 of 20, testing 3 of 3, 0 P1, commit 1a2b3c4`
Any shortfall: fix, rebuild, repeat what failed and what the fix touches ("The release chain runs once", below).
Enforced: `gate-check.sh <project> 6` holds Stage 6 without the line, fails
it when the app changed after that commit in a fix no `re-run:` line names, and counts every TEST-PLAN suite itself; `bin/judge-video.js` refuses to record.
The judge treats the line as a claim (rule 1) and repeats the work.

### The release chain runs once

The chain: release build, start on empty data, every planned test (`node bin/journeys-run.js --module all`), one independent
final LOOK (`module-review.md`), pre-judge.
1. **Each item runs in full once**, on the commit meant to ship; finish the known fixes first. Until there is a `pre-judge:` line, the release build lays out the flows they changed: that goes in the same commit, or its own commit beside it after `fix` on the line (item 5).
   Tests, final LOOK and pre-judge run **side by side on that one commit**, each on its own runtime, database and mock service.
   Wait for all three, then fix everything in **one batch: one commit, one release build, one `re-run:` line**.
   *Failure: testers, final look, pre-judge and judge ran one after the other; each found a few small things, so small
   fixes made 6 release builds and 3 full runs.*
   **The planned tests run in parallel**: keep `--lanes auto`, the runner's default (at most 5 lanes: the trial licence has 6 sessions,
   one stays spare). One lane is allowed only with its reason in `STAGE6-CLOSE.md`: `one lane: <reason>`; the runner prints the line.
2. **After a fix, run again only what failed and what covers the changed code** (`testing-shape.md` §3 "The subject set"), with the
   smoke set (`node bin/journeys-run.js --smoke T-12 T-31`): the tests that touch the changed microflow or page, and the LOOK of the changed pages. Never the whole chain for a local fix:
   **a new release commit does not owe a full run.** *Failure: the tests a small fix touched were green on the new release commit; the
   full run was started anyway, 17 minutes, and its one red came from a mock the judge was using.*
   **A red the test caused** (a step's time limit, a user, day or mock shared with another run, pages rebuilt under the app) changes no
   app file: fix the test, run that id alone (`node bin/journeys-run.js T-09`); it needs no line and the other greens stand.
3. **A fix in shared code is no reason to run every id.** Split it into its kinds (theme, index, flow, access rule, demo data, menu), run the
   row of each in the subject-set table, and write which ones and why on the line. Every id only for that table's last row, with
   `global: <reason>` on the line. *Failures: two flows, four indexes and one demo date were called shared, and all 55 tests ran again (about 13 cover
   it); theme, menu script, column widths and one time field: all 40 tests and all 38 pages.*
4. **At most one more pre-judge round and one more LOOK round** after the first full pass, of the items that fell short and the pages that
   changed. Another needs a P1 from the round before; a later fix needs its `re-run:` line, not a new round.
5. **Every line keeps its N of N and names the commit it ran on.** One line per fix round in `STAGE6-CLOSE.md`, ids one by one:

`re-run: full 1a2b3c4, fix 5d6e7f8 (local: words of two empty lists), ran T-134, T-138, LOOK Portal_Home, commit 5d6e7f8`
`re-run: full 1a2b3c4, fix 9a0b1c2 (shared: Order read rule -> T-12, T-31, they read orders as each role), ran T-12, T-31, LOOK none: no page changed, commit 9a0b1c2`

`commit` is the build the re-run used. Nothing runs again because time passed: say what the fix means for the final
LOOK on the line, `LOOK <page>` (looked at again) or `LOOK none: <why>`, and its report stays valid; its old stamp stays.
An open P1 in that report also needs its new totals there, `Open totals P1: 0 · P2: n` in an addendum, or gate 6 stays at FAIL.
Gate 6 then accepts the full run for all other ids. It fails an app commit that no line names, a fix that does not come after the full run, a named test with no green run after
its fix, and a shared fix without its reason; it only warns about a shared fix that ran every planned id without `global:`. It cannot see that a fix called local was shared: the judge can.
*Failure: a build ran its whole chain 5 times, about 5 of its 11 hours, once after a change of two sentences on empty lists. The
repeats found no serious or medium fault that the first pass and the judge had not named.*

**"All green" needs its counts.** A status claim quotes N/N per test-plan suite (the `Kind` column): the newest run of each id, from the
full run and the `re-run:` lines after it. Wrong: `Tests: all green`. Right: `Tests: all green: journey 29/29, restart 1/1, lock 2/2 (1a2b3c4)`.

## Small-app mode (`Build type: poc`)

The same six aspects, scale and output, one round. No pre-judge gate. These have no or a reduced artifact in this mode:
- Architecture check 1: compare with `docs/light-plan.md` (entities, access, modules); without that file `N/A: no blueprint`. Still count orphan modules.
- Testing check 1: the ids are the steps of the one journey script; N of M steps run.
- Testing check 4 (parity): `N/A: small-app mode`.
- Testing check 5: re-run the fault cases of `poc-build.md` step 8, and case 9 (the package).

Never N/A: testing check 2, the reads by id included, and every check under `security`.

**The bar here is 0 open P1 and 0 open P2 under `security`**, not DEMO-READY (normal mode's bar): the app can be handed over while the
verdict line still reads NOT DEMO-READY. Every other P2 and every P3 goes into the hand-over backlog as "known, not fixed". How a
finding closes: `poc-build.md` step 9.

## Before you start: your own runtime

- Roles and the demo route: `PROJECT.md`, `docs/RELEASE-NOTES.md` or `README`, `tests/users.json`, the BRD actors.
  Write down which commit you judge (`git rev-parse HEAD` of your copy).
- Build: `bin/mendix-gate.sh build release --keep` in your copy (env the project names, e.g. `MENDIX_ENGINE` on 0.0.11, `MENDIX_METAMODEL` on 0.0.7; 0.9 reads neither;
  an `apps/<App>/` project: `MENDIX_PROJECT=apps/<App>/<App>.mpr bin/mendix-gate.sh build <App>:release --keep`, one
  package and one runtime per app).
  It prints the `app.zip` path. Start it: `bin/judge-app.sh start <app.zip> <run-dir> --env <file>`, the run-dir
  outside the copy. It unzips fresh (empty built-in database), picks free ports, and prints the base URL and the
  package sha256. Put the commit and the sha in `judge.json` (`commit`, `packageSha256`).
- Demo state: seed the way the project documents it (a demo-reset or seed script, a `CONSTANTS_*_DEMOSEED*` env
  line, a start-demo route). Users the package lacks are created the documented way (an MxAdmin script, the password
  in `<run-dir>/.mxadmin-pw`). Seeded runtime for the walkthrough and the video.
- Journeys run the way the project documents them. When they need an unseeded database, `judge-app.sh start` again
  on the same run-dir (a second fresh start); run them there first, then seed. Say in `evidence.log` which start
  each result came from. `bin/judge-app.sh stop <run-dir>` at the end.
- Model reads: in your copy `unset MENDIX_MCP_URL MENDIX_MCP_TOKEN; export MENDIX_MCP_PORT=<free port>`,
  `bin/mendix-serve.sh start` (it must say `listening`, not `deferring`), then `python3 bin/mcp-call.py read '<forms>'` (one
  call, closes its session). Never the `mcp__mendix__read` tool: that and an inherited URL read the lead's live model, not your
  commit. `mcp-call.py` refuses a server that has another project's model open; the tool cannot see that you work in another copy. Load `(skill 'mendix-review)` once. Forms: `skills/mendixcli-idioms.md`; never a form ending
  in `!`. No server possible: say `NOT RUN: model reads` and grade architecture from the scripts at most fair.
- Make `docs/judge/{shots,video}` and `docs/judge/evidence.log` in the copy. The package cannot be built or started:
  stop and report `NOT DEMO-READY (unmeasured): no own runtime`, never fall back to a shared one.

## The six aspects

Each aspect lists its required checks. A check's result is PASS / FAIL (with a finding) / NOT RUN: reason /
N/A: reason (this route has no such instrument, named in the parity table); `judge-report.js` refuses anything else.
A check not done in full is NOT RUN, never PASS: a part left out goes in its result, not only in `notRun`. Failure:
UI check 1 read PASS at "1280/900/390" while the 900 px compare sat in `notRun`.

### 1. UI (`ui`)
1. **Wireframe match**, every built page of `(documents 'Page 'M)` for every module, at **1280, 900 and 390 px**,
   reached by menu or button as the role that uses it. Open `design/wireframes/<Page>.html` (it links `../ds.css`)
   at the same widths and shoot both. Same regions, same order, same primary action, same tokens? Each divergence
   is graded by the P1/P2 line above (Scale). Denominator: pages matched of pages built; also wireframes with no
   page.
2. **Craft checklist** per page (each miss P2 unless it breaks a task): one grid; token spacing (no ad-hoc px
   gaps); filters on one line, aligned with the grid; tile rows with no orphan tile; tables right-align numbers
   with thousands separators; dates in the app locale; no duplicated action (same button twice); an empty state
   that says what to do; no white-on-white focus or hover; edit/delete shown only to a role allowed to use them
   (shown and refused = P1).
3. **Sign-in page** at 1280 and 390: app name, brand colours/logo, no stock Atlas image or "mx" logo. Stock = P1.
4. (Demo data moved to `works`: an empty inbox is a seed gap, not a UI defect.)
5. **Reference comparison**, when the brief names one (`JUDGE_REFERENCE=<repo@commit>`, e.g. the last DEMO-READY
   release): shoot the reference at the same screens (sign-in, each role's home, main list, inbox, editor, detail of
   an approved item; 1280 and 390 px) on its own runtime. Start **3 fresh sub-judges**; each sees every matched pair
   as `A.png`/`B.png`, which build is A shuffled per pair and per sub-judge, and answers per pair A, B or tie on
   visual quality only. Decode against the key. A sub-judge's run is won by the build with more pair wins. Record
   `pairwise` in `judge.json`. Visual = **better** when this build won 2 of 3 runs, **worse** when the reference
   did, else **same**. **A UI grade of good or better needs visual ≥ same**: worse caps UI at fair (the renderer
   enforces it; a UI P1 still caps at poor). No reference named: `N/A: no reference`. Failure it prevents:
   the absolute grade put lean-2 below lean in 2 of 3 runs while 3 of 3 pairwise judges preferred lean-2 (33 to 8
   pairs, X2).

### 2. Architecture (`architecture`) — from the model, not the docs
1. **Module split** vs `architecture/` blueprint: modules built of modules planned, no orphan module. Module
   briefs: `architecture/modules/<M>/module-brief.md` (or the build-plan section) N of M modules.
2. **Domain model** per entity `(entity-view 'M.E)`: calculated attributes used for sorting/filtering/reporting
   (P2) or where a stored value is needed; an index on every attribute a list filters or sorts on; association
   owner and delete behaviour fit the BRD (orphans or cascades that lose data = P1); no god entity (> 30
   attributes or > 8 associations: P2 with the count). `bin/mendix-gate.sh model-checks` lists the index gaps and the
   loops of check 3, read from the model; it does not see a sort by a click on a grid header, Java, or whether a hit matters.
3. **Microflows** `(loop-pitfalls 'M.MF)`, `(complex-microflows 'M 25 10)`: sub-microflows for repeated logic,
   error handling on every REST call and commit that can fail, no commit in a loop, no retrieve per iteration.
4. **Security model** `(security-view)`, `(role-matrix 'M)`, `(access-view 'M)`: every entity has rules; per
   role, every status, decision, approval, owner and audit attribute is read-only unless the BRD gives that role the
   decision (write = **P1**); page and microflow access match the roles that use them; separation of duties the
   BRD asks for (requester ≠ approver, four-eyes) is enforced in a microflow, not only hidden in a page.
5. **Integrations**: per call, auth, timeout, retry, idempotency key. Missing auth or timeout = P2; a retry
   without idempotency on a money or status change = P1.

### 3. Does it work (`works`)
**Demo data first**: as each role on the seeded runtime, every inbox, list and dashboard panel its menu opens has
items (`project-bin/demo-coverage.js --started <run-dir>`, installed as `bin/demo-coverage.js`, where the project has it; else count by hand, N of M pages). Count right after the start, before any journey runs. Each empty
list = P1 in `works` unless `tests/demo-coverage-skip.tsv` gives a reason; the report or counts are the evidence.
Failure: the CFO's empty inbox graded the UI poor (pr-lean2 judge 4). When the spec or the supplied demo data itself leaves the list empty (quote
the line; the builder's own ASSUMED row is not enough) and the page says so, only the record is missing: P3. Failure: a whole round was lost on
such lists, filed as P1 with the note "no fault in the app".
Pick the **main business process** from the BRDs/use cases (write which and why). Run it start to finish on the
running app, every handoff as the real role, from each role's home page, reading each result back as the next role.
Then one unhappy variant of the main step (reject, wrong state, over-limit). A step that cannot be done as the role
the BRD names = P1. Evidence: one shot per step, `works-<nn>-<role>-<step>.png`.

### 4. Testing (`testing`)
1. **Re-run** the build's journeys (`tests/`, the command its README or `package.json` gives) against the running
   app. Report `N of N TEST-PLAN ids run, K PASS` from this run's `tests/results.jsonl` lines. An id not run, or
   failing, is P1.
2. **Role probes**: for each role-gated action, as a role that must NOT do it, try it through the UI and through
   the client API in the browser console (`mx.data.action` on the microflow, `mx.data.commit` of a changed status
   on an object the page holds), each next to its positive control. A refused write that the UI merely hides = P1.
   Reads too: ask for the right user's record ids and file addresses as the other user (`unhappy-path-reference.md`,
   "Reads by id"), for every stored entity that user's role can read, children included: `N of M entities` per role; data beyond that
   user's own screens = P1.
3. **Race**: two sessions on one record (approve twice, submit twice). Double effect = P1.
4. **Parity with the mxcli route**: fill the table below, `ran in this build` with the evidence path. Refresh the
   upstream list first when `refs/upstream/master` exists (`git show refs/upstream/master:skills/conversion-runbook.md
   | awk '/^### Stage 6/,/^### Stage 7/'`, `git ls-tree --name-only refs/upstream/master project-tests/e2e/`); an
   upstream instrument not in the table gets a row. Missing equivalent with no `Waived` line = P2.
5. **Fault classes** (`unhappy-path-testing.md` § "The fault classes"): re-run on your runtime the stale-tab, two-session (rules marked
   `concurrent`), back-button, empty-database, bad-input, direct-URL and 390 px cases, and cases 8, 9 and 15 (a delete removes only its own
   row; the package's `Default.conf` has demo users, seed and dev passwords off; the attack cases for money, personal data and credentials, N of 5). Denominator: classes run of classes that apply. The
   build's own rows for them are claims.

| Upstream Stage 6 instrument | Mendix CLI equivalent | Ran in this build = |
|---|---|---|
| upstream/project-tests/e2e/journey-runner.js rungs 1, 4, 5 + upstream/project-tests/e2e/named-controls.js | `tests/lib.js` `step()` journeys per TEST-PLAN id, named positive control | newest run per id all PASS; control went red |
| DB assertions (OQL, rung 2) | `(app-query …)` on the running app, or the UI as a second role | the query and its answer, or a step that reads the row as another role |
| OTel trace (rung 3) | none on this route | `NOT AVAILABLE` (state it) |
| `unhappy-path-testing.md` cases | fault-class rows of TEST-PLAN.md, lib.js | their ids in results, re-run (check 5) |
| bin/exactly-once.js | app-rules race script (two sessions) | race test id in results |
| bin/link-proxy.js (backend down/slow) | backend stopped on purpose | backend-down test id in results |
| upstream/project-tests/e2e/monkey.js | monkey rules ported to a lib.js script, on demand | `N/A: on demand`, or the script and its run output |
| upstream/project-tests/e2e/page-audit.js | none: the LOOK | `NOT AVAILABLE`; LOOK covers |
| upstream/project-tests/e2e/full-app-walkthrough.js | `process-coherence-pass.md` (on demand) + this judge's aspect 3 | aspect 3 |
| module-review app-wide (ui-review, 0 P1) | same, review-agent | final-look mark, 0 open P1 |
| wiring sweep (upstream/project-bin/graph-sweep.sh) | `wiring-sweep.md` by hand | sweep mark, N of M |
| upstream/project-bin/verify-module.sh / upstream/project-bin/review-module.sh | `mendix-gate.sh build` + `(review-view 'M)`, `(role-matrix 'M)` | GATE-LOG rows per module |
| `mxcli test` unit tests | testflows: `bin/mendix-gate.sh test <Module>` | `test` row in GATE-LOG; `No testflows found` is PENDING |
| upstream/project-bin/mxcli-reports.sh pre-release block | `mendix app check` + `(diagnostics 'M 'error)` | release check row |
| security S-check | same + role-matrix/access-view | `STAGE6-CLOSE.md` line |
| report.json / test-report.html | `node bin/test-report.js` over `tests/results.jsonl`, then `bin/gate-check.sh <p> 6` | the page's "did not run" count, gate 6 output, re-run |
| a demo video | `bin/judge-video.js` (proof; a film to show is `record-demo-video.md`) | `docs/judge/video/` |

### 5. Demo video (`video`)
Last of the six to run: write `judge.json` with its `commit` and `ui`, `works` and `testing` graded first, or the recorder may refuse.
Write `docs/judge/video/script.json` (format: header of `bin/judge-video.js`): the main process as each key role,
one take per role, plus one unhappy take. Run `node bin/judge-video.js docs/judge/video/script.json`. It writes
`<take>.webm`, an `.mp4` when ffmpeg exists (else says so) and `video.json` with steps done of steps planned per
take. Watch at least the first and last frame of each take (`ffmpeg -ss`, or a shot step). A take that cannot
finish = P1 in `works` too; a visible error dialog in a take = P2.

### 6. Security and secrets (`security`)
1. **Anonymous**: with no session, `curl` the home page, `/rest/`, `/odata/`, `/api/` paths of every published
   service `(documents 'PublishedRestService)` names, and `/xas/` with `{"action":"get_session_data"}`. Data or an
   operation answered without credentials = P1; control: the same call with a demo user's credentials answers.
   Anonymous role enabled in `(security-view)` with access to business entities = P1.
2. **Published services**: every one has an authentication method other than none (P1 if none, unless the BRD
   says public).
3. **Secrets**: committed test state with a usable password (P2, rule 7); `git grep -nIiE 'password|secret|api[_-]?key|token|BEGIN (RSA|PRIVATE)'` over the repo and
   `git log -p` of the last 50 commits for the same; app model constants with a value that is not a placeholder.
   Report hits by file and line, never the value. A live secret = P1.
4. **Release package**: read the package's own `etc/configurations/Default.conf` and `etc/StudioPro.conf` (in your
   run-dir) and list every constant and setting they fix. The gate's release strip leaves `DTAPMode = P`, no
   constant override and no `adminUser.password`/`debugger.password`: a demo constant on, a dev key or a model admin
   password in the package = P1, `DTAPMode = D` = P1 (D is the dev runtime's, never a package's). Then, on your own
   runtime started with NO env file, sign-in as a demo user and as the admin with the model's password must fail.
   Failure: a judge read the model default (demo accounts off) and passed a package whose Default.conf held
   `"Core.DemoAccounts" = "true"`, `"Integration.ApiKey" = dev-key` and `DTAPMode = D`.
   **What the release does to the customer's data and libraries** (three questions, each with its count):
   - *Which stored entities, attributes and associations does this release throw away?* Compare the model that is live with the one
     you judge (each with its `mprcontents/`, so a `git worktree` of the live commit):
     `mendix legacy diff <live>.mpr <new>.mpr diff.json; grep -oE '"change":"Deleted","changeDescription":"(Entity|Attribute|Association) [^"]*"' diff.json`
     Each hit loses its stored rows or values when the release starts, also when the same name is `Added` beside it: made again is a
     new entity to the database, and only a rename (`Modified`, form `(rename! ...)`) keeps the rows. Failure (tried on PostgreSQL,
     0.9.0-beta): one row, entity removed and made again under its own name, 0 rows after the restart. The CLI warns (`CW8453`)
     only when both happen in one change; with a save between them nothing warned, and `(app-database-changes)` was empty. Report
     `N deleted, M with a decision in PROJECT.md`; a hit without one = P1. No live release yet: `N/A: first release`.
   - *Were the libraries checked for known holes?* Nothing here does it by itself. `NOT RUN` is the honest answer, and never "clean".
   - *Did the findings go down?* Compare the count per code with the last release, not a score: one new error hides behind ten
     cleared notes. A finding that is gone is not a proven fix: the rule may have stopped looking, or the page was deleted. Name the
     test or screen that shows the fix.
5. **Security level** production, `(security-view)`; access rules on every persistent entity (N of M).
   `python3 bin/model-impact.py access <app-dir>` lists the rules that lack a condition of the entity they lead to: try each by id as that role.

## Output

All under `docs/judge/` in the judged copy:

- `judge.json`: `{app, commit, packageSha256, judged, judge, base, aspects[{id, name, grade, summary, checks[{name, result,
  denominator, evidence[]}]}], findings[{id, aspect, severity, title, where, expected, evidence[], rerun}],
  parity[{upstream, ham, ran, evidence}], videos[{file, bytes, mp4}], notRun[], pairwise?{reference, pairs,
  runs[{build, reference, tie}]}}` (`pairwise` only with UI check 5: three runs, pair counts per run). Finding ids `J-01`…; `expected`
  cites the wireframe, BRD id or rule.
- `REPORT.html`: `node bin/judge-report.js docs/judge/judge.json` renders it (aspect table, verdict, findings,
  shot and video links, parity) and prints the verdict line. It caps a grade above its ceiling and says so; exit 0
  DEMO-READY, 1 NOT DEMO-READY, 2 invalid input.
- Your reply to the lead: the verdict line verbatim, the six grades, every P1 with its evidence path, and the
  `NOT RUN` list. Never "mostly ready" or "demo-ready apart from".

## Normal mode: the build is not done until the judge says DEMO-READY

Small-app mode has its own bar ("Small-app mode" above). In normal mode, on NOT DEMO-READY, the lead routes each
P1 and P2 back into the build loop as findings (the judge never fixes anything), rebuilds the release, and starts a **new**
fresh judge: a judge that saw its own earlier report grades the fix it hoped for.

**The next round judges what changed.** The new judge gets the new release commit, the earlier `judge.json` and the `re-run:` lines: claims
to check. It runs `git diff <earlier judged commit>..<new commit>` itself. **An aspect carries over only when no fix commit touched its code**, and
that diff shows it: the one exception to rule 2. Everything a fix touched is checked again: theme, page or wording -> `ui`; flow, entity,
access rule, setting or Java -> `architecture` and `security`; a test, or anything a test covers -> `testing`;
a page or flow a take shows -> `video`. In doubt it is touched. **Touched is not everything again**: for `ui` the pages, for `testing` the ids, role probes,
races and fault classes that the subject-set table (`testing-shape.md` §3) gives for **your own** reading of the diff, never only those on the `re-run:` line, plus the
smoke set, every id red or not run in the earlier round and every changed test. The others are carried: `14 of 40 run, 14 PASS, 26 (carried from <commit>)` is a
full check 1, not "never run". All ids only for a global change, or when one of yours is red and the diff does not explain it. On the new
package always: demo data and the main process (`works`), every earlier P1 and P2, security checks 3 and 4. A carried check keeps its evidence, its
`denominator` ending `(carried from <commit>)`. *Failures: the second round after three
small fixes repeated all six aspects, about 40 minutes. Its one new fault was in `ui`, which the change to the theme touches. Another ran all 40 planned
tests on an app that had not changed.*

**Only tests changed: judge only the findings those tests concern.** That is the case when this prints `ONLY TESTS CHANGED`, never by
anyone's reading of the diff:

```sh
git diff --name-only --no-renames <earlier judged commit> <new commit> > <run-dir>/changed.txt &&
  ! grep -vE '^(tests|docs|reports|design/ui-reviews)/|^(PROJECT\.md|CHANGELOG-HAM\.md|architecture/build-plan\.md)$' <run-dir>/changed.txt &&
  echo 'ONLY TESTS CHANGED'
```

Any path printed instead (model, theme, Java, script, setting, source, or one not named here), or a git error: this paragraph does not
apply, and the paragraph above brings every area the change touches back in. Otherwise the app is the one already judged:
1. Run on your own runtime each test id the test diff adds or changes, every test that uses a changed helper function, constant or selector, directly or
   through another helper (which use it unclear: all), every test that uses a changed users, mock, data or runner file (which use it unclear: all), and the `rerun` of every open finding under `testing` or that names one of them.
   Every other open finding stays open as written: nothing in the app changed that could close it.
2. Read the test diff, and `git diff --summary <earlier> <new> -- tests docs` (deleted files, a file turned into a link). **Count M again** from the plan at the new commit, never
   the earlier report's: a plan row, test id or assertion removed, skipped or loosened is a new `testing` finding, graded as an id never
   run, and closes nothing. Run security check 3 on the diff.
3. A change in `tests/demo-coverage-skip.tsv` owes the demo data check again; a decision added or changed, wherever the
   project keeps them (`PROJECT.md`, `docs/progress/DECISIONS.md`, a close file, `docs/`), or a line of the build plan other than a State
   cell, owes the check that uses it.
4. All else carries over, the four "always" items above included, `(carried from <commit>)`. No new video.

*Failure: the first round had two P1s, both about tests; the app did not change, and the second round judged all of it again.*

**While the judge runs, the judged commit is frozen**: no save, merge, model or theme commit on main. The lead may work off open P3s
meanwhile, on a server branch (`(create-branch! 'h-polish)`, `mendixcli-gotchas.md` "Helper branch flow works"), with the scripts on a git
branch: a server branch lives in memory and is gone when the server stops. NOT DEMO-READY: merge it into the one batch with the
judge's P1s and P2s. DEMO-READY: ship the judged package and keep the branch for the next release. *Failure this prevents: a
"small" P3 merged after the verdict makes a commit that nobody judged.*

**A serious finding blocks, whatever the verdict line says**, in auto mode too. Serious = a P1, or a P1 or P2 under `security`.
Commit `docs/judge/judge.json` to the build: `gate-check.sh <project> 6` FAILs while its newest report has one open. It closes with
a newer report without it; with `judge J-01 (<judged commit, 7 characters>): fixed, T-137` in `STAGE6-CLOSE.md`, that test green on
the final build; or with a person's CONFIRMED row in `PROJECT.md` naming both.
Small-app mode has no Stage 6 gate, so there the lead holds this bar (`poc-build.md` step 9); gate-check's last line, "Hand-over (small-app mode)", says while it is open. *Failure (2026-12-24): a judge filed "a
Limited member can read settings and files through the client API" as P2 and said DEMO-READY; the build shipped it.*
