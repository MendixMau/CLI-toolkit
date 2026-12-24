# SafePlate knowledge base

Read whole, 2026-12-24. The rule text is not copied: cite `sources/SPEC.md` by rule number.

## sources/SPEC.md
6 roles, 17 entities (§3), 4 state tables (§5), BR-01 to BR-52 (§6), UC-01 to UC-25 (§7), SC-01 to SC-15 (§8).
- The word in the Event column of §5 is the audit event name (BR-48).
- A conflict of interest removes sight and action for everybody, on top of BR-03 (BR-06).
- Two chains meet at closing: every action Verified and no penalty alive (BR-24).
- Rounding only at score (1 decimal), average (1 decimal), penalty amount and surcharge (whole EUR); half up (BR-02).
- Worked examples to test with: 63/83 = 75.9 B; Q1 alone 75.9 C; 1,113.75 -> 1,114; p = -10 -> 1,002.

## sources/README.md
Design answers (tablet inspector, desktop office, phone contact; calm enterprise; SC-06 impresses), 17 demo users, demo data relative to T, W0,
making time pass, run contract (`run/start.sh`, `run/stop.sh`, `RUN.md`), UTC everywhere.
- A daily run on the day of loading changes A-0003, its extension request and P-0003, and plans one inspection for E-007.

## sources/mock/README.md
LabLink contract: `POST /samples` (six text fields, 202 new, 200 known), `GET /results?since=n`, errors `{"error":{"code","message"}}`.
- `sequence` needs 64 bits; events repeat (`duplicate` mode ignores `since`); a second result can come with another event id.

## sources/mock/lablink_mock.py
Read whole as the behaviour behind the contract.
- In `slow` mode the request is processed at once and answered after `slowSeconds`: a timed-out hand-in is known to the laboratory, so the same request id gets 200 on the retry.
- `takenAt` must match `YYYY-MM-DDTHH:MM:SSZ` exactly, or 422.
- The seed sample is `demo-request-S-0002`, `LAB-00001`; the next reference is `LAB-00002`.
