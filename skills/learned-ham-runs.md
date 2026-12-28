# Learned from the HAM build runs: process traps the gates did not catch

**Applies to:** requirements-driven and greenfield builds on the Mendix CLI route (seen on 11.16.0 and 11.16.1; process
lessons, not CLI forms). Open kit fixes: issues #40 to #44.
**Purpose:** the process failures that cost graded points in real HAM builds (one-app and four-app runs,
a hidden acceptance bench, fix rounds that receive only failing check names). Each one passed every gate the
kit had at the time. Read it at Stage 5 start (sections 1-3) and before you write any READY line (sections 4-7).
The CLI traps of the same runs are in `mendixcli-gotchas.md` and `mendixcli-traps.md`. This file covers only how the work was run.

## 1. "PASS: nothing owed" means "not checked"

`bin/gate-check.sh` prints `Obligation <ob> PASS — no module has been opened for work yet; nothing owed (<skill>)`
for each module-scoped obligation (`look`, `journeys`; see `bin/lib/obligations.tsv`) when no
`architecture/modules/*/` folder exists, even when the app already has pages. It always exits 0.
Find these lines with `grep 'nothing owed'` (issue #40).

- **Failure.** In a four-app build, 65 page scripts existed while the gate showed PASS on every per-page duty.
  Nobody did a LOOK or compared any screen with a prototype. The audit then found whole prototype sections missing
  on every audited screen.
- **Rule.** If any page exists and the gate prints "nothing owed", the LOOK (with the prototype comparison) and journeys are still
  owed. Run them as `module-review.md` describes, and treat the gate line as FAIL in your
  status. A gate that exits 0 is not a verdict. Read each line.

## 2. Supplied prototypes are the design target: open them before the first page

The kit only knows its own `design/prototype.html`. A `prototypes/` folder supplied with the spec gets
`prototype-look N/A` and is never opened by anything (issue #42).

- **Failure.** Four apps, 0 reads of any prototype file by the lead or by 4 helpers, and design CSS in 2 of 65 page
  scripts. The helpers' briefs never named a prototype. The bench had no visual check, so nobody noticed.
- **What worked.** In the rerun, an owner-signed plan mapped every screen to its prototype file before Stage 5.
  25 of 28 screens then scored 4 or more on the LOOK.
- **Rule.** At Stage 3, write a table that maps each screen to its prototype file. Each helper brief names the
  prototype file for every page it builds. The page's LOOK compares the built screen with that file, section by
  section. Journey screenshots opened to debug a function are not a LOOK.

## 3. A hand-written brief is a new source of contradictions

- **Failure.** A lead wrote its own build brief instead of the kit's planning artifacts. One line said intake
  "takes the full card number", but the spec said card numbers are masked everywhere. The bench typed the
  masked form, intake rejected it, and every journey stopped at step 1. The first grade was 11 of 52.
- **Rule.** Every data or business-rule line in a brief you write for helpers cites its spec line. Before you
  dispatch, grep the spec for MUST / never / only rules on each field the brief mentions. A brief line that the
  spec does not support goes in as ASSUMED in PROJECT.md, not as an instruction.
- "Requirements-driven" does not mean skipping to Stage 5. Run `bin/gate-check.sh <root> build-ready` before the
  first model script. In the failing run, kit init and the first build code landed in the same commit (issue #41).

## 4. Before READY: run what the acceptance will run

The bench graded a clean clone, built and freshly started. The arm's own gates checked only that the model
compiled and that its journeys passed.

- **Failure.** First grade: 120 secret-scan hits (generated Java proxies in git history), axe colour-contrast
  findings on 14 screens, and Lighthouse accessibility below 90 on 5 screens. None of these were in the arm's own
  gates. All were fixed in one fix round once the arm ran the same checks.
- **Rule.** Before any READY line, run: axe (serious and critical, 0 per screen), Lighthouse accessibility (90 or
  more), a secret scan over the whole git history, a build from a fresh clone, and the access matrix against
  freshly started apps. Do not run them against apps that have been warm for hours. Keep
  `app/javasource/*/proxies/` out of git: the build regenerates the proxies, and once committed they stay in history (issue #43).

## 5. Per-app tests against stubs miss cross-app defects

- **Failure.** Four apps each passed their own tests against stubs. Only the cross-app run found these defects:
  every app on localhost used one session cookie name, so signing in to one app dropped another (`mendixcli-traps.md`); a signed-in user
  without the page's role looped between the page and sign-in; and a session cap forced users out.
- **Rule.** In a multi-app build, run the cross-app journeys against all real apps, started together on one host,
  before READY. A passing per-app suite says nothing about shared cookies, sign-in or session limits.

## 6. A fix-round check must reproduce the failing check

- **Failure.** The bench reported "expected allow, got deny" on one screen, for a different set of users on each
  run. The fix round wrote its own concurrency check, which passed 20 of 20, and marked the item fixed. The bench
  failed it again, including on the first screen read after a fresh start. In the same round a journey step
  regressed; it had passed earlier only through timing, and only the full-suite rerun caught it.
- **Rule.** Before you mark a fix done, reproduce the failure in the shape the failing check reported it: same
  users, same order, and a fresh start when it says so. Show it failing, then passing. After a fix round,
  run that check and the tests of the changed code (every journey through it, not only the fixed item). In the Stage 6
  judge and fix rounds the full suite runs once: it catches a regression like the one above (`build-judge.md`, "The release chain runs once").

## 7. Proof the gate can count, and a closed loop

- **SSO is proven only through the real identity provider.** One run counted journeys signed in as dev demo users
  that were not in the committed model. SSO itself was proven only after the identity provider accepted the
  app's redirect URI, which was an outside dependency. Ask for that registration at Stage 5 start.
- **Tests outside `tests/results.jsonl` do not count.** A run wrote its UI checks as standalone scripts and its
  REST checks in another language. `gate-check 6` had nothing to read and could not pass. Write every check through
  `tests/lib.js` (`step()` / `record()`), or append lines in its format (`{t, run, id, status}`, id = TEST-PLAN id).
- **Close the loop even in a one-session run.** In both one-app runs, `docs/progress/RESUME.md` was still the
  starter scaffold at the end ("No session has closed the loop in this project yet"). Overwrite it per
  `close-the-loop.md` before you stop (issue #44).

## 8. Runtime and route traps from the same runs

- **An HTTP call to another app inside the writing transaction (V 11.16.0).** The call goes out before the
  write commits, so the other app (and any GET it makes back) sees nothing. Send from a separate job, with one
  microflow per message in its own transaction.
- **A `MutationObserver` in `theme/web/index.html` that writes on every mutation freezes the page** (for example,
  setting `document.title`). Guard the write (only when the value changes) and debounce it.
- **Check who answers the port.** In one run, another local project's container already held the identity
  provider port, so the stack's own container could not bind it. Map it to a free port in a git-ignored compose
  override, and have the app read the URL from the environment.

## 9. Where the test time goes (numbers behind `mendixcli-build-loop.md`)

- **Browser passes, not builds.** Pilot fix round: builds 3 to 6 s, browser tests 31 to 56 min per arm. On a running 0.x app
  `start-app!` reloads in 7 s (page), 20 s (domain), 0.4 s (SCSS); 11.16 packages and restarts.
- **Unit tests with no default set** (`testing-shape.md` §3, #274): 143 minutes of them found stale strings, not one logic bug.
- **Full runs per row.** One row was built in 35 minutes and tested for 90 (six full runs started), while the "full" run left
  out the restart, row-lock and health proofs.
- **The start on an empty database.** A fresh-clone run found an after-startup flow that failed there ("The password cannot be
  empty", exit 101) which every start on the build's own data had hidden.
- **On-demand passes.** In four build studies (one build per cell) the sweep, integrity, coherence, monkey and separate unhappy passes found
  nothing the first run of each journey, the access probes or the judge had not.
