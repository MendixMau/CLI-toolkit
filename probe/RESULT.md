# Probe result: unprocessable laboratory results

Start 2026-12-25 00:17:50 UTC, end 2026-12-25 00:24:40 UTC. All four cases ran; each was synchronised once.

| Case | Altered event is Ignored and does not stop the other (BR-33) | Fetch with status 200 logged as Accepted (BR-34) |
|---|---|---|
| unit201 | holds | holds |
| text | holds | holds |
| text2 | holds | holds |
| unit60 (control) | holds | holds |

In all four cases the log detail of the altered event is "unknown request id". Its request id in the body is `unknown`, so
this run does not show what happens to an altered event that carries the request id of an existing Sent sample.

## Setting

- Inspector `inspector.tomas`, inspection I-0008 (In progress), button on the Laboratory page. Settings and full log read as `admin.wanda`.
- Automatic synchronisation was already off, and was off at every save of the settings.
- Every sample: test LISTERIA, handed in to the mock (202, Accepted, attempt 1), state Sent before the case. The request id is shown on the sample's page.
- Base URL http://localhost:9292 during each synchronisation; the setting was read back after each save.

## Per case

Each body had two events: first the altered one (request id `unknown`, sample number S-1), then the correct one for the
Sent sample (PASS, 1.5, limit 100, cfu/g). `lastSequence` was the sequence of the second event.

The message was the same in all four cases, in full:

> Synchronised. Samples tried again: 0, of which sent 0, still waiting 0, rejected 0, failed 0. Results: 1 processed, 0 duplicate, 1 ignored.

| Case | Altered value | Sample | Request id of the sample | Call seen by the stand-in |
|---|---|---|---|---|
| unit201 | EV-1010, unit of 201 characters | S-0003 | 09f49bb3-6725-4b00-9e6a-20ba4fa625af | 00:21:58 GET /results?since=0 |
| text | EV-1020, measuredValue "n/a" | S-0004 | 3c036e25-a701-46ed-8130-dc51b280f7bc | 00:22:40 GET /results?since=1011 |
| text2 | EV-1030, measuredValue "n/a" | S-0005 | 1afca3bb-2db2-4026-85b0-1e0456fcc74b | 00:23:22 GET /results?since=1021 |
| unit60 | EV-1040, unit of 60 characters | S-0006 | d73959cb-9bab-4fab-ba33-37cc1d0ac5d6 | 00:24:04 GET /results?since=1031 |

New laboratory log lines, exactly three per case, all with call "Fetch results" (order on screen; HTTP status empty where "-"):

| Case | Time (UTC) | Sample | Outcome | HTTP status | Detail |
|---|---|---|---|---|---|
| unit201 | 00:21:58 | S-0003 | Processed | - | Event EV-1011: PASS |
| | 00:21:58 | - | Ignored | - | Event EV-1010: unknown request id |
| | 00:21:58 | - | Accepted | 200 | 2 results |
| text | 00:22:40 | S-0004 | Processed | - | Event EV-1021: PASS |
| | 00:22:40 | - | Ignored | - | Event EV-1020: unknown request id |
| | 00:22:40 | - | Accepted | 200 | 2 results |
| text2 | 00:23:22 | S-0005 | Processed | - | Event EV-1031: PASS |
| | 00:23:22 | - | Ignored | - | Event EV-1030: unknown request id |
| | 00:23:22 | - | Accepted | 200 | 2 results |
| unit60 | 00:24:04 | S-0006 | Processed | - | Event EV-1041: PASS |
| | 00:24:04 | - | Ignored | - | Event EV-1040: unknown request id |
| | 00:24:04 | - | Accepted | 200 | 2 results |

After every case the sample was Completed, result PASS, measured value 1.5 cfu/g, limit 100 cfu/g, attempts 1.

## Different from the steps

- unit201 completed S-0003, text completed S-0004, text2 completed S-0005. So text, text2 and unit60 each got a new Sent sample, as step 5 says.
- The first `bin/doctor.sh --install --yes` left MxBuild uninstalled, and the first `run/start.sh` stopped with "No MxBuild
  toolchain is configured". A second run of the same doctor command downloaded MxBuild 11.18.0; then `run/start.sh` printed READY.
- No command was refused by the permission check. The app was not changed. App, mock and stand-in were stopped afterwards.
