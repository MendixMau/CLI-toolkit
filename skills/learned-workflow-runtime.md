# Workflow runtime: a workflow that builds and still works when people use it

**Applies to:** any project that builds a Mendix workflow with the Mendix CLI, `ondemand`
**Purpose:** a workflow can pass every check and still show a blank task page, let one person approve twice, or get stuck. One complete flow with approve, decline and send back, and the rules that decide whether it works for real users.

Shape, and which constructs a form can write: `workflow-structure-rules.md` (§11 table). Notation: `(skill 'mendix-workflows)`. This file: what happens at run time.

**Marks.** RUN: seen in a running app (Mendix CLI 0.9.0-beta, Mendix 11.18.0). CHECK: reported by `(diagnostics …)` there. DOC: Mendix documentation. FIELD: from an earlier project, not checked again; test it first.

## Build order

Data and roles → microflows the workflow calls → task pages → workflow → start flow → inbox and page access → check → **one case through every outcome, as every role**. A workflow that names a missing microflow or page is an error (CE7710, CHECK), and so is a user task without a page (CE1834, CHECK).

## The example

A request goes to a manager, then to Finance. Both can approve, decline or send it back; the requester changes it and it starts again at the manager. This is the code that ran, unchanged.

```scheme
;; 1. Roles, data, and the link from the request to its workflow (your start flow fills it)
(create-module! 'Purchasing)
(for-each (lambda (r) (add-module-role! r "")) '(Purchasing.Requester Purchasing.Manager Purchasing.Finance))
(add-user-role! 'Requester '(System.User Purchasing.Requester))
(add-user-role! 'Manager '(System.User Purchasing.Manager))
(add-user-role! 'Finance '(System.User Purchasing.Finance))
(add-domain! '(domain Purchasing
  (entities (Request (attributes (Title String 200) (Amount Decimal) (Note String 500)
                                 (Status Enumeration Purchasing.ENUM_RequestStatus (default "Draft"))))
            (Decision (attributes (Step Enumeration Purchasing.ENUM_RequestStatus) (Outcome String 20) (At DateTime))))
  (associations (Request_Workflow Purchasing.Request System.Workflow)
                (Request_Requester Purchasing.Request System.User)
                (Request_ManagerDecider Purchasing.Request System.User)
                (Decision_Request Purchasing.Decision Purchasing.Request) (Decision_Decider Purchasing.Decision System.User))
  (enumerations (ENUM_RequestStatus Draft ManagerReview FinanceReview Rework Approved Declined))))
(grant! 'Purchasing.Request 'Purchasing.Requester 'read-only
  '(xpath "[Purchasing.Request_Requester = '[%CurrentUser%]']"))
(grant! 'Purchasing.Request 'Purchasing.Requester 'read-only
  '(xpath "[Purchasing.Request_Requester = '[%CurrentUser%]' and (Status = 'Draft' or Status = 'Rework')]")
  '(members (Title read-write) (Amount read-write)))
(grant! 'Purchasing.Request '(Purchasing.Manager Purchasing.Finance) 'read-only '(members (Note read-write)))
(grant! 'Purchasing.Decision '(Purchasing.Manager Purchasing.Finance) 'read-only)

;; 2. Microflows the workflow and its pages call: before the workflow that names them
(create-microflow! 'Purchasing
  '(microflow WF_Request_SetStatus (parameter Request Purchasing.Request)
     (parameter Status (enum Purchasing.ENUM_RequestStatus))
     (1 change Request (set Purchasing.Request.Status "$Status") (commit))))
(create-microflow! 'Purchasing
  '(microflow WF_Request_TargetRequester (parameter Workflow System.Workflow) (parameter Request Purchasing.Request)
     (returns (list System.User))
     (1 retrieve Users (from System.User) (where "[id = $Request/Purchasing.Request_Requester]"))
     (2 end "$Users")))
; No role may call this one. It refuses a request that is not the one of the task, then records the person
(create-microflow! 'Purchasing
  '(microflow SUB_Task_Record (parameter Task System.WorkflowUserTask) (parameter Request Purchasing.Request)
     (parameter Outcome String) (parameter Actor System.User) (returns Boolean)
     (1 retrieve Workflow (over Task System.WorkflowUserTask_Workflow))
     (2 retrieve TaskRequest (from Purchasing.Request) (where "[Purchasing.Request_Workflow = $Workflow]") (first))
     (3 decision "$TaskRequest != empty and $TaskRequest = $Request" (true 4) (false 5) (caption "Request of this task?"))
     (4 decision "$TaskRequest/Status = Purchasing.ENUM_RequestStatus.Rework or ($TaskRequest/Purchasing.Request_Requester != $Actor and ($TaskRequest/Status = Purchasing.ENUM_RequestStatus.ManagerReview or $TaskRequest/Purchasing.Request_ManagerDecider != $Actor))"
        (true 7) (false 5) (caption "Neither requester nor earlier decider?"))
     (5 show-message error "You cannot decide this step.")
     (6 end "false")
     (7 create Decision Purchasing.Decision (set Purchasing.Decision.Step "$TaskRequest/Status")
        (set Purchasing.Decision.Outcome "$Outcome") (set Purchasing.Decision.At "[%CurrentDateTime%]")
        (set Purchasing.Decision_Request "$TaskRequest") (set Purchasing.Decision_Decider "$Actor") (commit))
     (8 decision "$TaskRequest/Status = Purchasing.ENUM_RequestStatus.ManagerReview" (true 9) (false 10) (caption "Manager step?"))
     (9 change Request (set Purchasing.Request_ManagerDecider "$Actor") (goto 10))
     (10 change Request (commit) (refresh))
     (11 end "true")))
; One microflow per button: name, outcome of the user task, message
(for-each
  (lambda (b)
    (create-microflow! 'Purchasing
      `(microflow ,(car b) (parameter Task System.WorkflowUserTask) (parameter Request Purchasing.Request)
         (1 call Purchasing.SUB_Task_Record (Task "$Task") (Request "$Request") (Outcome ,(string-append "'" (cadr b) "'"))
            (Actor "$currentUser") (result Recorded))
         (2 decision "$Recorded" (true 4) (false 3) (caption "Recorded?"))
         (3 end)
         (4 complete-task Task ,(cadr b))
         (5 close-page)
         (6 show-message information ,(caddr b)))))
  '((ACT_Task_Approve "Approve" "Approved.") (ACT_Task_Decline "Decline" "Declined.")
    (ACT_Task_SendBack "Back" "Sent back.") (ACT_Task_Resubmit "Resubmit" "Sent again.")))

