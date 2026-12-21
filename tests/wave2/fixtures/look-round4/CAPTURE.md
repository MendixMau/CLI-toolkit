# look-round4 — captured inputs

Captured 2026-12-10 from the private field build repos (copies, never the originals). Nothing here is
hand-written; files cut to a section say so.

| File | Source | Notes |
|---|---|---|
| `login-stock.html` | ham-build-sampleappa @ fc288f6, `app/theme/web/login.html` | the stock Atlas sign-in page as `mendix` created it; byte-identical in all four builds (sampleappa fc288f6, sampleappb b0089a2, purchase-requests 5c54f14, dispute-orchestration HEAD apps/*/theme/web/login.html); sha256 8fbcf6d8…305c0e |
| `logo-stock.png` | ham-build-sampleappa @ fc288f6, `app/theme/web/logo.png` | the stock "mx" logo; same bytes in all four builds; sha256 afed788a…4887a9 |
| `login-sampleappa.html` | ham-build-sampleappa @ f17e8a6 (the RELEASE CANDIDATE commit) | Thai labels and title, but the stock `loginpage-image` block and `logo.png` kept; its own review called it "the login page's stock image" |
| `login-sampleappb.html` | ham-build-sampleappb @ 056b312 | branded: own markup, tokens, wordmark; no stock marker |
| `brief-sampleappa-Core.md` | ham-build-sampleappa @ f17e8a6, `architecture/modules/Core/module-brief.md`, the `## Ready-check` section only | 7 of 8 ticked, the open box is the mendixcli-pack.sh one ("needs the app") |
| `brief-dispute-CardOps.md` | ham-build-dispute-orchestration @ 58b7ab8, `architecture/modules/CardOps/module-brief.md`, the `## Ready-check` section only | 6 of 8: the pack box and a genuinely open folder-plan box |

The divergence sentence in the fixture's review report is SampleAppA's own (ui-review-Core.html @ f17e8a6):
"P2 Home still diverges from the wireframe: plain text KPIs, no KPI tiles, and no maintenance,
packing, activity or progress lists". The `WIREFRAME-MATCH` marker around it is new in round 4, so no
field report carries it yet.

`scripts-sampleappa-excerpt.scm` (catch-up 2026-12-15, upstream #896): four lines verbatim from SampleAppA's
`scripts/31-dashboard.scm` (lines 1 and 4) and `scripts/00-scaffold.scm` (`create-module!`, the Operator user
role), closed with `))`. On the full scripts/ folders of sampleappa, purchase-requests, dispute-orchestration and
sampleappb, `_ob_scm_modules` returned exactly each project's architecture/modules/ list (6, 2, 5, 6).
