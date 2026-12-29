# Microflow Patterns: What a Green Check Does Not Tell You

**Applies to:** any Mendix CLI project (forms checked on 0.9.0-beta, Mendix 11.18).
**Purpose:** the rules for a microflow that commits, validates, imports, loops with calls, or can run without a user.
Each one passes the dry run, `app check` and the build, and then fails in use.

**Not here:** loops and size (`microflow-preflight.md`), basic forms (`mendixcli-idioms.md`), error codes of a refused
write (`mendixcli-traps.md`), messages after a button (`learned-popup-feedback-pattern.md`), REST calls
(`rest-integration-first-time-right.md`). The table of on-error options is in the server skill `mendix-microflows`.

Tags: **RUN** = shown in a running 11.18 app; **DRY** = the form or the error code came back from a dry run on 0.9.0-beta;
**FIELD** = seen in an earlier project, not repeated on this CLI.

## Before the first form: five answers

Write them next to the step you are building, `5 of 5`. "None" is an answer; an empty line is not.

1. **Callers.** Button, REST operation, scheduled event, queue, workflow: which of them can reach this flow, also through
   another flow or a queue? `(usages 'Desk.SUB_Ticket_Close)` lists the direct ones. A system caller: §1. Who did it is stored: §2.
2. **What the page shows afterwards.** Which list or data view must change? §3
3. **One bad item.** Must the good ones stay? §4
4. **Errors.** Who sees the cause, and where? §5
5. **Input.** Which fields are checked, and where does each message appear? §7

## 1. A system session has no user

A published REST operation without platform sign-in, a scheduled event and the after-startup flow run in a system
session. **RUN** for such a REST operation and for a test flow; scheduled event and after-startup **FIELD**.

- `[%CurrentUser%]` in an XPath stops the flow: "token cannot be used in a system session".
- `$currentUser` is empty.
- Look an account up by its login name, which the caller passes in:
  `(retrieve Account (from Administration.Account) (where "[Name = $Login]") (first))`. **DRY**
- `[%CurrentUser%]` is an XPath token, not a value: in an expression it is CE0844. Write `$currentUser/Name`.
- **A queued task has the user of its caller.** Queued by a signed-in user it runs in a new context for that same user, and
  `[%CurrentUser%]` works. Queued from a system session it has no user either. **RUN** for both. Queued by an anonymous
  user: a new anonymous user (Mendix docs, *Task Queue*).
- **A microflow that a workflow calls is different: it runs as System**, not as the person who started the case or
  completed the task (Mendix docs, *Workflow Engine*). Never read the actor there.

*Failure:* a shared flow gained `[%CurrentUser%]` for one screen. The REST start went from 201 to 500. Check, build and
every screen test stayed green, because a browser always has a user. **FIELD**

## 2. Each caller says who acted

A shared flow that stores "who did this" gets the name as a parameter, and **every caller passes its own name**. The
shared flow holds no name and no fallback.

**The name never comes from the client.** The entry flow (what the button, service or schedule starts) reads it from the
session, or is a service and names itself; it has no `Actor` parameter. The `SUB_` with `Actor` gets **no allowed roles**
and is on no page, nanoflow or service: whoever can call it can be anyone (`mendixcli-app-rules.md` rule 10).
Check: `(access-view 'Desk)` shows no role for it.

| Caller | Passes |
|---|---|
| button (`ACT_`) | `$currentUser/Name` |
| REST operation, caller signs in | `$currentUser/Name` |
| REST operation without sign-in | the name of that service, such as `'REST: web shop'` |
| scheduled event | its own name, such as `'Nightly close'` |
| workflow step | nothing: the button on the task page stores the person (`learned-workflow-runtime.md`) |

```scheme
(create-microflow! 'Desk
  '(microflow SUB_Ticket_Close (parameter Ticket Desk.Ticket) (parameter Actor String)
     (1 change Ticket (set Desk.Ticket.Status "Desk.TicketStatus.Done")
                      (set Desk.Ticket.Note "'Closed by ' + $Actor") (commit) (refresh))
     (2 end)))
(create-microflow! 'Desk
  '(microflow ACT_Ticket_Close (parameter Ticket Desk.Ticket)
     (1 call Desk.SUB_Ticket_Close (Ticket "$Ticket") (Actor "$currentUser/Name")) (2 end)))
(create-microflow! 'Desk
  '(microflow PRS_Ticket_Close (parameter Ticket Desk.Ticket)
     (1 call Desk.SUB_Ticket_Close (Ticket "$Ticket") (Actor "'REST: web shop'")) (2 end)))
(create-microflow! 'Desk
  '(microflow SE_Ticket_CloseOld
     (1 retrieve Tickets (from Desk.Ticket) (where "[Status = 'Open']"))
     (2 loop Ticket (in Tickets) (3 call Desk.SUB_Ticket_Close (Ticket "$Ticket") (Actor "'Nightly close'")))
     (4 end)))
```

