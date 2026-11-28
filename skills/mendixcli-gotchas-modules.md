---
name: mendixcli-gotchas-modules
description: On-demand part of mendixcli-gotchas.md - Marketplace module import, Java actions and their MxBuild skeleton, JSON/REST model forms, and the field results that conflict with HAM's skills. Open when importing an .mpk, writing a Java action, building a JSON structure, mapping or REST service, or when a HAM skill and a field result disagree.
---

# Mendix CLI gotchas: Marketplace modules, Java actions, HAM conflicts

Moved verbatim from `mendixcli-gotchas.md` (2026-11-27). Status tags (V 11.16.1, rc.10, UNVERIFIED, B-n) are
defined at the top of that file.

## Marketplace import (moved from "Writing the model")
- **Marketplace import**: Mendix CLI cannot search or download a module: the person downloads the `.mpk` (HAM
  mendix-integrations marketplace-modules.md:3); import with
  `mendix module-import <file.mpk> <App.mpr>` (mpk first; own exit codes 111, 112, 114, 117, 119, 121, 125, 126, 129, 208,
  303, 308, 313, 314) or HAM's `(import-module! "path/M.mpk")` in its own apply (HAM mendix-integrations
  marketplace-modules.md:3-10). Dependencies first (UserCommons alone leaves 18 errors: it needs CommunityCommons). Then
  `(update-widgets! 'Module)` and `(update-design-properties! 'Module)` (clears CE6087), `(save!)`. 11.16.1 `check`
  reports CE0463/CE6087 (11.16.0 did not); keep `bin/mendix-gate.sh build`. (V 11.16.1 model; build UNVERIFIED)

Moving one of your own modules to another app (`create-module-package`, import order, roles, 3-way update): `mendixcli-existing-app.md`.

## Java actions and integrations (moved from "Building")
- **MxBuild regenerates the Java action skeleton** (keeps imports and USER/EXTRA CODE): an `(Object E)` or `(List E)`
  parameter becomes a proxy field, so user code calls `Param.getMendixObject()`; a hand-written `IMendixObject` field
  breaks the compile. (V 11.16, row 38)
- **A Java action that writes for a microflow uses the caller's transaction**: `Core.createSystemContext()` cannot see
  what the caller committed (FK violation "foreign key no parent"); use `getContext().createSudoClone()`. (V 11.16, row 48)
- **JSON structure, mappings, consumed and published REST are model forms on 11.16.1** ("FIXED on 11.16.1", found in arm H; ran clean
  in `run-lisp`; runtime UNVERIFIED): build them per `(skill 'mendix-integrations)`. The 11.16.0 workaround, a Java
  action pair in `javasource/<module>/actions/` declared with `create-java-action!`, is the fallback only. (V 11.16.1 model)
## Conflicts with HAM's skills: re-test

Our field result and HAM's text disagree and nothing on 11.16.1 settled it. Test once, keep the winner, delete the other.

- **Widget-only .mpk:** HAM marketplace-modules.md:11 `(import-module! "path/Widget.mpk")` puts it in `widgets/`. Ours:
  `mendix module-import` refused one, exit 117; we copied it to `widgets/` (V 11.16.1 model). Conflict: re-test.
- **Secret constant default:** HAM mendix-resources constants.md:21-22 wants an empty default and reports a default on a
  credential-like name (CW8440). Ours (`learned-constants-and-secrets.md`): a `__SET_ME__` sentinel plus a guard.
  Conflict: re-test whether the sentinel trips CW8440.
- **List-valued property:** HAM reading-and-selectors.md:54 "`property` gives … the whole list for a list property such
  as `moduleRoles`". Ours (rc.10): `(property p 'allowedRoles)` gave one symbol for one item and `#f` for none, so we read
  `(assq 'allowedRoles (cdr (element p 1)))`. Conflict: re-test.
- **Sort direction case:** HAM's `add-index!` example writes lowercase `descending`; `database-source` refuses
  `'(sort M.E.Attr descending)` with MML2002 and takes `Descending` (V 11.16.1, build4 row 11, 2026-11-28). Index case:
  re-test.

## A button that calls a microflow with a primitive parameter (V 11.16.1, third field build F3u-3)

HAM `mendix-pages` says "map action parameters by name", but `microflow-action` maps only object sources
(current-object, page-parameter, snippet-parameter, list-row): a Decimal `NewLimit` has no form. Worked: a page
variable built as `Pages$LocalVariable` data, the text box bound to it (`(with … 'attributeRef '())` and
`(with … 'maxLengthCode 0)`, else CE6553 "Text length cannot be the attribute length when configured with a
variable"), and a `Pages$MicroflowParameterMapping` whose `variable` is a `Pages$PageVariable (localVariable …)`.
The full working script: that build's `scripts/Customers-03-pages.scm`, lines 13-41. `page-view` prints such a
button as bare `(microflow-action M.F)`: the mapping exists, the view leaves it out (F3c-6).

## Two forms HAM's domain and security skills name but do not show (V 11.16.1, third field build)

- **Owner on an entity** (for `[System.owner = '[%CurrentUser%]']`): `(transform! (locate 'M.E (selector Entity (part
  generalization))) (lambda (root) (with root 'hasOwner #t)))`, the shape of HAM's persistable example (F3u-4).
- **`DeleteMeIfNoReferences` with its message** (without one CE8541 "…the runtime fails when it loads the model"):
  `(transform! (property (ref (element 'Orders.Order_Customer)) 'deleteBehavior) (lambda (root) (with root
  'childErrorMessage (page-text "…"))))` (F3-18).
