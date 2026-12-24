# Run the Lost & Found Desk

Needs Linux, Mendix CLI 0.9.0-beta, JDK 25 and MxBuild 11.18. `DEMO_PW` holds the password of all demo users.

| What | Command |
|---|---|
| Start with an empty database and the demo data | `run/start.sh` |
| Restart and keep the data | `run/start.sh --keep-data` |
| Stop (data stays) | `run/stop.sh` |

The app is at http://localhost:8080 once `READY` is printed. The first start builds the app (about a minute and a half); later starts take about 15 seconds as long as `app/` has not changed. The demo users are in `sources/README.md`.

**Log files:** `run/logs/app.log` (this run), `run/logs/app.previous.log`, `run/logs/build.log`. The database and the built package are in `run/.work/`. Delete that folder to start from nothing.

**Known limits**
- The runtime has a trial licence: at most 6 people can be signed in at the same time, and it stops by itself after some hours. The seventh sign-in shows an error. Use *Sign out*: a closed browser keeps its place for up to two minutes. `run/start.sh --keep-data` frees all places at once.
- Sign-in is a stand-in with demo users, not a company login. There is no user or desk management.
- Ports 8080 and 8090 must be free.

**Choices where the material left room**
- After an action there is no separate "saved" message: the page shows the new state, the next step and a new history line.
- Users are shown by their full name. The keep-until count and lists use the UTC day.
- An item past its keep-until date can still be handed over, reserved or sent until it is disposed of.
- The found date of a new item starts as today. The lost date starts empty.
- A found date that a correction changes is counted 30 days back from the registration date and may not be in the future.
- The search ignores spaces at the start and end of the typed text.