Wrong: `if $currentUser = empty then 'System' else $currentUser/Name` inside the shared flow. REST and the nightly run
then leave the same name, and the history cannot say which of the two did it. In a trial this one example produced that
fault in 8 of 9 designs. Done when: callers named N of N, different names stored N of N.

Whether the actor may do it is another question: `mendixcli-app-rules.md` rules 3 and 10.

## 3. The page keeps showing old data

A create, change, commit, delete or rollback in a flow that a page starts takes `(refresh)`: the write lands, the browser
is not told. It matters most when a list reads a microflow data source, which is only read again after a refresh.

```scheme
(create-microflow! 'Desk
  '(microflow ACT_Line_Delete (parameter Line Desk.Line) (parameter Ticket Desk.Ticket)
     (1 delete Line (refresh))
     (2 change Ticket (refresh))
     (3 end)))
```

- Refresh the object the list's data source takes as its parameter (`Ticket` above) when the change was made in a
  sub-microflow or concerns other objects.
- No refresh in an event handler or a scheduled flow: there is no page.

*Failure:* "No dashboards yet" while the row was in the database; a removed viewer still on the list. A browser test alone
calls the feature broken, a database check alone calls it fine. Do both. **FIELD**

**Saved only in a separate transaction** (a run log that must survive a failure): the copy in the request is still new.
After browser Back the runtime checks Create rights and refuses: "Attempt to illegally add an object to the state" (HTTP
560). Roll the request's copy back with refresh before the flow ends. Do not grant users Create on the log. Only a
journey with a Back step, as a role without Create, finds it. **FIELD**

## 4. One bad row must not sink the rest

For "import N rows, keep the good ones": three flows, never a handler in the loop body (CE0644). **RUN**
The run is an object of its own: entity `ImportRun` (`StartedOn`), association `Ticket_ImportRun`.

```scheme
(create-microflow! 'Desk
  '(microflow SUB_Row_Post (parameter Ticket Desk.Ticket) (parameter Run Desk.ImportRun)
     (1 change Ticket (set Desk.Ticket.Status "Desk.TicketStatus.Done") (set Desk.Ticket_ImportRun "$Run") (commit))
     (2 end)))
(create-microflow! 'Desk
  '(microflow SUB_Row_Safe (parameter Ticket Desk.Ticket) (parameter Run Desk.ImportRun)
     (1 call Desk.SUB_Row_Post (Ticket "$Ticket") (Run "$Run") (on-error custom-without-roll-back 3))
     (2 end)
     (3 log error "'Import'" "Row {1} failed: {2}" "$Ticket/Name" "$latestError/Message")
     (4 end)))
(create-microflow! 'Desk
  '(microflow ACT_Rows_Import
     (1 create Run Desk.ImportRun (set Desk.ImportRun.StartedOn "[%CurrentDateTime%]") (commit))
     (2 retrieve Tickets (from Desk.Ticket) (where "[Status = 'Open']"))
     (3 loop Ticket (in Tickets) (4 call Desk.SUB_Row_Safe (Ticket "$Ticket") (Run "$Run")))
     (5 retrieve Done (from Desk.Ticket) (where "[Desk.Ticket_ImportRun = $Run]"))
     (6 log info "'Import'" "{1} of {2} rows done" "toString(length($Done))" "toString(length($Tickets))")
     (7 end)))
```

- **`custom-without-roll-back`, not `custom`.** With `custom` one bad row undoes the whole run, also the rows created
  before the loop. *Shown in the running app:* without rollback 2 of 3 rows kept; with rollback the 3 new rows were gone.
  *In the field:* the last bad row undid 158 good ones while the log said "Succeeded".
- **The work flow keeps its default error handling**, so that a row that fails halfway is undone as a whole.
- **Count this run's stored rows after the loop**, not with a counter. The work flow links the row to the run in the same
  change as the status, so a rolled-back row loses the link too. *Failure:* `[Status = 'Done']` counts every row that was
  ever done: 3 done for 1 imported.
- **A row refused by your own check** (a missing field) is not an error: let the work flow return a result and store the
  reason. An `(error)` step on the main flow is refused (CE0710).
- **Many rows:** batches, `microflow-preflight.md`.

Proof: a test with one bad row in the middle, run **twice on the same database**. Both times `N - 1 of N` done, the bad one
named in the log with its cause. **RUN**: "2 of 3 rows done" twice, with 2 done rows there before and 6 after.

