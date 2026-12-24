# C: checks, runtime, merge and recovery on Mendix CLI 0.9.0-beta

Run on 2026-12-24, Linux x64, 4 CPUs, JDK 25.0.5.1, MxBuild 11.18.0, on blank Mendix 11.18.0 apps made for this probe.

**Version.** `mendix --version`: `Mendix CLI 0.9.0-beta (2026-12-16, 6d45dc98dcaf)`. It is still the newest release: the `beta`
channel file names it, and there is no readable `stable` channel (HTTP 403). So nothing had to be re-run on an older version.

**How to read this.** `S` is a Scheme form sent to `mendix script run <app> -e` or to the MCP server's `apply`. "Yes / Partial /
No" answers "can the CLI do it?". The apps were throwaway; the forms below are enough to repeat each probe.

## Summary

| # | Gap | CLI can do it | Gap on 0.9.0-beta |
|---|---|---|---|
| 1 | `app check` misses XPath, association paths, Java | Partial | mostly fixed for XPath; still true for `System.owner`, CE1050, Java |
| 2 | Merge with a conflict passes check (V-16) | No | still true |
| 3 | `module-import` with missing dependencies exits 0 (V-18) | No | still true |
| 4 | Data snapshot delete (V-13), data reset | Yes on HSQLDB | fixed; new trap on PostgreSQL |
| 5 | `app run` on PostgreSQL | Yes | fixed |
| 6 | Several writers | Partial | one process per `.mpr`; several clients and branches on one server work |
| 7 | Undo and dry run | Yes | `undo!`/`redo!` work; no history list |
| 8 | Tests | Partial | testflows yes; Unit Testing module and e2e no |
| 9 | Error messages | Yes | cause 10/10, location 9/10 |
| 10 | Reload after a change | Yes | 3 s reload, 16-17 s restart |
| 11 | V-1 to V-18 | - | 4 fixed, 4 changed, 10 still present |
| 12 | Studio Pro opens the result | Not tested | no Studio Pro on Linux |

## 1. `app check` against MxBuild

One planted fault per app. `mendix app check <app> --gnu --fail-on error`, then `mendix app build <app> -o x.zip`.

| Planted fault | `app check` | MxBuild (`app build`) |
|---|---|---|
| retrieve `[Nummer = 1]`, no such attribute | exit 1, CE6713 "Could not find attribute 'Nummer' in entity 'M.Order'" | exit 9, CE0161 |
| retrieve over `M.Order_Klant`, no such association | exit 1, CE6709 "Unknown association" | exit 9, CE1613 |
| unquoted `[%CurrentDateTime%]` | exit 1, CE7802, with the fix in the text | exit 9, CE0161 |
| access rule `[Naam = 'a']`, security Production | exit 1, CE6713 | exit 9, CE0161 |
| the same access rule, security Off | exit 0, 0 errors | exit 0, builds |
| `[System.owner = '[%CurrentUser%]']`, entity without `hasOwner`, in a retrieve | **exit 0, 0 errors** | exit 9, CE0161 |
| the same in an access rule, security Production | **exit 0, 0 errors** | exit 9, CE0161 |
| create object that sets `System.owner`, with `hasOwner` on (V-7) | **exit 0, 0 errors** | exit 9, CE1050 |
| Java syntax error in an action (`int x = ;`) | **exit 0, 0 errors** | exit 9, `Bad.java:32: error: illegal start of expression` |

**Partial.** Diagnostics on a write (not a full `app check` or MxBuild run) also caught, in XPath: a wrong entity in a path (CE6714),
an unknown function (CE7829), an unknown variable (CE7833) and a Decimal compared with a String (CE7839).

- The gotcha "does not check XPath, association paths or Java, at any report level" is too broad now.
- The build gate after an XPath or access-rule row is still needed, for `System.owner`, CE1050 and Java.
- With security Off an access-rule fault shows nowhere, not even in MxBuild. It appears when security goes to Production.

## 2. Merge (V-16)

`mendix legacy merge base/Shop.mpr mine/Shop.mpr theirs/Shop.mpr`

