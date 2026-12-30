---
name: mendixcli-traps
description: Wrong form, error code, right form for Mendix CLI writes that pass a guess and then fail (pages, security, microflows, expressions, workflows, packages), plus runtime and session traps of a running app (request handlers, trial licence sessions, Basic auth, Java). Read when a build, check or running app returns a code or symptom below that mendixcli-gotchas.md and mendixcli-idioms.md do not explain.
---

# Mendix CLI traps: writer forms and runtime (0.9.0-beta, Mendix 11.18)

**Applies to:** any Mendix CLI project, Stages 5-7 (MCP `read` / `apply`, `mendix script run`, a running app).
**Purpose:** the on-demand half of the gotcha ledger. Search this file for the error code or the symptom, apply the
right form, and do not debug the app first. Basic forms are in `mendixcli-idioms.md`, server, build and first-start
traps in `mendixcli-gotchas.md`, a workflow's shape in `workflow-structure-rules.md`; no row of those is repeated here.

Version tags. **V 0.9** = re-run on Mendix CLI 0.9.0-beta against a blank 11.18 app (`mendix script run --dry-run`,
reading `(diagnostics 'Module 'error)`, 2026-12-22): a model and check result, the app was not run.
**11.16, not re-checked** = seen in a build on CLI 11.16.0 or 11.16.1 and not repeated on 0.9: treat it as likely and
verify when it bites. "no error" = the CLI and check accept it and the result is wrong, which is worse than a code.
Sources: the HAM four-app and one-app runs on 11.16.0 and 11.16.1 (salvaged from PRs #37 and #39).

## Writer: settings and pages

| Wrong form | Error | Right form | Version |
|---|---|---|---|
| `(set-after-startup! 'M.MF)` | MML1011 (not bound) | `(set-setting! 'afterStartupMicroflow 'M.MF)`; the flow returns a Boolean (CE0142) | V 0.9 |
| `(set-widget! w '(text "…"))` on a dynamic text | MML5002 (DynamicText has no `text`) | `'(content "…")`; the 0.9 message offers `(list 'content (page-caption text))`. That `content` keeps the old parameters: 11.16, not re-checked | V 0.9 |
| a page parameter named `Case` (or another Java/JS keyword) | MML2002 "a reserved word" | a qualified name such as `CaseItem` | V 0.9 |
| a page named like an entity, then `(transform! 'M.Item …)` | MML5009 "names 2 elements" | `(transform! (ref 'M.Item 'Page) …)`, or name the page `ItemOverview` | V 0.9 |
| `drop-down` on a page | CE0582 (not supported in the React client) | `combo-box`: that is the drop-down now (role `combobox`); `radio-buttons` only where the spec names radio buttons | V 0.9 |
| a URL on a page with an object parameter | CE5601 "missing a parameter segment" | put the segment in the URL: `"item/{Item/Id}"` (check clean; the link itself not run). A non-persistable parameter gave CE5605: leave the URL unset, open a page with no parameter whose data view a microflow feeds | V 0.9 (CE5601); 11.16, not re-checked (CE5605) |
| a menu item with sub-items that also opens a page | CE0548 | move the action to a sub-item; clear the parent's action to `Pages$NoClientAction` with `transform!` | V 0.9 |
| `tagName 'nav` on the HTML Element widget; content key `html` | `nav` is not in the list; `html` is not a key | `div` with `<nav aria-label="…">` inside; the content key is `innerHTML` | 11.16, not re-checked |
| an aria-label on a container or action button | no such property | name landmarks from a theme script; a link-style button is `action-button` with `renderType Link` + `ariaRole Link` | 11.16, not re-checked |
| a list view expected to re-read after a microflow commits | no error: the list stays stale | `(change X (…) (commit) (refresh))` in the flow, or re-open the page with `show-page` | 11.16, not re-checked |
| an input added to an existing list view, or a list view with only a combo box in it | no error: the input cannot be typed in | `(set-widget! (widget 'M.Page 'list) '(editable #t))`, on every list view around it (`learned-page-patterns.md` §3) | V 0.9 (property); 11.x field (screen) |
| a button above a Data grid 2 with `(list-row grid)` | CE0115 | `(set-widget-value! grid "itemSelection" 'single)` first (`learned-page-patterns.md` §5) | V 0.9 |
| a confirmation on a button: `set-widget!`, or a plain text as `question` | refused (MML5002, MML6011) | `(transform! (car (descendants 'M.Page 'Pages$MicroflowSettings)) (lambda (m) (with m 'confirmationInfo (list 'Pages$ConfirmationInfo (list 'question T) (list 'proceedButtonCaption T) (list 'cancelButtonCaption T)))))` with each `T` = `'(Text (translations (Translation (languageCode "en_US") (text "Delete this ticket?"))))`; `car` takes the first microflow button of the page | V 0.9 |
| `open-link-action` to a page of the app; `renderType Link` without `ariaRole Link` | no error: the first opens a new tab; the second is read as a button | `show-page-action` on an `action-button`, then `(set-widget! w '(renderType Link) '(ariaRole Link))` | V 0.9 (screen, 11.18) |
| a page with a parameter as menu item | CE1571 | open it from a list or a button | V 0.9 |
| `createdDate` or `changedDate` on a page while the entity does not store it | CE7710 | store it on the entity, or use an own DateTime attribute that a microflow sets | V 0.9 |
| a design property option from memory (`"Row"`) | CE6085 | read the options: `(design-properties 'DivContainer)` | V 0.9 |
| a list view over a many-to-many association, ordered in the microflow | no error: database order | a list view with `(microflow-source 'M.DS_Rows)` that returns the sorted list | 11.16, not re-checked |
| `'((PrivateValue))`, as the CW8442 advice prints it, to keep a configuration value on this machine only | refused | `(with v 'sharedOrPrivateValue '(PrivateValue))`: one list fewer | V 0.9 |

## Writer: security

| Wrong form | Error | Right form | Version |
|---|---|---|---|
| a new user role on the template app with only your module's role | CE0156 + CE2729 on `System.Language` (the template's language selector); on 11.16.0 also CE2729 on `Atlas_Core.GetAppInfo` (~80 hits) | every new user role gets `System.User` and `Atlas_Core.User`: `(add-module-roles! 'Clerk '(System.User Atlas_Core.User))`. `app check` reports CE2729 on 0.9 | V 0.9 (CE0156, CE2729); 11.16, not re-checked (GetAppInfo) |
| data sources on the home page or a layout snippet, access given to "the roles that use it" | CE2729 for EVERY user role, template leftovers included | each user role that reaches the page gets a module role with at least an empty-set rule on the entity (`[Role = 'X']`); a non-persistable entity a page reads needs its own `grant!` | 11.16, not re-checked |
| a page opened by `show-page` from another page's microflow | CE2729 for every role that can reach the OPENING page | allow each of those roles on the target page's data-source microflow; guard inside the flow | 11.16, not re-checked |
| `(allow! doc 'Other.Role)`: a role of another module (also a service `(roles …)`) | CE0148 "Allowed roles need to be updated" (`allow!` writes it, the check reports it) | add a module role in the element's own module, add it to the user role (`add-module-roles!`), allow that role | V 0.9 |
| a microflow retrieve trusted to apply entity access | no error: the count shows every row (11 of 11 where the user may see 4) | `(transform! 'M.DS (lambda (x) (with x 'applyEntityAccess #t)))` on the WHOLE call chain (DS, ACT, SUB), or CE0114; a non-persistable filter object then needs `allowCreate` in its rule | V 0.9 (form accepted); 11.16 (row count) |
| write on a member read off `(role-matrix 'M)` | no error: it says "write" for the whole entity | `(entity-access-view 'M.Entity)` names the attributes | V 0.9 |
| a role that may write its own request's `Status` (or its owner association) | no error: it can approve itself through the client, past the approval flow | that role gets no write on status, audit and owner members; only the flow changes them | 11.x field |
| `(set-demo-users! #f)` run once in a multi-app project | no error: the other apps keep demo users | run it in every app; read `enableDemoUsers` per app | 11.16, not re-checked |