;; 3. Task pages, before the workflow: one per set of outcomes. The engine fills both parameters
(create-page! 'Purchasing
  '(page Decide_Workflow (layout Atlas_Core.PopupLayout) (title "Decide on the request")
     (parameter Task System.WorkflowUserTask) (parameter Request Purchasing.Request)
     (placeholder Main
       (data-view requestView (parameter-source Request Purchasing.Request)
         (dynamic-text requestTitle "{1}" Purchasing.Request.Title h3)
         (dynamic-text requestAmount "Amount: {1}" Purchasing.Request.Amount)
         (text-area noteTextArea Purchasing.Request.Note (label "Note"))
         (data-view taskView (parameter-source Task System.WorkflowUserTask)
           (dynamic-text taskName "Step: {1}" System.WorkflowUserTask.Name)
           (action-button approveButton "Approve" (microflow-action Purchasing.ACT_Task_Approve
             (Task (page-parameter Task)) (Request (page-parameter Request))) success)
           (action-button backButton "Send back" (microflow-action Purchasing.ACT_Task_SendBack
             (Task (page-parameter Task)) (Request (page-parameter Request))))
           (action-button declineButton "Decline" (microflow-action Purchasing.ACT_Task_Decline
             (Task (page-parameter Task)) (Request (page-parameter Request))) danger))))))
(create-page! 'Purchasing
  '(page Rework_Workflow (layout Atlas_Core.PopupLayout) (title "Change the request")
     (parameter Task System.WorkflowUserTask) (parameter Request Purchasing.Request)
     (placeholder Main
       (data-view requestView (parameter-source Request Purchasing.Request)
         (dynamic-text noteText "Note: {1}" Purchasing.Request.Note)
         (text-box titleTextBox Purchasing.Request.Title (label "Title"))
         (text-box amountTextBox Purchasing.Request.Amount (label "Amount"))
         (data-view taskView (parameter-source Task System.WorkflowUserTask)
           (dynamic-text taskName "Step: {1}" System.WorkflowUserTask.Name)
           (action-button resubmitButton "Send again" (microflow-action Purchasing.ACT_Task_Resubmit
             (Task (page-parameter Task)) (Request (page-parameter Request))) primary))))))