| Both sides | Exit | Result |
|---|---|---|
| each adds a module | 0 | "Merge successful.", both present |
| both set the same constant default | **2** | mine's value kept, 0-byte `modeler-merge-marker` written |
| theirs deletes the constant, mine edits it | **2** | conflict, marker written |
| mine deletes it, theirs edits it | **129** | "Unit ... can't be stored in Documents of ... Nothing was written." |

**No, still true.** After the constant conflict (exit 2) `mendix app check mine` answers 0 errors, exit 0. The resolve forms do not
help: `(conflict-values 'M.Note 'defaultValue)` answers `#f` and `(resolve-conflict! 'M.Note 'defaultValue 'theirs)` is refused with
MML5016 "has no merge conflict". `resolve-conflict!` was also refused (exit 64) on the deleted-and-edited case. The CLI's own skill
(`mendix-app references/git-merge.md`) now says that check can pass after exit 2, and to trust the exit code. Keep the marker gate.

In-memory branches are better: see 6.

## 3. `module-import` with missing dependencies (V-18)

Export prints a WARNING naming both uses of the other module. Then:

- `mendix legacy module-import Orders.mpk dst/Shop.mpr`: **exit 0**, no warning. `app check`: exit 1, 2 errors CE7710 "The selected
  entity 'M.Customer' no longer exists."
- `(import-module! "Orders.mpk")`: **exit 0**, answers `(module-imported ...)` and shows no diagnostics.

**No, still true** on both routes. Check after every import.

## 4. Snapshots and data reset (V-13)

On the built-in database (HSQLDB):

| Form | Result | Time |
|---|---|---|
| `(save-app-data! 'clean)` | `(app-data-saved clean)`; it stops and restarts the app | 14 s |
| the same name again | MML5008, "a save doesn't replace it" | |
| `(restore-app-data! 'clean)` after a delete | the row is back | 13 s |
| `(remove-app-data! 'clean)` | `(app-data-removed clean)`; the name is free again | 0.1 s |
| `(start-app! 'fresh-data)` while the app runs | reload, **data kept**, no warning | 3 s |
| `(stop-app!)`, then `(start-app! 'fresh-data)` | empty database | 13 s |
| `(execute-app-oql! "INSERT ..." )`, `(app-query "SELECT ...")` | seed and read rows without a microflow | 0.2 s |

**Yes, V-13 is fixed.** `app run` and `app test` also document `--fresh-data` (not run), and `app run` documents that it keeps data
between runs.

**New trap, PostgreSQL:** the snapshot forms report success and do nothing to the PostgreSQL data. A row was deleted after
`save-app-data!`; `restore-app-data!` answered `(app-data-restored pgsnap)` and the table still held 0 rows. `'fresh-data` after a stop
did not empty PostgreSQL either (the row was still there).

## 5. PostgreSQL

