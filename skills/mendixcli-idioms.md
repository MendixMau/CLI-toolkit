---
name: mendixcli-idioms
description: Correct forms for the Mendix CLI Scheme calls (0.0.4-beta to 0.9.0-beta; the 11.16 builds called it Lisp) build agents guess wrong most often. Read before your first mcp__mendix__read / mcp__mendix__apply.
---

# Mendix CLI idioms (0.0.4-beta to 0.9.0-beta, Mendix 11.17 and 11.18)

Ported from the private ham-idioms notes (HAM rc.10). Each line replaces a guess that failed in a run
(example-app HAM runs b2/b3, 2026-10-26/27: 270 of 1,707 reads and 40 of 636 applies failed, mostly guessed syntax).
On 2026-11-05 every procedure name in the "Write" column was checked to exist in Mendix CLI 11.16.0 with
`(apropos ...)` (all 70 present); the argument shapes are from rc.10 and were not all re-run. On 2026-12-04 every name
in both columns was re-checked on 0.0.4-beta (Write: `apropos`, Not: `describe`); the rows marked 0.0.4-beta changed.
Rows marked "V 0.0.7-beta, 2026-12-09" were applied on a blank app on that build. 0.0.7-beta step kinds (its `create-microflow!` lists
them when you name a wrong one): retrieve create change commit delete rollback create-variable change-variable
create-list change-list aggregate filter find sort head tail union intersect subtract contains call call-workflow
notify-workflow complete-task java-action javascript-action call-rest send-rest import-with-mapping
export-with-mapping log show-message feedback show-page close-page cast action decision type-decision merge loop
while end break continue error. A step kind beats a raw `(action ...)` literal.
A form that fails here:
`(describe 'name)` in one `read`, fix this table in the PROJECT's docs/progress/FINDINGS.md, and append one line to
the toolkit's CHANGELOG-HAM.md.

Unsure of a name: `(apropos "part")`, then `(describe 'name)`, in one `read`, before you use it.

| Topic | Write | Not |
|---|---|---|
| the security level (Production) | 0.0.4-beta: `(set-security-level! 'production)` (`'off`, `'prototype`, `'production`); the 11.16 form `(transform! (car (documents 'ProjectSecurity)) (lambda (root) (with root 'securityLevel 'CheckEverything)))` still works; `(save!)` as the last form | `(security (level ...))`: that is VIEW OUTPUT, not a command; `set-security-level!` on 11.16.0 (not bound there; 11.16.1 has it) |
| a new entity | `(add-entity! (unit 'DomainModel 'Mod) 'Name)`, then `(add-attributes! 'Mod.Name '((Title String)))` | `create-entity!` (does not exist); a string name `"Name"` (MML5009: a checked name is a symbol; V 11.16 smoke 2026-11-06) |
| saving | an `apply` whose LAST form is `(save!)`, or `(save!)` alone | `(save!)` before other forms: it stays done when a later form fails |
| a file script for `mendix script run` | line 1 `(import (scheme base) (mendix))`; lint it with `mendix script check <file> --mpr-file <mpr>` | no import (MML1005, 0.0.4-beta too). MCP scripts: no import |
| the shell run | `mendix script run App.mpr -e '<forms>'` (the app is the FIRST positional argument); `bin/row.sh` picks the right command itself | `run-scheme`, `check-scheme` on 0.0.11-beta ("unknown command"; 0.0.4 to 0.0.7 only); `run-lisp` (11.16 builds only); `--project App.mpr`, `-p App.mpr` (11.16.0 syntax, gone) |
| the `app` argument of an MCP call (`project` on 0.0.7) | the name `(apps)` shows (the .mpr base name, e.g. `"App"`) | `"App.mpr"` |
| the skill entry point | `(skill 'mendix)` | `(skill 'mendix-model)` (the rc.10 name) |