## Writer: microflows and expressions

`check` and the build are clean for the runtime rows below; they fail only when the app runs.

| Wrong form | Error | Right form | Version |
|---|---|---|---|
| `(set M.Entity.Assoc "$X")` in a `change` step | CE7710 "attribute … no longer exists" | the association name alone: `(set M.Assoc "$X")` | V 0.9 |
| `change-step!` on a decision with its branch targets | MML2002 "a changed decision keeps its flows: leave out branch targets" | `(change-step! 'M.F n '(decision "expr"))`, or `transform!` the `ExclusiveSplit`'s `splitCondition` | V 0.9 |
| a flow's return type changed without its callers | CE0078, CE8429 in each caller; the apply is refused | list them with `(usages 'M.F)`, change the flow and every caller in one script | V 0.9 |
| a constant read in a nanoflow | CE0054 | read it in a microflow the nanoflow calls. `exposedToClient #t` sends the value to every browser: never for a key or password | V 0.9 |
| an enumeration value renamed, or removed and added again, while rows exist | CW8454, a warning only: stored rows keep the old key and match no value | `(rename! 'M.ENUM_Status.OnHold 'Held)` only before any data exists; it follows XPaths and expressions, not texts in Java or imports. Otherwise three steps: `(add-enumeration-values! 'M.ENUM_Status '(Held))`, deploy and migrate the rows in a microflow, then `remove-element!` the old value. To change only what people read, change the caption | V 0.9 (warning and both forms; the migration itself not run) |
| `[Attr = null]`, `[M.Assoc = empty]` in an XPath | CE6713, CE7840 | `[Attr = empty]`; `[not(M.Assoc/M.Entity)]` | V 0.9 |
| a path inside the token: `'[%CurrentUser/Name%]'` | CE7846; in an access rule **silent while app security is off** | keep `'[%CurrentUser%]'` bare and walk the path on the left: `[M.Line_Order/M.Order/M.Order_Account = '[%CurrentUser%]']`. In an expression or a retrieve: `$currentUser/Name`; in an access rule that is CE7833 | V 0.9 |
| a `Password` (HashedString) attribute in an expression | CE6707 | not readable in any expression: never compare or copy it | V 0.9 |
| `}}` in a `call-rest` body template | no error: the body ends in `}}` | only `{{` is an escape: write a single `}` | 11.16, not re-checked |
| `formatDecimal($x, 2)` | CE7812 | `formatDecimal($x, '0.00')` (a pattern string) | V 0.9 |
| `$E/Amount / 100` | CE7801 | `$E/Amount div 100` | V 0.9 |
| `($a - $b) div 60000` on DateTimes | CE7813 | `minutesBetween($a, $b)` (check clean, V 0.9): a Decimal and ALWAYS positive, so `round()` it and decide "overdue" by comparing the dates; `daysBetween` is a fraction too: `floor()` | V 0.9; 11.16 (sign) |
| `indexOf($s, 'x')`; `regexReplaceAll(…)` | CE7811 (unknown function) | `find($s, 'x')`; `replaceAll` | V 0.9 |
| `replaceAll($s, '*', '')`, or a capture group `'$1'` | the pattern is a regex: a lone `*` throws PatternSyntaxException at run time; `'$1'` came back literally once | escape the pattern, avoid capture groups: `substring($k, 0, find($k, '-', 2))` | 11.16, not re-checked |
| `substring($s, 0, 200)` on a shorter string | runtime exception (500) | `if length($s) > 200 then substring($s, 0, 200) else $s` | 11.16 (check clean V 0.9) |
| `'\n'` in a string literal | stays two characters (`find($s, '\n')` raised an expression error) | no newline in an expression: build paragraphs from separate texts | 11.16, not re-checked |
| a client-side `$currentObject/Text != empty` after a microflow set `''` | no error: true for `''` | set the attribute to `empty` to clear it | 11.16, not re-checked |
| XPath `[Ref = $Var]` with `$Var` empty | no error: matches every row where `Ref` is null | require a non-empty `$Var` before the retrieve | 11.16, not re-checked |

