# Captured input for tests/wave2/test-integrity-pack.sh

All files are verbatim captures from the field runs of 2026-12-21 (no hand edits). The app is EssentialsBank, the HAM
migration of the open-source Human Essentials diaper-bank app.

| File | Captured from |
|---|---|
| `brd/F00*.brd.json` | the five BRDs of the EssentialsBank build at commit 565ff12 (`git show 565ff12:analysis/human-essentials/knowledge-base/brd/<file>`), before any `businessInvariants` existed. F002 holds the "Set stock to counted quantity per line" text that became judge round 2's P1. |
| `package/model/operations.json` | the release package of 565ff12 (`bin/mendix-gate.sh build release --keep`, package sha256 495a1fdb…), entry `app/model/operations.json` |
| `package/web/dist/pages/Fulfilment.Distribution_NewEdit.js` | the same package, entry `app/web/dist/pages/Fulfilment.Distribution_NewEdit.js` (minified page bundle: widget names next to operation ids; force-added, `dist/` is gitignored) |
| `report-565ff12.txt` | `docs/progress/integrity.txt` written by `node bin/integrity-lib.js run` on that package (judge round 1's P1s present) |
| `report-2db486e.txt` | the same run on the fixed release 2db486e (judge round 3: DEMO-READY) |

Counts asserted by the test come from the field run on the same package: 80 write actions found
(callMicroflow, commit and delete operations of the five BRD modules).
