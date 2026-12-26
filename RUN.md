# Running SafePlate

Needs Mendix CLI 0.9.0-beta, JDK 25 and MxBuild 11.18. `DEMO_PW` holds the password of all demo users (12 characters or more, with an upper-case letter, a lower-case letter, a digit and a symbol).

| What | Command |
|---|---|
| Start with an empty database and the demo data | `run/start.sh`, wait for `READY` (about 2 minutes) |
| Stop, the data stays | `run/stop.sh` |
| Start again on the same data | `run/start.sh --keep-data` |

The app is on http://localhost:8080. Sign in with a user name of `sources/README.md`, such as `lead.amara`. Start the laboratory mock yourself: `python3 sources/mock/lablink_mock.py`. After a fresh start of the app, restart the mock too.

Logs: `run/logs/build.log` and `run/logs/app.log`. Data: `run/work/`.

## Good to know

- The runtime has no licence, so at most 6 people can be signed in at the same time, and it stops by itself after some hours. Sign out when you are done; the seat of a closed browser is free after about 3 minutes. If the app stopped, use `run/start.sh --keep-data`.
- Daily processing runs at 02:00 UTC, the laboratory synchronisation every 10 minutes when the setting is on.

## Choices where the specification left room

- An establishment stays visible to a person with an active conflict there; its inspections, samples, actions and penalties do not.
- A conflict does not hide the contact links from a team lead.
- The last question of a draft checklist may be removed; activating an empty draft is refused.
- "Handed in at" is the time of the attempt that succeeded.
- While a sample is being handed in (15 seconds at most), other changes to it are refused with a message.
- Of two inspections on the same date, the one with the higher number counts as the later one for rotation.
- The team lead who can give the second approval sees the penalty while it is still a draft, without its history.
- A repeat violation counts up to and including exactly 24 months ago.
- An auditor sees all districts at first.

## Known not to work

Nothing known.
