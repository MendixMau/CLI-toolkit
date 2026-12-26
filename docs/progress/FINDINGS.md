# Findings: Mendix CLI 0.9.0-beta / Mendix 11.18

Traps met while building. Each line: what happens, and what works.

## Domain and security
- Enumeration keys `New` and `Return` are reserved: use another key with the caption.
- `add-domain!` cannot run twice; `add-attributes!` on an entity with access rules gives CE0073 until `change-member-access!` names the new member.
- `remove-element!` of an entity is refused while associations point to it: remove those first.
- `save-app-data!` refuses a name that exists: `remove-app-data!` first.
- CE2729 (a widget shows an entity that a role on the page cannot read): set `visible-to` on the container.
- OQL as a user fails on an access rule with a reversed path; `app-query ... 'xpath` works.

## Microflows
- `[%CurrentUser%]` in a system session at start-up ends the runtime with exit 101: check `$currentUser = empty` first.
- An empty XPath `[]` is refused (CE7801); a list variable in XPath too (CE7834).
- `trimToMinutesUTC` does not exist (CE7811); use `trimToMinutes`.
- Inherited members of a specialisation need the full name in a change step (`System.FileDocument.DeleteAfterDownload`).
- The download step exists only in the raw form `(action (DownloadFileAction (fileDocumentVariableName "X")))`.
- A text longer than the attribute stops the flow with an error, not with a validation message.
- `guard` and the type constructors are not bound in the script language: use quoted data.

## Pages
- Inherited `System.User` attributes in widgets give CE7710.
- A client visibility rule that compares an empty value with `>` throws and shows an error dialog: test for empty first.
- Client `formatDecimal` takes one argument (CE7812 with two).
- `showNumberOfRows` is hidden when a data grid uses button paging.
- The navigation tree marks no item as active on a deep link: done with `body:has(...)` in the theme.
- A message that disappears on leaving a field moves the Save button away under the mouse: let the field submit while typing.
- An empty list view still renders `li.mx-listview-empty`.
- Duplicate widget names on a page: CE0495.

## Running and testing
- `'keep-data` is not an option of `start-app!` in 11.18; keeping data is the default.
- `mendix app run` needs JDK 25; a second copy on the same machine needs its own run configuration.
- `bin/journeys-run.js` wants tags as objects and `tests/journeys.js` guarded by `require.main === module`.
- `bin/fast-look.sh` signs in every role at the same time: more than 6 roles fail on the licence limit.

## Trap: a failed start leaves restore-app-data! without effect

When `(app-status)` says `start-failed` while the older app still runs, `(restore-app-data! ..)` answers `app-data-restored` but the running app keeps its data in memory. Fix: `(stop-app!)`, restore, `(start-app! 'full)`, and check `(app-status)` says running. Found when T-415 saw data of T-806.
