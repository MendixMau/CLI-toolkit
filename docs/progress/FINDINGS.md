# Findings about the tools

| Date | Finding | What we do |
|---|---|---|
| 2026-12-26 | `set-page!` on a page with an address fails with MML5008 | Clear the address first, set it again after the change |
| 2026-12-26 | The trial runtime holds the seat of a closed browser until the session timeout; the seventh sign-in is refused with "Sign in failed" | Session timeout of 3 minutes in `run/start.sh`; tests use at most 5 users |
| 2026-12-26 | `(run-microflow! ...)` keeps objects of an earlier call: a value changed with `execute-app-oql!` in between is not seen | Restore the snapshot between the two |
| 2026-12-26 | `execute-app-oql!`: an entity whose name is an OQL word (`Conflict`) needs quotes | `DELETE FROM FoodSafety."Conflict"` |
| 2026-12-26 | The package of `mendix app build` is in developer mode with developer constants in `etc/configurations/Default.conf` | `run/start.sh` removes them |
| 2026-12-26 | A list view has no text for an empty list | A line in the theme, or a data source that returns the sentence |