**Yes, the gap is closed**, through a run configuration (local PostgreSQL 16):

    (add-configuration! "Pg" '(databaseType PostgreSql) '(databaseUrl "localhost:5455") '(databaseName "probe")
      '(databaseUserName "mx") '(databasePassword "...") '(runtimePortNumber 8085) '(adminPortNumber 8095)) (save!)
    (start-app! '(configuration "Pg"))

- `start-app!`: running in 14 s with a warm MxBuild. A row written through the app was read back with `psql`; 90 tables were created.
- `mendix app run run --configuration Pg`: HTTP 200 after 56 s, 3 runtime connections in PostgreSQL, existing row kept.
- The password is stored in the model, so use this only for a local throwaway database.
- Not tested: whether `MX_*` or `MXRUNTIME_*` variables are still ignored.

## 6. Several writers

- **Second process: No.** While an MCP server holds the app, `script run` exits 7, "already open in another process (3974)", and so did
  a script that only reads. `mcp serve` on the same file refuses with the same message. `script run --dry-run` and `app check` do work
  beside it.
- **Several clients on one HTTP server: Yes.** Two MCP sessions were open at once (both HTTP 200), each writing its own branch at the
  same moment.
- **Branches: Yes.** `(create-branch! 'x)`, `branch` on each call, then `(merge-branch! 'x 'check)`. Two branches that set the same
  property: `(branch-merge-checked bc (conflicts 1) (property M.Customer documentation))`; a plain merge is refused with MML5004;
  `'theirs` merges it. Nothing is lost silently, unlike `legacy merge`.
- Branches live in the server's memory only. `(unmerged-branches)` lists them; a save reports them as `(left-out xp1)`.

## 7. Recovery

- **Dry run: Yes.** The MCP `read` tool and `script run --dry-run` leave the app unchanged.
- **Undo: Yes, in the session.** `(undo!)` and `(redo!)` work step by step, also after `(save!)`; save again to write the result to
  disk. `(undo! 99)` with fewer steps answers `#f` and does nothing.
- **History: No.** Only a step count, `(revision)`. Git stays the history.
- **Still a trap:** `(create-module! 'KEEP) (save!) (car '())` returns the error and leaves KEEP saved on disk.

## 8. Tests

| Command | Result | Exit |
|---|---|---|
| `mendix app test run T.TEST_Pass` | 1 passed | 0, 58 s |
| `mendix app test run T --json -` (one passes, one fails) | JSON per test | 1, 57 s |
| `(run-tests!)` in the running app | `(passed 1) (failed 1)`, "Expected 3, got 2" | call succeeds; 0.2 s |
| `app test` beside the running app | "runtime port 8080 is already in use" | 64 |

**Partial.** Native testflows (Mendix 11.18 and later) run. Unit Testing module tests do not: the CLI's skill tells the person to run
them on the module's own page (not run here, because the CLI cannot download the module). There is no end-to-end command; the skill
points to Playwright.

## 9. Error messages: 10 deliberate mistakes

| # | Mistake | Answer (short) | Cause | Location |
|---|---|---|---|---|
| 1 | attribute type `Strng` | MML2002, lists the valid types, names Qty | yes | yes |
| 2 | entity `M.Ordr` | MML5014, "did you mean M.Order?" | yes | yes |
| 3 | XPath attribute `Totl` | CE6713, step 1 in M.DS_Q | yes | yes |
| 4 | duplicate entity | MML5008, "choose another name, such as Order2" | yes | yes |
| 5 | widget `text-bx` | MML5002, "did you mean text-box?" | yes | no: form only, no widget name or line |
| 6 | string into an Integer | CE0844, step 1, both types named | yes | yes |
| 7 | call to a missing microflow | CE7710, step 1 | yes | yes |
| 8 | layout typo | MML5014, "did you mean Atlas_Core.Atlas_Default?" | yes | yes |
| 9 | role `M.Clerk` | MML5014, names the form that lists roles | yes | yes |
| 10 | step kind `retreive` | MML2002, step 1, lists every kind | yes | yes |

**Cause 10/10, location 9/10** (one person's scoring). Mistakes 3, 6 and 7 are written and only reported, not refused, so read the
diagnostics.

**New, small:** the `advice` texts are unreliable. Some still hold unfilled placeholders ("did you mean 'closest'?", "Did you mean
'$closest'?"). The CE8541 advice prints `'(childDeleteBehavior ...)`, which `change-association!` refuses (MML2002); the right form is
under V-14.

## 10. Reload and restart

`(start-app!)` on the running blank app, after `(save!)`:

| Change | Applied | Time |
|---|---|---|
| first start, cold MxBuild | start | 55 s |
| microflow only | reload | 3.0 and 3.2 s |
| nothing | reload | 3.0 s |
| new entity | restart | 16 s |
| new constant and microflows | restart | 17 s |
| stop, then start | start | 13 s |

A page change and a style change were not timed. These are blank-app numbers; the toolkit measured 7 s and 17-19 s on a larger app.

## 11. Vendor issues V-1 to V-18

| # | 0.9.0-beta | Evidence |
|---|---|---|
| V-1 branch change list | still present | no such form in `(apropos "branch")` or `(apropos "changes")` |
| V-2 claims view | **fixed** | `(claims)` lists the current branch's claims; `(branches)` still does not |
| V-3 `exists?` on a shared name | changed | still `#t`, then `#f` once both exist; now documented ("exactly one element"), so the guarded create still misleads |
| V-4 `property` on a symbol | still present | `(#f #f #t (Customers.Customer))` |
| V-5 primitive parameter source | **fixed** | `(expression "5000")` accepted; `page-view` prints the mapping |
| V-6 rename of the administrator role | **fixed** | `adminUserRoleName` follows; no CW8561 at Production |
| V-7 CE1050 | still present | section 1 |
| V-8 empty number in a decision | still present | no warning; fails at run time |
| V-9 reload and `constants.json` | still present | reload keeps the old value; a stop and start reads the file |
| V-10 data view name in visibility | still present | CE7823 on the direct widget, none in the list row; MxBuild not re-run |
| V-11 unsaved count on a branch | changed | now `(unsaved #f)` on a branch with changes; docs say `(revision)` counts main only |
| V-12 scope of definitions | still present | not visible to another agent name or client name; the skill now mentions the agent name, not the client name |
| V-13 delete a snapshot | **fixed** | section 4 |
| V-14 delete behaviour without a message | changed | still written with CE8541; new form takes the message: `'(child-delete-behavior delete-me-if-no-references "text")` |
| V-15 trace window | changed | still 50 at most, now documented; no "since" query |
| V-16 merge conflict passes check | still present | section 2 |
| V-17 `create-module-package` argument name | still present | help still says TARGET-FILE; passing an `.mpk` exits 1 |
| V-18 import exits 0 | still present | section 3 |

Totals: 4 fixed (V-2, V-5, V-6, V-13), 4 changed (V-3, V-11, V-14, V-15), 10 still present.

## 12. Studio Pro

**Not tested**: Studio Pro does not run on Linux. What the Mendix docs say (read 2026-12-24):

- [Mendix CLI](https://docs.mendix.com/refguide/mendix-cli/): "A clean result does not prove your app is valid. Open your app in Studio
  Pro to confirm." and "After an upgrade, you can open the app only in Studio Pro of that version or above." The page says nothing
  about merge conflicts or about closing Studio Pro first.
- [System requirements](https://docs.mendix.com/refguide/system-requirements/): Studio Pro 11 runs on Windows 11, and in beta on Apple
  Silicon Macs. Linux is not listed for it.

## Toolkit text that is now stale

| Where | Says | Now |
|---|---|---|
| `skills/mendixcli-gotchas.md:121` | check does not check XPath, association paths or Java | true only for `System.owner`, CE1050 and Java |
| `skills/mendixcli-gotchas.md:221` | an unquoted token passes check | check reports CE7802 |
| `skills/mendixcli-gotchas.md:270`, `README.md:383`, `docs/HAM-VS-MXCLI.md:147` | `app run` is HSQLDB only | PostgreSQL through a run configuration |
| `skills/mendixcli-gotchas.md:165` | `app run`: empty database each start | data is kept |
| `skills/mendixcli-gotchas.md:69` | the MCP server serves one client | two sessions worked at once (`project-bin/mcp-call.py` already notes this) |
| `skills/mendixcli-gotchas.md:144` | a blank app cannot run | a plain `app create` app started unchanged, security Off |
| `docs/HAM-VS-MXCLI.md:151` | no claims view, no snapshot delete | both exist; a branch change list still does not |
| `docs/HAM-VS-MXCLI.md` section 3 | no unit tests | native testflows run |
| `ham/VENDOR-ISSUES.md` | 0.0.7-beta status column | see section 11 |

## Newly found

1. Snapshot save and restore report success on PostgreSQL and do not touch its data; `'fresh-data` does not empty it.
2. `System.owner` in XPath without `hasOwner` is the XPath fault that `app check` still misses.
3. An access-rule XPath fault is invisible while security is Off, in check and in MxBuild.
4. `advice` texts carry unfilled placeholders, and one names a refused form (section 9).
5. `script run` locks the app even for a read; add `--dry-run` to read beside a server.
