# Observations and requests for the Mendix CLI team

Thank you for Mendix CLI and its MCP server: we built several small apps on it end to end, with three agents
working on one model. These are the places where we got stuck. Each item says what we saw, a reproduce step, and
what we expected. We first met each point on Mendix CLI 11.16.1 (2026-11-28); every reproduce step below was then
re-run on **Mendix CLI 0.0.7-beta** (`mendix --version`: "mendix 0.0.7-beta (2026-12-08), reading and writing projects
as Mendix 11.17.0, MPR v2"), Linux x64, on 2026-12-11, with Scheme forms, and the output quoted is from that run. The
status columns say what each re-run showed: **still present**, **changed** (still present, with different output
or a partial fix) or **fixed**. The 0.9.0-beta column is a re-run of 2026-12-24 on blank Mendix 11.18 apps, Linux x64: 4 fixed, 4 changed,
10 still present. Items whose status moved have a "0.9.0-beta" note at their end; **[C §n]** cites the report
[C-check-runtime-merge.md](https://github.com/MendixMau/ham-toolkit/blob/9347531e/docs/research/cli-matrix-2026-12-24/C-check-runtime-merge.md), pinned at commit 9347531e. Some are requests for a feature, some
are questions about intended behaviour, and some are a mismatch between a skill text (`mendix export-skills`, 0.0.7-beta)
and what the CLI did. Where a point was our own mistake, the item says so.
V-16 to V-18 are the exception to "a blank app": they were re-run on copies of two small 11.16.1 apps of our own
(Requisitions, Shop) and on blank apps; their reproduce steps are written for a blank app and copies of it.
We have not changed the CLI or its skills; where we worked around a point in our own scripts, the item says how.

**Where to report.** Mendix's public tracker is <https://github.com/mendix/mendix-cli/issues>. This file is our own list; nothing in it
is filed there automatically. Search the tracker first and re-run the reproduce step on the newest CLI; a person then decides
what to file, with no customer name and no customer model in it.

"A blank app" is one made with `mendix create-project --app-name Shop --output-dir app`, made startable (security level
CheckEverything, the classic custom settings for constants and the built-in database), and loaded in the MCP server
(`mendix run-mcp-server app/Shop.mpr --http`). The runtime and MxBuild need Java 25 for an 11.17 app: run the server with
`JAVA_HOME` (and `PATH`) pointing at a Java 25. V-6, V-7, V-10 and V-14 were run with the same forms through
`mendix run-scheme` on a fresh copy of `create-project`'s app (security level Off), no server holding it. Skill paths are the Mendix CLI skills (`mendix-project/SKILL.md` and so on).

| # | Kind | Title | 0.0.7-beta | 0.9.0-beta |
|---|---|---|---|---|
| V-1 | Request | A view of what a branch changed, and the point it was made at | still present | still present |
| V-2 | Request | A view that lists the claims on a branch | still present | **fixed** |
| V-3 | Doc mismatch | `exists?` on a name an entity shares with a module role | still present | changed |
| V-4 | Question | `property` on a qualified-name symbol answers `#f` for a set property | still present | still present |
| V-5 | Request | A `microflow-action` source for a primitive parameter | still present | **fixed** |
| V-6 | Question | `rename!` of the administrator user role leaves `adminUserRoleName` behind | still present | **fixed** |
| V-7 | Request | Could `mendix check` report CE1050 as MxBuild does? | still present | still present |
| V-8 | Request | A warning for a decision that compares a number that can be empty | still present | still present |
| V-9 | Question | Is a reload by `(start-app!)` meant to re-read `constants.json`? | still present | still present |
| V-10 | Doc mismatch | A data view's name in a visibility expression is in scope only inside nested contexts | still present | still present |
| V-11 | Question | What `(unsaved N)` in `(projects)` counts on a branch | changed | changed |
| V-12 | Doc mismatch | Definitions are kept per client name and agent name, not per connection | still present | still present |
| V-13 | Request | A way to delete or replace a data snapshot | still present | **fixed** |
| V-14 | Doc mismatch | `DeleteMeIfNoReferences` without its message: an error, not an empty message | still present | changed |
| V-15 | Request | A trace query by time or after a given trace (and is the 50-trace window intended?) | still present | changed |
| V-16 | Question | `mendix merge` with a conflict leaves a model that `mendix check` passes | still present | still present |
| V-17 | Doc mismatch | `create-module-package`: the first argument is the source project | changed | still present |
| V-18 | Request | `module-import` of a module whose dependencies are missing exits 0 | still present | still present |

## V-1 · Request · A view of what a branch changed, and the point it was made at

**What we saw.** No form lists what a branch changed (documents changed, created, removed) against the line it is
below, and none exposes the point a branch was made at: `(describe 'branches)` says "the branches of the current
project, with the line each is below", and `(describe 'revision)` "how many steps the line has taken in this
session".

**Reproduce.** On a blank app: `(apropos "branch")` answers `(branch! branches use-branch drop-branch! in-branch
view-branch merge! projects checkpoint claim-document! …)`, none of them a per-branch change list.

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

**0.9.0-beta (2026-12-24): fixed.** `(claims)` lists the claims of the current branch; `(branches)` still does not [C §11].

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

**0.9.0-beta (2026-12-24): changed.** Same answers (`#t`, then `#f` once both exist), but `exists?` is now documented as "exactly one
element", so the guarded create still misleads [C §11].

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

**0.9.0-beta (2026-12-24): fixed.** `(expression "5000")` is accepted as a source, and `page-view` prints the mapping [C §11].

## V-6 · Question · `rename!` of the administrator user role leaves `adminUserRoleName` behind

**Skill text.** `mendix-security/SKILL.md`: "`(rename! 'Clerk "OrderClerk")` renames a user role … the references
that name it follow."

**What we saw.** Project security keeps the administrator role as the string `adminUserRoleName`, which did not follow.
Nothing reports this while the security level is Off. At production it appears as CW8561 in the `apply`
diagnostics and in `mendix check` (in the default text output only with `-w --ham-codes`, the documented switch for
the CLI's own warnings; `--gnu -w` shows it either way).

**Reproduce.** On a blank app (security level Off):

1. `(rename! 'Administrator "ShopAdmin") (save!)`: no diagnostic. `mendix check`: 0 errors; `mendix check -w
   --ham-codes`: no CW8561. `(property (car (documents 'ProjectSecurity)) 'adminUserRoleName)` still answers
   `"Administrator"`.
2. `(set-security-level! 'production) (save!)`: the run lists warning CW8561 "The administrator user role is
   'Administrator', but no user role has that name, and the deployment needs the role's id. …".
   `mendix check -w --ham-codes` shows `warning CW8561  ProjectSecurity: The administrator user role is 'Administrator' …`;
   `mendix check -w` without `--ham-codes` does not.
3. `(transform! (car (documents 'ProjectSecurity)) (lambda (root) (with root 'adminUserRoleName "ShopAdmin")))`
   resolves it.

**Question.** Is `adminUserRoleName` meant to follow the rename? If not, one line in the skill would help. And could
the stale name be reported at the rename itself, since nothing shows it while security is Off?

**0.9.0-beta (2026-12-24): fixed.** `adminUserRoleName` follows the rename; no CW8561 at Production [C §11].

## V-7 · Request · Could `mendix check` report CE1050 as MxBuild does?

**What we saw.** A create-object step that sets `System.owner` passed `mendix check` with 0 errors; MxBuild then
refused the model with CE1050 ("Member 'System.owner' of create object activity …"). Setting `System.owner` in a
microflow was our mistake, and `mendix-app-run/SKILL.md` does say that the CLI's checks do not cover every rule of
the platform and that MxBuild is the final check.

**Reproduce.** On a blank app, an entity `MyFirstModule.Customer` with `hasOwner` on (`(transform! (locate
'MyFirstModule.Customer (selector Entity (part generalization))) (lambda (root) (with root 'hasOwner #t)))`) and a
microflow:
`(create-microflow! 'MyFirstModule '(microflow SEED (1 retrieve U (from System.User) (where "[Name = 'demo_user']") (first)) (2 create C MyFirstModule.Customer (set System.owner "$U") (commit)) (3 end)))`.
`(save!)`: the run lists only CI8533, and `mendix check` answers "No errors found". `mendix create-portable-package`
exits 9, BUILD FAILED, with "CE1050 MyFirstModule.Microflow 'SEED', Member 'System.owner' of create object activity
'Create Customer (System.owner)': Unknown association 'System.owner'."

**Request.** Could `mendix check` (or the `apply` diagnostics) report CE1050, so the error shows before the build?

**0.9.0-beta (2026-12-24): still present.** Same result for a create that sets `System.owner`. Two neighbours of it pass too: `System.owner`
in a retrieve or access-rule XPath without `hasOwner` (MxBuild: CE0161), and a Java syntax error [C §1].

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

**Question.** `mendix-resources/references/constants.md` says `start-app!` reads the file and the `MX_<Module>_<Constant>` environment variable "at each start". Is a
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

With `"$Order/Total > 0"` on all seven: no error. Saved with the data view's name on `orderHeading` and `rowButtonA`,
`mendix check` reports CE7823 once, and `mendix create-portable-package` (exit 9) MxBuild's "CE0117
MyFirstModule.Page 'Order_Edit', Property 'Condition for visibility' of text 'orderHeading': Error(s) in expression."
(the row button is not listed).

**Expected.** Could the skill sentence say that a data view's name is in scope only inside contexts nested in it
(such as list-view rows), and that widgets placed directly in the data view use its source (here the page parameter)?

## V-11 · Question · What `(unsaved N)` in `(projects)` counts on a branch

**What we saw.** After three `apply` calls on a branch, `(projects)` with that branch still answered `(branch h-b)
(unsaved 0)`.

**Reproduce.** On a blank app, `(branch! 'h-b)`; on it, three writing `apply` calls
(`(create-module! 'ModB)`, `(add-entity! 'ModB 'EB)`, `(add-entity! 'ModB 'EB2)`); then `(projects)` with `h-b` as
the call's branch: `((project Shop (current) (path "app/Shop.mpr") (branch h-b) (unsaved 0)))`.

Changed since 11.16.1: the `(revisions a b)` envelope of the branch writes now answers `(revisions 0 0)` each (on
11.16.1 it counted one counter shared with other branches), so no view shows a branch's own step count; after
`(merge! 'h-a)` main answers `(revisions 0 1)` and `(projects)` on main `(unsaved 1)`.

**Question.** If `unsaved` counts the saved line by design, could the skill say so, or could `(projects)` or
`(branches)` show a branch's own step count?

**0.9.0-beta (2026-12-24): changed.** A branch with changes now shows `(unsaved #f)`, and the docs say `(revision)` counts main only [C §11].

## V-12 · Doc mismatch · Definitions are kept per client name and agent name, not per connection

**Skill text.** `mendix/SKILL.md`: "Definitions last for the connection and are shared with other agents on it" (and
`mendix/references/task-language.md`: "Definitions last for the connection and every agent sees them");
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

**0.9.0-beta (2026-12-24): fixed.** `(remove-app-data! 'clean)` answers `(app-data-removed clean)` and frees the name. New: on PostgreSQL,
`save-app-data!` and `restore-app-data!` report success and leave the data as it was [C §4].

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
loads the model. Enter an error message for the child side.")` and `(saved saved)`; `mendix check` answers
`error CE8541` and "1 error" (exit 1). With
`(transform! (property (ref (element 'MyFirstModule.Order_Customer)) 'deleteBehavior) (lambda (root) (with root 'childErrorMessage (page-text "This customer has orders."))))`
the error is resolved and `mendix check` answers 0 errors.

**Expected.** The skill saying the message is required (CE8541), with that `transform!` form beside the cascade
example. Could the `apply` also refuse, or not save, a change that leaves an error the runtime cannot load?

**0.9.0-beta (2026-12-24): changed.** The change is still written with CE8541, but a new form takes the message:
`'(child-delete-behavior delete-me-if-no-references "text")`. The CE8541 advice prints `'(childDeleteBehavior ...)`, which
`change-association!` refuses (MML2002) [C §9, §11].

## V-15 · Request · A trace query by time or after a given trace (and is the 50-trace window intended?)

**What we saw.** `(app-trace N)` returns at most the newest 50 traces, whatever N is, so once 50 traces exist, a
before/after count of a step over the window stays flat. Counting over a full window was our test's mistake; the
request is a way to ask for "since".

**Reproduce.** On a running blank app with a microflow `MyFirstModule.DEMO_Check` without parameters: run it 110
times in one `apply`. `(length (app-trace N))` answers 10, 50, 50, 50, 50 for N = 10, 50, 100, 500, 1000. The count
of `DEMO_Check` in `(app-trace 100)` is 50; run it once more, and the count is still 50. `(describe 'app-trace)` says
"the last count traces" and `mendix-app-run/SKILL.md` "`(app-trace 5)` the last five", with no cap.

**Expected.** A form such as `(app-trace 'since <trace id or time>)` that returns the traces after a given one. Is
the 50-trace cap intended? If so, could the skill say so?

**0.9.0-beta (2026-12-24): changed.** Still 50 at most, now documented; still no "since" query [C §11].

## V-16 · Question · `mendix merge` with a conflict leaves a model that `mendix check` passes

**What we saw.** When both sides change the same property of the same element, `mendix merge` exits 2 and points to
Studio Pro. MINE keeps its own value, a 0-byte `modeler-merge-marker` file appears beside it, and `mendix check`
answers 0 errors (exit 0); a later `(save!)` through `run-scheme` keeps the marker. A script that reads only `check`
sees a clean model; we found no form for resolving the conflict in the CLI (`(apropos "conflict")` answers
`(import-module!)`).

**Reproduce.** Make a blank app, add `(create-constant! 'MyFirstModule 'Note 'String "base") (save!)`, and copy it
three times: `base`, `mine`, `theirs`. In `mine` run `(set-constant-default! 'MyFirstModule.Note "mine") (save!)`, in
`theirs` the same with `"theirs"`. With no MCP server holding `mine` open (one that does makes the merge exit 129
"already open in another process"), run `mendix merge base/Shop.mpr mine/Shop.mpr theirs/Shop.mpr`: exit 2,
"warning Note MyFirstModule MergeContents contents conflict, kept mine" and "1 conflict left in mine/Shop.mpr, which
keeps mine's side of each; hint: open the project in Studio Pro to resolve them" (`-v` adds
`"ConflictResolutionDetails":"ManualResolutionRequired"`). `(constant-view 'MyFirstModule.Note)` in `mine` answers
`"mine"`, a 0-byte `modeler-merge-marker` file has appeared, and `mendix check mine/Shop.mpr --gnu --fail-on error`
exits 0 with "0 errors". (The same merge without overlapping changes exits 0, "Merged theirs into …", with both sides
kept.)

**0.9.0-beta (2026-12-23): still present**, and it loses more than the conflicting value. On copies of a blank 11.18 app, `mendix
legacy merge base/Shop.mpr mine/Shop.mpr theirs/Shop.mpr`:

| Both sides | Exit | Result |
|---|---|---|
| add a module of their own | 0 | both kept |
| add a menu item to the Responsive menu | 0 | both kept |
| map a new module role to the user role `User` | 2 | ProjectSecurity stays mine: theirs' mapping is gone |
| the same, and theirs also sets the security level and adds a user role | 2 | those two are gone as well, though mine never touched them |
| set the default of one constant | 2 | mine's value |
| mine removes a constant, theirs changes its default | 129 | "Unit … can't be stored in Documents of …: the container … doesn't hold it in Documents. Nothing was written." |

The output names no lost item ("Conflicts found during merging. Please resolve them by opening the project in Studio Pro."); `-v`
gives the unit's id and "ManualResolutionRequired". `mendix app check` exits 0 with 0 errors after each exit 2. The marker is still
written, but the blank app's `.gitignore` lists it, so a commit drops it. 0.9 has `(conflict-values element property)`
and `(resolve-conflict! element property side)`; `(conflict-values 'MyFirstModule.Note 'defaultValue)` answers `#f` on such a
result, while the `.mpr` still records the conflict (`Unit.ContentsConflicts`). Our workaround: `project-bin/mendix-merge.sh`
compares the result with the three inputs and names what is missing.

**Expected.** Is this intended? Could the merge leave the model in a state that `mendix check` reports (for example
while the marker file exists), or could the CLI offer forms to resolve a conflict, such as keep mine, keep theirs?

**2026-12-24:** `(resolve-conflict! 'M.Note 'defaultValue 'theirs)` is refused too, MML5016 "has no merge conflict". The CLI's own
`git-merge.md` now says that check can pass after exit 2 and to trust the exit code [C §2].

## V-17 · Doc mismatch · `create-module-package`: the first argument is the source project

**What we saw.** The command's help names its first argument TARGET-FILE, which we read as the `.mpk` to write. It is
the project to export from; the package goes to the `-d` directory. Changed since 11.16.1: the help now describes the
argument as "Project MPR file" and `-d` as "Export module package to this directory", so only the name TARGET-FILE is
left to mislead.

**Reproduce.** On an app with a module `Catalog`: `mendix create-module-package mpk/Catalog.mpk Catalog` exits 1,
"The project file '…/mpk/Catalog.mpk' doesn't exist". `mendix create-module-package Shop.mpr Catalog -d mpk` exits 0
and writes `mpk/Catalog.mpk`, with a warning per use of another module.

**Expected.** The argument named for what it is (for example PROJECT-FILE).

## V-18 · Request · `module-import` of a module whose dependencies are missing exits 0

**What we saw.** The export prints a WARNING that lists every use of another module, so the dependencies are known.
Importing that module into an app that lacks them still exits 0; `mendix check` then reports the missing pieces.
Importing the dependencies first gave 0 errors.

**Reproduce.** On a blank app, modules `Customers` (entity `Customer`) and `Orders` (entity `Order` with an association
`Order_Customer` to `Customers.Customer`); `mendix create-module-package Shop.mpr Orders -d mpk` exports with the
WARNING. On a second blank app: `mendix module-import mpk/Orders.mpk Other.mpr` exits 0; `mendix check Other.mpr` exits
1 with CE8812 "The other side of cross-module association 'Orders.Order_Customer' does not exist." (in our app, with
more cross-module uses: 82 errors, 60 of them CE7710). Importing `Customers` (and `Catalog`) before `Orders` gives 0
errors.

**Expected.** Could `module-import` refuse, or at least warn and exit non-zero, when a module it imports uses modules
the target does not have, listing them as the export warning does?

## Fixed since 11.16.1

### V-19 · "reads projects up to 11.16.0" from a CLI that writes 11.16.1

On 11.16.1 the messages about other versions named 11.16.0 while the CLI wrote 11.16.1, and `mendix check` gave no
notice on an older, read-only project. On 0.0.7-beta both are consistent: a copy whose `_MetaData._ProductVersion` we
set to 11.20.0 gets "was written by Mendix 11.20.0; Mendix CLI reads projects up to 11.17.0. Pass --force-newer to read
it anyway, read-only" (`check` exit 1, `run-scheme` exit 6), the CLI writes 11.17.0, and at 10.24.0 `mendix check`
prints "The project is Mendix 10.24.0, and this mendix holds no 10.24 engine, so it opens in the 11.12 engine,
converted and read-only; a save upgrades it to 11.12." and "Read-only: Save once to convert this project to 11.12.0
(MPR v2)." Thank you. (One leftover: an 11.16.1 project opened by the 11.16 engine reports "Mendix 11.16.1, MPR v2,
read as 11.16.0" in `check --gnu`.)
