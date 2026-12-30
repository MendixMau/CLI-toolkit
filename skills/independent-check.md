# Skill: independent-check — someone who did not build the app checks it at three moments

**Applies to:** migration | requirements-driven, from the first screens on; small-app mode in a short form (below). A change to an existing app has `change-review.md` instead.
**Run by:** a fresh `test-agent` whose brief says "independent check" (`agents/test-agent.md`, "Independent check"). Dispatched by the lead.
**Purpose:** find what the builder cannot see, while it is still in one place.

**Why.** *Failure (a four-app build, 2026-12): the builder and its helpers wrote their journeys from the screens they had made. Those were
9 of 9 green; an outside check passed about one in seven. Radio buttons stood for drop-downs, buttons for links, every wizard step said submit, and
two rules for "the other app is down" were not followed. All four apps shared the same mistakes; repair took more than four hours.*

## The three moments

| | When | What is checked | Report |
|---|---|---|---|
| **1. First screens** | the first module's first 3 to 5 screens work, **before** another module or app copies their pattern | every named field, button, link and dialog on them: role, accessible name, the control the prototype draws, its place, and when it shows. No journeys, no looks | `docs/progress/independent-check-1.md` |
| **2. App finished** | an app's last module is built | the behaviour review of that app (`build-judge.md`, "The behaviour review"): its journeys through the screens, its rules, and what each role can do outside them | `docs/progress/behaviour-review.md` |
| **3. Before "ready"** | everything is built, before the full run and any "ready" | the journeys that cross apps, and each integration with the other side stopped, slow and late: the intermediate status, the retries and the recovery the spec names | several apps: `behaviour-review-across.md` in the system folder; one app: the `outages` line of its behaviour review |

- **Several apps**: moment 1 once, in the first app; moment 2 per app, as each finishes; moment 3 once, for the system.
- **One app**: moments 2 and 3 fall together, one sitting and one report. No integrations: moment 3 is a `NOT DONE` line (below).
  No screens left to build after the first 3 to 5: moment 1 is part of this sitting too, its controls included, and the mark says `3 of 3 moments`
  (`2 of 3` and the `NOT DONE` line without integrations).
- **Small-app mode** (`Build type: poc`): **one** short check in place of 1 and 3, after the last slice and before the journey of
  `poc-build.md` step 8 is written: the controls of the screens on the main journey, that journey, and each integration stopped once.
  Access is left to its judge (step 9). All three moments only when a decision row in `PROJECT.md` asks for them.

Not the final judge (`build-judge.md`): that one gives a verdict on the finished release, all six aspects, once. This check gives findings
while the app is being built, and no verdict. Not the LOOK either: that judges how a page looks, this one whether the control is the one the spec names.

## The checker's rules

1. **It gets**: the source documents of the spec (a BRD only for what has no other source: the team wrote it), the decisions that changed the spec, the test contract if the
   spec has one, the prototype, the house standards, the address of the running app with its commit, the test users, and where their password is read from.
   A list of entity and service names is allowed; it is a fact, not a verdict.
2. **It never opens** the builder's tests, TEST-PLAN, notes, status, gate log, reviews, scripts, `PROJECT.md`, git log or model. Stored rows may be read; how the
   app is built may not. If the brief holds a verdict or
   "all green", it says so and ignores it. *Failure: a check that starts from the builder's tests asks the builder's questions.*
3. **Expectations first.** Before it opens the app it writes the numbered list into its report, each line with its source:
   `E-07 | Request form | drop-down "Department" | spec 4.2, prototype request.html | ` . That count is M. A line may be added later, marked
   `added`; none is dropped or reworded to fit the screen. Silent spec: the line says `spec silent` and is a question, not a finding.
4. **By role and accessible name, as a user finds it**: `getByRole('combobox', { name: 'Department' })`. Something else that also
   works is a finding: *a radio group where the spec says drop-down; a button that navigates where it says link; "Submit" on step 1 of 4.*
5. **Outside the screens, per role**: read, change, create and delete through the browser client and every API
   (`unhappy-path-testing.md` case 3), for its own and another user's records, four-eyes included. Next to each refusal, the same call
   that must succeed. *Failure: a refusal that every call got, because the address was wrong.*
6. **Go round a blocker and walk on.** The first fault that stops a journey is written down; then the checker reaches the next step by hand
   (another route, another user, a record made another way), notes how, and goes on. *Failure: one fault per round, one round per fault.*
7. **Sign out after every probe, in a `finally` block, also when it failed.** The trial licence has 6 sessions; a full one looks like a broken sign-in.
8. **The other side is really down**: show that a call to it fails before you judge what the app does. Stop only what the brief gives you to stop.
9. **It reports and never fixes.** `N of M` per part; `NOT RUN: <reason>` is legal, silence is not.

Report, first line, then one row per expectation that failed: number, what the spec says (quoted, with its place), what the app does, how to repeat it.
`independent check 1: controls 41 of 46, 0 NOT RUN, 5 findings, commit 1a2b3c4`

## The lead's part

- **Brief** (`dispatching.md`), with nothing about how the build went:

  ```
  Independent check, moment <n>. Read <toolkit>/skills/independent-check.md whole first; it wins over your agent file.
  You did not build this. Spec: … Decisions that changed the spec: <CONFIRMED rows, quoted, no reasons>. Prototype: … Standards: …
  App: <url>, commit … Users: … Not to be opened: tests/, docs/progress/, scripts/, architecture/, PROJECT.md, the git log. Report: <path>.
  ```
- **Runtime**: moment 1 may use the warm app, which then stays as it is until the report is in; moments 2 and 3 a review runtime (`build-judge.md`, "Split it", 2).
  The lead goes on with work that does not copy the checked pattern.
- **Fix from the named requirement, not from the symptom**: read the quoted line, then look for the same mistake in every module and app
  and fix all of them in one batch. Each fix gets a test written from the spec line. Then only the red expectations are checked again, not the moment.
  Wrong: the one reported radio group becomes a drop-down, the same one on the next page stays.
- **The same finding back a second time**: give the cause, not another fix, to a stronger model, once: the spec line, both attempts and what
  the app does. Still there: a `PROJECT.md` decision row for a person.
- **After moment 1** nothing copies the pattern until its findings are fixed or a person decided otherwise.

## The mark

`docs/progress/independent-check.md`, kept by the lead, one line per moment, copied from the reports:

```
independent-check: 2 of 3 moments
moment 1 first screens: controls 46 of 46 after 5 fixes, commit 1a2b3c4, docs/progress/independent-check-1.md
moment 2 app finished: process 9 of 9, access 8 of 8, 0 open, commit 5d6e7f8, docs/progress/behaviour-review.md
NOT DONE: moment 3, one app and no integrations
```

The first line counts the moments that were done. A `NOT DONE: <reason>` line is for a moment that will never run, not for one still to come.
A later app of a system: `moment 1 first screens: done in <first app>, commit …` counts as done. Small-app mode: `1 of 1 moments`.

**A system of several apps**: an app with moments 1 and 2 stays PENDING on moment 3 only. That is right: go on with the next app. When the
system's moment 3 is in, copy its line into every app's mark, make it `3 of 3 moments`, and close the plan rows that waited for it.
One folder with several apps has one mark: moment 2 counts when all N apps have it.

`gate-check.sh` prints it as obligation `independent-check`: PENDING until every moment is there. A project whose `PROJECT.md` has no
`Independent check: bound` line (all from before this rule) sees `ADVISORY`: shown, never counted. Skipping it on purpose:
`bin/gate-check.sh <project> --waive independent-check --reason "..."`. The gate reads the counts, not whether the checker was independent, nor open findings.
