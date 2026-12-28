# Mendix CLI on an existing app — open, version, merge, move a module

**Applies to:** Mendix CLI 0.0.7-beta (Mendix 11.17.0; engines 11.12, 11.16, 11.17), any project that opens an `.mpr`
it did not just create: an existing app, two copies of one being merged, a module moved between apps.
**Purpose:** the recipes that worked, and the points where to STOP, when the app already exists. Evidence: probes on
copies of two small 11.16.1 apps (Requisitions, 9 modules; Shop) and a blank `mendix create-project` app, Linux x64:
first on CLI 11.16.1 (2026-11-28), re-run on 0.0.7-beta (2026-12-11). Only 0.0.7-beta results are stated. macOS and
Windows are unrun. Commands are written in 0.0.11-beta form (`legacy merge`, `app check`); the probes ran them as 0.0.7-beta's
`merge`, `check`; `bin/mendix-merge.sh` was run on 0.0.7, 0.0.11 and 0.9.0-beta; the 0.0.11 merge-marker result is in `tests/wave2/fixtures/merge-marker/cli-0.0.11/`.

**This file is the CLI mechanics.** Scoping, building and proving a change: `existing-app-change.md`. Auditing or testing without
a change: `existing-app-assurance.md`. Not proven: resolving a merge conflict in the CLI (it has no forms for it), an upgrade
from a really older project (the older versions were faked in the metadata), macOS and Windows.

## STOP rows

| Seen | Do |
|---|---|
| `bin/mendix-merge.sh` exits 1 (`LOST` lines), `mendix legacy merge` exits 2 ("Conflicts found during merging"; 0.0.7: "1 conflict left in <MINE>, which keeps mine's side"), or a `modeler-merge-marker` file next to the `.mpr` | STOP. MINE kept its own value, or its whole document: a role mapping of THEIRS can be gone with no line that says so. `mendix app check` still says 0 errors, a CLI `(save!)` keeps the marker; `bin/mendix-gate.sh` check and build FAIL while it is there. `bin/mendix-merge.sh verify` first (below). A `BOTH` item is the owner's choice; the way back is the copy the script printed |
| `(storage)` says `read-only "Save once to convert this project to 11.12.0 (MPR v2)."` (or 11.17.0), `mendix app check` prints `Read-only: Save once …`, a write fails MML5012 `(reason needs-upgrade)` | STOP before any write. The upgrade save is one-way: an owner decision, recorded in PROJECT.md. Show them `(save-plan)` first (it names the units rewritten, the values not carried and the backup folder) |
| `mendix app check` exits 1 "was written by Mendix 11.20.0; Mendix CLI reads projects up to 11.17.0. Pass --force-newer …" (`script run` exit 6) | STOP. A newer project is refused. `--force-newer` opens it read-only and its findings are not trustworthy (the faked 11.20.0 copy showed 11 CE7701 the same app at 11.16.1 does not). Get a CLI that matches |
| A module import exits 0 and `mendix app check` then shows CE7710 / CE8812 / CE0136 | Wrong order: dependencies were missing. Restore the target from git or its copy, then import the dependencies first |
| `module-import --import-mode update` exits 57 "The merge left N conflicts unresolved, and the project is as it was" | Nothing was written. `--conflict take_mine` / `take_theirs` settles and saves, but check it: both sides adding an attribute to one entity, take_mine kept both attributes and left CE0066 "Entity access is out of date" |

## Open an existing app cold
0. An app built with this toolkit may have `docs/trace.md` (requirement → screens, microflows, tests, commit, status):
   read it first to find where the thing you change lives and which tests cover it. Check a name in the model before relying on it.
   `docs/handover.md`, when it is there, has the constants, the accounts and the known gaps.
1. The CLI opens a project in the engine of its own version when it holds one: an 11.16.1 app is read and written as
   11.16 (`check` note "read as 11.16.0"), no upgrade. With no matching engine it takes the next newer one it holds,
   read-only until an upgrade save (a 10.24.0 app opens in 11.12): the STOP row above. On 0.0.11 `MENDIX_ENGINE` or
   `--engine` (0.0.7: `MENDIX_METAMODEL`, `--metamodel`) forces an engine (11.17 on an 11.16.1 app: read-only, a save upgrades it).
   0.9.0-beta has neither (`--engine` is exit 2, `MENDIX_ENGINE` is ignored): upgrade on purpose with
   `bin/mendix-gate.sh upgrade <version>` (`app convert --target-version`, then the stale CLI cache removed).
2. Start the MCP server **with the project**: `mendix mcp serve <App.mpr> --http …` (`bin/mendix-serve.sh` does).
   A server started without one and `(load-project "<path>/App.mpr" 'App)` (0.0.11: `open-app!`) in `apply` opened the
   11.16.1 app in the 11.17 engine, read-only (MML5012 on the first write). It in `read` is MML1012.
3. Read the app with `(modules)`, `(names (documents 'Page 'Module))`, `entity-view`, `page-view`. `name` and
   `entities` are unbound; an unbound name fails the whole script (MML1011) before any write.
