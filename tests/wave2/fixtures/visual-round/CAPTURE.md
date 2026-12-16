# Visual round fixtures — captured input

Every file here is a verbatim copy from a field build's git history (read-only, 2026-12-16).
`test-visual-round.sh` builds small git projects around them; the only runtime edit is the `VALID AT`
stamp, rewritten to the fixture's own model commit so the staleness check has a commit to resolve.
One edit at capture: screenshot names `<Page>-1280.png` in the two reports were written with "@" before the
width in the field (sed `s/@([0-9]+)\.png/-\1.png/`), so the leak guard's email pattern needs no exemption;
`visual-round.sh` reads both forms.
Screenshots are not golden input (nothing parses their pixels): the test writes 12 KB placeholders at
the paths the reports cite.

| File | Source | What it proves |
|---|---|---|
| `x1/ui-review-PurchaseRequests-2026-12-16.html` | ham-build-x1-nobar @ 92b3863 | The lead "opened and read" every shot and wrote 11 `match` lines; look PASSed. The judge found Detail, ApprovalTask and Edit ignoring their wireframes (J-01, P1). Must FAIL: NOT INDEPENDENT. |
| `x1/PurchaseRequestDetail.html` | ham-build-x1-nobar @ 637c7c9 (Stage 3) | A real wireframe, so the project "has wireframes". |
| `pr/ui-review-PurchaseRequests.html` | ham-build-purchase-requests @ 19d5477, last written by 3c0570a "Independent LOOK round 4: both modules demo-ready (0 P1, 0 P2); …" | The final state of the visual round: independent reviewer, `Open totals P1: 0 · P2: 0`, 6 written divergences the reviewer closed as P3. Must PASS. |
| `pr/PurchaseRequest_Detail.html` | ham-build-purchase-requests @ 8c7d1d4 (Stage 3) | A real wireframe. |
| `x4/Catalogue.c46ef5f.html` | ham-build-x4-lean2 @ c46ef5f "Stage 3: architecture (2 modules, workflow), design system, 16 wireframes, prototype" | The signed-off wireframe (card gallery). |
| `x4/Catalogue.ca1739b.html` | ham-build-x4-lean2 @ ca1739b "Stage 6: RELEASE CANDIDATE (auto-mode); design sync of wireframes (D-5.6), …" | The same wireframe redrawn to the built grid. Must FAIL: WIREFRAME CHANGED AFTER SIGN-OFF. |
| `x4/ITApprovals.1405d25.html` | ham-build-x4-lean2 @ 1405d25 "CR-02: IT manager as second approver for loans longer than 14 days" | A wireframe added through a change request. Must not be named. |
| `x4/PROJECT-rows.md` | ham-build-x4-lean2 PROJECT.md lines 70 and 82-86 | The ASSUMED D-5.6 decision and the CR table the CR commit is checked against. |

Field runs (sparse clones in /tmp, removed after). The rule date is 2026-12-16; to apply the rules to the
earlier PurchaseRequests reports (2026-12-11) the run sets `MXTK_VISUAL_ROUND_SINCE=2026-12-01`. With the default,
PurchaseRequests is exempt (its reports predate the rule) and reads as before.
- x1-nobar (default date and override alike): look FAIL — NOT INDEPENDENT on 11 pages (Detail, ApprovalTask, Edit among
  them; the report says "read by the lead"), NO OPEN TOTALS. Before this change: PASS.
- purchase-requests v1.2 final: with the default date its reports (2026-12-11) predate the rule and it reads as before
  (FAIL on 7 unaccepted divergences). Only with `MXTK_VISUAL_ROUND_SINCE=2026-12-01` do the new rules apply, and then
  both modules are discharged, WIREFRAME 13 of 13 (independence from its "Independent LOOK round 4" commit subject,
  i.e. what the commit declares). theme.login stays PENDING either way (the older sign-in rule: shot cited at 1280 only).
- x4-lean2 (default date): look FAIL — NOT INDEPENDENT on 19 pages ("read by the lead acting as review-agent") and
  WIREFRAME CHANGED AFTER SIGN-OFF vs c4225fd for the 16 files D-5.6 (ca1739b) touched; the CR-02/CR-03 changes are
  not named. With `Waived obligation look/Equipment` added to a copy of the register, the three Equipment wireframes
  (Catalogue, EquipmentOverview, EquipmentItemNewEdit, tied by its WIREFRAME-MATCH lines) drop out: 13 remain.