## Writer: workflows

| Wrong form | Error | Right form | Version |
|---|---|---|---|
| a call-microflow returning a Boolean whose outcomes do not match | CE6686 | `(update-outcomes! activity)`; `regenerate-outcomes!` (11.16) is not bound on 0.9, and `create-workflow!` derives the outcomes from the return type | V 0.9 (names, `describe`); 11.16 (CE6686) |
| `taskDescription` as a bare expression string | refused | `(Microflows$StringTemplate (text "{1}") (arguments (Microflows$TemplateArgument (expression "…"))))` | 11.16, not re-checked |
| `onCreatedEvent` set once by `transform!`, then the workflow rebuilt | no error: the event is gone | repeat the `transform!` on `(workflow-activity 'M.Flow "Task")` in the same script as every rebuild | 11.16, not re-checked |
| removing a workflow that microflows still reference (`complete-task`, `notify-workflow`, `call-workflow`) | refused | stub those microflows, remove, create, restore them in one script | 11.16, not re-checked |
| a workflow named `Wait` | the check passes, the Java compile fails | a name such as `RequestApproval` | V 0.9 |
| testing a rebuilt workflow on existing cases | no error: running instances turn Incompatible | test with a new case | 11.16, not re-checked |
| an `end` on a failure outcome that a retry should resume | no error: dead terminal, the retry cannot resume | park at a `wait-notification`, notify it from the retry microflow, `jump` back; `insert-activity!` then `remove-activity!` changes it in place | 11.16, not re-checked |

## Writer: packages and data

