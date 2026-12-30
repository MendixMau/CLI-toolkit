# Testing a module — the shape, and how each part lies
**Applies to:** any Mendix CLI 11.16 project with a runnable app.

Two jobs. **(1)** Say what testing a module means, so it is the same thing every time. **(2)** Carry
the **false-green register** — the confirmed ways a test reports green while the feature is broken,
and the guard for each. Job 2 is why this skill exists; if you shorten it, do not shorten §4.

**Read the owner, not a copy here:**

| Need | Read |
|---|---|
| Playwright harness setup, widget discovery, suite structure | `e2e-harness-base.md` (shared toolkit) |
| DB/OQL assertion mechanics | `e2e-harness-base.md` § "DB assertions" |
| The run → fix → re-run loop shape | `qa-loop-goal-pattern.md` (shared toolkit) |
| What is worth a unit test, and how one can be green while broken | `unit-test.md`; incidents: `testing-shape-detail.md` TS-15 |
| Unit-test syntax and the runner | Native testflows (Mendix 11.18+), run by `bin/warm-app.sh test <Module>` on the warm app, or `bin/mendix-gate.sh test <Module>` with no app up: form and exit codes in `mendixcli-gotchas.md`. |
| Non-pipeline app, à-la-carte assurance | No route in this fork: `query-the-model.md`, then `module-review.md` |
| Why a green UI report can still be lying | **§4a below** — merged in, no longer a separate file |
| The deep five-rung version of "prove it", with per-rung non-vacuity controls | `journey-proof.md` (shared toolkit) |
| Unhappy paths: the fault classes as rows of the test plan, once for the whole app — requirement-cited cases, house-rules fallback for UNSPECIFIED, GAP counts with a denominator | `unhappy-path-testing.md` (shared toolkit) |
| Requirement traceability the suite asserts against | `coverage-ledger.md` (shared toolkit) |
| Why `$?` and tool output are not evidence | `tool-output-is-not-ground-truth.md` (shared toolkit) |
| Does the whole journey hang together, not just each piece — a different axis, not a fifth rung | `process-coherence-pass.md` (shared toolkit) |
| The full build→gate→prove→look→confirm→next loop this shape plugs into | `module-review.md` (shared toolkit) |
| "Will this page hold N users": on request only, outside the module shape | `load-test.md` (shared toolkit) |

`e2e-ui-test-honesty.md` has no shared copy: §4a here is canonical (history: `testing-shape-detail.md` TS-1).

---

## §1 — The shape

**Every module gets two things. Two more are optional.**

| | Part | Answers | Always? |
|---|---|---|---|
| **UI** | Playwright walks the screen | Can a person complete the flow? | **yes** |
| **Data** | OQL / DB assertion | Did the write actually land? | **yes** |
| **Unit** | testflows, `bin/warm-app.sh test` (none = PENDING) | Is the logic right on its own? | optional |
| **Trace** | OpenTelemetry spans; no Mendix CLI equivalent, use `(app-log 'error)` | Which microflow fired, and did any activity error? | not available |

That is the whole vocabulary. **No tiers, no numbers, no depth levels.** If you meet `T0`–`T4` in a build plan, that is the **other**
scheme, at per-script grain. It is unrelated to this skill and is not being renumbered.

**Why UI and Data are both mandatory.** They fail differently. A screen can look correct over a write
that never landed; a row can land while the screen is unreachable. Neither substitutes for the other.

> **"Data" means *check the source of truth*, not *always query a database.*** Plenty of modules have
> no database rows to assert on — read-only screens over REST, non-persistent DTOs, modules whose
> entities are all non-persistent. **Do not force an OQL query onto them; it will pass vacuously,
> which is the exact failure §4 exists to prevent.** Assert against whatever the real source is:
>
> | Module shape | The Data assertion is |
> |---|---|
> | Persistent entities, a write happens | OQL **count delta** or a fresh unique key |
> | Read-only screen over REST / non-persistent DTOs | compare the screen against the **upstream response** (e.g. `pagination.totalItems` vs rendered rows) |
> | Neither is reachable | **say so on the row, and name the query that proves it** — e.g. `(entity-view 'M.E)` per entity showing N/N non-persistent, with a date. An absent Data assertion must be *documented and evidenced*, never silently missing. |
>
> Field case (a fully non-persistent REST module): `testing-shape-detail.md` TS-3.

**Why Trace exists at all.** A correctly configured import-mapping activity that silently does not
run is invisible to `(microflow-view 'M.MF)`, to `(diagnostics 'M 'error)` and to the gate build. The UI
is green, the page renders, the list is simply empty. Trace is the only instrument that sees it; on Mendix CLI
there is no OTel equivalent, so read `(app-log 'error)` over the action window and say on the row that Trace did not run.

---

## §2 — Who chooses the optional parts: the customer, at intake

