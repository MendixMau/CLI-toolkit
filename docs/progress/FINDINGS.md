# Findings about the tools

| Date | Finding | What we do |
|---|---|---|
| 2026-12-26 | `set-page!` on a page with an address fails with MML5008 | Clear the address first, set it again after the change |
| 2026-12-26 | The trial runtime holds the seat of a closed browser until the session timeout; the seventh sign-in is refused with "Sign in failed" | Session timeout of 3 minutes in `run/start.sh`; tests use at most 5 users |
| 2026-12-26 | `(run-microflow! ...)` keeps objects of an earlier call: a value changed with `execute-app-oql!` in between is not seen | Restore the snapshot between the two |
| 2026-12-26 | `execute-app-oql!`: an entity whose name is an OQL word (`Conflict`) needs quotes | `DELETE FROM FoodSafety."Conflict"` |
| 2026-12-26 | The package of `mendix app build` is in developer mode with developer constants in `etc/configurations/Default.conf` | `run/start.sh` removes them |
| 2026-12-26 | A list view has no text for an empty list | A line in the theme, or a data source that returns the sentence |
| 2026-12-26 | In a microflow `(sort (Attribute descending))` is accepted and stored as ascending, without a word; only `Descending` with a capital works. On a page `descending` does work | The generator writes `Descending`; every flow in `scripts/` was compared with what the model prints, no other word was lost |
| 2026-12-26 | A validation message on a form is lost when the same flow refreshes the record the form's data view hangs on | Commit without refresh in that branch |
| 2026-12-27 | React client, phone: the first tap on the side bar's menu button of a page that was just loaded does nothing | `app/theme/web/js/menu-here.js` taps once more when `aria-expanded` did not change |
| 2026-12-27 | React client: a signed-in user who opens the address of a page their role may not see lands on the sign-in page without a message; the session stays valid, no data is shown | Platform behaviour, left as it is |
| 2026-12-27 | The model server (`mendix mcp serve`) grew to 8.5 GB in three and a half hours of rows, looks and test runs | Save, `bin/mendix-serve.sh stop`, start again before a long run |
