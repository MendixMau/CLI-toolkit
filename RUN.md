# SafePlate: how to run it

Needs Linux, Mendix CLI 0.9.0-beta, JDK 25, MxBuild 11.18 and `curl`. Nothing else: the database is the one built into the runtime.

| What | How |
|---|---|
| Start, empty database, demo data loaded | `DEMO_PW='<a password you choose>' run/start.sh` |
| Restart and keep the data | `DEMO_PW='<the same password>' run/start.sh --keep-data` |
| Stop | `run/stop.sh` |
| Open | http://localhost:8080 (sign in with a name from `sources/README.md` and `DEMO_PW`) |
| Log | `run/app.log` (build, start and server messages) |

- `run/start.sh` prints `READY` on a line of its own when people can sign in. The first start builds the app and takes a few minutes; later ones less.
- The password needs at least 12 characters with a digit and a symbol. It is never written to a file. Without `DEMO_PW` the script stops with a message.
- The laboratory mock is separate: `python3 sources/mock/lablink_mock.py` (port 9090). Restart it when you start the app with an empty database. The app runs without it: samples then wait and are sent again.
- The address of the laboratory, automatic synchronisation, penalty rates and holidays are under **Administration**.
- All dates and times are UTC. The daily run is at 02:00; an administrator can also run it by hand under **Daily processing**.

## Known limits

- The runtime has no licence: at most 6 people can be signed in at the same time, and it stops by itself after some hours. Start it again with `--keep-data`. After closing a browser without signing out, a place comes free after some minutes.
- Three wrong passwords block an account for some minutes.

## Choices where the sources left room

1. Saving settings or an establishment without a change still writes a `Changed` line; for settings it says "No difference".
2. Numbers have no gaps: a refused action uses no number.
3. A business contact does not see the next inspection date, nor the name of the inspector.
4. A user with an active conflict can still read the establishment's own data, but not its inspections, and cannot edit it.
5. Contact links are visible to the team leads of the district, auditors and administrators.
6. A new checklist question goes to the end; its order number can be changed.
7. When the last two inspections have the same date, the higher number counts as the later one.
8. The inspection date stays the same when an inspection is returned and submitted again.
9. A call to the laboratory that was cut off half-way can be repeated after one minute, with the same request id.
10. A first approval of a penalty stays possible when the overdue action is verified after the proposal.
11. Daily processing run by hand is logged under the administrator, the 02:00 run under `system`.
12. The CSV shows types and states as on the screen ("Follow-up", "In progress"). The file is not kept on the server.