;; 4. The workflow
(create-workflow! 'Purchasing
  '(workflow "RequestApproval" (title "Approve a request") (context Purchasing.Request)
     (call-microflow "SetManagerReview" (caption "Status: manager review") (microflow Purchasing.WF_Request_SetStatus)
       (param Status "Purchasing.ENUM_RequestStatus.ManagerReview"))
     (user-task "ManagerReview" (caption "Manager: decide") (taskName (StringTemplate (text "Manager review")))
       (page Purchasing.Decide_Workflow)
       (targeting xpath-users "[System.UserRoles = '[%UserRole_Manager%]' and id != $WorkflowContext/Purchasing.Request_Requester]")
       (outcome "Approve")
       (outcome "Decline" (jump "ManagerDeclined" "SetDeclined"))
       (outcome "Back"
         (call-microflow "SetRework" (caption "Status: rework") (microflow Purchasing.WF_Request_SetStatus)
           (param Status "Purchasing.ENUM_RequestStatus.Rework"))
         (user-task "Rework" (caption "Requester: change the request") (taskName (StringTemplate (text "Change your request")))
           (page Purchasing.Rework_Workflow)
           (targeting microflow-users Purchasing.WF_Request_TargetRequester)
           (outcome "Resubmit"))
         (jump "ReworkDone" "SetManagerReview")))
     (call-microflow "SetFinanceReview" (caption "Status: finance review") (microflow Purchasing.WF_Request_SetStatus)
       (param Status "Purchasing.ENUM_RequestStatus.FinanceReview"))
     (user-task "FinanceReview" (caption "Finance: decide") (taskName (StringTemplate (text "Finance review")))
       (page Purchasing.Decide_Workflow)
       (targeting xpath-users "[System.UserRoles = '[%UserRole_Finance%]' and id != $WorkflowContext/Purchasing.Request_Requester and id != $WorkflowContext/Purchasing.Request_ManagerDecider]")
       (outcome "Approve")
       (outcome "Decline"
         (call-microflow "SetDeclined" (caption "Status: declined") (microflow Purchasing.WF_Request_SetStatus)
           (param Status "Purchasing.ENUM_RequestStatus.Declined"))
         (end "declined"))
       (outcome "Back" (jump "FinanceBack" "SetRework")))
     (call-microflow "SetApproved" (caption "Status: approved") (microflow Purchasing.WF_Request_SetStatus)
       (param Status "Purchasing.ENUM_RequestStatus.Approved"))
     (end "approved")))

;; 5. Start flow (commit, call, set the link), an inbox without tasks someone else has opened, and access
(create-page! 'Purchasing
  '(page Request_New (layout Atlas_Core.PopupLayout) (parameter Request Purchasing.Request) (title "New request")
     (placeholder Main
       (data-view requestView (parameter-source Request Purchasing.Request)
         (text-box titleTextBox Purchasing.Request.Title (label "Title"))
         (text-box amountTextBox Purchasing.Request.Amount (label "Amount"))
         (action-button submitButton "Submit" (microflow-action Purchasing.ACT_Request_Submit
           (Request (page-parameter Request))) primary)))))
(create-microflow! 'Purchasing
  '(microflow ACT_Request_New
     (1 create Request Purchasing.Request (set Purchasing.Request_Requester "$currentUser"))
     (2 show-page Purchasing.Request_New (Request "$Request"))))
(create-microflow! 'Purchasing
  '(microflow ACT_Request_Submit (parameter Request Purchasing.Request)
     (1 decision "$Request/Status = Purchasing.ENUM_RequestStatus.Draft and $Request/Purchasing.Request_Workflow = empty and $Request/Purchasing.Request_Requester = $currentUser"
        (true 4) (false 2) (caption "Own request, not sent before?"))
     (2 show-message error "This request was sent before.")
     (3 end)
     (4 change Request (commit))
     (5 call-workflow Purchasing.RequestApproval Request (result Workflow))
     (6 change Request (set Purchasing.Request_Workflow "$Workflow") (commit))
     (7 close-page)
     (8 show-message information "Your request was sent.")))
(create-page! 'Purchasing
  '(page Task_Overview (layout Atlas_Core.Atlas_Default) (title "My tasks")
     (placeholder Main
       (dynamic-text pageTitle "My tasks" h1)
       (action-button newButton "New request" (microflow-action Purchasing.ACT_Request_New) primary)
       (list-view taskList (database-source System.WorkflowUserTask 
           "[System.WorkflowUserTask_Assignees = '[%CurrentUser%]' or not(System.WorkflowUserTask_Assignees/System.User)]")
         (dynamic-text taskName "{1}" System.WorkflowUserTask.Name)
         (action-button openButton "Open" (OpenUserTaskClientAction))))))
