# Observations and requests for the Mendix CLI team

Thank you for Mendix CLI 11.16.1 and its MCP server: we built a small shop app on it end to end, with three agents
working on one model. These are the places where we got stuck. Each item says what we saw, a reproduce step, and
what we expected. We first met each point in our shop app; every reproduce step below was then run on a blank app
(Mendix CLI 11.16.1, Linux x64, on 2026-11-28), and the output quoted in it is from that run. Some are requests for
a feature, some are questions about intended behaviour, and some are a mismatch between a skill text and what the CLI did. Where a point was our own mistake, the item says so.
V-16 to V-19 are the exception: they were seen on copies of two small apps of our own (same CLI, Linux x64,
2026-11-28); their reproduce steps are written for a blank app and copies of it, and the output quoted is from our run.
We have not changed the CLI or its skills; where we worked around a point in our own scripts, the item says how.

Every item was seen on the same setup: Mendix CLI 11.16.1 (`mendix --version` reports "mendix dev, reading and
writing projects as Mendix 11.16.1, MPR v2"), Linux x64, the MCP server's `read` and `apply` tools. "A blank app" is
one made with `mendix create-project --app-name Shop --output-dir app` and loaded in the MCP server. The runtime needs
Java 25: if the default `java` is older, `(start-app!)` refuses with MML2005 "System Java 25 is required; … did not
report Java 25.", so run the MCP server with `JAVA_HOME` (and `PATH`) pointing at a Java 25. Skill paths are the
Mendix CLI skills (`mendix-project/SKILL.md` and so on).

| # | Kind | Title |
|---|---|---|
| V-1 | Request | A view of what a branch changed, and the point it was made at |
| V-2 | Request | A view that lists the claims on a branch |
| V-3 | Doc mismatch | `exists?` on a name an entity shares with a module role |
| V-4 | Question | `property` on a qualified-name symbol answers `#f` for a set property |
| V-5 | Request | A `microflow-action` source for a primitive parameter |
| V-6 | Question | `rename!` of the administrator user role leaves `adminUserRoleName` behind |
| V-7 | Request | Could `mendix check` report CE1050 as MxBuild does? |
| V-8 | Request | A warning for a decision that compares a number that can be empty |
| V-9 | Question | Is a reload by `(start-app!)` meant to re-read `constants.json`? |
| V-10 | Doc mismatch | A data view's name in a visibility expression is in scope only inside nested contexts |
| V-11 | Question | What `(unsaved N)` in `(projects)` counts on a branch |
| V-12 | Doc mismatch | Definitions are kept per client name and agent name, not per connection |
| V-13 | Request | A way to delete or replace a data snapshot |
| V-14 | Doc mismatch | `DeleteMeIfNoReferences` without its message: an error, not an empty message |
| V-15 | Request | A trace query by time or after a given trace (and is the 50-trace window intended?) |
| V-16 | Question | `mendix merge` with a conflict leaves a model that `mendix check` passes |
| V-17 | Doc mismatch | `create-module-package`: the first argument is the source project |
| V-18 | Request | `module-import` of a module whose dependencies are missing exits 0 |
| V-19 | Question | "reads projects up to 11.16.0" from a CLI that writes 11.16.1 |

## V-1 · Request · A view of what a branch changed, and the point it was made at

**What we saw.** No form lists what a branch changed (documents changed, created, removed) against the line it is
below, and none exposes the point a branch was made at: `(describe 'branches)` says "the branches of the current
project, with the line each is below", and `(describe 'revision)` "how many steps the line has taken in this
session".

**Reproduce.** On a blank app: `(apropos "branch")` answers `(branch! branches use-branch drop-branch! in-branch
view-branch)`.

1. `(branch! 'h-a) (branch! 'h-b)`.
2. With branch `h-a` on the `apply` call: `(create-module! 'ModA) (add-entity! 'ModA 'EA)`. With branch `h-b`:
   `(create-module! 'ModB) (add-entity! 'ModB 'EB)`.
3. `(merge! 'h-a)` answers `(merged h-a)`.
4. `(list (exists? 'ModA.EA) (view-branch 'h-b (exists? 'ModA.EA)) (view-branch 'h-b (exists? 'ModB.EB)))` answers
   `(#t #f #t)`.

So comparing `h-b` with main now shows module A as different too, though `h-b` never touched it. That is expected
(main moved); the point is that nothing records where `h-b` started, so the branch's own changes cannot be separated
from main's.

**Expected.** A view such as `(branch-changes 'h-b)` listing the documents the branch itself changed, created and
removed. Our workaround: create one untouched branch beside the work branches in the same call and compare
`(element d)` of every document on each work branch with that branch.

## V-2 · Request · A view that lists the claims on a branch

**What we saw.** After `claim-document!` calls on work branches, `(branches)` lists the branches but not the claims,
and we found no other view that shows them.

**Reproduce.** On a blank app, `(branch! 'h-a) (branch! 'h-b) (branch! 'h-base)`; then, with branch `h-a` on the
`apply` call, `(claim-document! 'MyFirstModule.Home_Web) (branches)`: it answers
`((branch h-a (below main) (current)) (branch h-b (below main) ()) (branch h-base (below main) ()))`, with no sign of
the claim.

**Expected.** The claimed documents in `(branches)` (or another view), so a lead can see them before a merge.

## V-3 · Doc mismatch · `exists?` on a name an entity shares with a module role

**Skill text.** `mendix-project/references/several-agents.md`, "Writes that are safe to repeat":
`(if (not (exists? 'Billing.Invoice)) (add-entity! 'Billing 'Invoice))`.

**What we saw.** When an entity has the same qualified name as a module role, `exists?` answers `#t` before the entity
exists (the module role matches) and `#f` after it is created, so the recommended guarded create reads the wrong element.

**Reproduce.** On a blank app:
`(create-module! 'Customers) (add-module-role! 'Customers.Customer "Customer") (exists? 'Customers.Customer)` answers
`#t`. Then
`(add-domain! '(domain Customers (entities (Customer (attributes (Name String 200))))))` and
`(list (exists? 'Customers.Customer) (length (find-name "Customer" 'Entity)) (exists? (car (find-name "Customer" 'Entity))))`
answers `(#f 1 #t)`.

By contrast, `(element 'Customers.Customer)` answers MML5009 "Customers.Customer names 2 elements:
Customers.Customer (ModuleRole), Customers.Customer (Entity); pass the type, as in (element 'Customers.Customer
'ModuleRole)", which is exactly the help we would have liked from `exists?`.

**Expected.** Either `exists?` refuses an ambiguous name with a message like `element`'s, or the example uses a typed
reference.

## V-4 · Question · `property` on a qualified-name symbol answers `#f` for a set property

**Skill text.** `mendix/SKILL.md`: "A form takes references or qualified-name symbols".

**What we saw.** On a microflow whose `applyEntityAccess` is `#t` and whose allowed module roles are set,
`(property 'Customers.ACT_Customer_RaiseCreditLimit 'applyEntityAccess)` answered `#f`, as did the same call for
`allowedModuleRoles`, with no error. `(property (car (find-name "ACT_Customer_RaiseCreditLimit" 'Microflow))
'applyEntityAccess)` answered `#t`.

**Reproduce.** On a blank app, with module `Customers` and module role `Customers.Customer` (as in V-3):

1. `(create-microflow! 'Customers '(microflow ACT_Customer_RaiseCreditLimit (1 end)))`.
2. `(allow-microflow! 'Customers.ACT_Customer_RaiseCreditLimit 'Customers.Customer)`.
3. `(set-properties! (car (find-name "ACT_Customer_RaiseCreditLimit" 'Microflow)) '((applyEntityAccess #t)))`.
4. With `r` the `find-name` reference, `(list (property 'Customers.ACT_Customer_RaiseCreditLimit 'applyEntityAccess)
   (property 'Customers.ACT_Customer_RaiseCreditLimit 'allowedModuleRoles) (property r 'applyEntityAccess) (property r
   'allowedModuleRoles))` answers `(#f #f #t (Customers.Customer))`.

**Question.** Is a symbol meant to be accepted by `property`? Resolving it, or refusing it with a message, would avoid
a silent `#f` in a verification read.

## V-5 · Request · A `microflow-action` source for a primitive parameter

**Skill text.** `mendix-pages/references/constructors.md`: "Map action parameters by name rather than building
`PageVariable` data. A source is `(page-parameter "Name")`, `(snippet-parameter "Name")` or `(list-row "widgetName")`".

**What we saw.** All three sources give an object, so a microflow with a Decimal parameter cannot be called from a
button with the forms alone. `(page-view …)` also prints a button with mapped parameters as a bare
`(microflow-action M.Flow)`, without the mapping, so a reader comparing the view with the script cannot see it.

**Reproduce.** On a blank app, with entity `MyFirstModule.Customer` (attribute `CreditLimit Decimal`):

1. `(create-microflow! 'MyFirstModule '(microflow ACT_RaiseLimit (parameter Customer MyFirstModule.Customer)
   (parameter NewLimit Decimal) (1 change Customer (set MyFirstModule.Customer.CreditLimit "$NewLimit")) (2 end)))`.
2. `(create-form-page! 'MyFirstModule.Customer 'Atlas_Core.PopupLayout)` makes `MyFirstModule.Customer_NewEdit` with
   data view `customerDataView`.
3. `(add-widget! (widget 'MyFirstModule.Customer_NewEdit "customerDataView") (action-button 'raiseButton "Raise"
   (microflow-action 'MyFirstModule.ACT_RaiseLimit '(Customer (page-parameter "Customer")))) 'footer)` answers CE1571
   "No argument has been selected for parameter 'NewLimit' and no default is available. Please select an argument
   manually.", and none of the three sources can supply a Decimal; `(apropos "page-var")` answers `()`.
4. `(page-view 'MyFirstModule.Customer_NewEdit)` prints the button's action as
   `(microflow-action MyFirstModule.ACT_RaiseLimit)`, without the `Customer` mapping.

**Expected.** A source for a primitive value, for example `(page-variable "NewLimit")` with a form to add the page
variable, and the mappings printed by `page-view`. What worked instead: a `transform!` that appends a
`Pages$LocalVariable` (`variableType (DataTypes$DecimalType)`) to the page's `variables`, rebinds a text box to it
(`sourceVariable (Pages$PageVariable (localVariable …))`, `attributeRef '()`, `maxLengthCode 0`), and appends a
`Pages$MicroflowParameterMapping` with `(variable (Pages$PageVariable (localVariable …)))` to the action's
`microflowSettings`.

## V-6 · Question · `rename!` of the administrator user role leaves `adminUserRoleName` behind

**Skill text.** `mendix-security/SKILL.md`: "`(rename! 'Clerk "OrderClerk")` renames a user role … the references
that name it follow."

**What we saw.** Project security keeps the administrator role as the string `adminUserRoleName`, which did not follow.
Nothing reports this while the security level is Off. At production it appears as CW8561 in the `apply`
diagnostics and in `mendix check` (in the default text output only with `--ham-codes`, the documented switch for
the CLI's own warnings; `--gnu` output shows it either way).

**Reproduce.** On a blank app (security level Off):

1. `(rename! 'Administrator "ShopAdmin") (save!)`: no diagnostic. `mendix check`: 0 errors; `mendix check -w
   --ham-codes`: no CW8561. `(property (car (documents 'ProjectSecurity)) 'adminUserRoleName)` still answers
   `"Administrator"`.
2. `(set-security-level! 'production) (save!)`: the `apply` lists warning CW8561 "The administrator user role is
   'Administrator', but no user role has that name, and the deployment needs the role's id. …".
   `mendix check -w --ham-codes` shows `[warning] [CW8561]` at Security.
3. `(transform! (car (documents 'ProjectSecurity)) (lambda (root) (with root 'adminUserRoleName "ShopAdmin")))`
   resolves it.

**Question.** Is `adminUserRoleName` meant to follow the rename? If not, one line in the skill would help. And could
the stale name be reported at the rename itself, since nothing shows it while security is Off?

## V-7 · Request · Could `mendix check` report CE1050 as MxBuild does?

**What we saw.** A create-object step that sets `System.owner` passed `mendix check` with 0 errors; MxBuild then
refused the model with CE1050 ("Member 'System.owner' of create object activity …"). Setting `System.owner` in a
microflow was our mistake, and `mendix-app-run/SKILL.md` does say that the CLI's checks do not cover every rule of
the platform and that MxBuild is the final check.

**Reproduce.** On a blank app, an entity `MyFirstModule.Customer` with `hasOwner` on (`(transform! (locate
'MyFirstModule.Customer (selector Entity (part generalization))) (lambda (root) (with root 'hasOwner #t)))`) and a
microflow:
`(create-microflow! 'MyFirstModule '(microflow SEED (1 retrieve U (from System.User) (where "[Name = 'demo_user']") (first)) (2 create C MyFirstModule.Customer (set System.owner "$U") (commit)) (3 end)))`.
`(save!)`: the `apply` lists only CI8533, and `mendix check` answers "The app contains: 0 errors.". `(start-app!)`
answers "MxBuild found errors, so the app was not updated." with "CE1050 MyFirstModule.Microflow 'SEED', Member
'System.owner' of create object activity 'Create Customer (System.owner)': Unknown association 'System.owner'."

**Request.** Could `mendix check` (or the `apply` diagnostics) report CE1050, so the error shows before the build?

## V-8 · Request · A warning for a decision that compares a number that can be empty

**What we saw.** A decision `$Total <= $Customer/CreditLimit` (`CreditLimit` Decimal, no default value) passed
`mendix check` and MxBuild, and failed at run time with "Left and right hand side of binary expression should not be
empty". The missing default was our modelling mistake; the request is a warning that would have caught it.

**Reproduce.** On a blank app, entity `MyFirstModule.Product` with a Decimal attribute `Price` and no default value.
`run-microflow!` runs only microflows without parameters, so use a wrapper:

1. `SUB_Price` with parameter `P` (`MyFirstModule.Product`) and a decision `$P/Price > 10`.
2. `DEMO_Price`: `(1 create P MyFirstModule.Product) (2 call MyFirstModule.SUB_Price (P "$P")) (3 end)`.
3. `mendix check -w --ham-codes`: 0 errors, and none of its warnings names either microflow.
4. `(run-microflow! 'MyFirstModule.DEMO_Price)` answers `(failed "Failed to evaluate expression, error occurred on
   line 1, character 1 $P/Price > 10 …")`, and `(app-log 'error)` shows "Left and right hand side of binary
   expression should not be empty".

**Expected.** A warning on a decision that compares a number attribute with no default value and no `!= empty` guard.

## V-9 · Question · Is a reload by `(start-app!)` meant to re-read `constants.json`?

**What we saw.** With the app running, a change to `.mendix-cache/cli/constants.json` beside the project (the file
`mendix-resources/references/constants.md` names) followed by `(start-app!)`
answers `(applied reload)`, and the constant keeps its old value, in both directions (removing the file, or putting
it back). After `(stop-app!)`, `(start-app!)` answers `(applied start)` and the file is read.

**Reproduce.** On a blank app, a Boolean constant `MyFirstModule.DemoMode` with default `false`, and a microflow
`MyFirstModule.DEMO_Check` without parameters that fails when `@MyFirstModule.DemoMode` is `true` (for example
`parseInteger('x')` on that branch).

1. Put `{"MyFirstModule.DemoMode": "true"}` in `.mendix-cache/cli/constants.json` beside the project; `(start-app!)` answers
   `(applied start)`; `(run-microflow! 'MyFirstModule.DEMO_Check)` answers `(failed … parseInteger('x') …)`.
2. Remove the file; `(start-app! 'keep-data)` answers `(app running … (applied reload) …)`; the microflow still
   answers `(failed …)`, and `(app-log 10)` shows "Application model has been updated, application is now
   available." (a reload, not a new start).
3. `(stop-app!)` and `(start-app!)`: `(applied start)`, and the microflow answers `(finished …)`.
4. The other way: put the file back with `"true"` and call `(start-app!)` while running: `(applied reload)`, and the
   microflow still answers `(finished …)`.

**Question.** `mendix-resources/references/constants.md` says `start-app!` reads the file "at each start". Is a
reload meant to re-read `constants.json`, or is `(stop-app!)` first the intended way to apply a change to it? If the
latter, one sentence in `constants.md` would help.

## V-10 · Doc mismatch · A data view's name in a visibility expression is in scope only inside nested contexts

**Skill text.** `mendix-pages/SKILL.md`: "listen-to sources, `$customerDataView` in expressions and the
`mx-name-saveButton` class all use the name".

**What we saw.** A visibility expression that uses a data view's name answers CE7823 "Unknown variable
'orderDataView'. Perhaps the variable is not in scope." on every widget placed directly in that data view, and no
error on widgets inside a list view nested in it. The page parameter (`$Order`) works on all of them. MxBuild agrees
(CE0117 on the same widget), so this looks like platform behaviour, and the skill sentence reads as if the name works
anywhere in the data view.

**Reproduce.** On a blank app, entity `MyFirstModule.Order` (with a Decimal `Total`) and `MyFirstModule.OrderLine`
with association `OrderLine_Order`. Page `MyFirstModule.Order_Edit` with parameter `Order` and data view
`orderDataView` holding a dynamic text `orderHeading`, a list view `linesList` over `OrderLine_Order` with buttons
`rowButtonA` and `rowButtonB` in its rows, and footer buttons `saveButton`, `cancelButton`, `closeButton`. On each of
the seven, in its own `apply`,
`(set-widget! (widget 'MyFirstModule.Order_Edit "<name>") '(visible "$orderDataView/Total > 0"))`:

- `orderHeading`, `linesList` (the list view itself), `saveButton`, `cancelButton`, `closeButton`: CE7823.
- `rowButtonA`, `rowButtonB` (inside the list-view rows): no diagnostic.

`diagnostics-of` the page lists CE7823 five times. With `"$Order/Total > 0"` on all seven: 0 errors. `mendix check`
reports CE7823 too, and `(start-app!)` stops with MxBuild's "CE0117 … Property 'Condition for visibility' of text
'orderHeading': Error(s) in expression." (the row button is not listed).

**Expected.** Could the skill sentence say that a data view's name is in scope only inside contexts nested in it
(such as list-view rows), and that widgets placed directly in the data view use its source (here the page parameter)?

## V-11 · Question · What `(unsaved N)` in `(projects)` counts on a branch

**What we saw.** After three `apply` calls on a branch, `(projects)` with that branch still answered `(branch h-b)
(unsaved 0)`.

**Reproduce.** On a blank app, `(branch! 'h-b)`; on it, three writing `apply` calls
(`(create-module! 'ModB)`, `(add-entity! 'ModB 'EB)`, `(add-entity! 'ModB 'EB2)`); then `(projects)` with `h-b` as
the call's branch: `((project Shop (current) (path "app/Shop.mpr") (branch h-b) (unsaved 0)))`.

Related: the `(revisions a b)` envelope of those three calls answered `(revisions 1 2)`, `(2 3)`, `(3 4)`, after one
write on another branch had answered `(revisions 0 1)`, so it too counts one shared counter rather than the branch's
own steps.

**Question.** If `unsaved` counts the saved line by design, could the skill say so, or could `(projects)` or
`(branches)` show a branch's own step count?

## V-12 · Doc mismatch · Definitions are kept per client name and agent name, not per connection

**Skill text.** `mendix/SKILL.md`: "Definitions last for the connection and are shared with other agents on it";
`mendix-project/SKILL.md`: "Every agent sees every definition".

**What we saw.** Definitions are kept per MCP client name (`clientInfo.name` in `initialize`) and `agent` argument, and
survive closing the HTTP session; another agent name or client name does not see them.

**Reproduce.** Against the MCP server, with the `read` tool and a client whose `clientInfo.name` you can set; each
step is its own HTTP session, closed before the next:

1. `clientInfo.name` "same-client", `agent` "x1": `(define probe-x1 1) 'ok`.
2. Same client name, `agent` "x1": `(definitions)` answers `((value probe-x1))`.
3. Same client name, `agent` "x2": `(definitions)` answers `()`.
4. Client name "other-client", `agent` "x1": `(definitions)` answers `()`.

**Expected.** The skill text matching the scope, or the scope matching the skill text.

## V-13 · Request · A way to delete or replace a data snapshot

**What we saw.** `save-app-data!` refuses a name that is taken, and there is no form to delete or replace a snapshot,
so a corrected snapshot needs a new name and the old one stays.

**Reproduce.** On a running blank app, `(save-app-data! 'clean)` answers `(saved-data clean)`; the second call
answers MML2005 "There is a data snapshot 'clean' already.". `(apropos "app-data")` answers `(app-data-snapshots
app-database-changes save-app-data! restore-app-data!)`: no delete form.

**Expected.** A form to delete a snapshot, or a `'replace` option on `save-app-data!`.

## V-14 · Doc mismatch · `DeleteMeIfNoReferences` without its message: an error, not an empty message

**Skill text.** `mendix-domain-model/references/associations.md`: "`DeleteMeIfNoReferences` refuses while linked and
shows that end's error message … Give that message with `transform!` on the `AssociationDeleteBehavior`, or users see
an empty one."

**What we saw.** Without the message, both the `apply` diagnostics and `mendix check` report error CE8541 ("… the
runtime fails when it loads the model"), so users never get to see an empty message. The `apply` is not refused,
though: it lists the error and still writes and saves the change, so a script that does not read the diagnostics
saves a model that fails to load.

**Reproduce.** On a blank app, entities `MyFirstModule.Order` and `MyFirstModule.Customer` and an association
`Order_Customer` from `Order` to `Customer`; then
`(change-association! 'MyFirstModule.Order_Customer '(childDeleteBehavior DeleteMeIfNoReferences)) (save!)`: the
`apply` answers `(diagnostic error CE8541 … "The child side of association 'MyFirstModule.Order_Customer' deletes an
object only if nothing references it, and its delete behavior has no error message, so the runtime fails when it
loads the model. Enter an error message for the child side.")` and `(saved …)`; `mendix check` answers
`[error] [CE8541]` and "The app contains: 1 errors.". With
`(transform! (property (ref (element 'MyFirstModule.Order_Customer)) 'deleteBehavior) (lambda (root) (with root 'childErrorMessage (page-text "This customer has orders."))))`
the error is resolved and `mendix check` answers 0 errors.

**Expected.** The skill saying the message is required (CE8541), with that `transform!` form beside the cascade
example. Could the `apply` also refuse, or not save, a change that leaves an error the runtime cannot load?

## V-15 · Request · A trace query by time or after a given trace (and is the 50-trace window intended?)

**What we saw.** `(app-trace N)` returns at most the newest 50 traces, whatever N is, so once 50 traces exist, a
before/after count of a step over the window stays flat. Counting over a full window was our test's mistake; the
request is a way to ask for "since".

**Reproduce.** On a running blank app with a microflow `MyFirstModule.DEMO_Check` without parameters: run it 110
times in one `apply`. `(length (app-trace 100))` and `(length (app-trace 500))` both answer `50`. The count of
`DEMO_Check` in `(app-trace 100)` is 48; run it once more, and the count is still 48.

**Expected.** A form such as `(app-trace 'since <trace id or time>)` that returns the traces after a given one. Is
the 50-trace cap intended? If so, could the skill say so?

## V-16 · Question · `mendix merge` with a conflict leaves a model that `mendix check` passes

**What we saw.** When both sides change the same property of the same element, `mendix merge` exits 2 and asks for
Studio Pro. MINE then keeps its own value, a 0-byte `modeler-merge-marker` file appears, and
`mendix check` answers 0 errors (exit 0). A script that reads only `check` sees a clean model; we found no form for
resolving the conflict in the CLI (`(apropos "conflict")` answers `()`).

**Reproduce.** Make a blank app with a page that has a button, and copy it three times: `base`, `mine`, `theirs`. In
`mine` set the button's caption to "Mine caption", in `theirs` to "CONFLICT-X", and save both. With no MCP server
holding `mine` open, run `mendix merge -v base/Shop.mpr mine/Shop.mpr theirs/Shop.mpr`: exit 2,
`"ConflictResolutionDetails":"ManualResolutionRequired"` and "Conflicts found during merging. Please resolve them by
opening the project in Studio Pro.". `mine` still has "Mine caption", a 0-byte `modeler-merge-marker` file has appeared,
and `mendix check mine/Shop.mpr` answers "The app contains: 0 errors.". (The same merge without overlapping changes
exits 0, "Merge successful.", with both sides kept.)

**Expected.** Is this intended? Could the merge leave the model in a state that `mendix check` reports (for example
while the marker file exists), or could the CLI offer forms to resolve a conflict, such as keep mine, keep theirs?

## V-17 · Doc mismatch · `create-module-package`: the first argument is the source project

**What we saw.** The command's help names its first argument TARGET-FILE, which we read as the `.mpk` to write. It is
the project to export from; the package goes to the `-d` directory.

**Reproduce.** On a blank app with a module `Catalog`: `mendix create-module-package mpk/Catalog.mpk Catalog` exits 1,
"The specified project file '…/mpk/Catalog.mpk' doesn't exist.". `mendix create-module-package Shop.mpr Catalog -d mpk`
answers "Export successful.".

**Expected.** The help naming the first argument as the source project (for example PROJECT-FILE), and `-d` as where
the package is written.

## V-18 · Request · `module-import` of a module whose dependencies are missing exits 0

**What we saw.** The export prints a WARNING that lists every use of another module, so the dependencies are known.
Importing that module into an app that lacks them still exits 0; `mendix check` then reports the missing pieces.
Importing the dependencies first gave 0 errors.

**Reproduce.** On a blank app, modules `Customers` (entity `Customer`) and `Orders` (entity `Order` with an association
`Order_Customer` to `Customers.Customer`); `mendix create-module-package Shop.mpr Orders -d mpk` exports with the
WARNING. On a second blank app: `mendix module-import mpk/Orders.mpk Other.mpr` exits 0; `mendix check Other.mpr` exits
1 with `[CE8812] "The other side of cross-module association 'Orders.Order_Customer' does not exist."` (in our app,
with more cross-module uses, "The app contains: 82 errors."). Importing `Customers` before `Orders` gives 0 errors.

**Expected.** Could `module-import` refuse, or at least warn and exit non-zero, when a module it imports uses modules
the target does not have, listing them as the export warning does?

## V-19 · Question · "reads projects up to 11.16.0" from a CLI that writes 11.16.1

**What we saw.** `mendix --version` reports "reading and writing projects as Mendix 11.16.1" and `mendix show-version`
on a saved project answers `11.16.1`, but the messages about other versions name 11.16.0.

**Reproduce.** We changed `_MetaData._ProductVersion` in copies of a blank app's `.mpr` with sqlite, only to get an
older and a newer project; we know this is not a supported step. At 11.20.0, `mendix check` exits 1: "was written by
Mendix 11.20.0; Mendix CLI reads projects up to 11.16.0. Pass --force-newer to read it anyway, read-only.". At
10.24.0, MCP `(storage)` answers `(read-only "Save once to convert this project to 11.16.0 (MPR v2).")`, while
`(save-plan)` says it upgrades "to 11.16.1".

**Expected.** Is 11.16.0 the intended number in these messages, or should they say 11.16.1? Also: at 10.24.0,
`mendix check` answers 0 errors with no notice that the project is read-only until an upgrade save; could `check`
mention it?
