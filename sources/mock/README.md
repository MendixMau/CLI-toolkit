# LabLink mock

LabLink is the (fictional) food laboratory of the SafePlate specification. This one file stands in for it. Python 3, standard library only; everything is kept in memory.

```
python3 sources/mock/lablink_mock.py                 # http://localhost:9090
python3 sources/mock/lablink_mock.py --port 9191     # another port
```

It listens on 127.0.0.1 only (`--host` changes that). Stop it with Ctrl-C. A restart forgets everything, like `POST /control/reset`.

## Contract

All bodies are JSON (UTF-8). All times are UTC in the form `2026-03-01T09:30:00Z`. There is no authentication. Every error answer has the form `{"error": {"code": "...", "message": "..."}}`.

### POST /samples: hand in a sample

```json
{
  "requestId": "5f0c0e3a-6a0f-4a53-9b51-2f6f1c0a7a11",
  "sampleNumber": "S-0005",
  "establishmentCode": "E-004",
  "productName": "Rice salad",
  "testType": "LISTERIA",
  "takenAt": "2026-03-01T09:30:00Z"
}
```

All six fields are mandatory texts. Maximum lengths: `requestId` 64, `sampleNumber` 20, `establishmentCode` 20, `productName` 100. `testType` is `SALMONELLA`, `LISTERIA` or `HISTAMINE`. The caller makes up `requestId`; it must be unique for each new request.

| Status | When | Body |
|---|---|---|
| 202 | Accepted | `{"requestId": "5f0c...", "labReference": "LAB-00002", "status": "RECEIVED"}` |
| 200 | The same `requestId` with the same content was accepted before. Nothing new is made. | The same body, with the same `labReference` |
| 409 | The `requestId` was used before with other content | error `REQUEST_ID_REUSED` |
| 422 | A field is missing or wrong, or the laboratory does not accept the sample | error `INVALID_SAMPLE` or `NOT_ACCEPTED` |
| 400 | The body is not JSON | error `INVALID_JSON` |
| 503 | The laboratory is unavailable; nothing was stored | error `UNAVAILABLE` |

### GET /results?since=0: fetch results

Gives all results with a `sequence` higher than `since`, oldest first. Results appear some time after a sample was handed in. Call it with the `lastSequence` of the previous answer; use 0 the first time.

```json
{
  "results": [
    {
      "eventId": "EV-1772357400123",
      "sequence": 1772357400123,
      "requestId": "5f0c0e3a-6a0f-4a53-9b51-2f6f1c0a7a11",
      "labReference": "LAB-00002",
      "sampleNumber": "S-0005",
      "result": "FAIL",
      "measuredValue": 250.0,
      "limit": 100.0,
      "unit": "cfu/g",
      "completedAt": "2026-03-01T09:30:00Z"
    }
  ],
  "lastSequence": 1772357400123
}
```

`result` is `PASS` or `FAIL`. `sequence` needs a 64-bit whole number; it always rises, also across resets and restarts. Without new results `results` is empty and `lastSequence` equals `since`. The laboratory promises to give each result *at least* once: the same event (same `eventId`) can come more than once, in one answer or in later ones. In rare cases it gives a second result with another `eventId` for the same sample. Status 400 `INVALID_SINCE` if `since` is not a whole number; 503 as above.

### GET /health

`{"status": "UP"}`, in every mode.

## Control (for developers and testers only; the app must not call it)

| Call | Body | Effect |
|---|---|---|
| `POST /control/mode` | `{"mode": "slow", "slowSeconds": 8}` | Switches the behaviour (below). `slowSeconds` is optional, default 8 |
| `POST /control/complete` | `{"sampleNumber": "S-0005", "result": "FAIL"}` | The laboratory finishes this sample now; the event appears in `/results`. Repeating it for the same sample adds a second event with another `eventId`. 404 if the sample was not received. If one sample number was handed in under several request ids, the latest counts; `requestId` can be given instead of `sampleNumber` |
| `POST /control/auto` | `{"result": "PASS", "delaySeconds": 5}` | From now on each newly accepted sample is finished by itself after the delay. `"result": "NONE"` turns this off (the default) |
| `GET /control/requests` | | All calls to `/samples` and `/results` so far, oldest first: `number`, `receivedAt`, `method`, `path`, `body`, `mode`, `answeredStatus` (the status the mock sent or tried to send) |
| `DELETE /control/requests` | | Empties that list |
| `GET /control/state` | | Mode, settings, received samples and events |
| `POST /control/reset` | | Back to the start: mode normal, nothing received except the demo sample below |

| Mode | Behaviour |
|---|---|
| `normal` | As in the contract |
| `slow` | Every call is **processed at once**, but the answer comes `slowSeconds` later |
| `failing` | Every call gets 503 and is not processed |
| `duplicate` | `/results` ignores `since`: it gives every event since the last reset, and each event twice in the same answer. `/samples` behaves as in normal mode |
| `reject` | Every `POST /samples` that is complete and correct gets 422 `NOT_ACCEPTED`; `/results` behaves as in normal mode |

To simulate a laboratory that cannot be reached at all, stop the mock.

After a start or reset the laboratory already holds one sample, which belongs to the demo data of the app: `requestId` `demo-request-S-0002`, `sampleNumber` `S-0002`, `labReference` `LAB-00001`, not finished yet.

Example:

```
curl -s -X POST localhost:9090/control/mode -d '{"mode":"slow"}'
curl -s -X POST localhost:9090/control/complete -d '{"sampleNumber":"S-0002","result":"PASS"}'
curl -s localhost:9090/control/requests
```
