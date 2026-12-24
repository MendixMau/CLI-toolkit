# Running SafePlate

| | |
|---|---|
| Start, empty database with the demo data | `DEMO_PW='...' run/start.sh` |
| Start, data of the last run stays | `DEMO_PW='...' run/start.sh --keep-data` |
| Stop (deletes nothing) | `run/stop.sh` |
| Restart | `run/start.sh --keep-data`; it stops the running app first |

The app is ready when `READY` is printed: http://localhost:8080. `DEMO_PW` is the password of every demo user; it is
read from the environment only and written to no file. Without it the script says so and stops. Needed: JDK 25, the
Mendix CLI 0.9.0-beta, MxBuild 11.18, and ports 8080 and 8090 free. The laboratory mock is started separately, on port 9090.

**Files.** Everything the scripts write is in `run/.work/` (not in git): `log/app.log`, `log/build.log`, the built app in
`app/`, the database in `app/app/data/`. A start without `--keep-data` removes the old database.

**Limit.** The runtime has a trial licence: six users can be signed in at the same time; the seventh is refused. Sign out
when done. A browser closed without signing out gives its place back after about three minutes.

**Choices where the specification is silent**
- "Today" and every time are UTC. The follow-up and routine dates move to a working day as BR-01 says.
- An administrator sees establishments, without their inspections and penalties (role table, section 2).
- A checklist question is removed from its Change window, so that a version changed by somebody else is noticed.
- A refused action says why, or says that the record has changed, and shows the present state.
- A penalty in Draft or Proposed is not mentioned to inspectors and contacts, also not indirectly.

**Known not to work, or not tested**
- Reasons for return, cancellation, rejection, refusal and the end of a conflict accept up to 2000 characters; the
  specification allows 200.
- Not tested: the 02:00 daily run and the 10-minute synchronisation started by the clock (their buttons were), a database
  other than the built-in one, more than six users at the same time, browsers other than Chromium.
