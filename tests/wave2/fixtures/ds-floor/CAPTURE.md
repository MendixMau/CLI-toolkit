# Design-system floor fixtures — captured input

Verbatim copies from the field builds (read-only, 2026-12-16):

| File | Source | Expected |
|---|---|---|
| `x1-nobar.ds.css` | ham-build-x1-nobar `design/ds.css` @ HEAD (55 lines; judge: ui poor) | FAIL: status colours 4 of 6 |
| `x4-lean2.ds.css` | ham-build-x4-lean2 `design/ds.css` @ HEAD (51 lines) | FAIL: no numeric alignment rule |
| `kyb.ds.css`, `plantops.ds.css` | ham-build-kyb / -plantops `design/ds.css` @ HEAD (385 / 506 lines; judge: UI good) | PASS |
| `purchase-requests.ds.css` | ham-build-purchase-requests `design/ds.css` @ 8c7d1d4 (its Stage 3 file, unchanged since) | PASS; also the compliant design system the Stage 3 fixtures (auto-mode-hand-gates, interaction-model-gate) install |
| `register-x1-nobar.rows.md` | ham-build-x1-nobar PROJECT.md, first Stage 3 decision row (consentAt 2026-12-16) | owed |
| `register-purchase-requests.rows.md` | ham-build-purchase-requests PROJECT.md, first Stage 3 decision row (consentAt 2026-12-09) | not owed (signed off before the rule) |

Field run on all 13 builds' committed ds.css (groups only, sign-off ignored): kyb, plantops, fleetfield, pr-lean2,
purchase-requests, purchase-requests-lean pass; x1-nobar fails status; x4-lean, x4-lean2, x3-uikit, packtrack,
dispute-orchestration, roostercommissie fail numeric alignment. With each build's register: x1-nobar and x4-lean2
are owed (Stage 3 signed off 2026-12-16) and FAIL; purchase-requests is not owed (2026-12-09).