| You want | Write | Not |
|---|---|---|
| a name / qualified name | `(property (element ref) 'name)`, `(qualified-name ref)`, `(names list)` | `name-of` |
| the document / module above | `(document-of ref)`, `(owner-of ref 'Module)` | `container-of`, `(owner-of ref)` |
| documents of a kind | `(documents 'Page 'Module)`: type, then a **module name** | a folder ref as 2nd argument, `documents-in` |
| a folder | `(folder 'Module "Name")`; every `create-…!` returns **one ref**; `(create-folder! (create-folder! 'M "A") "B")` | `(car (create-…! …))`; `(create-folder! 'M "A/B")` (one folder "A/B") |
| an element by name below X | `(locate (descendants X) (selector Page (named "Name")))` or `(descendants X (quote Page))` then filter | `element-named` (removed in 11.16.1), `find-element` (low level, 5 args) |
| one unit (domain model, …) | `(unit 'DomainModel 'Module)` | `units` |
| a skill's reference file | `(skill 'mendix-pages "references/x.md")` | `skill-reference` |
| a module's pages / flows | `(page-view 'Module.Page)` per page; `(documents 'Page 'Module)` for the list | `(page-view 'Module)`, `(forms 'Module …)` |
| every `!` procedure (incl. `merge-branch!`), `check-build!`, start-app! | `apply` (they have effects) | `read` (dry run refuses: MML1012) |
| a type that two namespaces share | the qualified type: `'Pages$GridSortItem` | `'GridSortItem` |
| a part only some subtypes have | narrow first: `(is Pages$MicroflowClientAction)` in the selector | the base type's selector |
| text search / split / join / replace | `string-contains` (index or #f), `string-index`, `string-split`, `string-join`, `string-replace-all` | `string-search-forward`, `format` |
| text out of a script | return data; build text with `string-append` + `number->string` | ports, `call-with-output-string`, `with-output-string`, `open-output-string`, `display` (MML0007); there is no `format` family at all (`format`, `format-short`) |
| first n items | `(take list n)` | `list-head` |
| an element's type | `(element-type ref)` | `type-of` |
| all entities of a module | `(descendants (unit 'DomainModel 'Module) 'Entity)` | `entities`, `(documents 'Entity …)` |
| a selector | `(select root (selector StartType (descendant Type) (where (= prop v))))`: start type first; steps are singular | `select-all`, `(descendant …)` without the start type, `descendants` as a step |
| a helper you defined | define it in the same script; each `read`/`apply` starts empty, and a failed run keeps no definitions | reusing a `define` from an earlier call (MML1011 "a run that failed defined it") |
| a `start-app!` result | read it as a list: `(car r)` is `'app`; the rest is not all pairs | `(assq 'url (cdr r))` |
| a procedure you have not used | `(apropos "url")` first; `describe` only a name it returned | `(describe 'guessed-name!)`: "no type is named X" says nothing |
| a page's URL | `(transform! 'M.Page (lambda (p) (with p 'url "task-inbox")))` | `set-url!` |
| page or microflow access | `(allow! 'M.Page 'M.Role)` | `set-page-roles!`; `allow-page!`, `allow-microflow!` (0.0.7 only) |
| a restricted copy of a page or flow | `(copy-document! 'M.Page 'M 'PageMgr)`, then `(set-allowed-roles! 'M.PageMgr '(M.Manager))`; prove with `(access-view 'M)` (V 0.9.0-beta, 2026-12-23). A copied REST service keeps its roles too, and neither form covers it: send its full `(service-view 'M.Api)` spec back through `set-published-rest-service!` with the new `(roles …)` | `(allow! 'M.PageMgr '(M.Manager))`: the copy keeps the source's roles and `allow!` only adds, so every old role still opens the "Manager only" page; `app check` does not report it |
| to delete an element | `(remove-element! ref)` | `delete!`, `(delete x)`: bound on 0.0.4-beta, but list operations (SRFI 1) that never touch the model |
| a new snippet | 0.0.4-beta: `(create-snippet! 'Mod 'Name widget …)`, widgets from the constructors, e.g. `(dynamic-text 'hi "Hi")`, plus `(parameter Name Mod.Entity)` per parameter; 11.16: `(create-document! folder '(Pages$Snippet (name "S") (widgets …)))` | `create-snippet!` on 11.16.0 (not bound there; 11.16.1 has it); `(text "…")` as a widget (MML1011 unbound) |
| a constant's value in the Default configuration | `(set-configuration-value! c 'Mod.Const "1")`, with `c` = `(locate (ref (settings-part 'ConfigurationSettings)) (selector ConfigurationSettings (part configurations) (where (= name 'Default))))` | `set-constant-value!`, `(locate sel)` |
| whether the app runs | `(app-status)` | parsing a `start-app!` result; `application-status` (not in the 11.16.1 API) |
| a module as a ref | `(ref 'Module)`, e.g. `(folder 'M "Workflow")` | `module`, `module-named` |
| the folder a document sits in | `(parent 'M.Doc)` | `(container 'M.Doc)`: that is the page-widget constructor and returns junk without an error |
| a folder by path | `(folder 'M "Identity/Microflows")`; `(folders 'M)` returns **path strings**, not refs | `car`/`element` on a `folders` result |
| what is in a folder | `(descendants (folder 'M "path") 'Microflow)` | `(documents 'Microflow folder)` |
| a list-valued property (`allowedRoles`, …) | `(assq 'allowedRoles (cdr (element p 1)))` | `(property p 'allowedRoles)`: one symbol for one item, `#f` for none |
| a part's contents | `(element (car (part x 'passwordPolicySettings)) 'all)` | `(element x 'prop)`, `(describe 'prop)`: "no type is named prop" |
| several elements at depth n | `(elements (list r1 r2) n)` | `element` on view data |
| match on a name | `(string-contains (symbol->string (qualified-name x)) "Audit")`; `(property x 'name)` is a string: compare with `equal?` | `string-contains` on the symbol |
| a name test in a selector | `(where (= name 'confirmButton))`, a symbol; or the step `(named "conf*")` after `(descendant T)` | `(where (= name "confirmButton"))` |
| any widget in a selector | `(descendant Pages$Widget)` | `Widget` (= abstract `DocumentTemplates$Widget`) |
| user roles | `(descendants (car (documents 'ProjectSecurity)) 'UserRole)` | `(documents 'UserRole)`; Entity and ModuleRole are not documents either |
| role overviews | `(role-matrix 'Module)`, `(user-roles-with 'Mod.Role)` | calling either with no argument |
| a name you did not create in this script | `(find-name "AuditLogEntry" 'Entity)` first | guessing the module prefix |
| a name on another branch | `(view-branch 'main (list …))` | reading it on the helper's branch |
| the view for a kind | `(element-type ref)`, then `java-action-view`, `enumeration-view`, `page-view` (snippets too), `(access-view 'Module)` | `microflow-view` on a Java action, `snippet-view`, `security-view` on a microflow |
| a build check | `(save!) (check-build!)` in one `apply` (V 0.9.0-beta, 2026-12-21: `(build-checked (passed #t))`) | `(check-build)`: unbound on 0.9.0 (MML1011, "did you mean check-build!?"); `check-build!` on unsaved changes (MML2005) |
| a log step | `(6 log warning "'Node'" "'msg'")`: level lower case, node an expression | `Warning` (MML2002), `"Node"` (CE7805) |
| a text with a translation | `(list 'Texts$Text (list 'translations (list 'Texts$Translation (list 'languageCode "en_US") (list 'text s))))` | a list of lists for `translations` |
| a page name in `create-page!` | a symbol: `(create-page! folder 'Vendor_Overview 'Atlas_Core.Atlas_Default …)` | a string |
| a data source in a widget literal | call `(database-source 'Entity …)` and splice the result in | `'database-source` quoted inside the literal |
| a whole-number type | `'(DataTypes$IntegerType)` (rc.10 has no `DataTypes$LongType`, although the error lists `Long`) | `DataTypes$LongType` |
| a settings part in `transform!` | `(transform! (ref (settings-part 'LanguageSettings)) f)` | the data of `(settings-part …)` itself (MML5009 "pass (ref data)") |
| a name in `dynamic-text` and other widget helpers | a symbol: `(dynamic-text 'kaartTitel …)` | a string (MML5009 "a checked name is a symbol") |
| `outputVariableName` and other plain-string properties | a string: `"Gevonden"` | a bare symbol |
| a widget caption or `text` property | a string; the helper builds the ClientTemplate | a `Pages$ClientTemplate` literal (MML5002 "text takes a string") |
| a menu item | `add-menu-item!` on the profile: `(car (descendants (car (documents 'NavigationDocument)) 'NavigationProfile))` | the NavigationDocument ref (MML5009 "not a NavigationProfileBase") |
| output from a script | return a value as the last form | `display`/ports (MML0007: removed) |
| a binding reused across scripts in one `apply` | define it once per script, or use a different name | a second `(define c …)` (MML1007 "defined twice") |
| a jump in a microflow notation | the option inside the step: `(10 change-list L add "$X" (goto 12))`; the target takes this one flow, unless it is a `(merge)` | `(10 change-list ...) (goto 12)`: a separate list item, which builds a stray flow (CE8425/CE8426/CE0108, row 13 of arm H) |
| a list Find | 0.0.7-beta step kind: `(1 find Hit L M.E.Code "'A'")` (V 0.0.7-beta, 2026-12-09); by expression `(1 find Hit L "$currentObject/Code = $V/Code")` (builds FindByExpression, V 0.0.7-beta dry run, 2026-12-09), `filter` for a list (server skill, not run). 0.0.4-beta: `(action (Microflows$ListOperationAction (operation (Microflows$Find (listVariableName "L") (attribute M.E.Attr) (expression "$x"))) (outputVariableName "Found")))`, names as strings | `(outputVariableName Found)`: MML5002 "takes a string" |
| a string attribute without a length | `(V1 String unlimited)` | — |
| a role home page | `(set-home-page! 'Responsive 'M.Page 'UserRoleName)`; replace the template menu: `(for-each remove-element! (select 'Responsive (selector Navigation$NavigationProfile (part menuItemCollection) (part items))))` then `add-menu-item!` | `set-menu-item-target!` on the template's item: its caption is `#f`, refused (MML2002) |
| complete a workflow user task from a microflow (OI-3) | `(1 complete-task Task "Approved")`, `Task` a `System.WorkflowUserTask`; it builds a `SetTaskOutcomeAction` (V 0.0.7-beta, 2026-12-09). 0.0.4-beta: `(action (Microflows$SetTaskOutcomeAction (workflowTaskVariable "Task") (outcomeValue "Approved")))`. The tasks of a context (no step kind): `(action (Microflows$GetWorkflowsAction (workflowContextVariableName "Swap") (outputVariableName "Workflows")))` then `(retrieve Tasks (over Workflow System.WorkflowUserTask_Workflow))` | an outcome no user task in the project has: CE1884 "The selected outcome 'Approved' does not exist." (V 0.0.7-beta, 2026-12-09) |
| abort a workflow from a microflow (OI-3) | `(action (Microflows$WorkflowOperationAction (operation (Microflows$AbortOperation (workflowVariable "Workflow") (reason (Microflows$StringTemplate (text "...")))))))` | `change-workflow-state` |
| start a workflow from a microflow | `(1 call-workflow M.WF Obj)`, `(result Var)` optional; builds a `WorkflowCallAction` (V 0.0.7-beta, 2026-12-09). 0.0.4-beta: `(action (Microflows$WorkflowCallAction (workflow M.WF) (workflowContextVariable "Obj") (useReturnVariable #f)))` | — |
| a workflow call-microflow parameter | `(call-microflow "X" (microflow M.WF_X) (parameterMappings (Workflows$MicroflowCallParameterMapping (parameter M.WF_X.Param) (expression "$WorkflowContext"))))` | leaving it out (CE6685) |
| a nanoflow calling a JavaScript action | 0.0.7-beta: `(1 javascript-action M.JS (p "$x"))` (builds a `JavaScriptActionCallAction`, V 0.0.7-beta dry run, 2026-12-09). 0.0.4-beta: `(action (JavaScriptActionCallAction (errorHandlingType Abort) (javaScriptAction M.JS) (parameterMappings (JavaScriptActionParameterMapping (parameter M.JS.p) (parameterValue (BasicCodeActionParameterValue (argument "$x"))))) (useReturnVariable #f)))` | a `javascript-action` step kind on 0.0.4-beta |
| a list view's click / page size / columns | `(with (with (list-view ...) 'pageSize 50) 'clickAction (show-page-action 'M.P '(Param (list-row listName))))`; `'numberOfColumns 7` | `(list-row "listName")`, `current-object` |
| show/hide a widget by data | `(with w 'appearance '(Appearance (class "x") (dynamicClasses "if $currentObject/A then '' else 'hidden'")))` | conditional visibility parts by hand |
| a client refresh with no attribute change | `(6 change Vers (refresh))` | a dummy `set` |
| a message with a value | `(10 show-message warning "{1}" "$Fout")`: template, one expression per placeholder | `Warning`; concatenation in the template |
| an XPath that depends on a condition | compute the value first: `(1 create-variable Lim Integer "if $X > 0 then $X else 0") (2 retrieve L (from M.Order) (where "[Amount = $Lim]"))` (V 0.0.7-beta, 2026-12-09) | `if … then … else` inside the XPath: `CE7802 "The XPath constraint ... has a syntax error at offset 10: unexpected token in an expression"` (offset varies) (V 0.0.7-beta, 2026-12-09) |
| a published REST service | `(create-published-rest-service! 'M '(published-rest-service OrchApi (location "orchestration/v1") (version "1.0.0") (roles M.User) (resource orders (operation Get "{Id}" M.PRS_Order_Get))))`, then in the same apply `(set-microflow! 'M.PRS_Order_Get '<its notation, parameters included>)` per operation microflow, `(for-each remove-element! (select 'M.OrchApi (selector Rest$PublishedRestService (descendant Rest$RestOperationParameter) (where (= name "HttpRequest")))))` and `(allow! 'M.PRS_Order_Get 'M.User)` (CE0106); read `(diagnostics 'M 'error)` back (V 0.0.7-beta, 2026-12-09) | trusting the create: it empties `variableType` on every operation microflow parameter (CE7701 "The required property variableType holds nothing") and publishes `System.HttpRequest` as a query parameter (CE0847) (V 0.0.7-beta, 2026-12-09); on 0.9.0-beta a primitive path parameter was right first time, other parameters not re-tested |
| a published REST service's URL | `/<location>/<resource>/...`: `(location "orchestration/v1")` answers at `/orchestration/v1/orders/42` (401 unauthenticated; `/rest/orchestration/v1/...` is 404) (V 0.0.7-beta, 2026-12-09); want `/rest/`: write it into the location | expecting a `/rest/` prefix the runtime does not add |
| a list lookup by expression (no retrieve in a loop, CW8448) | 0.0.7-beta `(1 find Hit L "$currentObject/DatumTekst = $Vp/DatumTekst")` (row above); 0.0.4-beta `(action (ListOperationAction (operation (FindByExpression (listVariableName "L") (expression "$currentObject/DatumTekst = $Vp/DatumTekst"))) (outputVariableName "Hit")))`; `FilterByExpression` for a list | a database retrieve inside the loop |
| two loops in one flow | a different loop variable per loop (`VpC`, `Vp`) | the same name twice (CE0111 "Duplicate variable name") |
| a decision's two ends | every `end` reachable and fed by ONE flow: an `end` per branch | `(26 end) (27 end) (28 end)` with 27 unreachable (CE0104); a false branch sent to an `end` another path already reaches (CE8426, next row) |
| several branches that finish alike | each branch `(goto 4)` to `(4 merge)`, then `(5 end "true")`; or an `end` per branch (V 0.0.7-beta, 2026-12-09) | two `(goto 4)` into `(4 end "true")`: apply answers `CE8426 "The end event doesn't accept this flow as an incoming flow."` (V 0.0.7-beta, 2026-12-09; MxBuild CE0709 per the server skill, not run) |
| an entity or attribute name | not a reserved word: `Type`, `ChangedBy`, `Owner`, `CreatedDate`… become `ShiftKind`, `EditedBy` | the reserved name (MML5002 at create, after the whole script ran) |
| a scheduled event | `(create-scheduled-event! 'Mod 'SE_Name 'Mod.MF (minutes-schedule 5) 'enabled)`: place, name, microflow, schedule, on; every few hours: `(hours-schedule 6)`; one that exists: `(set-scheduled-event! 'Mod.SE_Name 'enabled)` (V 0.9.0-beta, 11.18). `'enabled` is the local run only: list the event in the hand-over, to switch on in each environment | leaving out `'enabled`: the event is off, the log says "NOT scheduling", check and build pass; two arguments; `minute-schedule`; `(minutes-schedule 360)`: `check` and MxBuild pass, the runtime exits 101 "multiplier must be a divisor of 60" (`(scheduled-event-view …)` printed the `problem`; sampleappb) |
| narrowing an access rule | `(revoke! 'M.E 'M.Role)`, then `grant!` the narrow rule; prove with `(role-matrix 'M)` | a second `grant!`: rules add up, the broad one stays (sampleappb row 51) |
| an owner's edit rights | `'read-only` base + `'(members (Field read-write) …)` for the form's fields (V 0.9.0-beta, 2026-12-21); delete only under `[Status = 'draft']` | `'read-write` on all members: status, decision and totals became client-writable (sampleappa QA B2) |
| one member in one rule | `transform!` that rule, or grant the member through it | `change-member-access!`: it sets the member in EVERY rule of that role (purchase-requests) |
| a count, a GUID, a date picker's format | `(n aggregate N Count List)`; the format in the constructor: `(date-picker 'x 'M.E.A "label" '(format DateTime))` | `count()`, `getGUID` in an expression (CE7811 on 11.17); `set-widget! … '(format …)` (no property `format`) (sampleappa) |
| a grid column as drawn: `1,280.00` right-aligned, unit in the header, `05 Dec 2026` | `set-widget-value!` on the column: `"header" "Total (EUR)"`, `"alignment" "right"`, `"showContentAs" "dynamicText"`, `"dynamicText" "{1}"`; `transform!` its `Pages$ClientTemplate` `parameters` to `(Pages$ClientTemplateParameter (attributeRef (DomainModels$AttributeRef (attribute M.E.A))) (formattingInfo (Pages$FormattingInfo (decimalPrecision 2) (groupDigits #t))))`; dates `(dateFormat Custom) (customDateFormat "dd MMM yyyy")` (V 0.0.7-beta, purchase-requests row 32) | a language change for the format: every `en_US` text empties |
| a filter bar above the grid | `(add-pluggable-widget! (widget-value grid "filtersPlaceholder") "com.mendix.widget.web.datagridtextfilter.DatagridTextFilter" 'gridSearch)`, `"attrChoice" "linked"`, per attribute `(set-widget-value! (add-widget-object! (widget-value f "attributes")) "attribute" 'M.E.A)`; dropdown filter: `"attr"`, `"emptyOptionCaption" "Status: any"`; `remove-element!` the header filters, grid `"columnsFilterable" "false"` (V 0.0.7-beta, purchase-requests row 33) | header filters: they squeeze headers to "Total (…" |
| roles of a user role | `(add-module-roles! 'User '(Mod.Role))`: a list | a bare `'Mod.Role` (MML5008) |
| today, for an unlocalized Date | the project time zone set at Stage 5 start; `parseDateTimeUTC(formatDateTime([%CurrentDateTime%], 'yyyy-MM-dd'), 'yyyy-MM-dd')`, shown with `formatDateTimeUTC` | `[%BeginOfCurrentDay%]` against it: a day off east of UTC (sampleappa QA M2) |
| one step of an existing flow | read `(microflow-view 'M.F)` and use ITS numbers (it renumbers 1..n), or `set-microflow!` from the script | the script's own number in `change-step!`: it changed the wrong step (CE7823, sampleappb) |
| Studio Pro's auto layout | `(layout-microflow! ref)` per microflow/nanoflow/rule (idempotent; it moves only flows edited after `create-microflow!`), `(layout-domain-model! (unit 'DomainModel 'M))` only when asked (not idempotent: moves placed entities); app-owned modules only: `bin/mendix-gate.sh layout` (V 0.0.7-beta, 2026-12-16) | a loop over `(documents 'Microflows$Microflow)`: a Marketplace module refuses it (MML5002); `allow-marketplace-writes` around it is undone by the next module update |
| a widget after another | `(add-widget! parent w (list 'before next))`; no position appends | `(list 'after w)` (MML5002) |
| a quote in `replaceAll` | `replaceAll($s, '"', '\"')`: the replacement is literal | Java escaping `'\\\\"'`: writes `\\"` (sampleappe) |
| an inbox several targets race on | open action `assignOnOpen` #f, and the decision flow assigns Me after its guard, before `complete-task` (gotchas: `complete-task` needs an assignee) | the default #t: the first who OPENS claims it, the other's click does nothing (purchase-requests T-13) |
| Basic auth on `call-rest` | after creating: `transform!` the `RestCallAction`'s `httpConfiguration` (`useAuthentication` #t, user and password expressions); again after every `set-microflow!` | a notation option (none exists; `set-microflow!` drops it) (sampleappe) |
| a workflow call-microflow returning an enum | an outcome per value plus `(outcome empty (jump "…" "<activity>"))` | values only: CE6686 (11.16); on 0.9 `create-workflow!` and `(update-outcomes! activity)` add the `empty` outcome with no path: CE0105 when nothing follows the activity (sampleappe; V 0.9.0-beta, 2026-12-22) |
| a queued call with retry | `(create-task-queue! 'M 'Q 1)`; step `(call M.F … (queue M.Q) (fixed-retry retries interval [unit]))`; a retry happens only when the flow raises an error | a `call` with no `queue`, or a flow that returns false to "retry" (sampleappe) |
| a different action on a button | remove the action and add a new one: `transform!` keeps the element type | `transform!` from `PageClientAction` to `MicroflowClientAction` (MML5002) |
| entities in `add-domain!` | inside the quoted `'(domain Mod (entities …))` literal | `(entities …)` as a call outside the quote (MML1011 unbound) |

A `read` is a dry run: build the whole script, run it once, read the errors, fix all of them, run again. One
probe per guess costs a model turn each.
