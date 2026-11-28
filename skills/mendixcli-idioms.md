---
name: mendixcli-idioms
description: Correct forms for the Mendix CLI (11.16) Lisp calls build agents guess wrong most often, plus where HAM's own skills teach the rest. Inlined in every mendixcli-pack context pack; read before your first mcp__mendix__read / mcp__mendix__apply.
---

# Mendix CLI idioms (11.16)

**HAM's own skills are the manual for Lisp forms.** Load the one that teaches the form before you write it, in a `read`
(`mendix show-skill <name>` prints one in a shell). This page keeps only what those skills do not say: traps met in a
run, each tagged with where it was seen (**V 11.16.1** = ran on 11.16.1: *build1* is the 2026-11-26 field build, its
`scripts/<row>.scm` cited; *probe* is the 2026-11-26 CLI probe, its output file cited). A form that fails: `(describe
'name)` in one `read`, record it in the project's docs/progress/FINDINGS.md, one line in CHANGELOG-HAM.md.

| You need | Load |
|---|---|
| step kinds: `find`, `filter`, `aggregate`, `complete-task`, `call-workflow`, `javascript-action`, `log`, `show-message`, `(refresh)` | `(skill 'mendix-microflows "references/step-kinds.md")` |
| decisions, merges, end events, loops, variable scope | `(skill 'mendix-microflows "references/decisions-and-loops.md")` |
| symbols vs strings, quoting, text, no ports, no import | `(skill 'mendix "references/lisp-cheatsheet.md")` |
| references, `documents`, `unit`, `find-name`, selectors, `named`, `parent` | `(skill 'mendix "references/reading-and-selectors.md")` |
| `transform!`, `with`, Part lists, create, rename, remove | `(skill 'mendix "references/writing.md")` |
| many writes in one revision | `(skill 'mendix "references/batching.md")` |
| entities, attribute kinds (`Long`, `unlimited`), reserved names, indexes | `(skill 'mendix-domain-model "references/attributes-and-validation.md")` |
| security level (`(set-security-level! 'production)`), roles, `grant!`, demo users | `(skill 'mendix-security)` |
| pages, sources and sort, `list-row`, visibility `(visible "…")`, `create-snippet!` | `(skill 'mendix-pages)`, its `references/constructors.md`, `references/widgets.md` |
| home pages, menu, folders, settings, configuration values | `(skill 'mendix-app "references/navigation.md")`, `"references/settings-and-configurations.md"`, `"references/folders.md"` |
| constants, scheduled events, Java actions | `(skill 'mendix-resources)` |
| workflow user tasks, who may complete one | `(skill 'mendix-workflows "references/user-tasks.md")` |
| branches, merge, undo, several agents | `(skill 'mendix-project)`, its `references/several-agents.md` |
| start, log, debug, `run-microflow!` | `(skill 'mendix-app-run)`, its `references/debugging.md` |
| REST, JSON structures, mappings, Marketplace packages | `(skill 'mendix-integrations)` |

**Corrected 2026-11-26** (older rows here said the opposite; do not bring them back): list Find, complete-task,
start-workflow and JavaScript-action calls all HAVE step kinds (step-kinds.md:11,14,18,19); the log step is
`(log Info "'node'" "text {1}" "arg")`, node as an expression, then the template (step-kinds.md:22; ran in probe
11-unit-test); `Long` exists (mendix-domain-model SKILL.md:40); conditional visibility is `(visible "expr")` in
`set-widget!`, not `dynamicClasses` (mendix-pages widgets.md:61-70); definitions DO last across calls in one session
(`mendixcli-lisp-rules.md` rule 6).

