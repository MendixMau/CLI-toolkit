# SafePlate: start, stop, restart

Needs Linux, Mendix CLI 0.9.0-beta, JDK 25 and MxBuild 11.18. The database is the one built into the runtime.

| What | Command |
|---|---|
| Start with an empty database and the demo data | `DEMO_PW='...' run/start.sh` |
| Restart on the existing data | `DEMO_PW='...' run/start.sh --keep-data` (same password as before) |
| Stop, data stays | `run/stop.sh` |
| Laboratory mock (separate) | `python3 sources/mock/lablink_mock.py`; restart it after a fresh start of the app |

The app is on http://localhost:8080 as soon as `READY` is printed. The first start builds the app (about 1 to 2 minutes); later starts take about 15 seconds. `DEMO_PW` is the password of all 17 demo users of `sources/README.md`; it is never written to a file.

**Logs:** `.run/app.log` (app), `.run/build.log` (build). **Data:** `.run/data`. Everything in `.run/` is made by the scripts.

**Good to know**
- The runtime has a trial licence: at most **6 users signed in at the same time**, and it stops by itself after about 3 hours. A seventh sign-in says "Sign in failed". Use **Sign out**; a closed browser frees its place after about 3 minutes. After a stop: `run/start.sh --keep-data`.
- Sign-in is a stand-in with demo users. Real single sign-on is not built.
- Dates are typed as month/day/year; dates and times are UTC, whatever the time zone of the browser.
- Three wrong passwords in a row block a user for a few minutes (standard platform behaviour).
- Pages have no address of their own: a reload opens the start page of the user.

**Choices where the material was open**
- Lists offer only what is allowed: an establishment with an open inspection or a conflict, and an inspector who may not be assigned, are not in the list. The rules are checked again when saving.
- Workload (BR-12 d) is checked when saving, because it depends on the date.
- A penalty that is withdrawn or returned keeps its reason in "Last return reason".
- Correcting a New or Rejected sample gives no audit line: table 5.2 has no event for it.
- Choosing the inspector or the date an inspection already has is refused as "nothing has changed".
- Inspectors, team leads and legal officers see the checklist inside an inspection, not the list of checklist versions.
- What the app does as a consequence of a person's action is logged under that person.

**Known not to work:** nothing known.