| Wrong form | Error | Right form | Version |
|---|---|---|---|
| `mendix legacy create-module-package <Module> <App.mpr>` (its help names TARGET-FILE first) | "The specified project file '…/<Module>' doesn't exist" | `mendix legacy create-module-package <App.mpr> <Module> -d <dir>`. The .mpk leaves out theme files (`theme/web/*`), the user-role mapping, runtime settings and constant values: carry those by hand; `legacy module-import <mpk> <mpr> --import-mode replace` keeps the role mapping | V 0.9 (argument order); 11.16 (what it leaves out) |
| a row inserted by `psql` with a made-up id (`990001`) | every retrieve of the entity fails "Entity id should be not zero" | the id carries the entity type in its high bits: copy a real id of that entity and add to it, or seed through a microflow (`run-microflow!`, `mendixcli-gotchas.md`) | 11.16, not re-checked |

## Runtime: custom request handlers

| Symptom | Cause | Fix | Version |
|---|---|---|---|
| `Core.addRequestHandler("rest/myapi/v1/", h)` logs "Added request handler", then every call answers an empty 404 | the runtime matches a handler on the **first path segment only**; the platform's own `rest/` wins | register one segment (`rest/`) and dispatch on the full request URI inside the handler | 11.16, not re-checked |
| a custom `p/` handler added from the after-startup flow never answers; `curl -i /p/<page>` still gives the platform's 301 to `/#/<page>` | the web client registers its own `p/` after the after-startup flow and replaces yours (the log shows both "Added request handler 'p/'" lines) | register again from a daemon thread about 10 s after startup; check which handler answers with `curl -i` | 11.16, not re-checked |
| an unknown path under a published REST service answers 404 and no audit or log microflow runs | the runtime answers it before any microflow | accept it as a platform limit, or put a proxy in front | 11.16, not re-checked |

## Runtime: sessions, trial licence, Basic auth

| Symptom | Cause | Fix | Version |
|---|---|---|---|
| after `Core.logout(s)` the session still shows in `Core.getActiveSessions()`, counts toward the 6-session cap, and joining it loops on redirects | `Core.logout` on a session with a request in flight leaves a zombie | remember ended session ids, never hand them out again, and call `Core.logout` a second time when you need room: that clears it | 11.16, not re-checked |
| each refused deep link (403 on a page the role may not open) costs one more trial seat; an authorisation-matrix walk fills all 6, then Basic-auth REST answers 401 "Maximum number of sessions exceeded" | `/p/<page>` → `/#/<page>`, `/xas/` 403, `login.html?messageCode=403`, a new sign-in starts and the old session is orphaned until it times out | after such a load send the user to an access-denied page in the same session (client side; page access unchanged); in a test harness delete orphan session rows between cells and run journeys one at a time | 11.16, not re-checked |
| the app stops by itself after about 3 h 20 min: "LicenseService: Maximum run time exceeded" | the trial licence caps run time | restart before the limit in long unattended runs; plan for in-flight work (workflow tasks were mid-run when it fired) | 11.16, not re-checked |
| signing in to one app on `localhost` signs another app out | all apps on one host share the `XASSESSIONID` cookie; the package maps `RUNTIME_PARAMS_COM_MENDIX_CORE_SESSIONIDCOOKIENAMEKEY` to a `…Key` setting the runtime does not read | `"com.mendix.core.SessionIdCookieName" = "XASSESSIONID_<APP>"` (no `Key`) in the unzipped package's `etc/variables.conf` worked on 11.16.0 (check `Set-Cookie` per port); 11.16.1 refused the `…Key` form and the other was not re-tried. Fallback that worked: one browser cookie jar per app in tests | 11.16, not re-checked |
| after three wrong-password calls every integration call answers 401 | Mendix blocks an account after 3 consecutive wrong passwords; a Basic check that calls `Core.login` counts each failure | clear `System.User.Blocked` by hand; in tests put one valid call after each wrong one (a success resets the counter). Lockout vs rate limit is a security decision: raise it, do not pick silently | 11.16, not re-checked |
| parallel calls by one Basic-auth user: some answer 403 "not allowed to access this resource" with the right credentials | concurrent `Core.login` + logout per call for one user race | the caller retries with backoff, or serialise calls per technical user | 11.16, not re-checked |

## Runtime: Java, files, modules

| Symptom | Cause | Fix | Version |
|---|---|---|---|
| MxBuild: "package com.fasterxml.jackson… does not exist" in a Java action | Jackson is on the runtime classpath, not the project's compile classpath | parse JSON with a small helper class, or ship your own JSON library in `userlib/` | 11.16, not re-checked |
| `git diff` of a `javasource/**` file shows a whole-file change | the CLI / MxBuild rewrites it with CRLF line endings | review with `git diff --ignore-space-at-eol` | 11.16, not re-checked |
| importing the OIDC SSO Marketplace module (5.0.0) leaves errors | it depends on CommunityCommons, Encryption, MxModelReflection and UserCommons | import those first (`import-module!` through `apply`), then `(update-widgets! 'Module)` per module clears CE0463 | V 0.9 (names bound); 11.16 (import) |
