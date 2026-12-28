# Captured input for the `page` case

A blank Mendix 11.18 app made for this (modules Desk and Carrier), CLI 0.9.0-beta, 2026-12-28. Nothing here is written by hand.

- `package/`: `model/operations.json` and the page bundles of the running app's deployment folder, plus one marketplace page.
- `rows-before.txt`, `rows-after.txt`: the text `bin/mcp-call.py read` printed for the form `dbSnapshot()` sends, before and
  after the run below.
- `report.txt`: the report of `node bin/integrity-lib.js run` with three signed-in roles. Two pages carry the fault on
  purpose: one data source marks the row it shows as seen, one writes a visit log no page shows. With the database rows
  switched off (`INTEGRITY_DB=off`) the second one was missed.
