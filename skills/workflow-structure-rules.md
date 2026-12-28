# Workflow Structure Rules: what the Mendix engine accepts, for any writer

**Applies to:** Mendix CLI 0.9.0-beta (MCP `read` / `apply`), designing, extending or reviewing a Mendix native Workflow.
**Purpose:** the platform rules a workflow must satisfy *regardless of tool*: where a path may
end, what a boundary event or event sub-process may contain, how many outcomes an activity
needs, who a task may target, which edits break running instances. The shape rules hold for any
writer. How to write a workflow: load server skill `mendix-workflows` (`(skill 'mendix-workflows)`);
this file is the shape the model must have before any form is written. Read it at design time
(architecture blueprint, module brief) and again when a Studio Pro error code in §10 shows up
after a clean dry run.

**Source:** the Mendix MCP team's `workflow-common` / `workflow-update` skills (received
2026-09-02), translated to construct names. A rule in this file is a constraint on the *model*;
whether a Mendix CLI form writes the construct is in the probed table of §11. What happens when people
use the workflow (task pages, targeting, send back, stuck cases), with one complete example:
`learned-workflow-runtime.md`.

**Where this file deliberately differs from that source** (a conflict is resolved toward what a
probe or a field run proved, never toward whichever text is newer):

- *Due dates.* The source lists "missing due dates" as an anti-pattern. This toolkit does not add
  a due date or a timer to a task with no SLA in the requirements. A full-text search of a
  15-task approval module's BRDs turned up no deadline language at all. Absence of an SLA is a
  legitimate "no timer" finding.
- *Targeting XPath form.* Both role-filter forms are valid (the token
  `System.UserRoles = '[%UserRole_X%]'` and the three-segment path). §6.
- *Empty-outcome scope.* Extended here to call-microflow-returning-enum and AI agent task, and
  separated from the dead-branch smell it was being confused with (§5).

---


## 1. Every path ends exactly once

A flow is a list of activities. **Nothing may follow a terminal activity**, and a path counts as
ended when its last activity is one of:

- an explicit end — *End workflow*, *Jump to*, or the path-specific ends in §2/§4;
- an outcome-bearing activity (user task, decision, call microflow) **every** outcome of which is
  itself ended, recursively.

Two failures this prevents, both invisible to a clean dry run:

- **Unreachable activity** (CE6689): an activity written after an *End* or *Jump* in the same
  flow. In a script this is any element after the branch that terminated: move it inside the
  branch that should reach it, or into an event sub-process if it is cancellation logic (§3).
- **Multiple ends**: force-appending an *End* to a flow whose last outcome activity already
  ends on every branch. If every outcome ends, the activity ends — do not add another.

The main flow is `Start → … → End`. New activities go after the start and before the end (or
before a *Jump*, when the main flow ends on one).

**A *Jump to* has one fixed target. It cannot return to whichever step sent it there.** So "every
failing step goes to one shared failure node, then retries the step that failed" is not a
workflow you can draw: the retry needs a different target for each step, and there is no
"return to caller". A five-app lab project (Mendix 11.15) drew exactly that for
seven calls. The Stage 3 count (§12) refused it, and the redesign cost a resolution round plus a
resync of the blueprint and three BRDs. When one failure handler must serve N steps:

- put the step and its retry or attention loop in a **child workflow** that each step reaches
  through *Call workflow*. The child holds one handler, and its backward jumps stay inside the
  child, so every target is fixed;
- the child ends **normally** and writes its result on its own context (an outcome attribute).
  The parent reads it in a decision after the call. A sub-workflow returns nothing, and if it
  *fails* or is aborted, the parent fails too (Mendix docs, *Call workflow*). Failure must
  therefore be data, never an error;
- a jump in the parent aborts a running child (same page). Keep jumps in the parent to the
  points where no child is running.

The alternative, one copied tail per step, multiplied a 7-call parent to 21 calls and 43
decisions in that project's count. Count the child design and the copied-tail design (§12)
before you choose.

**Moving steps into a child workflow is a migration, not a refactor.** A field spike (2026-11, Mendix 11.15)
took a 54-activity parent and extracted its credit-check-and-contract loop into a child workflow: parent 54 to 36
activities, child 21, every task name, caption, outcome and timer unchanged, build with 0 errors. Then, on the
first start with the new definition:

- **Every instance paused inside the moved steps went `Incompatible`.** 5 of 7 waiting instances (all 5 inside
  the loop; the 2 waiting before it stayed `InProgress`). Nothing in the app's own UI showed they were stuck: the
  case page still showed the step as current. Decide *drain or migrate* before you deploy. Never let a demo or
  production environment find out.
- **Code that assumes one workflow per case breaks quietly.** A hand-off API that found "the open task of this
  case's workflow" stopped finding it once the task lived in the child: a simulated hand-off test went 9/9 to 2/9.
  Fixed by looking tasks up by case across parent and child. Tests that count instances ("got 2, expected 1") fail
  too, though parent plus child is correct. Search every app and report for that assumption first.
