# Fernwater Blogs: running the app

Needs Linux, Mendix CLI 0.9.0-beta, MxBuild 11.18, JDK 25 and the variable `DEMO_PW` (12 or more characters with an
upper-case letter, a lower-case letter, a digit and a symbol). The database is the one built into the runtime.

| Do | Command |
|---|---|
| Build, start on an empty database, load the demo data | `DEMO_PW='...' run/start.sh` |
| Stop and start again with everything as it was | `run/stop.sh`, then `DEMO_PW='...' run/start.sh --keep-data` |
| Stop (keeps the data) | `run/stop.sh` |

`run/start.sh` prints `READY` when http://localhost:8080 answers. The first start builds the app (one to three minutes);
later starts build again only when something in `app/` changed. Demo users (`nora`, `timo`, `adminada`, ...) sign in with
`DEMO_PW`; http://localhost:8080 opens the public home, **Sign in** is at the top right.

Log files, all in `run/work/` (not in git): `app.log` (runtime; the run before in `app.log.1`), `build.log` (build).

## Known limits

- **Without a Mendix licence the runtime allows 6 sessions at a time**, visitors without account included. The app makes
  room by itself: when a seat is needed it ends the sessions of browsers closed for 13 seconds, then those of
  the visitors who did nothing for the longest time; their next click reloads the page they were on, and a comment they were
  writing comes back. The session of a signed-in user whose page
  is open is never ended; with five or six of them open at once, a further sign-in gets "Sign in failed".
- **Without a licence the runtime stops itself after a few hours.** The start script restarts it on the same data; the app
  is away for about 20 seconds and signed-in users sign in again.
- Mail and pings are never sent: the administrator reads them under **Would be sent**.
- Leaving the entry editor with unsaved text gives no warning.