4. Java follows the app (`bin/mendix-java.sh`): `app build` on a Java 25 app with only Java 21 found exits
   9 "The project needs Java 25, and no JDK of Java 25 was found"; an app opened in the 11.12 engine is Java 21, and
   `check` under JDK 25 reports CE6208.
5. A change, `(save!)`, `mendix app check`, `mendix app build` then work as on a new app (11.16.1 app: 0
   errors, BUILD SUCCEEDED with the 11.16.1 toolchain).

## Version
- `mendix legacy show-version <App.mpr>` reads the version (`_MetaData._ProductVersion` in the `.mpr`). No documented CLI
  command sets it.
- Ask `(storage)` and `(save-plan)` before the first write on any app you did not create.

## Diff and merge two copies
- `mendix legacy diff <base.mpr> <mine.mpr> <out.json>` exit 0: the JSON starts with a UTF-8 BOM (Python:
  `encoding="utf-8-sig"`); changes are under `unitDifferences`. To review a git branch, `bin/review-branch.sh` puts it in words (`change-review.md`).
- Close every MCP server on MINE first: an open one makes `mendix legacy merge` exit 129 "already open in another process".
- **Every merge goes through `bin/mendix-merge.sh <base.mpr> <mine.mpr> <theirs.mpr>`**, never `mendix legacy merge` by hand: it
  keeps a copy of MINE, merges, and compares the result with all three. Exit 0: nothing lost, run the gate. Exit 1: the
  STOP row, with each lost item. Exit 2: it could not merge or compare; that is not a pass. `MINE CHANGED` with it: the merge
  broke off while writing; put the kept copy back.
  Failure it names: both sides map a new module role to `User`; the merge keeps MINE's app security, `app check` says 0
  errors, and THEIRS' people cannot open their module (`LOST … user role 'User': moduleRoles ModB.Clerk added, not in the result`).
- **After a merge by hand, a green gate proves nothing.** The CLI's `modeler-merge-marker` is in the app's `.gitignore`: a commit, a
  fresh clone or a delete drops it, and `bin/mendix-gate.sh` then PASSes with THEIRS' changes gone. `bin/mendix-merge.sh` leaves
  `mendix-merge-pending` beside the `.mpr` instead, which git does show and which holds the `verify` line; check, build and test
  FAIL until `verify` exits 0 and clears it.
- After a STOP, re-apply the LOST items (`mendix script run <mpr> -e` with the `FIX` forms, the MCP server or Studio Pro; not
  `bin/row.sh apply`, whose gate fails here and undoes the row), then run the `verify` line it printed until it exits 0. Only then
  delete `modeler-merge-marker`, run the gate and commit. `--accept <key>` is for an item the owner gave up, or a `CONFLICT` line (the CLI
  reported a conflict the comparison cannot place) somebody looked at. Going back
  instead: put the printed copy of MINE and its `mprcontents/` back, and delete both files.
- A merge someone else made, or one whose marker is gone: `bin/mendix-merge.sh verify <base> <mine-before> <theirs> <merged>`, the first
  three from git, before further edits.
- What merges clean (0.9.0-beta, blank apps): different modules, a menu item each, an entity or attribute each, a new
  user role each, a reorder on one side. What does not: both sides changing one property, reordering one list (enumeration
  values), adding to one enumeration, or the module roles of one user role. One side
  deletes a document the other changed: exit 129, nothing written.
- Not compared: the place of an added item, and the order of lists of names. "Nothing lost" does not cover those.
- Files beside the model (`javasource/`, `themesource/`, `widgets/`) are not merged: that is git's part.

## Move a module from one app to another
Taking a part out of an app for good is more than this: `decompose-app.md`. The imported module is read-only (MML5008); it says how to make it yours.
1. Export: `mendix legacy create-module-package <source.mpr> <Module> -d <dir>`. The first argument is the **source project**,
   whatever the help calls it (an `.mpk` path there is exit 1 "The project file … doesn't exist"). Read the warnings it
   prints: they list every use of another module. That list is the set to import first (skip modules the target
   already has); import each one's own dependencies before it.
2. Import the dependencies first, then the module: `mendix legacy module-import <dir>/<Module>.mpk <target.mpr>`, one per
   module, `mendix app check` after each. In the probe: Customers, Catalog, then Orders, 0 errors; Orders alone 82 errors.
3. Map the roles: imported module roles are attached to no user role (CW0029 in `mendix app check -w`). Attach them with
   `(set-module-roles! (car (find-name "<UserRole>" 'UserRole)) '(<all its module roles>))`, then `(save!)`.
4. Not carried: navigation, user roles, demo data and after-startup flows of the source app. A package carries one
   module: any module the source uses that the target lacks must be moved separately. Importing a module name that
   exists is exit 47 (hint: `--import-mode replace` or `--module-name`).
5. An update of a moved module, keeping local changes: `mendix legacy module-import <new.mpk> <target.mpr> --import-mode update
   --original-mpk <old.mpk> --conflict fail` runs a 3-way merge. Keep the old `.mpk` for it. Conflicts: the STOP row.
