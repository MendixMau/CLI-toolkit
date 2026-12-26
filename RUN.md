# Running SafePlate

Needs Linux, bash, Mendix CLI 0.9.0-beta, JDK 25 and MxBuild 11.18. The database is the one built into the runtime.

```
export DEMO_PW='...'        # password of all demo users, at least 12 characters
run/start.sh                # build, empty database, demo data; prints READY; http://localhost:8080
run/start.sh --keep-data    # start again on the existing data
run/stop.sh                 # stop; data stays
python3 sources/mock/lablink_mock.py   # the laboratory, in its own terminal
```

The first start builds for about two minutes; later starts reuse the build while `app/` is unchanged. After a fresh start, restart or reset the mock too.

**Logs:** `run/.state/app.log` (runtime), `run/.state/app.log.previous`, `run/.state/build.log`. Data: `run/.state/package/app/data`.

**Choices where the specification is open**

- With an active conflict of interest the establishment leaves every list; its code and name stay on the own declaration.
- A penalty draft is made at once with adjustment 0; *Change* sets adjustment, reason and motivation.
- A second synchronisation is refused while one runs. A sample that waits for its answer cannot be changed or cancelled for that moment.
- Effects of something a person did carry that person's name in the audit trail; 02:00 processing and automatic synchronisation carry `system`.
- The CSV export starts from the Dashboard.
- Editing a New or Rejected sample gives no audit line, because it is no event of table 5.2.

**Known limits**

- Without a Mendix licence the runtime allows about six people signed in at the same time and stops by itself after some hours; start it again with `--keep-data`. Sign out when you change user: a closed browser frees its place after about a minute.
