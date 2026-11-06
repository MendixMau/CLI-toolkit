# Pattern: every microflow that completes a unit of work must tell the user it did

**Applies to:** Mendix CLI 11.16.

**File name says "popup" for routing-stability reasons only — the rule is not popup-scoped.**
It was learned on a popup, written down as a popup rule, and therefore never reached the
full-page workflow task buttons it also governs. See "The scope defect" below; that miss is
the reason this heading now reads "microflow", not "popup".

**General rule:** any microflow reached from a button that creates, commits, completes a task,
or triggers a backend flow that will, must leave the user with unambiguous feedback: the page
closes and the result is visible behind it, the page stays open and shows the result directly,
or a toast says what happened — and once the work is done, **the control that did it stops
offering to do it again**. **Never leave the user staring at an unchanged screen with no visible
state change** — that reads as "did nothing" even when the backend fully succeeded.

Three legs, and a flow needs all of the ones that apply to it:

| Leg | What it answers | Mendix CLI form |
|---|---|---|
| **Say it** | "Did that work?" | the show-message activity with type Information, Warning or Error (load server skill `mendix-microflows`) |
| **Move on** | "What now?" | the close-page activity (`mendix-microflows`), or the page behind it visibly changes |
| **Stop offering** | "Can I click it again?" | the button or container's visibility expression keys on the state the action just changed (`mendix-pages`; read the result back with `(page-view 'M.P)`) |

This is a standard Mendix UX convention — native Studio Pro has a dedicated "Show message"
microflow activity (a growl/toast) for exactly this case.

## Say it is a real activity

The toast is the show-message microflow activity. Use it with an explicit type (Information, Warning
or Error) and write the activity from the server skill `mendix-microflows`, not from memory. Two
older mxcli-era findings are void on Mendix CLI and need no action: the MDL syntax probe and the
level-before-text trap. What remains true is the method: probe the real tool, do not conclude "the
activity does not exist" from a documentation sweep. The rest of this file (when a popup must close,
when it should stay open and show detail) still governs; a toast alone is not a substitute for the
popup doing the right thing.

## The working options (A and B proven live, C is the activity above)

**Option A — Close + let the result speak via the page behind it.** Add the close-page activity to the
create/commit microflow (immediately after the object is created/committed, not at the very end,
so the popup closes promptly even if downstream steps take longer). The user lands back on the
overview page and sees the new/changed row appear in its grid. Good when:
- The result doesn't need explaining beyond "it happened" (the row itself, and any status
  badge/color it carries, tells the story — e.g. badge-styling that makes a case's `BusState`
  visible at a glance in the grid).
- There's no meaningful intermediate state worth showing before the user moves on.

**Option B — Stay open, surface the result inline.** Keep the popup open; add a data view
(sourced from a summary microflow) with a result banner using dynamic classes to switch
success/warning/danger styling, directly in the same popup. Good when:
- The result has detail worth showing immediately (counts, a status breakdown, a raw call log)
  before the user decides what to do next.
- Proven pattern: `CheckStatus_Trigger` — stays open after "Run check", shows a
  `ctnResultBanner` (info/success/warning via dynamic classes off a summary DTO) plus a
  live grid and raw call log, all in the same dialog.

**Do not silently do neither** — that was this exact defect, found live in `SomeAction_Trigger`:
the button called a microflow that did all the real work but never closed and never showed
anything, so a user clicking "Start run" had zero indication whether anything happened. A past
debugging session found this and — instead of building the missing feedback — wrote it into the
e2e test as `"Known UX substitution ... intentional, not a bug"`, which buried a real, deferred
gap under language implying it was a deliberate final decision.
**Watch for this failure mode generally**: a bug-log/BUILD-LOG entry that says "no working
pattern found, deferred" is an open item, not a decision — don't let a later test-script comment
or checkpoint restate it as intentional without re-confirming that with the user first.

**Option C: a toast.** The show-message activity with type Warning inside the microflow the button
calls. Use it for the case Options A and B do not cover: a flow that **refuses** and returns without
navigating anywhere. Proven live on a task-ownership guard: the guard logged a warning and returned, so
the button appeared to do nothing; the toast turns "broken button" into "refused, and here is why". A
toast is *not* a substitute for closing the popup (A) or showing the result inline (B) when the flow
actually succeeded.

## The scope defect — how a correct rule missed four buttons (2026-09-08)

This file has said "never leave the user with no visible state change" since 2026-08-14, and it
was right. It was also written entirely in the vocabulary of popups — title, applies-to, every
worked example — so on a workflow project it never reached the **full-page** workflow user-task
screens, which are not popups and were never searched for under that word.

Measured on a live Mendix Workflow app by reading the microflow behind all five task-decision buttons (today `(microflow-view 'M.MF)`):

| Task button | show message | close page | hides after |
|---|---|---|---|
| `WF_BTN_VendorFeasibility_Page` | yes | yes | no |
| `WF_BTN_NPDGate_Required` | **no** | **no** | **no** |
| `WF_BTN_NPDGate_WaveOff` | **no** | **no** | **no** |
| `WF_BTN_DieGo_Page` | **no** | **no** | **no** |
| `WF_BTN_DieGoHold_Page` | **no** | **no** | **no** |

One of five followed the convention, and none of the five had the third leg. The user's report
was verbatim: *"after a button click in WF, it doesn't close page, or doesn't make the buttons
disappear. and no confirmation message to user. So it was for me unclear to see that the flow was
completed."* The workflow had in fact advanced every time — `set task outcome` fired, the state
moved in the database. The defect was entirely in what the screen said about it, which is exactly
the failure this file exists to prevent.

**Two rules follow.**

1. **Write the trigger, not the surface.** A rule about a *popup* is retrieved by an agent
   thinking about popups. If the underlying principle is about a class of microflow, name the
   microflow class. (Toolkit `CLAUDE.md` → authoring rule 1: routing rows are trigger conditions.)
2. **The third leg is specific to task/state screens and is easy to forget**, because the first
   two are enough for a *popup* — a popup that closes cannot be clicked again. A full page can be
   re-opened from a deep link, a grid row, or the browser back button, and will happily offer a
   decision that can no longer be taken. Key the control's visibility on the state the action
   changed. For a Mendix workflow task that is the task's own state, not a domain attribute:

   The page-widget visibility expression compares the task's state with InProgress, on the container
   that holds the decision buttons (form: load server skill `mendix-pages`; do not guess it). Read it
   back with `(page-view 'M.P)`.

   Keying it on a domain attribute instead is a trap where the domain object has no attribute for
   the outcome — on the project above, `ProjectStub` records the NPD and Vendor decisions but not the
   Die Go one, so two of the three pages had nothing to key on. The task's state always exists.

3. **On the failure branch, do not complete the task.** Where the button calls a validating
   sub-microflow, the set-task-outcome and close-page activities belong inside the success branch only; the
   else branch shows a message of type Error and leaves the task `InProgress` so the user can correct and
   retry. A flow that refuses silently is the same defect wearing different clothes.

## The e2e assertion this owes

The e2e side of this rule is the harder half, because the standard workflow assertion —
*the state moved in the data* — passes over the whole defect. It passed over all four
buttons above for weeks. After clicking any completing control, a journey must assert:

- a message/toast is present in the DOM (`.mx-message, .alert, [role=alert]`), **or** the page
  navigated away; and
- the control that was clicked is no longer offered.

Assert on the DOM after the click, not on the stored data. The data was never the thing that
was broken. Use lib.js `step()` and `shot`.

## Applying this rule to a new project

Before calling a create-from-popup flow done, check: does the button's target microflow either
(a) closes the page promptly after the commit, or (b) leave the popup open with a visible
success/failure indicator wired via dynamic classes? If neither, it's not done — flag it
explicitly rather than letting a happy-path e2e test (which only checks the DB row was created,
not what the user actually saw) pass silently over the gap. This is the same underlying
principle as a bug-submission checklist's evidence gate: a passing backend check is not evidence
about what the user experienced.