**Ask once, at project intake — not once per module.** It is intake question 13 (`intake.md`,
written by `bin/init-project.sh`, appended to older projects by `bin/sync-project.sh
--repair-intake`). Record the answer in `PROJECT.md` as a CONFIRMED decision like any other.

> **The intake question.** Every module gets UI tests and database assertions as standard. There are
> two optional additions, both with a real cost:
>
> - **Unit tests** — check a microflow's logic on its own. Native testflows (Mendix 11.18+).
>   **Project default: no.**
> - **Trace (OpenTelemetry)** — see inside the running app: which microflow fired, and whether a step
>   errored even though the screen looked fine. Worth it where a module **calls out** to something —
>   a REST call, an import mapping, external data — because that is where failures get swallowed.
>   No Mendix CLI equivalent: not offered; `(app-log 'error)` is the fallback.

**Trace is not offered on Mendix CLI; Unit is (testflows, 11.18+).** When Unit flips to yes, and the unit
false-green rows: `testing-shape-detail.md` TS-15.

**A module may declare its shape; it may never leave it blank.** Same discipline as "a step may say
*not built*; it may never be *absent*".

**Declared in the build plan**, per module, alongside the base set (§3).

Why Trace mattered (2 of 3 bugs in one fan-out found by Trace alone): `testing-shape-detail.md` TS-4.

---

## §3 — When it fires: the base set is done

**"When the module is finished" is not a usable trigger.** Modules are never finished — they are
improved, fixed and extended continuously. Any trigger phrased as *absence of remaining work* never
fires on a module anyone is still touching, which is every module that matters.

**So the trigger is declared in advance.** The module's build plan names a **base set**: the scripts
that constitute its base logic. When every script *in that named set* is done, testing opens. Scripts
added later do not move the goalpost, because the goalpost was placed before they existed.

**Guard — the base set must cover the module's coverage checklist.** That checklist is the agreed
definition of done (`iterative-build-loop.md`). Without this anchor someone declares two scripts
"base", earns a green suite, and the module isn't built.

**After the base set: re-run what the change touched — once — and nothing else.**

> **Before any test run after the base set, ask:** *does this run prove something the artifact in
> hand (journey report, screenshot, diff) does not?* If you cannot name what it would show, do not run it.

**The subject set.** A re-run covers the tests whose *subject* the exec'd script(s) changed — the
merged branch is the change list; its lane (UI-only or logic) follows from what it changed:

| Changed in this exec | Its subject set — re-run these, only these |
|---|---|
| A microflow, nanoflow, Java or JavaScript action, constant, mapping or consumed service | the tests that reach it: follow `(usages 'M.Flow)` up, caller by caller, to every page, scheduled event, queue, workflow, entity event handler, calculated attribute and published REST or OData operation; search `javasource/` for its name too, `usages` does not see that. Race and scheduled-run tests included |
| A page or snippet | the journeys and the LOOK of every page the change reaches: the page itself, and every page that embeds a changed snippet, in any module |
| A layout, the navigation or a menu script | the smoke set; per role, at 390 and 1280: sign in, open every menu item, sign out; LOOK, at 390 and 1280, at one page of each type (list, detail, form, dialog) on every layout that changed or builds on it, and one journey that saves on each such layout; every page the checks of the shots in the next row flag; the tests of a changed menu item or button, not every test that passes through the menu |
| Theme or styling | the smoke set, and the LOOK of the pages that `bin/fast-look.sh --changed --base <commit of the last full run>` picks (without `--base` a committed fix can give 0 pages: not looked at, never a pass); a judge takes only the page list, `must_review` in `python3 bin/model-impact.py git . <earlier judged commit>`, and shoots those pages on its own runtime. Both take all pages when they cannot tell: then look at every page its checks flag and one per page type (home, list, detail, form, dialog, sign-in) at each width the rule covers; a fault there brings in all pages of that type. A rule that can hide, cover or block a control (`display`, `visibility`, `opacity`, `overflow`, size, colour, `position`, `z-index`, `pointer-events`): also the tests that use it; only for a part of the layout itself (menu, header, sign-out) the row above instead. A button or input class is not that |
| An index | one test per list that filters or sorts on it: no result changes. A unique rule is a domain change, next row |
| An entity, attribute, association, enum, event handler, delete, unique or validation rule | the tests and journeys of the module that owns it; those of every flow, page and published service in other modules that use, commit or delete it or a specialization; for an association or delete rule, of the modules at both ends |
| An access rule, page or flow access, module role or user role | the access tests of what changed (wrong role, reads by id, direct URL, published service) for **every** role: a rule made too wide shows at the role that must not see it; no such test: write or probe it now; plus, for each role it changes, the journeys of every page and service that shows or uses it |
| Demo data | the tests that read or change a changed value, or pass a rule (validation on save and access included), filter, sort, count or total that uses it; the lists that show it. A row added or removed: every test that uses that entity's demo rows |
| **Global**: security level, a Mendix or CLI upgrade, an upgrade of a widget on most pages, runtime settings, a domain change most planned tests use | every id, with that reason named |

