# Integration: LabLink

Endpoint: Settings.LabBaseUrl + `/samples` and `/results?since=n`. No authentication. Owner: the laboratory; test double: `sources/mock/lablink_mock.py`.

```mermaid
sequenceDiagram
  Inspector->>SafePlate: Hand in
  SafePlate->>SafePlate: lock, check, request id, attempt number, commit
  SafePlate->>LabLink: POST /samples (5 s)
  LabLink-->>SafePlate: 202 / 200 / 4xx / 5xx / nothing
  SafePlate->>SafePlate: lock, read fresh, store outcome, log, audit
```

| Answer | Sample |
|---|---|
| 200, 202 with a readable body | Sent, reference and time stored |
| other 4xx | Rejected, message shown |
| 5xx, other status, no answer in 5 s, unreadable body | Retry; Failed at the fourth attempt |

`GET /results`: 200 readable: every event processed once in order, then the last sequence moves; else nothing changes and the user is told.
