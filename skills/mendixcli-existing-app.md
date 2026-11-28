# Mendix CLI on an existing app — open, version, merge, move a module

**Applies to:** Mendix CLI 11.16.1 (any project that opens an `.mpr` it did not just create: an existing app, two
copies of one being merged, a module moved between apps).
**Purpose:** the recipes that worked, and the points where to STOP, when the app already exists. Evidence: one probe
on Mendix CLI 11.16.1, Linux x64, 2026-11-28, on copies of two small apps (Requisitions, 9 modules; Shop). macOS and
Windows are unrun.

**What this does not make available.** The runbook's *Change an existing app* mode (`conversion-runbook.md` Entry
Modes) is still not available on this route: its gate and status branches are dead. What is proven is the CLI
mechanics below. Not proven: resolving a merge conflict in the CLI (there are no forms for it), any run on macOS or
Windows, and an upgrade from a really older project (the older version was faked in the metadata).

## STOP rows

| Seen | Do |
|---|---|
| `mendix merge` exits 2, or a `modeler-merge-marker` file appears next to the `.mpr` | STOP. The conflict needs Studio Pro (the CLI says "Please resolve them by opening the project in Studio Pro"). MINE kept its own value silently and `mendix check` still says 0 errors, so neither tells you the merge is incomplete. Hand it to the owner |
| MCP `(storage)` says `read-only "Save once to convert this project to 11.16.0 (MPR v2)."` | STOP before any write. The upgrade save is one-way (no downgrade path): an owner decision, recorded in PROJECT.md. Show them `(save-plan)` first |
| `mendix check` exits 1 "was written by Mendix 11.20.0; Mendix CLI reads projects up to 11.16.0" | STOP. A newer project is refused; the message says `--force-newer` opens it read-only (not run). Get a CLI that matches |
| A module import exits 0 and `mendix check` then shows CE8812 / CE7710 | Wrong order: dependencies were missing. Restore the target from git or its copy, then import the dependencies first |

## Open an existing app cold
1. Java 25 on PATH for packaging and runtime: with Java 21, `create-portable-package` exits 200 "System Java 25 is
   required". Set `JAVA_HOME` to a Java 25 and put `$JAVA_HOME/bin` first on `PATH`.
2. `(load-project "<path>/App.mpr" 'App)` in **`apply`**; in `read` it is MML1012.
3. Read the app with `(modules)`, `(names (documents 'Page 'Module))`, `entity-view`, `page-view`. `name` and
   `entities` are unbound; an unbound name fails the whole script (MML1011) before any write.
4. A change, `(save!)`, `mendix check`, `mendix create-portable-package` work as on a new app (0 errors, BUILD
   SUCCEEDED in the probe).
5. A new MCP server on a project another process just released can answer MML5009 "No project is loaded": wait for
   the old process to exit, then load again.

## Version
- The version is in the `.mpr` (`_MetaData._ProductVersion`); `mendix show-version <App.mpr>` reads it. No documented CLI
  command sets it.
- `mendix check` does **not** warn about a pending upgrade (older project: 0 errors, no notice). Ask `(storage)` and
  `(save-plan)` through MCP before the first write; any write before the upgrade save is MML5007.
- The CLI writes 11.16.1 and its messages say "reads projects up to 11.16.0". Read the number from `show-version`.

## Diff and merge two copies
- `mendix diff <base.mpr> <mine.mpr> <out.json>`: the JSON starts with a UTF-8 BOM (Python: `encoding="utf-8-sig"`);
  changes are under `unitDifferences`.
- Close every MCP server on MINE first: an open one makes `mendix merge` exit 129 "already open in another process".
- `mendix merge -v <base> <mine> <theirs>` with non-overlapping changes: exit 0 "Merge successful.", both sides kept,
  `check` 0 errors. Then run the gate as usual.
- Same element changed on both sides: exit 2 and the STOP row above.

## Move a module from one app to another
1. Export: `mendix create-module-package <source.mpr> <Module> -d <dir>`. The first argument is the **source
   project**, whatever the help calls it (an `.mpk` path there is exit 1 "doesn't exist"). Read the WARNING it prints:
   it lists every use of another module. That list is the set to import first (skip modules the target already has);
   import each one's own dependencies before it.
2. Import the dependencies first, then the module: `mendix module-import <dir>/<Module>.mpk <target.mpr>`, one per
   module, `mendix check` after each. In the probe: Customers, Catalog, then Orders, 0 errors; Orders alone 82 errors.
3. Map the roles: imported module roles are attached to no user role (CW0029 in `mendix check -w`). Attach them with
   `(set-module-roles! <user role> '(<all its module roles>))`, then `(save!)`.
4. Not carried: navigation (add the imported pages to the menu), user roles, demo data and after-startup flows of the
   source app. A package carries one module only: any module the source uses that the target lacks (Marketplace included,
   untested) must be moved separately. Importing a module name that exists is exit 47.
5. An update of a moved module, keeping local changes: `mendix module-import <new.mpk> <target.mpr> --import-mode
   update --original-mpk <old.mpk> --conflict fail` runs a 3-way merge ("Merge completed without conflicts", both
   sides kept). Keep the old `.mpk` for that.