- **The workflow admin page has to know about children.** Every case inside the loop was listed twice (parent and
  child, unlabelled) and the headline counters double-counted. Show one row per case, with the child nested.
- **A per-step error pattern does not move into a child.** `call workflow` has no outcomes, so a "Close case"
  inside the child cannot end the parent: you need a decision after every call, which keeps the repetition. A
  per-step "Retry step" jump cannot cross the workflow boundary. Extract a *business* loop with one entry and one
  exit; leave the per-step technical-error tasks in the parent.

Journey numbers from that spike (pass/fail/invalid): 68/0/4 baseline, 27/2/3 of 32 after the extraction, 67/1/4 after
the task-lookup fix, 60/8/4 after the admin fix. The 8 failures sit on one tab, are **unexplained** and were not
rerun. Treat the spike as proof of the risks, not of a finished migration.

## 2. Boundary events — type decides the terminator

A boundary event hangs on one parent activity. Only these can carry one: *wait for
notification*, single-user task, multi-user task, *call microflow*, *call workflow*.

| The request says | Type | Its path MUST end with |
|---|---|---|
| "cancel / abort the task if…", "time out and stop", "escalate and close" | **Interrupting** — aborts the parent | *End workflow* or *Jump to* (Jump may return to the main path) |
| "if it times out, go to <other task>" | **Interrupting** | *Jump to* the named target |
| "send a reminder while waiting", "log status during…", "notify but continue" | **Non-interrupting** — parent keeps running | *End of boundary event path* — waits for the parent to complete, then continues |

Wrong pairings are rejected by Studio Pro: an interrupting path ending in *end of boundary
event path*, or a non-interrupting one ending in *End workflow*. Decide the type **before**
writing the body; the terminator follows from it. Whether the task deserves a timer at all is a
separate question — no SLA in the requirements, no timer.

**One interrupting boundary per activity is the safe design, and a non-interrupting path cannot end the workflow.**
On Mendix 11.15 a second interrupting boundary on the same parent was refused (CE6697). On 11.18.0 the check and
MxBuild accept two; in a running app the first to fire ended the task and the second never fired (probed on
0.9.0-beta). Check your version before you design with two. `end workflow` inside a
non-interrupting path is CE1844. On a version that refuses the second one, once a task
carries an interrupting cancellation timer, a second "abort on signal" trigger can be neither
kind of boundary. Field case (a card-disbursement requirements-driven build,
2026-09-26): the design wanted an API call to notify a boundary on a task that already had an
interrupting timer; both routes were refused at check time, and the API completed the task
directly instead. Pick the second trigger's mechanism — task completion, or an event
sub-process (§3) — before scripting either boundary.

## 3. Event sub-processes — cancellation lives outside the main flow

An event sub-process is a **sibling of the main flow, not part of it**. It has its own flow,
which begins with exactly one start event, of one of four kinds: {notification, timer} ×
{interrupting, non-interrupting}.

- **Notification-triggered** — fired by the notify-workflow microflow activity, matched on
  the *notification name*, not the sub-process name. The payload is visible inside.
- **Timer-triggered** — fired at `firstExecutionTime` (a workflow expression, §8; the Studio Pro
  default is `addDays([%CurrentDateTime%], 1)`). Only the **non-interrupting timer** may recur:
  `interval ≥ 1`, unit one of Minute/Hour/Day/Week/Month (Second and Year exist in the enum and
  are refused), `maxExecutions ≥ 2` counting the first fire. A value outside those bounds is
  refused, not rounded (the Mendix CLI writes it and only warns: CW8614) — say so, offer the nearest legal value, never report it as applied.
- **Interrupting** cancels the main flow *and every other running sub-process* first, then
  runs. Use for abort/override. **Non-interrupting** runs in parallel: notifications, audit,
  monitoring.

Hard constraints: one live instance per defined sub-process (a second trigger returns `false`
and starts nothing); the workflow stays *In Progress* until the main flow **and** every active
sub-process have ended; no nesting; jumps never cross between the main flow and a sub-process
or between two sub-processes (within one: jump to its start aborts and re-arms, jump to its end
completes). A sub-process sees the context object, its own variables and the trigger payload —
**not** main-flow variables or decision outcomes; read from the database or pass it in the
notification. The sub-process flow ends by §1's rule; *end of boundary event path* is never
legal inside one — that activity belongs to §2 only.

Replacing the start event (timer ↔ notification, interrupting ↔ not) is a remove-then-add;
removing the start event *alone* leaves an invalid sub-process. Ask which the user meant —
change the trigger, or delete the whole sub-process. A recurrence does not survive the switch
to an interrupting timer; say that it is lost.

Naming: `ESP_<Purpose>`.

## 4. Parallel split — branches end locally, never the instance

- At least **two** paths (CE1845 below that; the Mendix CLI form adds an empty second path itself, so a split
  written with one path passes: read it back).
- No *End workflow* anywhere inside a branch, at any depth — including outcomes of a user task
  nested in the branch (CE1844).
- No *Jump to* inside a branch (CE6682 and CE7415 in the Mendix CLI check, MW0012 in the older one), and a jump placed under a split may never target
  *End workflow*.
