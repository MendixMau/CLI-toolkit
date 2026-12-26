# KB: SafePlate

Extract of `sources/SPEC.md`, `sources/README.md`, `sources/mock/README.md` and `sources/mock/lablink_mock.py`. The rules are carried verbatim, with their line, in `analysis/knowledge-base/brd/*.brd.json` (`businessRules`); this file holds what is not a numbered rule.

## From README.md
- Users and devices: inspectors on a tablet (768 to 1024 wide, one hand free), team leads, legal officers, auditors, administrators at 1440, business contacts on a phone (390) or laptop.
- Look: calm enterprise. State, deadline and next step come first. The screen to impress: the inspection (SC-06).
- 17 demo users, one shared password from `DEMO_PW`. `contact.quinn` has no data; `inspector.yuna` has no inspection.
- Demo data is loaded as given, without the creation rules. T = load day, W0 = T or the last working day before it. After loading, the audit trail holds at most one line by `system`.
- A daily run with today's date on the demo data changes A-0003, its request and P-0003, and plans one inspection for E-007.
- Run contract: `run/start.sh` (empty database, demo data, `READY`), `run/start.sh --keep-data`, `run/stop.sh`, `RUN.md`; only Mendix CLI, JDK 25 and MxBuild may be assumed; time zone UTC for everybody; no secret in a file.

## From SPEC.md
- Four state tables (inspection, sample, corrective action, penalty). What is not in a table is not possible. The event words are the audit event names.
- "Lead" is a team lead of the district of the establishment. A conflict of interest excludes everybody from every event.
- Numbers count up per kind, at least four digits (establishments three) and demo records count, so the next inspection is I-0011.
- Texts at most 200, long texts 2000; a text of only spaces is empty.

## From mock/README.md and mock/lablink_mock.py
- `POST /samples` with six text fields; 202 new, 200 repeated with the same content, 409, 422, 400 errors, 503 unavailable. `takenAt` must match `YYYY-MM-DDTHH:MM:SSZ`.
- `GET /results?since=n` gives events with a 64-bit `sequence`; an event can come twice; `lastSequence` is the next `since`.
- Modes: normal, slow (processed at once, answer late), failing (503), duplicate (every event twice, ignores `since`), reject (422). The mock pretty-prints its JSON and sends `Content-Length`.
- The mock knows `demo-request-S-0002` / `LAB-00001` from its start; its sequence follows the clock and keeps rising across resets.
