# KB 03: laboratory link

Sources: `sources/mock/README.md` (contract), `sources/mock/lablink_mock.py` (behaviour), `sources/SPEC.md` BR-27..34.

## Calls
| Call | Success | Refusal | Technical failure |
|---|---|---|---|
| POST /samples, six text fields | 202 new, 200 known | 409, 422, 400: Rejected, message shown | 503, any 5xx, no answer in 5 s, unreadable answer: Retry, fourth time Failed |
| GET /results?since=n | 200 with `results` and `lastSequence` | none | anything else: last sequence kept |

## Findings from the mock code
- `slow` stores the sample at once and answers later, so a timed-out attempt may still produce a result: Retry can go straight to Completed.
- `duplicate` repeats every event since the reset, twice per answer: the processed-event check must also work inside one answer.
- `sequence` is a millisecond clock value, larger than 32 bits.
- The control calls `/control/*` are for testers; the app never calls them.
- Error answers have the form `{"error":{"code","message"}}`; only `message` is shown.