- Each branch closes with *end of parallel split path*.

> **A parallel split path with no terminator passes every build gate and still voids the path at runtime.**
> (Confirmed 2026-09-14 against Studio Pro controls.) A split whose paths lack
> *end of parallel split path* builds clean, reads back with every task correctly nested, and
> then the runtime skips every path in the same millisecond, because a path with no terminator
> has no resolvable continuation. On a 16-station approval workflow this silently voided 8
> stations with no error anywhere. **Count paths, not branches:** a nested split needs terminators
> for its inner paths too.
>
> The Mendix CLI form writes the terminators itself (`end-path`, also in a nested split), and a split of three
> paths with a nested split ran every path (probed on 0.9.0-beta). A script that rewrites the flow as raw
> elements must be checked again afterwards.
>
> Verify a split with a **live run** and the workflow activity entity `System.WorkflowActivity`
> in the running app. A green `bin/mendix-gate.sh check` is not evidence in either direction.

"End the workflow from inside a branch" is not expressible; end the branch and model global
cancellation as an interrupting event sub-process (§3). Before flagging a missing split, read the workflow back (server skill `mendix-workflows`).

**Ad-hoc sub-process (public beta, from Mendix 11.18).** Its activities run independently, in any order,
as often as needed, or not at all, so the order of the flow no longer enforces a business rule. Before
you use one, write the invariants down (who may act, four-eyes, which outcomes are allowed in which
state) and enforce each one in the task logic or its access rules, not in the shape. It is off by default
(a Studio Pro preference; with it off, Studio Pro reports consistency errors on a model that holds one). The
Mendix CLI writes it, MxBuild builds it and it ran (probed on 0.9.0-beta, §11); the check gives only the note
CI8486 about the preference. Sources:
[release notes](https://docs.mendix.com/releasenotes/studio-pro/11.18/),
[Ad-Hoc Sub-Processes](https://docs.mendix.com/refguide/workflow-ad-hoc-sub-processes/).

## 5. Outcomes

- A single- or multi-user task always has **≥ 1** outcome; a parallel split **≥ 2**. A request
  to "remove all outcomes" removes the extras and keeps the minimum.
- **A lone outcome carries no body.** When an activity has exactly one outcome, the activities
  belong after the activity in the parent flow, not nested inside the outcome. That is the rule
  behind CE1876: the single-outcome form that passes is the empty block.
- **Every enumeration-branching activity carries one outcome per value *plus* an Empty path.**
  This holds for all three: the *decision* activity, a *call microflow* returning an enum, and
  the *AI agent task*. Enum outcome values are fully qualified: `Module.Enumeration.Value`; the
  Empty outcome carries no value. Route Empty somewhere sensible — usually a user task that
  supplies the missing value.

  The failure: an entity attribute left unassigned reaches a decision nobody planned an Empty branch for. With the
  Mendix CLI, `create-workflow!` with `(enumeration E)` **silently adds** each outcome you left out, with no steps, and
  the case goes on past the decision as if nothing was missing (ran on 0.9.0-beta: an empty value and an unhandled
  value both went on). No check reports it, so read the workflow back and give Empty its steps. CE6686 comes only when
  the outcome is removed afterwards, or when `(enumeration E)` is left out. In the older engine the case stalled there
  with no error.

  Do not confuse *outcomes* with *outcome bodies*. The dead-branch smell is about an outcome whose **body** is empty and pointless; it is not
  licence to omit the outcome. Declare every value, leave the bodies you do not act on empty.
- A *call microflow* branches on what the microflow returns: void → no outcomes; boolean → two;
  enumeration → per the rule above.
- **A microflow a workflow calls returns nothing by default, and its `call microflow` step has no outcomes**
  (shared toolkit preflight STOP row 34). Return Boolean or an enumeration only when at least two outcomes lead
  to *different* activities. Every decision and outcome-bearing step gets a readable caption
  (*'Waiting for the back office?'*), never the default `Decision`. Why: it is what an agent writes when
  nothing stops it. Microflow habit says "return a success flag", so the callee is declared `Boolean` and ends in
  `return true`, and the call draws a true/false split whose branches both do nothing. Reviewers read that as
  an unhandled failure path, and the next agent "fixes" the empty `false` branch with error handling that can never
  run. Field count (2026-11): 91 such splits in 5 workflows across 3 apps, check at 0 errors, journeys all
  passing; after the callees returned nothing the same audit counted 0 and the happy and unhappy runs still
  passed. Before the row is applied, read each `call microflow` step you wrote and its callee's return type:
  a Boolean or enum return whose outcomes are all empty is a defect. Count only splits where *every* outcome is
  empty: a one-sided split whose other branch does real work is correct (13 of 13 such splits were kept).
- An **AI agent task** may only carry `BooleanConditionOutcome`, `EnumerationValueConditionOutcome`
  or `VoidConditionOutcome`, its outcomes must mirror the companion microflow's return values
  exactly, and it may have outcomes at all only once that microflow is assigned. Re-generate the
  outcomes whenever the microflow's return type changes.

## 6. User targeting — derive it from the sentence, then confirm

| The request says | Mechanism |
|---|---|
| a role or attribute is named ("managers", "admins", "active reviewers") | XPath over users, filtered on role |
| a noun *performs the action* ("the manager approves", "team lead signs off") — the subject **is** the target | XPath over users — a role in an approval sentence is targeting, not colour |
| "HR **or** manager can approve" | **one** task, one XPath with `or` — never two tasks |
| a workflow *group* is named ("the Finance group") | XPath over `System.WorkflowUserGroup` |
| conditional logic ("the employee's direct manager") | targeting microflow returning `List of System.User` (or of groups) |
| the assignee is **data on the record**, not a rule ("the person nominated on the request", "whoever the requester picked") | **either** a targeting microflow returning the nominee as a one-element list (proven, §11), **or** no targeting + an *On created* workflow event handler. See "Assignment carried in data" below |
| nothing is said | **ask** — `interview-protocol.md`. The MCP team's default is "no targeting, never guess"; in this toolkit the silence is a gate question, and *no targeting* is the recorded `ASSUMED` answer only when the user says "you decide" |

Three rules that do not depend on the mechanism:

- **An empty targeting result fails the instance.** XPath or microflow returning zero users or
  groups is a runtime error, not an unassigned task. Every user task needs an error handler —
  a *change workflow state* (abort / restart / recovery) plus a log line — or a targeting
  expression that provably cannot be empty (an `or` with the Administrator role is the toolkit's
  usual guard).
- **Two or more approval steps need different people**, unless the owner decides otherwise (record it).
  Store each decider on the context object. Every later step targets **users** (a group cannot leave out one member)
  and excludes the requester **and** those deciders; the decision microflow refuses `$currentUser` if they are one.
  Keep the exclusion outside the `or` guard, else an Administrator who decided step 1 gets step 2 back:
  `[(System.UserRoles = '[%UserRole_Finance%]' or System.UserRoles = '[%UserRole_Administrator%]') and id != $WorkflowContext/M.Req_Requester and id != $WorkflowContext/M.Req_Step1Decider]`
  (V 0.9.0-beta `app check`, 2026-12-23; not run). It can now find nobody, so step 2 still needs the error handler.
  Failure: step 2 left out only the requester, so a line manager who was also in Finance approved both steps.
- Prefer **group** targeting for team work (not for a later approval step, above): membership is evaluated live, user targeting is
  snapshotted at task creation. Turn on *auto-assign when targeting yields one user* where the
  logic guarantees exactly one.

**Assignment carried in data.** Where the legacy system stores *who* on the record rather than
deriving it from a role, the four mechanisms above all fit badly — XPath and targeting microflows
answer "which users match this rule", and the answer here is "the one this row names". The
shape is: targeting = **none**, plus an *On created* handler on the workflow (the
`onWorkflowEvent` slot, a sibling of the flow — not an activity in it) running a microflow that
reads the nominee off `$WorkflowContext` and writes the task's user association. Roles do not
disappear in that model, they become **eligibility**: keep the role check as a validation on
nomination, not as the targeting expression.

**The other supported shape, and usually the better one: a targeting microflow returning a
one-element list.** "Which users match this rule" and "the one this row names" are not different
questions to a targeting microflow — a microflow that reads the nominee off the context object and
returns `[that user]` is a faithful expression of assignment-by-data, and it works as a
targeting microflow (§11). The *On created* handler can be written too (§11).
Prefer the microflow unless something specifically needs the handler. Two things fall out of it for free:

- **The empty-result rule above is satisfied structurally**, without a separate error handler. Write
  the resolver as a fallback chain — nominee if set, else the eligibility list, else a wide backstop
  with a log-warning step, and it cannot return zero users while any backstop user exists. It also
  tells you in the log when it degraded, which an XPath cannot.
- **One shared resolver, N thin wrappers.** Give the shared microflow a station/step key parameter
  and let each task call a one-line wrapper passing its own literal. Adding a station is then one
  wrapper, not a new rule.

The handler shape stays correct and stays documented — take it when the assignment must be written
onto the task *as a side effect* rather than merely computed. Recording either choice needs the sentence it came from, per this section's rule.

The failure this avoids: modelling a nominated assignee as an XPath over a role delivers the task
to *everyone* holding that role. On a 15-station process with ~700 nominations per station that is
not a near miss, it is a different application.

An unfamiliar role name ("vendor", "inspector") is still a role: target it and tell the user to
confirm the role exists — do not downgrade to no targeting because the word is unusual.

XPath syntax note: **both role-filter forms are valid**, the MCP team's token
`System.UserRoles = '[%UserRole_X%]'` and the three-segment path
`System.UserRoles/System.UserRole/Name = 'X'`. Do not write a *two*-segment path: that is CE7801 in the Mendix CLI check (CE0161 in Studio Pro).

## 7. Multi-user tasks

Pick the decision method from the business rule, not the default: **consensus** (all agree),
**veto** (one dissent decides), **majority** (absolute > 50 % or relative), **threshold** (a
count or percentage — quorum), **microflow** (custom aggregation). Completion timing: *when the
outcome is known* (default — 6 of 10 cast and the majority is already decided) versus *when all
participants completed* (you need every response on record). A microflow decision method that
returns no outcome fails the instance — always return a default.

## 8. Expressions — two variables, nothing else

Workflow expressions (decision conditions, due dates, timer `firstExecutionTime`, wait-for-timer
delay, name/description parameters `{1}`, `{2}`) see exactly `$WorkflowContext` (your context
entity) and `$WorkflowInstance` (`System.Workflow`). `$currentUser`, `$currentSession` and any
microflow variable are **not** available.
Non-string values are converted (`toString`, `formatDateTime`) before use in captions.

The failure, verbatim — these are the two forms agents actually write, and both are rejected:

```
$currentUser/Name                 ← WRONG. Not available in a workflow expression.
$Order/Amount                     ← WRONG. A microflow-style object variable; there is none here.
$WorkflowContext/Order/Amount     ← right: everything hangs off the context entity
$WorkflowInstance/DueDate         ← right: instance metadata
```

A *call microflow* does not help either: the engine runs it as System, so `$currentUser` is not the person who decided. Record the decider in the task page's own microflow, or on the ended task. **It does not have `$WorkflowUserTask`**: what you can pass is `$WorkflowContext` / `$WorkflowInstance`, and on a boundary path of a user task also `$ParentTask`. See §11.
A bracketed association filter in a decision expression is not available either: that is a microflow with a retrieve.

**Compute, then branch.** A *decision* reads an expression on the context; it cannot call a
microflow. When the rule needs logic (a threshold, a lookup, a count), do not wrap it in a
microflow the decision calls. Write the result to a **Boolean (or enumeration) attribute on the
context entity** in a *call microflow* that runs earlier in the flow, then branch on it:

```
call-microflow Mod.ACT_Review_Evaluate with $WorkflowContext   (sets Case/NeedsSecond)
decision on $WorkflowContext/NeedsSecond: true -> user task ...; false -> empty
```

The shape above is pseudo-notation; the real forms come from server skill `mendix-workflows`.

Three limits the same field run hit, none of which a dry run explains well (Mendix 11.15, one
five-app lab project): (a) a microflow *called from a workflow* returns **Boolean, an
enumeration or nothing**, so hand a computed value back by
storing it on the context entity, not through a `String` or entity return; (b) a decision's
condition is a Boolean or enumeration expression on `$WorkflowContext` or `$WorkflowInstance`
only, hence the stored attribute above; (c) a user task with a single outcome holds no
activities in that outcome (CE1876): put the call **after** the task (§5). A
"compute then branch" call microflow also needs its result attribute to exist before the
workflow script runs, so the entity write comes first.

## 9. Versioning — which edits break running instances

Relevant the moment a workflow is redeployed with live cases (migration cutover, any Stage 6+
change). **Safe:** adding activities to paths not yet executed; removing activities from the
path currently executing; reordering within an active path; changing properties (names,
microflows, pages, due dates, completion conditions); adding outcomes to a decision.
**Conflicting:** replacing the context entity; deleting the definition; removing the activity an
instance is *on*; introducing a parallel split into an active path; moving activities out of
their original scope. Conflicts surface per instance as *abort / restart / mark resolved* — plan
a *Jump to* based migration or accept the manual resolution, and rehearse against a copy with
in-flight instances before touching production. A full regeneration of the workflow carries the same warning.

An operator acting on a running instance also acts on its event sub-processes (§3), which is
easy to miss when writing the runbook for cutover:

| Operation on the workflow | Effect on each active event sub-process |
|---|---|
| Abort | stops permanently — it cannot be re-triggered |
| Restart | aborted and reset to waiting |
| Pause | halted, resumes when the workflow is unpaused |
| Error in the main flow | stops; resumes once the error is corrected |

## 10. Studio Pro error codes this file explains

| Code | Meaning | Section |
|---|---|---|
| CE6689 | activity unreachable: written after a terminal | §1, §3 |
| CE1844 | *End workflow* inside a non-linear path (parallel branch, or a non-interrupting boundary path) | §4, §2 |
| CE6697 | a second interrupting boundary event on one activity (11.15; accepted on 11.18.0) | §2 |
| CE1845 | parallel split with fewer than two paths | §4 |
| MW0012, CE6682, CE7415 | *Jump to* inside a parallel branch, or into or out of one | §4 |
| CE0105 | a path that does not end in an end or a jump | §1 |
| CE6686 | the outcomes do not match the expression or the microflow's return type; an outcome was removed, or `(enumeration E)` was left out. An outcome you never wrote is not reported | §5 |
| CE6678 | a called microflow returns something other than nothing, Boolean or an enumeration | §5 |
| CE6677 | a targeting microflow with the wrong parameters | §11 |
| CE1834 | user task has no page. The page's parameter must be **`System.WorkflowUserTask`**; `System.UserTask` does not exist, and a page built against it never satisfies the check |  §11 |
| CE1876 | single-outcome shape | §5 |
| CE7801, CE0161 | targeting XPath malformed (Mendix CLI check, Studio Pro) | §6 |
| CE6681 | a jump that does not resolve: read it as "no valid target exists", then check the target's kind | §1 |

Other codes (CE7412, CE0117, CE0111): `bin/mendix-gate.sh check` prints them; load server skill `mendix-workflows`.

## 11. Writing coverage on Mendix CLI

Probed 2026-12-28 with Mendix CLI 0.9.0-beta on Mendix 11.18.0. *Ran*: the step was executed in a running app and
its effect read back. *Built*: dry run without error and MxBuild with 0 errors. *Dry run*: no error from
`(diagnostics …)`, nothing more. Notation: `(skill 'mendix-workflows "references/notation.md")`.

| Construct | Form | Result |
|---|---|---|
| User task with outcomes | `user-task`, `(outcome "Text" …)` | probed on 0.9.0-beta: ran |
| Task page with task **and** context parameter | `(parameter Task System.WorkflowUserTask) (parameter Request M.Request)` | probed on 0.9.0-beta: ran, both filled |
| Targeting users | `xpath-users`, `microflow-users` | probed on 0.9.0-beta: ran |
| Targeting groups | `xpath-groups` with the token, `microflow-groups` | probed on 0.9.0-beta: ran up to a task for the group; completing it as a member not probed |
| No targeting | `(targeting none)` | probed on 0.9.0-beta: ran; the task is open and nobody has it |
| Assign when one user is found | `(autoAssignSingleTargetUser #t)` | not probed |
| Due date | `(due "expr")` | probed on 0.9.0-beta: built |
| *On created* microflow of a task | `(onCreatedEvent (MicroflowBasedEvent (microflow M.MF)))` | probed on 0.9.0-beta: ran |
| Multi-user task: consensus, veto, majority, threshold, microflow | `multi-user-task` with `(completionCriteria …)` | probed on 0.9.0-beta: all five ran, with one or two voters |
| Number of required users | `(targetUserInput (AbsoluteAmountUserInput …))` | not probed |
| Wait for all votes | `(awaitAllUsers #t)` | probed on 0.9.0-beta: built; the waiting itself not seen |
| Decision, Boolean | `decision`, outcomes `#t` `#f` | probed on 0.9.0-beta: ran (true side), false side built |
| Decision, enumeration | `(enumeration E)`, one outcome per value plus `empty` | probed on 0.9.0-beta: ran, also with an empty value; outcomes you leave out are added without steps (§5) |
| Call microflow: nothing, Boolean, enumeration | `call-microflow` | probed on 0.9.0-beta: ran |
| Parallel split, also nested | `parallel`, `path` | probed on 0.9.0-beta: ran, all paths |
| Jump back, forward, into another outcome | `(jump "name" "target")` | probed on 0.9.0-beta: ran |
| Wait for a time | `(wait-timer … (delay "expr"))` | probed on 0.9.0-beta: ran |
| Wait for a notification | `wait-notification` | probed on 0.9.0-beta: ran |
| Boundary event on a user task: timer and notification, interrupting and not | `boundary` with `(name …)` | probed on 0.9.0-beta: all four ran |
| Boundary event on a wait for notification | `non-interrupting-timer` | probed on 0.9.0-beta: ran |
| Boundary event on a call microflow or call workflow | `boundary` | probed on 0.9.0-beta: dry run |
| Event sub-process, four start kinds | `add-event-sub-process!` | probed on 0.9.0-beta: all four ran |
| Repeating timer start | `(recurrence (LinearRecurrence …))` | probed on 0.9.0-beta: built, first run seen; the repeat not seen |
| Call workflow | `call-workflow` | probed on 0.9.0-beta: ran, parent went on after the child |
| Ad hoc sub-process (beta) | `ad-hoc-sub-process`, `activate-ad-hoc-sub-process` | probed on 0.9.0-beta: ran |
| AI agent task | `ai-agent-task` | probed on 0.9.0-beta: ran with an ordinary microflow; with an agent not probed |
| Workflow event handler | `onWorkflowEvent` with `WorkflowEventHandler`; the microflow takes `System.WorkflowEvent`, `System.WorkflowRecord` **and** `System.WorkflowActivityRecord` (else CE6691) | probed on 0.9.0-beta: ran |
| Start and notify from a microflow | `call-workflow`, `notify-workflow` | probed on 0.9.0-beta: ran |
| Abort, retry from a microflow | `(workflow-operation abort W (reason "…"))`, `retry` | probed on 0.9.0-beta: ran |
| Pause, unpause, restart, continue | `workflow-operation` | probed on 0.9.0-beta: dry run |
| Read the context, list jump options | `get-workflow-data`, `generate-jump-to-options` | probed on 0.9.0-beta: dry run |
| Apply a jump option | `apply-jump-to-option` | not probed |
| Microflow as a workflow action in the toolbox | `(workflow-action "Caption" "Category")` among the parameters | probed on 0.9.0-beta: built; the toolbox not looked at |
| Annotation on the canvas | `Workflows$Annotation` | not probed |

Known-bad controls in the same session were refused as they should be: a path without an end (CE0105), a step after an
end (CE6689), an end or a jump in a split, a jump to an end, an interrupting path without an end, a
String-returning microflow. **Not refused:** a second interrupting boundary (§2), a split written with one path (§4), a
missing enumeration outcome (§5), and a repeat with a wrong unit or count (§3, only the warning CW8614).

Rules of the platform, whatever writes the model:

- **A task page takes `System.WorkflowUserTask`, and best also the context entity**, never the
  context entity alone (CE7412). With only the task, the page has to find your record itself, and shows nothing
  when the link is missing (`learned-workflow-runtime.md`). So **the task pages are a prerequisite of the workflow row**, not a later
  UI row: build them first.
- **A targeting microflow takes TWO parameters, `System.Workflow` AND the context entity, in that
  order.** One parameter is the natural thing to write and it is wrong (CE6677).
- **A microflow called from a workflow does not have `$WorkflowUserTask`.** Its scope is
  what you pass in (`$WorkflowContext` / `$WorkflowInstance`), and it runs as System. Passing the
  task is CE7823 (CE0117 in Studio Pro). **Exception:** on a boundary path of a user task,
  `(param Task "$ParentTask")` works (ran on 0.9.0-beta). Elsewhere, a microflow that needs the task looks it up off `$WorkflowInstance` through
  `System.WorkflowEndedUserTask`.
- **Decisions: prefer outcomes on the user task** where the branch is a human's answer. A decision
  is for a branch on data.
- **A reject path ends the workflow or jumps to a real earlier target.** A backward jump from
  the first task has no target (CE6681).
- **Targeting is a microflow per stage, never a role XPath, whenever roles are collapsed** (five
  approver populations on one `Approver` role would put every stage in every approver's inbox),
  each wrapper with the two-parameter signature.
- **A clean dry run proves nothing about a workflow.** In the earlier engine the checker was wrong on
  5 of 12 workflow constructs probed and one left the project unopenable. Run
  `bin/mendix-gate.sh check` after every workflow write, and use a live run for splits.
- **Use a known-bad control.** A probe with no known-bad control cannot tell "it works" from
  "the probe is blind".

A construct that is *not probed* or only a *dry run* above: try it on a throwaway copy, build it and run it before
a design depends on it. A construct with no form stays a named row in the build plan ("not writable, confirm with
the user"), never a silent omission.

## 12. Before you call a workflow designed — count it

Run this against the drawn diagram (Stage 3) and again against the written workflow (Stage 5). Every
line ends on a number, and the number has a denominator taken from the workflow itself. Write the
counts down; "checked" with no count is the unfalsifiable-checklist failure this list exists to
prevent.

| # | Check | Bound |
|---|---|---|
| 1 | Paths that end exactly once (§1) | N of N paths; 0 activities after a terminal |
| 2 | Boundary events whose type is named **and** whose terminator matches that type (§2) | N of N boundary events |
| 3 | Parallel splits with ≥ 2 paths, and 0 *End workflow* / 0 *Jump to* at **any** depth inside a branch (§4) | N of N splits |
| 4 | Enum-branching activities carrying every value **plus** Empty (§5) | N of N decisions + call-microflows-returning-enum + AI agent tasks |
| 5 | User tasks whose targeting mechanism is named, with the sentence it came from quoted (§6) | N of N user tasks — `ASSUMED: no targeting` is a legal entry, blank is not |
| 6 | User tasks that either have an error handler for empty targeting, or a targeting expression that provably cannot be empty (§6) | N of N user tasks |
| 7 | Multi-user tasks with decision method **and** completion timing stated, sourced to a business rule (§7) | N of N multi-user tasks |
| 8 | Expressions referencing only `$WorkflowContext` / `$WorkflowInstance` (§8) | N of N expressions |
| 9 | Event sub-processes with exactly one start event, correct family, and recurrence within bounds (§3) | N of N sub-processes |
| 10 | Constructs checked against the table in §11 and marked *ran*, *built*, *dry run*, *not probed* or *no form* | N of N constructs used; every construct below *built* is a build-plan checklist row |
| 12 | Called microflows exposed as workflow actions (the workflow editor's toolbox): `(workflow-action "Caption" "Category")` among the parameters, one category name per app | N of N called microflows that are **not** `SUB_` prefixed |
| 11 | **If the source is a BPMN/swimlane diagram:** pools counted, lanes carried into row 5's targeting, and every element screened against §13 | N pools = N workflows; N of N source elements screened; every NOT-SUPPORTED element has a `fit-gap.md` row. *"Source is not a process diagram"* is a legal entry |
| 13 | Later approval steps that exclude the requester and every earlier decider, in targeting **and** in the decision microflow (§6) | N of N later approval steps; a recorded owner decision that one person may do both is a legal entry |

A workflow going into a build plan with row 10 unfilled is the omission this file exists to stop:
the model builds, `mx check` is green, and a construct the requirements asked for is simply not
there.

---

## 13. Reading a BPMN source — pools, lanes, and the elements Mendix cannot express

**Read this whenever the source of a process is a BPMN diagram, a Visio/drawio process map, or any
"swimlane" picture** — which is most migrations of a real approval or case process. §11 answers
*what can the writer express*; this section answers the question before it, *what can the engine express
at all*, and it is the one an unsupported source element fails at.

Mendix publishes its own element-by-element verdict:
[BPMN coverage](https://docs.mendix.com/refguide/bpmn-coverage/). Read the live page rather than
trusting the table below to stay current — this is a summary as of 2026-09-14, and the platform
moves. **Two hops, never one:** BPMN element → Mendix construct (this section) → whether a Mendix CLI form
writes it (§11). A native element with no form is a named build-plan row, not a gap; a BPMN element Mendix
does not support is a *redesign*, and it belongs in `fit-gap.md` at Stage 3, not in a build log at
Stage 5.

### Pools and lanes are implementation, not decoration

This is the mapping most often lost, because a swimlane picture reads as documentation:

- **One pool = one workflow.** The workflow *is* the process boundary. A source diagram with
  three pools is **three workflows** with messages between them, not one workflow with three
  regions. Count the pools before you count anything else — a three-pool source collapsed into a
  single workflow is a different application, and no gate downstream will notice.
- **A lane = a targeting statement.** Mendix implements lanes as user-task assignment via roles
  and workflow groups, so every lane boundary a task sits inside is a claim about *who works it*.
  Carry the lane name into §6's targeting derivation as the requirement sentence, then choose the
  mechanism by §6's rules — and heed §6's warning: a lane labelled with a role name is **not**
  evidence that a role XPath is the right mechanism, because a lane often names a *population*
  whose members are data on the record.
- **Cross-pool arrows are call-workflow or notify-workflow**, never a transition. A message
  flow that crosses a pool boundary in the source is an integration point in the build plan.

`architecture-blueprint.md` Step 3d draws cross-persona journeys as a *documentation* artifact.
That is a different thing from this, and does not discharge it: a journey diagram shows handoffs
between people, this decides how many workflows exist and who each task targets.

### The mapping table

| BPMN element | Mendix | Then check |
|---|---|---|
| Exclusive gateway (XOR) | **Native**: Decision | Often better expressed as outcomes on the preceding user task (§11) |
| Parallel gateway (AND) | **Native**: Parallel Split | Path terminators after every write (§4) |
| **Inclusive gateway (OR)** | **Workaround**: parallel split *with a decision on each path* | **Cost this explicitly in `fit-gap.md`**; do not let it enter a build plan as one row |
| User task | **Native**: User Task | Page takes `System.WorkflowUserTask`; targeting microflow takes two parameters |
| Multi-instance parallel user task | **Native**: Multi-User Task | decision method + completion timing (§7) |
| Service / script / business-rule / manual task | **Native or workaround**: Call Microflow | |
| Send task | **Workaround**: Call Microflow + Notify Workflow | |
| Receive task | **Native**: Wait for Notification | |
| Call activity / reusable subprocess | **Native**: Call Workflow | |
| Event sub-process | **Native** | form availability (§3, §11) |
| Timer: intermediate catch, boundary interrupting/non-interrupting | **Native** | more than one interrupting boundary per activity: §2 |
| Message / signal / conditional / escalation / compensation / cancel events | **Workaround**: microflow combinations | per-case; probe before promising |
| Link events (throw/catch) | **Native** | form availability |
| None start / none end | **Native** | end-of-branch has its own terminators (§4) |
| Text annotation | **Native** | form availability |
| Data object / input / output / store | **Workaround**: domain entity + workflow parameter | the context entity |
| **Event-based gateway** | **NOT SUPPORTED** | redesign |
| **Complex gateway** | **NOT SUPPORTED** | redesign |
| **Embedded / transaction subprocess** | **NOT SUPPORTED** | redesign |
| **Ad-hoc subprocess** | **Beta from Mendix 11.18**; before that **NOT SUPPORTED** | write the invariants first (§4), else redesign |
| **Terminate end event** | **NOT SUPPORTED** | redesign. The platform's own statement of the hole §4 describes |
| **Multiple / multiple-parallel events** (all variants) | **NOT SUPPORTED** | redesign |
| **Group artifact** | **NOT SUPPORTED** | drop; it carries no behaviour |

### What to do with an unsupported element

Never silently drop it and never approximate it in the build. Each one is a `fit-gap.md` row at
Stage 3 naming the source element, why Mendix cannot express it, and the redesign chosen — and if
the redesign changes what the business process *does*, that is a `PROJECT.md` decision to confirm
with a human, not an architecture call (`interview-protocol.md`).

Two that reliably cost more than they look:

- **Event-based gateway** ("whichever happens first: a reply, or the timer") has no construct.
  The usual redesign is a user task with a non-interrupting boundary timer, which changes the
  semantics — both branches can run. Say so out loud.
- **Terminate end event** ("stop the whole instance from here") is unsupported platform-side.
  Model global cancellation as an interrupting event sub-process (§3), and check that a Mendix
  CLI form exists for it (§11).
