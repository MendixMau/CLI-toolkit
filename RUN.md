# Running Fernwater Blogs

Needs: Linux, the Mendix CLI 0.9.0-beta (`mendix`), JDK 25 and MxBuild 11.18. No database server: the built-in one is used.

| To | Run |
|---|---|
| Start with an empty database and the demo data | `DEMO_PW='...' run/start.sh` |
| Start on the data of the last time | `DEMO_PW='...' run/start.sh --keep-data` |
| Stop (keeps the data) | `run/stop.sh` |

`run/start.sh` stops a running copy first, builds the app when its files changed (one to three minutes, otherwise it skips this), and prints `READY` when http://localhost:8080 answers. Sign in as a demo user, for example `nora` or `adminada`, with the value of `DEMO_PW`. The app uses port 8080, and 8090 on localhost only.

**Log files:** `run/work/logs/app.log` (the app) and `run/work/logs/build.log` (the build). The data is in `run/work/data`.

## Known limits

- **At most about 6 people at a time.** Without a licence key the Mendix runtime accepts about 6 sessions, and visitors without an account count too. The next one sees "Sign in failed" or an empty page. A session ends when its user signs out, or about a minute after its last window closes. Close windows you do not use.
- **The app stops by itself after some hours.** This is the limit of a runtime without a licence. Start it again with `--keep-data`.
- No mail and no ping leaves the app; both appear under Administration, "Would be sent".
- An address of a screen you may not use shows "No access", "Not found" or the sign-in page.
- A scheduled entry is published within a minute after its time, or at once with the button under "Scheduled tasks".