A fix of several kinds owes the sum of its rows, not every id. "Shared" is not a reason: name the row. Reach unclear, or a row that yields no test: the
whole module and every module that uses it; a red that the change does not explain: the whole module too.
`python3 bin/model-impact.py git . <commit of the last full run>` names the changed flows and, under `why`, each page whose buttons or data reach
one: pick the tests of those pages. It does not know scheduled events, published services or test ids, does not name a changed entity, and lists too much
after scripts rebuilt flows or `layout` moved them: read the script diff then.

Anything outside that set was not at risk from this change and is not re-run.

**Two lanes, by change class.** The subject set runs **once at module close**, not per row.
Per-row columns below are `Pipeline mode: balanced`, the default (other modes:
`iterative-build-loop.md`, Pipeline mode):

| Change class | Per row | At module close | Never |
|---|---|---|---|
| **UI-only** — page, snippet, styling, caption, visibility or layout changes; **no** microflow, entity, association, enum, security or navigation change | One **LOOK** at 1280 of the changed page (screenshot, actually opened; 390 too on a module's first page row) + one run of the journeys that reach it | The full journey set (embedders of a changed snippet/layout included), plus the 390 + 1280 LOOK (`module-review.md` stage 4) | Unit lane. Journeys of pages the change does not reach. Full suite. |
| **Logic** — anything else (a mixed change is logic) | The check gate only; journeys only if `## Test strategy` row `Every change` names a scope for that column | The subject set above: the changed microflows' callers' journeys, the changed pages' journeys | Tests whose subject no change touched |

**Who re-runs:** the implementer, once per gate. **Reviewers verify artifacts** — the diff, the
screenshots, the journey report — and **never re-run** what the implementer already ran and
recorded. A reviewer who doubts an artifact says which claim it fails to prove; that is a finding,
not a second run.

**The test guard** (`bin/test-guard.js`, asked by `bin/journeys-run.js` and `bin/mendix-gate.sh test`): with
`Test guard: on` in PROJECT.md, name each run with `--row <id>` or `--module <M>`. It refuses a repeat on the same app and
test code, a row past `Test minutes per row:` (10) and a second run at once. `--why "<reason>"` overrules and is logged
(`docs/progress/TEST-TIME.tsv`). `bin/warm-app.sh test` and `node tests/journeys.js` do not ask it.

**Each project picks what runs when** at CAC-5: PROJECT.md `## Test strategy` (`checkpoint-build.md`;
defaults `none` per change, `module`, `full`). Unit is off unless named (`Unit modules:`/`Unit flows:`).
Never at batch close, after a fix, or because a change "felt wide".

| Event | What happens |
|---|---|
| A fix to an existing script | Its lane's per-row step; its subject set joins module close. No questions, no re-authoring. |
| A new script within agreed scope | Same. Extend the suite only for a *behaviour* the coverage checklist doesn't already cover. |
| A new behaviour / scope change | The coverage checklist changes — the existing drift-sync path. The suite extends with it. |
| Module done | Every proof TEST-PLAN.md plans for the module, once: `node bin/journeys-run.js --module <M>` (unit tests only if on; `module-review.md` PROVE). |
| Build complete (developer-declared) | Everything once: all journeys, all unit tests. |
| Before each later deploy (after feedback on a release) | Everything once again. A fix inside a release: `build-judge.md`, "The release chain runs once". |
| The user says "run everything" | Run it, any time. |

**Check moments — which checks each of those events owes.** Fast checks run during development;
heavy checks wait for module close or deploy-ready. This sorts checks by *when*, not what
testing a module means: the §1 shape and the two lanes are unchanged. A *planned: #N* check is not
built yet and claims nothing until it lands.

| Moment | Budget | What runs |
|---|---|---|
| **Every apply** | ~1 minute (gate build, `iterative-build-loop.md` → Gate cost) | `read` dry run, `apply`, `(save!)`, `(diagnostics 'M 'error)` + `bin/mendix-gate.sh check`. Static STOP-row scan (planned: #349) and human-locked baselines (planned: #348) stay planned. Lint ratchet, snapshot, auto-restore: no Mendix CLI equivalent, skip. |
| **Module done** | minutes | The module's journeys, unit tests if on (row above), the one 390 + 1280 LOOK (`module-review.md`). New page or action has a test (planned: #354); that module's server-side security tests (planned: #352). |
| **Build complete / deploy** | as needed | Every test and journey, once (rows above). Page × role smoke on the production DB engine (planned: #353); full security report (planned: #352); language/RTL layout, multi-language apps only (planned: #354). |

> **Why scoped (#274):** unscoped regression re-proved each UI-only change 5-10x (`learned-ham-runs.md` §9).

So the authoring conversation happens **once per module**; everything after is a scoped re-run.
That is what makes this affordable on a module under active development.

**The loop, once per module:**

| # | Step |
|---|---|
| 0 | Bring the stack up and **prove** it (§5) |
| 1 | Read the base set's scripts, the module's coverage checklist, and the declared shape |
| 2 | Author the suite against the coverage checklist |
| 3 | Run it. Fix what it finds. Re-run. Include the §6 positive control. |
| 4 | Report per part, per scenario (§7) |

Scenarios come from the coverage checklist, which already owns them. Do not keep a second copy here
or in an agent file — hardcoded scenario lists rot as modules change.

## §3a: choose the inputs, one baseline then one change per decision

§3 says which tests re-run. This says **which inputs** a flow's cases try. An author who picks the
happy value plus whatever the last case used misses the bug that lives in a decision: in a seeded-bug
field test a condition weakened from `!= empty and trim(x) != ''` to `!= empty` and a `commit`
removed from a flow were both missed by both runs, because nobody tried a whitespace-only value and
nobody read the row back. Applies to journey cases and the unhappy-path matrix
(`unhappy-path-testing.md`); a project that has a unit runner uses the same list there.

1. Read the flow (`(microflow-view 'M.Flow)`). Write down its parameters and **every decision**: an
   if or split, an XPath, a validation, a comparison, a rounding.
2. Write ONE baseline case with every input valid.
3. Add one case per row below that the flow **actually contains**. Change one input per case; never
   cross the dimensions.

| The flow contains | Add | Field case |
|---|---|---|
| a string read in a condition: `!= empty`, `trim`, `length`, a validation | blank `''` and whitespace-only `'   '` (two cases: they fail differently) | a whitespace-only IBAN passed `!= empty` |
| a comparison `>` `>=` `<` `<=` against a parameter, attribute or constant | the exact boundary, and one step to each side | `>=` written for `>` |
| a rounding or decimal expression | a value that rounds differently at 0 and at 2 places | `round(x, 0)` for `round(x, 2)` |
| an enum compared to a literal or filtered in an XPath | one case per value the flow **names**, plus one value it does not name | REJECTED handled like DISPUTED |
| a read through an association | the object with the association empty | null association |
| a date or datetime compared or formatted | empty, and the exact day boundary | |
| a commit, a create, or a change of a persistent object (even without a `commit`) | the fresh-load read-back (register row in §4) | a `commit` deleted from the flow |

**Cap: 8 cases per flow** (baseline plus at most 7). If the table yields more, keep in this order:
boundary, blank and whitespace, enum, read-back, association, date. Every case you drop goes under
`skipped:` in the report (§7), so the cap is visible and not silent. A flow with no decision (a
getter) gets the baseline only. No cross product.

**The expected value comes from a requirement, never from running the flow.** Cite a BRD rule, a doc
comment on the flow, or house rule H1 in `unhappy-path-testing.md` ("required means non-blank").
Do not run the flow and paste what it returned: that encodes the bug as the spec. No requirement and no
house rule: still write the case, mark it `UNSPECIFIED` in the report, and do not count it as a pass.
Only the cap may drop a case; "the documents do not say" is not a reason to skip a blank or
whitespace-only input.

---

## §4 — The false-green register

**The load-bearing section. Every entry is a confirmed incident, not a hypothesis.** The dates exist
so the next person argues with the incident rather than with the rule.
A `TS-n` tag names the section of `testing-shape-detail.md` that holds that row's full incident.

| Part | How it goes green while broken | Guard — required, not advisory |
|---|---|---|
| **Design system** | **`mendix app check: 0 errors` proves the *model* is valid. CSS is not in the model.** No model-side check reads a stylesheet, a `DynamicClasses` class name or whether a selector matches Mendix's HTML (2026-08-26: five defects green in all of them, each found by a screenshot; TS-5). | Run `bin/check-design-portability.sh` at the Stage-3 gate, and make the StyleGallery a **gate** (reachable, opened, looked at) rather than a step — `design-artifacts.md` Step 5b |
| **Design system** | **A design-system defect is dormant until some widget carries the class** → see `design-artifacts.md` § Before you port a rule, check it can match Mendix's DOM | Exercise the whole system at once on one screen: the StyleGallery, instantiated with the same widgets the real pages use |
| **Model** | An **uncalled microflow is legal**, so the check reports 0 errors after a whole-document rewrite silently drops another script's call site. An orphan rule would not close it either if it exempts `ACT_` entry-point names (lint rule ids: no Mendix CLI equivalent; use `(usages 'M.MF)` and `(unused-documents 'M)`). A silent exemption is indistinguishable from a clean result. | `(microflow-view 'M.MF)` before any whole-document restatement and diff against the dump; check `(usages 'M.MF)` still lists the callers afterwards. Verify the *effect* in the app, not in the model. |
| **UI** | A nav click with no landing guard asserts against the **previous** page and screenshots it under the intended page's title — manufacturing *plausible* failures that send you debugging the wrong subsystem (2026-07-30: twelve "Route List" failures, one nav click that never happened) | Every navigation is followed by a **landing assertion** before any other assertion |
| **UI** | A journey step that verifies a write by **reloading and re-querying** checks persistence and is blind to the button's own response: "committed and navigated" and "committed and the screen sat there" both pass (2026-09-01; TS-6) | Pair every commit-and-return assertion with a **same-page, no-reload** check that something changed — the URL, a confirmation message, or the object now appearing in a data source that did not require a reload to show it. See `ui-preflight-pages.md` Step 4 → "Response after a write". |
| **UI** | `page.goto` recovery silently repairs state carry-over between specs | Recovery must **fail** the spec, not repair it |
| **UI** | Two windows on one account strip the nav menu mid-run | One session per account. Mechanics in `e2e-harness-base.md`. |
| **UI** | **A logout helper that reports success without ending the session** turns a licence cap into a phantom product failure: closing the browser, clearing cookies and `POST /xas/ {action:'logout'}` (HTTP 200) all leave the session alive, and every persona switch orphans one more (2026-09-12; TS-7) | Call `mx.logout()` — the client's own call — and **return the verified outcome, not a status code**: a login form back on screen. Log out before every persona switch, not only at the end of the run. Prove it with the one check that cannot be faked: count `(app-query "SELECT count(*) AS n FROM System.Session")` before and after, or run the suite twice without restarting the app. Zero leaked sessions is the bar; a suite you cannot run twice without restarting the runtime is leaking. |
| **UI** | A login helper **silently falls back to an admin account** (a guard against lockout) — a role-scoped test then proves nothing, and neither the run nor the report looks any different (2026-08-05) | Any spec whose result depends on *who* is logged in must **assert the actual identity**, not merely that login succeeded |
| **UI** | A helper **no-ops without erroring** when its expected page is absent, so the spec runs to completion against the wrong page (2026-08-05, a mobile scanning spec) | Helpers must **throw** when a precondition is missing, never return quietly. Dump live page state rather than trusting the assertion's own label. |
| **UI** | A full `page.goto(baseUrl)` **silently logs the session out** once security is above `Off`. Suites that log in once and then "reset navigation" with a goto bounce to `/login.html` and every downstream assertion breaks for the wrong reason (2026-08-15, after raising `Off` → `Prototype`) | Fix at the helper, not the call site: the shared navigate-home helper detects the login form (`#usernameInput`) and **re-authenticates every time**. Never trust a cookie across `page.goto`. Unconfirmed: this bounce may have been the 403 one in the next row, misread (the record does not say whether the URL carried `messageCode=403`). |
| **UI** | **False red: a correct access block reads as a sign-out.** A wrong-role page open lands on `login.html?messageCode=403` with no message while the session is kept; a spec reading "on login.html" as "session lost" reports a security failure over a correct block (2026-10-14, #338; TS-8) | Classify `messageCode=403` as **blocked, session kept**, separately from a real sign-out, then prove the session with that probe: `page.goto('<base>/')` and assert not-on-login plus menu present. A login form there is a real sign-out; the row above's re-authenticating helper still applies. Before calling any sign-out a product defect, check `(app-log)` for a restart at that time ([#337](https://github.com/MendixMau/mxcli-project-toolkit/issues/337)). |
| **UI** | **False red: an instrument pinned to one widget name or a typed menu list fails after a redesign** (6/7 "SESSION DID NOT SURVIVE", widened 7/7; a typed menu list 7/34; 2026-10-14, #339; TS-9) | A session-alive check asserts **not on `login.html` and the menu bar present**, never one page's widget. Menu expectations are **derived from the model** at test start (`(navigation-view)` plus `(role-matrix 'M)`), never typed. The tell: every FAIL has the same reason, and it names the instrument's own expectation. |
| **UI** | `:has-text(...)` is a **Playwright-only** pseudo-class. Inside `page.evaluate` it reaches `document.querySelector`, which throws `SyntaxError`; generic `.catch()` swallows it, so a `has_widget`-style helper evaluates **permanently false** and a visible row reads as absent (2026-08-15) | In `evaluate` context use a plain `.textContent.includes(...)` scan. Reserve `:has-text` / `:visible` for real Playwright locator strings. |
| **UI** | `display: contents` elements always report `offsetParent === null` — so an `offsetParent !== null` visibility filter returns **empty** for a Data Grid 2 the user is actively looking at (browser layout quirk, not a Mendix bug) | Check the ancestor tabpanel's own `getComputedStyle(...).display`, never the row's `offsetParent`. |
| **UI** | **Text from CSS `::before`/`::after` is invisible to `innerText`/`textContent`** (a journey failed 3 of 17 steps, feature fine; #276, 2026-10) | Read `getComputedStyle(el, '::after').content` (`none` = no text). Prefer a real widget; where CSS owns it, assert the pseudo content. |
| **UI** | **A chat/transcript panel whose message pane is clipped to zero height reads as a full, correct answer to every DOM-level check**: `textContent` returns the answer, `count()` is non-zero, a human sees an empty box (`ConversationalUI` with no host height; 2026-08-31; TS-10) | Answer checks must assert **legibility, not presence**: after the answer lands, measure the pane's `getBoundingClientRect().height` against its content's, and fail when the pane is near-zero around a taller conversation. Take an element-scoped screenshot of the panel itself — a page-level shot at this size cannot distinguish an empty panel from a full one. A host that embeds a flex-column chat snippet owes it a definite height. |
| **UI** | A hand-written `step()` that **returns** a defect string: the runner treats only a throw or `false` as failure, so the step reads PASS (5 false-PASS rows in one cook-off, #567, 2026-10) | Throw on any non-empty return; a planted defect step must read FAIL |
| **Data** | Asserting a row *exists* when seed data already satisfied the assertion | Assert on the **new** row — count delta or a fresh unique key. Never bare existence. |
| **Data** | "No items found" has **five** distinct causes and looks identical for all five | Measure with an instrument; never infer the cause from the empty state |
| **Data** | **A flow that commits, tested only through what the screen shows right after the action**: the page reads the in-memory object, so it passes with the `commit` deleted (a seeded `commit` removal went undetected by the existing test and by two agent runs, 2026-11) | Read the row back from a **fresh load**: reload the overview, or open it as a second role, and assert the new value there. Do not read back inside the same page session. A requirement that says "stored" owes this check even if the flow as written has no `commit` |
| **Data/Unit** | **Only the happy value and the last case's values were tried**: a condition weakened to accept a whitespace-only string passed every test (2026-11) | §3a: one baseline plus one change per decision, cap 8 per flow, the dropped cases listed under `skipped:` |
| **Unit/Trace** | Three rows, for testflows and for a project with OTel (first test dropped, expectation forms dropped, a caught error leaves the span `OK`) | `testing-shape-detail.md` TS-15 |
| **Unit** | A microflow passes in isolation but no button calls it, or the caller passes different args | Assert the **caller path** exists, not just the microflow |
| **Trace** | `[].every()` is `true` — assertions pass on **zero spans** | Assert the span set is **non-empty first**, then assert over it. Also check the action wasn't a no-op: navigating to the page you are already on fires nothing. |
| **all** | A local start can have **scheduled events off**, so a job-driven feature never runs under test and its journey passes vacuously or fails for the wrong reason (2026-09-26, Mendix 11.13.0) | Look for the "Scheduling ..." line in `(app-log)`; if absent the timer part is INVALID; `NOT scheduling` counts as absent. §5, "Scheduled events may be off" |
| **all** | `$?` after a pipeline measures the pipe, not the script — biased toward false *success* | Never read `$?` through a pipe. See `tool-output-is-not-ground-truth.md`. |

**Verdict discipline — the canonical statement, referenced from `journey-proof.md` rather than
restated there.** PASS / FAIL / INVALID are never collapsed: `PASS` is measured and correct, `FAIL`
is measured and wrong (the feature is broken), `INVALID` means **the instrument did not run** —
absent, not green. "The test could not run" and "the feature is broken" send you to different
people; blending them is how a week gets spent debugging a page that was never reached. In the
report/exit-code dialect these become `pass` / `fail` / `fault`, and **`fault` is never amber** —
amber means "ran, degraded".

**A §4 shape means the test is *invalid*, not that the feature *failed*** — never report green on
a zero-span trace assertion, an unguarded navigation or a bare-existence DB assertion.

**An assertion is also too weak if it lacks a fixture, an observable, and an exact expected value.**
Not "correct", not "as specified". The register says how a part lies; this says when the assertion
was never strong enough to catch it either way.

**Two rules for every test you write or review:**
1. **One expected outcome per assertion**, written before the run. *Failure: the step passed on "saved" and on "refused", so it
   stayed green while the refusal was missing.*
2. **A state a user must reach on screen is reached on screen by at least one journey**, the one that owns that step. Later
   journeys may inherit it (`Needs`, `parallel-journeys.md`), never from a microflow, client API or seed; those are for data
   the user's own steps do not create. *Failure: a test microflow set the record to "submitted", every step after it
   passed, and no user could submit (a P1).*

---

## §4a — UI honesty: make a failing test prove *where it was*

*(Merged from the former `e2e-ui-test-honesty.md`. This is the misfiling half of the UI story: the
register above says a green can lie; this says a **red** can lie too, and more expensively.)*

**The failure mode:** a UI test that navigates without verifying it arrived asserts against whatever
page is still on screen, fails every assertion for the wrong reason, and saves that screenshot under
the *intended* page's name. The report then looks like a genuine app defect. That is worse than a
silent bug — it **manufactures plausible failures** that send you diagnosing the wrong subsystem.

Failure: twelve "Route List" failures that were one nav click that never happened (2026-07-30; TS-11).

### The seven rules

1. **Every navigation needs a landing guard.** Prove the page changed before asserting anything on
   it. Downstream sections that depend on it check the same flag and **skip**, they do not cascade.
   Worked example (the guard, the NOT-REACHED shot, assertions only in the else branch):
   `testing-shape-detail.md` TS-12.

2. **Never `.catch(() => {})` a navigation click without checking the outcome.** Swallowing the
   error is fine. Not checking whether it worked is not.

3. **Screenshot failures, not just successes** — `<name>-NOT-REACHED.png`, `<name>-DID-NOT-OPEN.png`.
   Assertion text tells you what was *missing*; only the screenshot tells you what was *there*. That
   is the difference between diagnosing and guessing: three hypotheses were burned on one bug for
   want of a single image. **File the shot under the page you actually reached, never under the one
   you meant to reach** — a misfiled screenshot is the artifact that makes the wrong theory credible.

4. **One navigation helper, reused everywhere.** Sections that hand-roll navigation skip the
   accumulated knowledge in the shared one. Here the shared `navClick()` already knew nav **groups
   toggle** — force-clicking an expanded group collapses it and hides the child. The hand-rolled
   block did not. **This is the canonical statement of the nav-group-toggle trap** — `journey-proof.md`
   and `journey-examples.md` both point back here rather than restating it.

5. **Never reload to "get unstuck".** `page.goto(baseUrl)` as recovery wipes client state, hides real
   carry-over between flows, and lets the suite continue as though navigation worked. Navigate by the
   UI's own affordances (back arrow, cancel, nav item). If none exist, report and skip. If you must
   reload, log it loudly as non-user-like. (Under security above `Off` it is also a silent logout —
   see the register.) A `goto` **reset between independent journeys** is legitimate; the forbidden
   one is `goto` as *mid-journey recovery*.

6. **Assert on the database, not just the DOM.** A committed action should move a row count.
   `before=N, after=N` is the assertion that revealed a session record was never created — the
   UI-level "list is empty" was a downstream symptom pointing at the wrong place entirely.

7. **Take the success screenshot after the actions and landing guard, before the text/trace/data
   rungs** — so the image is the page state those rungs measured. A shot taken later shows the app
   after any navigation the rungs provoked and quietly stops being evidence for the checks printed
   beside it. **This is the canonical statement of the screenshot-timing rule** — `journey-proof.md`
   and `journey-examples.md` both point back here.

### Platform notes (Mendix / Playwright)

- **Two windows on one account degrade each other.** Concurrent sessions strip nav items from the
  slower window mid-run, and it reports as "role restriction". One account per window; an empty
  fallback user or a rejected login silently recombines them. *A menu that loses entries mid-run is
  never a role restriction.*
- **A probe that logs in and never logs out holds a Mendix session until it times out, and a trial
  license caps concurrent sessions.** Once the pool is exhausted the *next* run's login fails as a
  bland **"Sign in failed."** on the login page — indistinguishable from a wrong password, and
  `system$user.failedlogins` stays at **0** because authentication was never reached. Every
  downstream step then reports as a feature failure (16 "defects" that were one leaked pool; TS-13).
  **Guard, two halves, both required:** every probe logs out in a `finally` block
  (`logout()` of `tests/lib.js`, or `mx.logout()`; `/logout` is a 404 and, like closing the browser, does *not*
  release the server-side session); and **before any login failure is reported as a defect, check
  `(app-log 'error)` for `Maximum number of sessions exceeded`**. When it is there the verdict is
  `INVALID`/`fault` — the instrument did not run — never `FAIL`. `failedlogins = 0` alongside a
  "Sign in failed." on screen is itself the tell: the credentials were never checked.
- **Phone viewports:** a target can be attached and rendered but **below the fold**, where
  `isVisible()` is false and the click is skipped. `scrollIntoViewIfNeeded()` before the visibility
  check.
- **Test isolation.** Tests share no data and run in any order. Setup only opens and logs in. Teardown undoes what the test changed. Wait for a condition, never a fixed sleep. Locate by mx-name and nothing else, named controls excepted (`wiring-sweep.md`; `e2e-harness-base.md` applies this to the harness).
- **Do not scale up a speed multiplier** that divides hand-tuned waits. A pluggable combobox needing
  ~1200 ms to open its dropdown fails at 150 ms, and the resulting failures look completely real.

---

## §5 — Precondition: the stack is up, and *you* bring it up

Bring the stack up yourself and only report a blocker if you cannot. A crash-recovery script that ends
with "click Run in Studio Pro" is no test precondition: it blocks every run on a human.

| Need | Mendix CLI form |
|---|---|
| Start or rebuild the app, keep the data | 0.x: `(start-app!)`; 11.16.x: `(start-app! 'keep-data)`, through `apply`, after `(save!)` |
| Verify it is actually up | `(app-status)`. **Do not infer "up" from the absence of an error.** |
| Server-side error text (the browser shows only a generic dialog) | `(app-log 'error)` over the action window |
| Gate build | `bin/mendix-gate.sh check` and `(diagnostics 'M 'error)` |

No Mendix CLI equivalent for the mxcli run flags (`--watch`, `--hub` tunnel, `--test-endpoint`, `--attach`, a
scratch-copy test run): skip them. If unsure of a form, load server skill `mendix-project` before inventing one.

**Do not trust a remembered port.** Measured 2026-08-06: the app binds the port the run reports, not the one
an old log line mentions. A suite that hardcodes `APP_PORT ||= '8081'` hits a dead port and it looks exactly like
"the app is broken". **Do not hardcode and do not remember: measure.** Read the URL from the `(start-app!)` result
with `(assq 'url (cdr r))`.

**Scheduled events may be off in a local run.** On the old engine's local run the runtime log read
"Synchronizing scheduled events: None", so job-driven behaviour was never exercised and a journey over it could
only pass vacuously or fail for the wrong reason (2026-09-26, Mendix 11.13.0). A new event is off unless it
was made with `'enabled` (`mendixcli-idioms.md`, scheduled event). Read `(app-log)` for `Scheduling <Module.Event>`;
`NOT scheduling <Module.Event>` or no line means it did not run: switch it on, else say so on the row (INVALID for the timer part), never a pass. Keep journeys that count rows exactly on a start where no timer
moves the data.

**A gate build while the app serves can break the running client.** A deploy-target build rewrites
`deployment/web/` and drops the bundle the runtime serves: the runtime keeps answering 200, but every page load
404s on `dist/index.js`, so a journey's login hangs waiting for `.mx-page` and reads as a login or licence
failure. The tell is `404 - file not found for file: dist%2Findex.js` in `(app-log 'error)`. Run
A data-keeping `start-app!` after every gate build; never probe across one.

**Docker or any container: not a route on Mendix CLI** (the app runs natively). If a project runs one anyway, a
`localhost` URL inside it is the container and the run is INVALID, not a failed feature: `testing-shape-detail.md` TS-15.

**One more gotcha that will otherwise be diagnosed as a feature bug:**

- **A green screen is not a stored row.** The Data rung reads it with `(app-query …)` (`e2e-harness-base.md`), or in
  the UI as a second role. Measure, do not infer.

**Unit tests.** Where Unit is on, `bin/warm-app.sh test <Module>` re-runs that module's testflows (PASS needs
passed >= 1). The lane for a re-run is what the merged branch changed (UI-only vs logic, §3); logic changes are
proven by journeys plus the Data rung. The §4 unit-runner rows: `testing-shape-detail.md` TS-15.

---

## §6 — Prove the assertion can fail

**An assertion never observed failing is not evidence; it is an untested claim about your test code.**

| Part | Cheap positive control |
|---|---|
| UI | Point the landing guard at a page you did not navigate to — it must fail |
| Data | Run the assertion **before** the action — it must fail on the pre-state |
| Unit, Trace | Unit: an assert on a wrong value must make `warm-app.sh test` FAIL. No OTel on Mendix CLI; the rest: `testing-shape-detail.md` TS-15 |

Run the control once when the suite is authored, and again whenever an assertion is rewritten.

---

## §7 — Reporting

Record **which parts ran**, so a later reader can tell "we checked the data landed" from "we checked
the integration actually fired".

```
Shape declared: UI + Data [+ Unit] [+ Trace]     actually run: <...>   (say so if they differ, and why)
UI:     <ran | n/a>  — landing guard on every nav: <y/n>   identity asserted: <y/n>   positive control: <passed>
Data:   <ran | n/a>  — delta-not-existence: <y/n>                                     positive control: <passed>
Unit:   <ran | n/a | PENDING (no testflows)>  — count matches file: <y/n>    every expectation visible: <y/n>
Trace:  <ran | n/a | none on Mendix CLI>  — non-empty span check: <y/n>    activity granularity: <y/n>
Stack:  app up via start-app!, APP_URL=<url>, (app-status) verified: <y/n>
Refusals: <N of N> restricted pairs probed server-side (not a hidden menu item)
HTTP:   undeclared 4xx/5xx: <0 of M> requests — each fails its step
Final:  one clean-DB run <id>: <N of N> scenarios incl. timers, not stitched
Inputs:  <n> cases for <flows> flow(s), decisions covered <k> of <K>, skipped: <list or none>   read-back: <m> of <committing flows> checked from a fresh load   UNSPECIFIED expected values: <list or none>
Invalid tests: <any §4 shape found — reported separately from feature failures, or "none">
```

**CE-error-free ≠ done. UI-green ≠ done.**
