# KB: LabLink

From `sources/mock/README.md` and `sources/mock/lablink_mock.py`.


- `POST /samples` with six text fields; 202 new, 200 repeated with the same content, 409, 422, 400 errors, 503 unavailable. `takenAt` must match `YYYY-MM-DDTHH:MM:SSZ`.
- `GET /results?since=n` gives events with a 64-bit `sequence`; an event can come twice; `lastSequence` is the next `since`.
- Modes: normal, slow (processed at once, answer late), failing (503), duplicate (every event twice, ignores `since`), reject (422). The mock pretty-prints its JSON and sends `Content-Length`.
- The mock knows `demo-request-S-0002` / `LAB-00001` from its start; its sequence follows the clock and keeps rising across resets.