(allow! 'Purchasing.Task_Overview '(Purchasing.Requester Purchasing.Manager Purchasing.Finance))
(for-each (lambda (d) (allow! d '(Purchasing.Requester)))
  '(Purchasing.Request_New Purchasing.ACT_Request_New Purchasing.ACT_Request_Submit Purchasing.Rework_Workflow
    Purchasing.ACT_Task_Resubmit))
(for-each (lambda (d) (allow! d '(Purchasing.Manager Purchasing.Finance)))
  '(Purchasing.Decide_Workflow Purchasing.ACT_Task_Approve Purchasing.ACT_Task_Decline Purchasing.ACT_Task_SendBack))
```

To run it: make `Purchasing.Task_Overview` the home page or a menu item, and give each test user a role. If the home page shows data of another module, the new roles need access to that too, or: CE2729 (CHECK).

What was seen (RUN), with four users: every outcome of every step, each page with the right data, a message after each button, the right person stored for all ten decisions. A manager's own request went to the other manager only; a manager who is also in Finance did not get step 2 after deciding step 1.

## Check the task and the record on the server

- **A flow that gets a task and an object checks that they belong together.** Both ids come from the browser. Go from the task to its workflow, then to the record that stores that workflow, and refuse any other object: `SUB_Task_Record`, steps 1 to 3.
  *Failure:* an earlier version did not check. A manager sent the task of request C with the id of request D: the decider was stored on D, C had none, and the same person then approved step 2 of C (RUN).
- **A decision records the person, never System.** For every outcome, the button flow passes `$currentUser` to one flow that no role may call (`learned-microflow-patterns.md` §2), which adds one row per decision. To read it back from the engine: `System.WorkflowEndedUserTask`, its `Outcome` and `System.WorkflowEndedUserTask_Assignees` (RUN).
- **A start flow refuses a record that was sent before.** A repeated *Submit* call started a second case on a finished request (RUN).
- `complete-task` itself refuses a task that is not assigned to you, a finished one, and an outcome the task does not have; the whole flow is rolled back (RUN). It does not look at your object.
- **Targeting does not stop an administrator.** Someone with `System.Administrator` who was not targeted opened a task and approved it (RUN). Give that role no access to the task page, or check the role in the flow.

## The task page

- **Blank task page? Look at how the page gets its data.** Give the page two parameters, the task and the context entity: the engine fills both (RUN). The other way, from the task through `System.Workflow` to your record, only works if your start flow stored that link. A missing link gives a page with buttons, no data and **no error in any check or log** (RUN). Only the context entity is refused: CE7412 (CHECK).
- **One page per set of outcomes, not one per step.** The two decision steps above share a page.
- **Do not use the plain outcome button (`task-outcome-action`) for a decision.** It saves, completes and closes, but gives no message and stores no person. Every task button owes a message: `learned-popup-feedback-pattern.md`.
- That button also works in the data view on the context entity, if the page has the task as a parameter (RUN); without it: CE1843 (CHECK). An outcome the task does not have is CE1863 on a page. `complete-task` gives CE1884 only when **no** task in the app has it (CHECK).
- Do not decide anything on the task's `Name`: it is the `taskName` text, and **empty** when you leave that out (RUN). Give every task a `taskName`; use your own status for logic.

## Who gets the task

- **Opening a task claims it.** With `(OpenUserTaskClientAction)` the first person who opens it becomes the assignee; others get "Can't open this task, it is assigned to someone else" (RUN). So the inbox filters on the assignee. Assign first when the page opens in another way.
- **Give people a way to hand a task back**, or one they only looked at stays theirs. This behind a button does it (RUN):
  `(1 change Task (set System.WorkflowUserTask_Assignees "empty") (commit) (refresh)) (2 close-page)`
- **Targeting that finds nobody fails the case**: "User targeting returned no users" (RUN). Correct it, restart, and `(workflow-operation retry Workflow)` brings the case back (RUN). Name at least one user for every step, also when the requester and earlier deciders are left out. The example has no fallback: with one manager, that manager's own request fails.
- A targeting microflow takes `System.Workflow` **and** the context entity (one parameter: CE6677, CHECK). The "unused" warning on `Workflow` is fine.
- `[%CurrentUser%]` in a targeting XPath never names a person (CW8480, CHECK). Compare with a user stored on the context entity.
- Users are fixed when the task is made; a group is read live (DOC). Prefer a group for team work, but not for a later approval step: a group cannot leave out one person.
- A role without `System.Administrator` reads only open tasks it has, and their cases (DOC, RUN). A department head who must see everything needs your own entity with its own status.

## Microflows that the engine calls

- They run later, on a task queue, as System, each in its own transaction (DOC). No page, no message, no current user.
- They return nothing, a Boolean or an enumeration (String: CE6678, CHECK). Return a value only when two outcomes lead to different steps.
- The context parameter is filled for you. A `System.Workflow` parameter is not: add `(param Workflow "$WorkflowInstance")`, or CE8477 (CHECK).
- They have no task variable (CE7823, CHECK), except on a boundary path of a user task: `(param Task "$ParentTask")` (RUN). Elsewhere read `System.WorkflowEndedUserTask`: a completed task no longer exists as `System.WorkflowUserTask` (RUN).
- An unhandled error fails the case (DOC). Calls to other systems need error handling and a way to try again.
- A step that a *send back* can reach runs again: no e-mail or booking there without a guard.

## Start, status and stop

- **Commit the context object before `call-workflow`**, or: "Only committed persistent objects can be used to start a workflow" (RUN). The note that the flow commits twice (CI8518, CHECK) is fine.
- The engine starts after your transaction (DOC), so the first task does not exist yet. Show a message, not the task page.
- **Keep your own status on the entity.** Workflow states such as *Aborted* and *Failed* are technical. A declined request ends normally, with status Declined.
- Store the workflow on the context entity: the server check needs it, and so do notify, abort and retry.
- `notify-workflow` gives true when the case was waiting there. On a finished case it is an error, and so is `abort`: "Notifying is not available in 'Completed' state" (RUN). Check the state first.

## Decline and send back

- An outcome without steps continues **after the task**. A branch that must stop needs an `(end …)` or a `(jump …)`. A "No" branch with only a log step went on as if approved (RUN).
- *Send back* on the first step cannot jump to something earlier: put the change task inside that outcome and jump to the step before the review, as in the example.
- A jump goes to a named activity, not to an `end` (CE6681, CHECK), and not into or out of a parallel path (CE6682, CHECK). It may point into another outcome (RUN).
- **One user task per role and decision.** One task that jumps to itself with changing targeting hides the process from history and reports (FIELD).

## Timers and reminders

- Add a timer only when the requirements name a deadline. A due date shows a date and reminds nobody (DOC).
- A reminder is a non-interrupting timer, an escalation an interrupting one. When the escalation fires, the task is aborted and the normal path after it does not run (RUN).
- A timer takes an expression such as `addDays([%CurrentDateTime%], 2)`; `P2D` is refused: CE7805 (CHECK). To test one, make it seconds first.

## Completing a task without a page

From a scheduled event, `run-microflow!` or any system context, `complete-task` fails: "Only named users can complete user task." (RUN). A REST service must sign in a real user, who is also the assignee. A Java action with that user's session worked in an earlier project (FIELD); check there that the caller may act for that person.

## Names and leftovers

- A workflow named `Wait` passes the check and breaks the Java compile (RUN); other Java `Object` methods, such as *Notify*, will likely too. Use names such as `RequestApproval`.
- After a module with a workflow was removed, old tasks stayed in the inbox and *Open* gave "Internal server error" (RUN). Finish or abort cases first, and test a rebuilt workflow with new cases.

## Prove it

A build of 0 errors proves none of the RUN lines. Before you report a workflow as done:

1. Take one new case through **every outcome of every task**: N of N, signed in as the role that gets the task. Read the data on each page and the message after each button.
2. Sign in as each role that should **not** see the task: 0 tasks. The requester and each earlier decider do not get the later step.
3. Read the stored person of every decision.
4. Repeat a button's browser call with another record's id, with a finished task, and as a user who is not targeted: refused, and nothing changed.
5. Read `(app-query "SELECT State, Reason FROM System.Workflow")`. *Failed* must be 0, and every *InProgress* one must have a user in `System.WorkflowUserTask_TargetUsers`, or wait for a timer or a notification on purpose.
6. Read `(app-log 'error)`.

A step that did not run is written as NOT RUN.