## 5. An error leaves its cause

- Every handler logs or stores `$latestError/Message`. *Failure:* 64 rows failed and nobody could see why.
- `continue` keeps no trace. Use it for nothing a user or an auditor would ask about.
- Do not show the raw message to a user; say what to do next.
- A rollback does not undo a REST or Java call that was already made. Make the call last, or store that it was made.
- After an error flow rolled an object back, do not commit that object again: retrieve it fresh. **FIELD**
- **External call:** check the input first, make the call in its own sub-microflow with a handler without rollback, then
  store the outcome. A second attempt belongs in the task queue, not in a loop:
  `(call Desk.SUB_Ticket_Send (Ticket "$Ticket") (queue Desk.SendQueue (fixed-retry 3 10)))`. **DRY**
  The queue tries again only when the flow raises an error. A flow that catches it and returns false runs once.
- **A queued task starts only after the transaction that queued it commits.** Rolled back: no task. Never wait for its result
  in the same flow, and pass only committed objects (Mendix docs, *Task Queue*).

## 6. Set everything, then commit once

Set every required attribute and association first, commit once, as late as possible. *Failure:* a flow committed the new
object before it set the required `CreatedOn`. The first save always failed, nothing was stored, and every look at the
screen passed. **FIELD** If a value cannot exist before the commit, the attribute is not required: change the model.

## 7. Validation: show every fault at once

A `VAL_` flow checks all fields and returns true or false. The `ACT_` flow only calls, branches, saves and closes.

```scheme
(create-microflow! 'Desk
  '(microflow VAL_Ticket (parameter Ticket Desk.Ticket)
     (1 create-variable IsValid Boolean "true")
     (2 decision "trim($Ticket/Name) = ''" (caption "Name missing?") (true 3) (false 5))
     (3 feedback Ticket Desk.Ticket.Name "Enter a name.")
     (4 change-variable IsValid "false")
     (5 merge)
     (6 decision "trim($Ticket/Note) = ''" (caption "Note missing?") (true 7) (false 9))
     (7 feedback Ticket Desk.Ticket.Note "Enter a note.")
     (8 change-variable IsValid "false")
     (9 merge)
     (10 end "$IsValid") (returns Boolean)))
(create-microflow! 'Desk
  '(microflow ACT_Ticket_Save (parameter Ticket Desk.Ticket)
     (1 call Desk.VAL_Ticket (Ticket "$Ticket") (result IsValid))
     (2 decision "$IsValid" (caption "All fields valid?") (true 3) (false 5))
     (3 commit Ticket (refresh))
     (4 close-page)
     (5 merge)
     (6 end)))
```

- Do not stop at the first fault. *Failure:* an empty form turned one field red per press; 44 such stops in one app.
- Each message names an attribute (CE0091 without one), so that it appears at the field.
- A check on two fields tests that those two are filled, not whether earlier checks passed.
- A wrong status or a missing record is not a field fault: test it first, show a message, stop.
- Validation rules on a non-persistable entity are refused (CE0070): check it in the `VAL_` flow.
- Captions of decisions are questions, and the line marked true is the yes: `$Order = empty` asks "Order missing?", not "Order there?". A flow of ten or more steps starts with a note that says what it is for.

## 8. Data

- **Associations** are set from the owner's side: `(change Line (set Desk.Line_Ticket "$Ticket"))`. The other side is
  CE0854. The owner holds the reference: in `(domain-view 'Desk)` it is the entity named first, the "many" side.
- **Every step of a path carries its module:** `$Line/Desk.Line_Ticket/Desk.Ticket/Name`. Without it: CE6706.
- **Non-persistable objects** have no table: a database retrieve is CE0056, pass them in as a parameter. Use one only when
  a form combines several entities. Otherwise the page edits the real object; no copy, no copy-back flow.
- **Status text.** `getCaption($Ticket/Status)` is what users see. `toString` and `getKey` give the technical name.
  *Failure:* `ONHLD_2` in a sentence a customer reads. A bare enumeration in a text is CE7813.
- **Sorting on a status** follows the technical name, not the order in the model (`OnHold` came before `Open`, **RUN**).
  Add a number to sort on when the order matters.
- **Time:** `[%CurrentDateTime%]`; `currentDateTime()` is CE7811.

## 9. Notes on the canvas

A note explains a *why* that the step does not show: a call into another module, a copy from a non-persistable object, a
status change with a side effect, the fix of an error (what was tried, why it changed). No note on a plain retrieve or
commit: when every step has one, nobody reads the one that matters.

## Done when

- The five answers are written, 5 of 5.
- One bad item, one empty form and one start without a user are each run once, or marked not possible with the reason.
