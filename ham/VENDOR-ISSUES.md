# Vendor issues for Mendix (Mendix CLI, formerly HAM)

One line each: what, the evidence, the version. Found by the third field build (multi-agent, Linux x64) and its
scratch re-checks (r7). Evidence names are files of that build (`docs/progress/…`) or of the r7 scratch probe.
The toolkit's workaround for each is in the skill named; nothing here is fixed by the toolkit.

| # | What | Evidence | Version |
|---|---|---|---|
| V-1 | No form lists what a branch changed (documents changed, created, removed) against its parent; `view-branch` + `diagnostics-of` cannot show a write outside a helper's module. Ask: `(branch-changes 'b)`. Workaround `bin/branch-diff.py` | FINDINGS F3-12; r7 `(apropos "branch")`, `(apropos "diff")` | 11.16.1 |
| V-2 | `claim-document!` reads as an ownership guard ("claim the ones that matter", mendix-project SKILL.md) but guards a branch only against MAIN's edits, is listed by no view, and after a documents-only merge of the claimed unit the branch can only be discarded (`(conflicts h-catalog 1 (claimed-unit …))`) | F3-3, F3-13; evidence/phase3-merge.txt; par 14-e1r3-claim-resolve | 11.16.1 |
| V-3 | After a documents-only merge `(drop-branch! b)` refuses with MML5002 "has steps its parent doesn't" even when the branch's content equals main | F3-11; evidence/phase3-merge.txt | 11.16.1 |
| V-4 | `exists?` on a qualified name an entity shares with a module role answers `#t` before the entity exists and `#f` after; several-agents.md recommends `(if (not (exists? 'M.E)) (add-entity! …))` | F3u-1; r7 probe-branches2 | 11.16.1 |
| V-5 | `property` on a qualified-name symbol returns `#f` silently for a set property (`applyEntityAccess`, `allowedModuleRoles`); a reference returns `#t`. Ask: resolve the symbol or refuse it | F3u-2; r7 `(#f #t #t)` | 11.16.1 |
| V-6 | `microflow-action` maps only object sources: a microflow with a primitive (Decimal) parameter cannot be called from a button without hand-built `Pages$LocalVariable` / `Pages$MicroflowParameterMapping` data; `page-view` then omits the mapping | F3u-3, F3c-6; scripts/Customers-03-pages.scm | 11.16.1 |
| V-7 | `rename!` of the administrator user role does not follow the string `adminUserRoleName`: CW8561 | F3-4; r7 reproduced | 11.16.1 |
| V-8 | `System.owner` set in a create-object step passes `mendix check` (and `-b`) but MxBuild refuses it, CE1050: the check should raise it | F4-2; r7 `check` PASS, `build` FAIL | 11.16.1 |
| V-9 | A decision comparing an attribute that can be empty (`$Total <= $Customer/CreditLimit`, no default) passes `mendix check`, `-b`, `(best-practice-check 'M)` and MxBuild, and fails at run time | F4-3; r7 `check -b`, `best-practice-check` answered `()` | 11.16.1 |
| V-10 | `(start-app!)` on an unchanged model does not restart, so a change to `app/.mendix-cache/cli/constants.json` alone is not read; mendix-app-run SKILL.md says "save and call `(start-app!)` again" | F4-5 | 11.16.1 |
| V-11 | A data view's name is not in scope in a widget's visibility expression (CE7823 "Unknown variable 'orderDataView'"), though mendix-pages SKILL.md says to "use the name" | F3-17 | 11.16.1 |
| V-12 | `(unsaved 0)` in `(projects)` on a branch ignores the branch's own steps | F3u-6; r7 probe-branches2 | 11.16.1 |
| V-13 | Definitions persist per client name and agent name across sessions; mendix SKILL.md says "Definitions last for the connection" | F3c-1, F3u-5; r7 probe-defs1-3 | 11.16.1 |
| V-14 | `save-app-data!` refuses a taken name and has no delete, so a corrected snapshot needs a new name | F4-10 | 11.16.1 |
| V-15 | `DeleteMeIfNoReferences` needs `childErrorMessage` (else CE8541) and mendix-domain-model shows no form; `hasOwner` has no form beside the owner XPath example | F3-18, F3u-4 | 11.16.1 |
| V-16 | `(app-trace N)` is a sliding window with no "since" marker, so a before/after count over a full window is not evidence | F4-11 | 11.16.1 |
