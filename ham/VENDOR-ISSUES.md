# Observations and requests for the Mendix CLI team

Thank you for Mendix CLI 11.16.1 and its MCP server: we built a small shop app on it end to end, with three agents
working on one model. These are the places where we got stuck. Each item says what we saw, a reproduce step, and
what we expected. "What we saw" is from our shop app (its module names appear there). The reproduce steps are that
observation reduced to a blank app; we have not yet re-run them on a blank app, so a step that does not reproduce is
worth telling us about. Some are requests for a feature, some are questions about intended behaviour, and
some are a mismatch between a skill text and what the CLI did. Where a point was our own mistake, the item says so.
We have not changed the CLI or its skills; where we worked around a point in our own scripts, the item says how.

Every item was seen on the same setup: Mendix CLI 11.16.1 (`mendix --version` reports "mendix dev, reading and
writing projects as Mendix 11.16.1, MPR v2"), Linux x64, the MCP server's `read` and `apply` tools. "A blank app" is
one made with `mendix create-project --app-name Shop --output-dir app` and loaded in the MCP server. Skill paths are
the Mendix CLI skills (`mendix-project/SKILL.md` and so on).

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
| V-9 | Question | Is a `constants.json` change meant to be read by `(start-app!)` on an unchanged model? |
| V-10 | Question | Where a data view's name is in scope in a visibility expression |
| V-11 | Question | What `(unsaved N)` in `(projects)` counts on a branch |
| V-12 | Doc mismatch | Definitions are kept per client name and agent name, not per connection |
| V-13 | Request | A way to delete or replace a data snapshot |
| V-14 | Doc mismatch | `DeleteMeIfNoReferences` without its message: an error, not an empty message |
| V-15 | Request | A trace query by time or after a given trace |

## V-1 · Request · A view of what a branch changed, and the point it was made at

**What we saw.** No form lists what a branch changed (documents changed, created, removed) against the line it is
below, and none exposes the point a branch was made at: `(describe 'branches)` says "the branches of the current
project, with the line each is below", and `(describe 'revision)` "how many steps the line has taken in this
session".

**Reproduce.** On a blank app: `(apropos "branch")` answers `(branch! branches use-branch drop-branch! in-branch
view-branch)`. Make branches `h-a` and `h-b` from main; on `h-a` add an entity to module A, on `h-b` one to module B;
merge `h-a` into main. Comparing `h-b`'s documents with main now shows module A as different too, though `h-b` never
touched it. That is expected (main moved); the point is that nothing records where `h-b` started, so the branch's own
changes cannot be separated from main's.

**Expected.** A view such as `(branch-changes 'h-b)` listing the documents the branch itself changed, created and
removed. Our workaround: create one untouched branch beside the work branches in the same call and compare
`(element d)` of every document on each work branch with that branch.

## V-2 · Request · A view that lists the claims on a branch

**What we saw.** After two `claim-document!` calls, `(branches)` answered
`((branch h-catalog (below main) ()) (branch h-customers (below main) ()))`: the claims are not shown anywhere we found.

**Reproduce.** On a blank app, make branch `h-a`; on it, `(claim-document! 'MyFirstModule.<page>)` for one page of the module; then
`(branches)`.

**Expected.** The claimed documents in `(branches)` (or another view), so a lead can see them before a merge.

## V-3 · Doc mismatch · `exists?` on a name an entity shares with a module role

**Skill text.** `mendix-project/references/several-agents.md`, "Writes that are safe to repeat":
`(if (not (exists? 'Billing.Invoice)) (add-entity! 'Billing 'Invoice))`.

**What we saw.** When an entity has the same qualified name as a module role, `exists?` answers `#t` before the entity
exists (the module role matches) and `#f` after it is created, so the recommended guarded create reads the wrong element.

**Reproduce.** On a blank app, add module `Customers` with module role `Customer`. `(exists? 'Customers.Customer)`
answers `#t`. Then, in one `apply`:
`(add-domain! '(domain Customers (entities (Customer (attributes (Name String 200)))))) (exists? 'Customers.Customer)`
answers `#f`; `(length (find-name "Customer" 'Entity))` answers `1` and `(exists? (car (find-name "Customer" 'Entity)))`
answers `#t`.

**Expected.** Either `exists?` refuses an ambiguous name with a message, or the example uses a typed reference.

## V-4 · Question · `property` on a qualified-name symbol answers `#f` for a set property

**Skill text.** `mendix/SKILL.md`: "A form takes references or qualified-name symbols".

**What we saw.** On a microflow whose `applyEntityAccess` is `#t` and whose allowed module roles are set,
`(property 'Customers.ACT_Customer_RaiseCreditLimit 'applyEntityAccess)` answered `#f`, as did the same call for
`allowedModuleRoles`, with no error. `(property (car (find-name "ACT_Customer_RaiseCreditLimit" 'Microflow))
'applyEntityAccess)` answered `#t`.

**Reproduce.** On a blank app, create a microflow, set `applyEntityAccess` to `#t` and allow one module role, then
run both calls above against it.

**Question.** Is a symbol meant to be accepted by `property`? Resolving it, or refusing it with a message, would avoid
a silent `#f` in a verification read.

## V-5 · Request · A `microflow-action` source for a primitive parameter

**Skill text.** `mendix-pages/references/constructors.md`: "Map action parameters by name rather than building
`PageVariable` data. A source is `(page-parameter "Name")`, `(snippet-parameter "Name")` or `(list-row "widgetName")`".

**What we saw.** All three sources give an object, so a microflow with a Decimal parameter cannot be called from a
button with the forms alone. `(page-view …)` also prints a button with mapped parameters as a bare
`(microflow-action M.Flow)`, without the mapping, so a reader comparing the view with the script cannot see it.

**Reproduce.** On a blank app, with entity `MyFirstModule.Customer` (attribute `CreditLimit Decimal`):

1. Create microflow `MyFirstModule.ACT_RaiseLimit` with parameters `Customer` (`MyFirstModule.Customer`) and
   `NewLimit` (Decimal).
2. Create an edit page for `Customer` (`create-form-page!`) and add a button in its data view:
   `(action-button 'raiseButton "Raise" (microflow-action 'MyFirstModule.ACT_RaiseLimit '(Customer (page-parameter "Customer"))))`.
3. Look for a source form that maps `NewLimit` to a Decimal input or page variable: none of the three takes one.
4. `(page-view 'MyFirstModule.Customer_NewEdit)` prints the button's action as `(microflow-action MyFirstModule.ACT_RaiseLimit)`.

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

**Reproduce.** On a blank app, `(rename! 'Administrator "ShopAdmin")`, then `mendix check`: CW8561 "The administrator
user role is 'Administrator', but no user role has that name, and the deployment needs the role's id."
`(transform! (car (documents 'ProjectSecurity)) (lambda (root) (with root 'adminUserRoleName "ShopAdmin")))` clears it.

**Question.** Is `adminUserRoleName` meant to follow the rename? If not, one line in the skill would help.

## V-7 · Request · Could `mendix check` report CE1050 as MxBuild does?

**What we saw.** A create-object step that sets `System.owner` passed `mendix check` with 0 errors; MxBuild then
refused the model with CE1050 ("Member 'System.owner' of create object activity …"). Setting `System.owner` in a
microflow was our mistake, and `mendix-app-run/SKILL.md` does say that the CLI's checks do not cover every rule of
the platform and that MxBuild is the final check.

**Reproduce.** On a blank app, an entity `MyFirstModule.Customer` with `hasOwner` on (`(transform! (locate
'MyFirstModule.Customer (selector Entity (part generalization))) (lambda (root) (with root 'hasOwner #t)))`) and a
microflow:
`(create-microflow! 'MyFirstModule '(microflow SEED (1 retrieve U (from System.User) (where "[Name = 'demo_user']") (first)) (2 create C MyFirstModule.Customer (set System.owner "$U") (commit)) (3 end)))`.
`mendix check` reports no error; `(start-app!)` answers "MxBuild found errors" with CE1050 on the create step.

**Request.** Could `mendix check` (or the `apply` diagnostics) report CE1050, so the error shows before the build?

## V-8 · Request · A warning for a decision that compares a number that can be empty

**What we saw.** A decision `$Total <= $Customer/CreditLimit` (`CreditLimit` Decimal, no default value) passed
`mendix check` and MxBuild, and failed at run time with "Left and right hand side of binary expression should not be
empty". The missing default was our modelling mistake; the request is a warning that would have caught it.

**Reproduce.** On a blank app, an entity with a Decimal attribute `Price` and no default value; a microflow with a
parameter of that entity and a decision `$P/Price > 10`; `mendix check` reports nothing for it. Run the microflow on
an object whose `Price` was never set: the decision fails with the message above.

**Expected.** A warning on a decision that compares a number attribute with no default value and no `!= empty` guard.

## V-9 · Question · Is a `constants.json` change meant to be read by `(start-app!)` on an unchanged model?

**What we saw.** We removed `app/.mendix-cache/cli/constants.json`, which had set a constant's local value, and called `(start-app! 'keep-data)` with no change to the model: the app did not start again, and the old value
stayed. With `(stop-app!)` first, `(start-app!)` answered `(applied start)` and the new value was read.

**Reproduce.** On a blank app, a Boolean constant `MyFirstModule.DemoMode` with default `false`; put
`{"MyFirstModule.DemoMode": "true"}` in `app/.mendix-cache/cli/constants.json`; `(start-app!)`; remove the file;
`(start-app! 'keep-data)`, then run with `run-microflow!` a microflow that fails when
`@MyFirstModule.DemoMode` is `true` (for example `parseInteger('x')` on that branch): it still answers `(failed …)`, and `(app-log)` shows no new start.
Then `(stop-app!)` and `(start-app!)`: `(applied start)`, and the same microflow answers `(finished …)`.

**Question.** `mendix-resources/references/constants.md` says `start-app!` reads the file "at each start". Is a
`(start-app!)` on an unchanged model meant to start again, or is `(stop-app!)` first the intended way? We had read
"save and call `(start-app!)` again" in `mendix-app-run/SKILL.md` as covering this; that sentence is about model
changes, and the assumption was ours. If `(stop-app!)` first is intended, one sentence in `constants.md` would help.

## V-10 · Question · Where a data view's name is in scope in a visibility expression

**Skill text.** `mendix-pages/SKILL.md`: "listen-to sources, `$customerDataView` in expressions and the
`mx-name-saveButton` class all use the name".

**What we saw.** On a page `Orders.Order_Edit` with parameter `Order` and data view `orderDataView` on it,
`(set-widget! … '(visible "$orderDataView/Status = Orders.OrderStatus.Draft"))` answered CE7823 "Unknown variable
'orderDataView'. Perhaps the variable is not in scope." on some of the 6 widgets we set it on (4 of them; we did not record which).
`$Order/Status`, the page parameter, worked on all 6, inside list-view rows too.

**Reproduce.** On a blank app, a page with parameter `Order` and data view `orderDataView` holding: a dynamic text, a
list view over an association of `Order` with two buttons in its rows, and three footer buttons. Set the visibility
expression above on each of the six, then read `diagnostics-of` for the module. We expect CE7823 on some of them, but
cannot say which; the question below is the point.

**Question.** In which widgets is a data view's name in scope? A line in the skill would help.

## V-11 · Question · What `(unsaved N)` in `(projects)` counts on a branch

**What we saw.** After three `apply` calls on a branch, `(projects)` with that branch still answered `(branch h-b)
(unsaved 0)`.

**Reproduce.** On a blank app, make branch `h-b`, run three writing `apply` calls on it, then `(projects)` with
`h-b` named.

**Question.** If `unsaved` counts the saved line by design, could the skill say so, or could `(projects)` or
`(branches)` show a branch's own step count?

## V-12 · Doc mismatch · Definitions are kept per client name and agent name, not per connection

**Skill text.** `mendix/SKILL.md`: "Definitions last for the connection and are shared with other agents on it";
`mendix-project/SKILL.md`: "Every agent sees every definition".

**What we saw.** Definitions are kept per MCP client name (`clientInfo.name` in `initialize`) and `agent` argument, and
survive closing the HTTP session; another agent name or client name does not see them.

**Reproduce.** Against the MCP server, with the `read` tool:

1. Session A, `clientInfo.name` "same-client", `agent` "x1": `(define probe-x1 1) 'ok`.
2. Session B, same client name, `agent` "x1": `(definitions)` answers `((value probe-x1))`; with `agent` "x2": `()`.
3. Close A and B. Session C, same client name, `agent` "x1": `(definitions)` answers `((value probe-x1))`.
4. Session D, client name "other-client", `agent` "x1": `(definitions)` answers `()`.

**Expected.** The skill text matching the scope, or the scope matching the skill text.

## V-13 · Request · A way to delete or replace a data snapshot

**What we saw.** `save-app-data!` refuses a name that is taken, and there is no form to delete or replace a snapshot,
so a corrected snapshot needs a new name and the old one stays.

**Reproduce.** On a running blank app, `(save-app-data! 'clean)` twice: the second call is refused.

**Expected.** A form to delete a snapshot, or a `'replace` option on `save-app-data!`.

## V-14 · Doc mismatch · `DeleteMeIfNoReferences` without its message: an error, not an empty message

**Skill text.** `mendix-domain-model/references/associations.md`: "`DeleteMeIfNoReferences` refuses while linked and
shows that end's error message … Give that message with `transform!` on the `AssociationDeleteBehavior`, or users see
an empty one."

**What we saw.** Without the message, `mendix check` refuses the model with CE8541 ("… the runtime fails when it loads
the model"), so users never get to see an empty message.

**Reproduce.** On a blank app, entities `MyFirstModule.Order` and `MyFirstModule.Customer` and an association
`Order_Customer` from `Order` to `Customer`; then
`(change-association! 'MyFirstModule.Order_Customer '(childDeleteBehavior DeleteMeIfNoReferences))` and
`mendix check`: CE8541. With
`(transform! (property (ref (element 'MyFirstModule.Order_Customer)) 'deleteBehavior) (lambda (root) (with root 'childErrorMessage (page-text "This customer has orders."))))`
the error is gone.

**Expected.** The skill saying the message is required (CE8541), with that `transform!` form beside the cascade
example.

## V-15 · Request · A trace query by time or after a given trace

**What we saw.** `(app-trace N)` returns the newest N traces, so once N traces exist, a before/after count of a step
over a full window can stay flat when old traces drop out. Counting over a full window was our test's mistake; the
request is a way to ask for "since".

**Reproduce.** On a running blank app with at least 100 traces, count the calls of one microflow in `(app-trace 100)`,
run a step that calls it once, and count again. Whether the count rises depends on what drops out of the window, so
this is an illustration rather than a fixed outcome.

**Expected.** A form such as `(app-trace 'since <trace id or time>)` that returns the traces after a given one.
