---
name: mendixcli-writer-traps
description: Wrong form, error code, right form for Mendix CLI 11.16 writes that pass a guess and then fail - pages, security, microflow edits, expressions, workflows, packages. Read when a Mendix CLI form or a build returns one of the codes below, or before writing the construct a row names.
---

# Mendix CLI writer traps (11.16)

**Applies to:** Mendix CLI 11.16 projects, Stage 5-6 build rows (MCP `read` / `apply`, `mendix run-lisp`).
**Purpose:** each row is a form that an agent wrote, the code it got back (or the silent wrong result), and the form
that worked. Search this file for the error code first. Basic Lisp forms (names, selectors, saving) are in
`mendixcli-idioms.md`; server and runtime traps are in `mendixcli-gotchas.md`; a workflow's shape is in
`workflow-structure-rules.md`. None of those rows is repeated here.

Version tag: **V 11.16.0** or **V 11.16.1** = seen in a build on that CLI version; a row seen on both says so.
"no error" = the CLI accepts the form and the result is wrong, which is worse than a code.

## Settings and pages

| Wrong form | Error | Right form | Version |
|---|---|---|---|
| `(set-after-startup! 'M.MF)` | MML6022 (no such procedure) | `(set-setting! 'afterStartupMicroflow 'M.MF)` | V 11.16.0 |
| `(set-widget! w '(text "…"))` on a dynamic text | MML5002 (DynamicText has no `text`) | `'(content "…")` replaces the template and KEEPS the old parameters. To change both, splice a new one: `(set-widget! w (list 'content (cadr (assq 'content (cdr (dynamic-text 'x "…" 'E.A 'E.B))))))` | V 11.16.0, 11.16.1 |
| a dynamic text with a DateTime parameter and no format | no error: the page shows en_US dates whatever the locale | 11.16.0 has no date-format property in the page forms: build the text with `formatDateTime`. 11.16.1 has one: select the text's `FormattingInfo` (`(select w (selector DynamicText (descendant FormattingInfo)))`), set `dateFormat 'Custom` + `customDateFormat "yyyy-MM-dd HH:mm:ss"` | V 11.16.0 |
| a page parameter named `Case` (a Java keyword) | MML5002 | any non-keyword name | V 11.16.1 |
| a page named like an entity, then `(transform! 'M.Item …)` | MML5009 ("names 2 elements") | `(transform! (ref (element 'M.Item 'Page)) …)`, or name the page `ItemOverview` | V 11.16.1 |
| `CodeActions$LongType` as a Java action parameter type | does not exist | check the type list with `apropos` first; there is no Long type for Java action parameters | V 11.16.0 |
| `tagName 'nav` on the HTML Element widget; content key `html` | `nav` is not in the list; `html` is not a key | `div` with `<nav aria-label="…">` inside the HTML; content key is `innerHTML` | V 11.16.1 |
| an aria-label on a container or action button | no such property | name landmarks from a theme script; a link-style button is `action-button` with `renderType Link` + `ariaRole Link` | V 11.16.1 |
| `drop-down` on a page | CE0582 (not supported in the React client) | `radio-buttons` | V 11.16.1 |
| a URL without a parameter segment on a page with an object parameter | CE5601 ("missing a parameter segment") | leave the URL unset | V 11.16.1 |
| any URL on a page with a non-persistable parameter | CE5601, CE5605 | no URL on that page. For a deep link: a second page with NO parameter whose data view is fed by a microflow that creates the context object | V 11.16.1 |
| a menu item with sub-items that also opens a page | CE0548 | flat menu, or a landing item without a page above the sub-items | V 11.16.0 |
| a list view left at the default page size | no error: shows 10 rows, the 11th is missing | `(set-widget! w '(pageSize 50))` | V 11.16.1 |
| a list view expected to re-read after a microflow commits | no error: the list stays stale | `(create X … (commit) (refresh))` / `(change X (…) (commit) (refresh))`, or re-open the page with `show-page` | V 11.16.1 |
| a list view over a many-to-many association, ordered by the microflow | no error: database order | a list view with `(microflow-source 'M.DS_Rows)` that returns the sorted list | V 11.16.1 |

## Security

| Wrong form | Error | Right form | Version |
|---|---|---|---|
| a new user role without `Atlas_Core.User` on the template app | CE2729 on `Atlas_Core.GetAppInfo` (about 80 hits) | add `Atlas_Core.User` to every new user role | V 11.16.0 |
| data sources on the home page or a layout snippet, with access for "the roles that use it" | CE2729 for EVERY user role, template leftovers (Administrator, User) included | every user role that reaches the page gets a module role with at least an empty-set rule on the entity (`[Role = 'X']`); a non-persistable entity read by a page needs its own `grant!` | V 11.16.1 |
| a page opened by `show-page` from another page's microflow | CE2729 for every role that can reach the OPENING page | allow each of those roles on the target page's data-source microflow; guard inside the flow | V 11.16.1 |
| `allow-page!`, `allow-microflow!` or a service `(roles …)` with a role of another module | CE0148 | add a module role in the element's own module, append it to the user role (`moduleRoles` transform), allow that role | V 11.16.1 |
| a microflow retrieve trusted to apply entity access | no error: the count shows every row (11 of 11 where the user may see 4) | `(transform! m (lambda (x) (with x 'applyEntityAccess #t)))` on the WHOLE call chain (DS, ACT, SUB), or CE0114; then a non-persistable filter object needs `allowCreate` in its access rule | V 11.16.1 |
| `set-demo-users! #f` run once in a multi-app project | no error: the other apps keep demo users on | run it in every app's project; read `enableDemoUsers` per app | V 11.16.1 |

The CLI `check` does not raise CE2729; only an MxBuild build does (`mendixcli-gotchas.md`). Run the gate build after a role or home-page change.

## Microflows

| Wrong form | Error | Right form | Version |
|---|---|---|---|
| `create-microflow!` parameter named `HttpRequest` / `HttpResponse`, or a primitive with a lower-case name (`itemId`) | no error: the parameter comes out untyped (`Void`) | capitalised names, or after the fact `transform!` the `Microflows$MicroflowParameterObject`: `variableType (ObjectType (entity System.HttpRequest))` or `(StringType)` | V 11.16.1 |
| two flows into one step or one `end` | CE8426 | `(merge)` before the step; each branch its own `end`. An `(on-error … n)` target counts as an incoming flow | V 11.16.1 |
| `(set M.Entity.Assoc "$X")` | not a member name | the association name alone: `(set M.Assoc "$X")` | V 11.16.1 |
| `}}` in a `call-rest` body template | no error: the body ends in `}}` | only `{{` is an escape: write a single `}` | V 11.16.1 |
| an auth option on `call-rest` | none exists | `transform!` the step's `httpConfiguration`: `(with h 'useAuthentication #t)`, `'httpAuthenticationUserName "@M.User"`, `'authenticationPassword "@M.Password"` (constants, no secret in the model) | V 11.16.1 |
| `insert-step!` / `change-step!` with the numbers written in the notation, or numbers read before an earlier edit | no error: the WRONG step is overwritten | positions are the numbers `microflow-view` prints, renumbered 1..n after every edit: re-read `microflow-view` before each positional edit | V 11.16.1 |
| `change-step!` on a decision, a `goto`, or a step whose result is used later | refused; for a step whose result is used later: MML5002 "references use the element" | a decision: `(transform! (list-ref (descendants 'M.F 'ExclusiveSplit) n) (lambda (x) (with x 'splitCondition (list 'ExpressionSplitCondition (list 'expression "…")))))`; otherwise `replace-microflow!` | V 11.16.1 |
| `replace-microflow!` fed straight from `microflow-view` | unsafe while the view's `(more …)` tail is in; step number 0 is refused | drop the `(more …)` item, map over the steps; start with a label such as 100 | V 11.16.0, 11.16.1 |
| a `Password` (HashedString) attribute in an expression | CE6707 | not readable in any expression: never compare or copy it in a microflow | V 11.16.1 |

## Expressions

`check` and the build are clean for the runtime rows; they fail only when the app runs.

| Wrong form | Error | Right form | Version |
|---|---|---|---|
| `substring($s, 0, 200)` on a shorter string | runtime exception (500) | `if length($s) > 200 then substring($s, 0, 200) else $s` | V 11.16.1 |
| `replaceAll($s, '*', '')`, or a capture group `'$1'` | regex replace: a lone `*` throws PatternSyntaxException at run time; `'$1'` came back literally once | escape the pattern, avoid capture groups: `substring($k, 0, find($k, '-', 2))`. `regexReplaceAll` does not exist (CE7811) | V 11.16.1 |
| `indexOf($s, 'x')` | does not exist | `find($s, 'x')` | V 11.16.1 |
| `'\n'` in a string literal | stays two characters (`find($s, '\n')` raised an expression error) | no newline in an expression: build paragraphs from separate texts | V 11.16.0, 11.16.1 |
| `formatDecimal($x, 2)` | CE7812 | `formatDecimal($x, '0.00')` (a pattern string) | V 11.16.1 |
| `$E/Amount / 100` | CE7801 | `$E/Amount div 100` | V 11.16.1 |
| `($a - $b) div 60000` on DateTimes | CE7813 | `minutesBetween($a, $b)`: a Decimal and ALWAYS positive, so wrap in `round()` and decide "overdue" by comparing the dates. `daysBetween` is a fraction too: `floor()` | V 11.16.1 |
| a client-side `$currentObject/Text != empty` after a microflow set `''` | no error: true for `''` | set the attribute to `empty` to clear it | V 11.16.1 |
| XPath `[Ref = $Var]` with `$Var` empty | no error: matches every row where `Ref` is null | require a non-empty `$Var` before the retrieve | V 11.16.1 |

## Workflows

The sibling form of `parameterMappings` (CE6685) is in `mendixcli-idioms.md`; a trailing `end` (CE6689) is in `workflow-structure-rules.md` §1.

| Wrong form | Error | Right form | Version |
|---|---|---|---|
| a call-microflow returning a Boolean, used right after `create-workflow!` | CE6686 | `regenerate-outcomes!` on it | V 11.16.1 |
| `taskDescription` as a bare expression string | refused | `(Microflows$StringTemplate (text "{1}") (arguments (Microflows$TemplateArgument (expression "…"))))` | V 11.16.1 |
| `onCreatedEvent` set once by `transform!`, then the workflow rebuilt | no error: the event is gone | repeat the `transform!` on `(workflow-activity 'M.Flow "Task")` in the same script as every rebuild | V 11.16.1 |
| completing a task with an outcome held in a variable | CE1884 | a LITERAL outcome that exists: one `complete-task` per outcome behind decisions | V 11.16.1 |
| removing a workflow that microflows still reference (`complete-task`, `notify-workflow`, `call-workflow`) | refused | stub those microflows, remove, create, restore them in one script | V 11.16.1 |
| testing a rebuilt workflow on existing cases | no error: running instances turn Incompatible | test with a new case | V 11.16.1 |
| an `end` on a failure outcome that a retry should resume | no error: dead terminal, retry cannot resume | park at a `wait-notification`, notify it from the retry microflow, `jump` back. `insert-activity!` then `remove-activity!` changes it in place | V 11.16.1 |

## Folders, packages, data

| Wrong form | Error | Right form | Version |
|---|---|---|---|
| `(create-folder! parent "A/B")` | no error: not two levels | one level per call: `(create-folder! (create-folder! parent "A") "B")` | V 11.16.1 |
| `mendix create-module-package <Module> <project.mpr>` | the help text names TARGET-FILE first, but the first positional is the project | `mendix create-module-package <project.mpr> <Module> -d <dir>`. The .mpk leaves out theme files (`theme/web/*`), the user-role mapping, runtime settings and constant values: carry those by hand. `module-import <mpk> <mpr> --import-mode replace` keeps the role mapping | V 11.16.1 |
| a row inserted by `psql` with a made-up id (`990001`) | every retrieve of the entity fails "Entity id should be not zero" | the id carries the entity type in its high bits: copy a real id of that entity and add to it, or seed through a microflow (`run-microflow!`, `mendixcli-gotchas.md`) | V 11.16.1 |