| You want | Write | Not |
|---|---|---|
| a file script for `mendix run-lisp` | line 1 `(import (scheme base) (mendix))` (V 11.16.1, every build1 script); MCP: `bin/row.sh body` | no import (MML1005) |
| the shell run | `mendix run-lisp App.mpr -e '<forms>'`, the project FIRST (V 11.16.1, probe 03-run-lisp-exit) | `--project`/`-p` (11.16.0 syntax, gone) |
| the `project` argument of an MCP call | the name `(projects)` prints, the .mpr base name (V 11.16.1, probe 07-save-mid-apply) | `"App.mpr"` |
| a jump in a microflow notation | inside the step: `(10 change-list L add "$X" (goto 12))` (V 11.16, arm H) | `(10 change-list …) (goto 12)` as its own item: a stray flow (CE8425/CE8426/CE0108) |
| two branches into one step | a `(n merge)` they both point at, then the step (V 11.16.1, build1 06-mf-decide.scm; decisions-and-loops.md:24-26) | both into a `show-message`: CE8426 (build1 F-10) |
| a count of a list | the step `(2 aggregate N Count All)` (V 11.16.1, build1 07-mf-seed.scm) | `count($All)` in an expression: CE7811 "Unknown function 'count'" (F-9) |
| a combo box for an association | `(add-combo-box! dv 'deptComboBox 'Mod.E_Dept 'Mod.Dept.Name '(label "Department"))`, caption attribute qualified (V 11.16.1, build1 09-page-edit.scm) | a bare `'Name`: CE7710 "The selected attribute 'Name' no longer exists" (F-8) |
| `create-list-page!` on an entity with an attribute `Title` | then rename the heading: `(set-widget! (car (select (ref 'Mod.E_Overview) (selector Page (descendant Pages$DynamicText) (where (= name 'titleText))))) '(name "headingText"))` (V 11.16.1, build1 10-page-requester.scm) | leaving it: CE0495 "Duplicate name 'titleText'" (F-7) |
| every list view | an explicit sort and `pageSize`: `(set-widget! (widget 'Mod.P "xListView") (list 'dataSource (database-source 'Mod.E "" '(sort Mod.E.createdDate Descending))) '(pageSize 50))` (V 11.16.1, build1 10a-requester-list.scm) | the defaults: 10 rows, unsorted, the 11th row invisible (F-11) |
| a sort or index on the system `createdDate` | switch it on (`hasCreatedDate` on the generalization part), sort on `Mod.E.createdDate`; index it by appending `(DomainModels$Index (attributes (DomainModels$IndexedAttribute (type CreatedDate) (ascending #f))))` to the entity's `indexes` Part with `transform!`/`with`/`append` (V 11.16.1, build1 10a, 10c) | `System.createdDate` in a sort (CE7710); `(add-index! 'Mod.E '(Mod.E.createdDate descending))`: MML5002 "attribute takes a DomainModels$Attribute, not a DomainModels$NoGeneralization" (F-24) |
| one writer at a time on a shared object (app rule 1) | an Integer `LockVersion` (default "0"); in the microflow: retrieve `(first)` by id, `(change Locked (set Mod.E.LockVersion "$Locked/LockVersion + 1") (commit))`, retrieve fresh again, decide on its status, then change (V 11.16.1, build1 06-mf-decide.scm: race 3 of 3, mutant control red; F-25) | a JVM lock in Java; trusting the page's object |
| a role home page, the template menu replaced | `(set-home-page! 'Responsive 'M.Page 'Role)`; `(for-each remove-element! (select 'Responsive (selector Navigation$NavigationProfile (part menuItemCollection) (part items))))`, then `add-menu-item!` (V 11.16.1, build1 12-navigation.scm) | `set-menu-item-target!` on the template item: refused MML2002, its caption `#f` (rc.10). HAM navigation.md:48 gives `(set-menu-item-target! 'Responsive "Home" 'M.Page)`: **conflict, re-test** |
| a text showing an attribute over an association | a `Pages$ClientTemplate` whose `AttributeRef` has entity-reference steps, on a `duplicate-widget!` copy: the form is in `ui-preflight-pages.md` Step 4, "Text over an association" (V 11.16.1, build2 11-polish.scm) | `page-caption` with a path: CE7710; `(caption …)` on a dynamic text or `add-widget!` into one: MML5002 (build2 F2-9) |
| the after-startup microflow | a flow `(returns Boolean)`, then `(set-setting! 'afterStartupMicroflow 'M.ASU_X)` (mendix-app SKILL.md:45; V 11.16.1 `check`, scratch r4s; build2's `transform!` of `Settings$RuntimeSettings` ran at start) | a second flow there: `set-setting!` refuses it |
| the folder a document sits in | `(parent 'M.Doc)` (reading-and-selectors.md:57) | `(container 'M.Doc)`: the page-widget constructor, returns junk without an error (rc.10) |
| a page's URL | `(transform! 'M.Page (lambda (p) (with p 'url "task-inbox")))` (rc.10) | `set-url!` |
| a different action on a button | `(transform! (widget 'M.Page "saveButton") (lambda (root) (with root 'action (microflow-action 'M.ACT_X '(Obj (page-parameter "Obj"))))))` (V 11.16.1, build4 06.scm, 2026-11-28: Save action to microflow, journeys PASS) | the 11.16 arm H MML5002 "keeps the type": not reproduced |
| abort a workflow from a microflow | `(action (Microflows$WorkflowOperationAction (operation (Microflows$AbortOperation (workflowVariable "Workflow") (reason (Microflows$StringTemplate (text "…")))))))` (arm H on 11.16.0, OI-3) | `change-workflow-state` |
| a workflow call-microflow parameter | `(call-microflow "X" (microflow M.WF_X) (parameterMappings (Workflows$MicroflowCallParameterMapping (parameter M.WF_X.Param) (expression "$WorkflowContext"))))` (arm H on 11.16.0) | leaving it out (CE6685) |
| a `start-app!` result | read it as a list, `(car r)` is `'app`; or ask `(app-status)` (rc.10) | `(assq 'url (cdr r))`: the rest is not all pairs |
| first n items | `(take list n)` (rc.10) | `list-head` |

A failed `apply` applies nothing, like a `read`: build the whole script, run it once, read every error, fix them all, run
again; one probe per guess costs a model turn each. The order of work: `skills/mendixcli-lisp-rules.md`.
