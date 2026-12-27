# Detection Gaps: Passed This Step, Failed Later

**Applies to:** any Mendix CLI project, Stages 5 and 6.
**Purpose:** the register of things that pass one or more checks and still fail, with the first step that catches each. Open
it when a symptom shows over a green result, and before you write "verified" on a green one. This file only says where a
fault becomes visible; the rule and the fix are in the guide named in the last column.

## The ladder

| Step | What it proves | Blind to |
|---|---|---|
| 1. `read` (dry run) | the forms are accepted | how it behaves |
| 2. `apply`, `(save!)` | it was written | whether it is what you meant |
| 3. view (`page-view`, `microflow-view`) | what is stored | what is absent, unless you look for it |
| 4. `app check` | the model is consistent | sessions, rights in use, names passed as text, looks |
| 5. MxBuild | it compiles, Java included | what runs, and with which data |
| 6. the running app | behaviour, for the user, data and path you tried | the paths you did not try |

Exit codes and lost output are another subject: `tool-output-is-not-ground-truth.md`.

## The register

Status: **RUN** and **DRY** are repeated on Mendix 11.18 with CLI 0.9.0-beta (for a DRY row: the checks stay silent; the
later failure is the field's). **FIELD** was seen in an earlier project on 11.x: retest when it matters.

| What looks fine | Green through | First step that catches it | Status | Rule and fix |
|---|---|---|---|---|
| `[%CurrentUser%]` in a flow a system session can reach | 5, and every screen test | 6, started by REST without sign-in, a schedule, a test flow, or a task one of these queued | RUN | `learned-microflow-patterns.md` §1 |
| two system callers that leave the same name in the history | 6 | reading the stored rows of both | design trial | `learned-microflow-patterns.md` §2 |
| commit or delete without refresh, list on a microflow source | 5, and a database check | 6, screen and database side by side | FIELD | `learned-microflow-patterns.md` §3 |
| object saved only in a separate transaction | 6, going forward, or as administrator | 6, browser Back as a role without Create | FIELD | `learned-microflow-patterns.md` §3 |
| `custom` where rows must be kept | 5, and a run without a bad row | 6, one bad row in the middle | RUN | `learned-microflow-patterns.md` §4 |
| `substring` past the end of a text | 5, and long texts | 6, a short text | RUN | `mendixcli-traps.md` |
| an input the role may not write | 5, and a test as administrator | 6, as the role that types | DRY | `learned-page-patterns.md` §2 |
| a list view that is not editable around an input | 5 | 6, typing in it | DRY | `learned-page-patterns.md` §3 |
| a grid or list without a sort | 5, and a short list | 6, more than one page of rows; one field case gave blank rows | FIELD | `learned-page-patterns.md` §4 |
| a wrong grid name in Reset or Export | 5 | 6, the click | DRY | `learned-page-patterns.md` §6 |
| a popup as a menu item | 5 | 6, the menu | DRY | `learned-page-patterns.md` §1 |
| an old page script that puts the old layout back | 6, page by page | 6, the menu on every page | FIELD | `learned-page-patterns.md` §9 |
| a container without a direction | 5 | 6, a look | FIELD | `oneshot-page-structure-patterns.md` |
| a class on a snippet call | 5, and the view | 6, the class is not in the page | DRY | `oneshot-page-structure-patterns.md` |
| a combo box with lazy loading and a preset value | 5 | 6, before the first click: the list is filtered, the box looks empty | FIELD | here: lazy loading off for ten options or fewer |
| a widget added to a container whose theme sets a height per row position | 5 | 6, the next row covers it | FIELD | here: search the theme for `height` on that container's rows first |
| Java: `String.valueOf(obj.getValue(context, "Name"))` | 5, compiled | 6: "String cannot be cast to class [C" | FIELD | here: read into an `Object` first, then convert |

## Working rules

1. **A green step proves only what that step reads.** Write "check green", not "works".
2. **Reading back is not proof.** A view shows what is there. What is missing you must ask for.
3. **The test can be wrong.** The same fault on every screen at one width is the camera, not the app
   (`e2e-locators-that-lie.md`).
4. **Behaviour needs a live look.** For data sources, filters, rights and flows without a user: the running app, as the
   user it is for, with the row count or the stored row beside it.
5. **Add a row** when all three hold: it passed step N, it failed at a later step, it was seen in a real run. One line here;
   the rule goes into its guide.
