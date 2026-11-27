# Build plan — Shop (build3)

Row schema: `brd-to-build-plan.md` "Row schema — five kinds, one number sequence". Layer 1 (Catalog, Customers) was
built by two helpers on branches `h-catalog` / `h-customers` and merged by the lead (phase 3); its rows are recorded
here so the plan carries every module. Layer 2 (Orders) is the lead's, on main. No BRD exists for this app (the module
briefs are the requirements), so rows carry no `claims:` block (Step 5b: nothing blocks on it).

State: `built` / `partial` / `not built` / `blocked`. A gate mark not earned is written NOT RUN with its reason.

## Phase 1 — Layer 1 (helpers, merged by the lead)

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 1 | BRIEF | check `architecture/modules/Catalog/module-brief.md` and `architecture/modules/Customers/module-brief.md` exist and cover rows 2-7 | the two layer-1 briefs | — | dispatching, module-brief | built |
| 2 | BUILD | `scripts/Catalog-01-domain.scm` (helper-catalog, h-catalog) | Catalog DomainModel: Category, Product, Product_Category + access rules | 1 | mendixcli-lisp-rules, security-is-not-a-later-script | built |
| 3 | BUILD | `scripts/Catalog-02-deactivate.scm` | Catalog.ACT_Product_Deactivate | 2 | mendixcli-lisp-rules, mendixcli-app-rules | built |
| 4 | BUILD | `scripts/Catalog-03-pages.scm` | Catalog.Product_Overview, Catalog.Product_NewEdit | 2, 3 | mendixcli-idioms, ui-preflight-pages | built |
| 5 | BUILD | `scripts/Customers-01-domain.scm` (helper-customers, h-customers) | Customers DomainModel: Customer (owned) + access rules | 1 | mendixcli-lisp-rules, security-is-not-a-later-script | built |
| 6 | BUILD | `scripts/Customers-02-raise-limit.scm` | Customers.ACT_Customer_RaiseCreditLimit | 5 | mendixcli-lisp-rules, mendixcli-app-rules | built |
| 7 | BUILD | `scripts/Customers-03-pages.scm` | Customers.Customer_Overview, Customers.Customer_NewEdit | 5, 6 | mendixcli-idioms, ui-preflight-pages | built |
| 8 | RUN | lead: ownership diff (`docs/progress/evidence/branch-diff.scm`), `(merge! 'b 'check)`, merge h-catalog (documents) then h-customers, `(save!)`, `bin/mendix-gate.sh check merge-layer1` | layer 1 on main; each branch wrote only its own module (`evidence/phase3-merge.txt`) | 2-7 | dispatching, mendixcli-build-loop | built |

## Phase 2 — Layer 2, module Orders (lead, main) and the lead's requests

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 9 | BRIEF | check `architecture/modules/Orders/module-brief.md` exists and covers rows 10-16; create it if absent | the Orders brief | 8 | module-brief, brd-to-build-plan | built |
| 10 | BUILD | `scripts/lead-02-creditlimit-readonly.scm` | Customers.Customer: CreditLimit ReadOnly for CustomerAdmin; ACT_Customer_RaiseCreditLimit entity access off (decision on REQUEST Customers R-6, PROJECT.md) | 8 | security-is-not-a-later-script, mendixcli-app-rules | built |
| 11 | BUILD | `scripts/Orders-01-domain.scm` | Orders DomainModel: Order, OrderLine, OrderStatus, Order_Customer, OrderLine_Order, OrderLine_Product, delete behaviour, index + access rules | 8, 9 | mendixcli-lisp-rules, security-is-not-a-later-script, mendixcli-app-rules | built |
| 12 | BUILD | `scripts/Orders-02-submit.scm` | Orders.SUB_Order_Submit, Orders.ACT_Order_Submit | 11 | mendixcli-lisp-rules, mendixcli-app-rules, mendixcli-idioms | built |
| 13 | BUILD | `scripts/Orders-03-pages.scm` | Orders.Order_Overview, Orders.Order_Edit, Orders.OrderLine_Edit, Orders.ACT_Order_New, Orders.ACT_OrderLine_New | 11, 12 | mendixcli-idioms, ui-preflight-pages | built |
| 14 | BUILD | `scripts/Orders-04-demo-seed.scm` | constants Orders.DemoMode / DemoPassword (off), Orders.SUB_DemoUser_Ensure, Orders.SUB_Seed_Categories, Orders.ASU_Startup (after-startup), ProjectSecurity (platform demo users off, admin password generated at send time); local secret channel `app/.mendix-cache/cli/constants.json` (gitignored) | 11 | mendixcli-app-rules, learned-constants-and-secrets | built |
| 15 | BUILD | `scripts/Orders-05-navigation.scm` (final navigation write) | Navigation: menu Home / My orders / Customers / Products, role home pages Shopper → Order_Overview, Manager → Product_Overview; Orders.Home_Web content | 4, 7, 13, 14 | security-is-not-a-later-script, mendixcli-idioms | built |
| 16 | PROVE | read back `(project-diagnostics 'error)`, `(role-matrix 'M)`, `(access-view 'M)`, `(user-roles-with 'Orders.Shopper)`, `(navigation-view 'Responsive)`, `(exposed-credentials)` | 0 errors; every module role in a user role; no exposed credential | 10-15 | security-is-not-a-later-script, query-the-model | built |
| 17 | HARNESS | `bin/mendix-gate.sh build Catalog` (run once for the project: `bin/mendix-gate.sh all close`), then LOOK + CONFIRM per `module-review.md` | Catalog builds; LOOK of 2 pages | 4, 15 | module-review, mendixcli-build-loop | partial |
| 18 | HARNESS | `bin/mendix-gate.sh build Customers` (same run), then LOOK + CONFIRM per `module-review.md` | Customers builds; LOOK of 2 pages | 7, 10, 15 | module-review, mendixcli-build-loop | partial |
| 19 | HARNESS | `bin/mendix-gate.sh build Orders` (same run), then LOOK + CONFIRM per `module-review.md` | Orders builds; LOOK of 3 pages + Home_Web | 13, 15 | module-review, mendixcli-build-loop | partial |
| 20 | RUN | `(save!)`, `(start-app! 'keep-data)` (next phase, lead), demo mode on through the local secret channel; journeys as demo_shopper, demo_shopper2, demo_manager: create order, add lines, submit (within limit, over limit, inactive product, not Draft), shopper isolation, CreditLimit read-only for Manager | the happy and unhappy paths in the running app | 17-19 | journey-proof, unhappy-path-testing, mendixcli-app-rules | not built |
| 21 | HARNESS | `process-coherence-pass.md` on Catalog + Customers + Orders | the cross-module chain product → order line → submit against the customer's limit | 20 | process-coherence-pass | not built |
| 22 | RUN | `gate-check.sh <project> 5` | every Stage 5 obligation discharged or waived with a reason: 0 PENDING | 17-21 | conversion-runbook | partial |
| 23 | BUILD | `scripts/Orders-06-fixture-seed.scm` (phase 4, lead) | Orders.SEED_Fixture (6 products, 1 inactive; one customer owned by each demo shopper) + asserts ACT_Assert_Products / ACT_Assert_Inactive / ACT_Assert_Customers (fixture-seeding.md) | 14 | fixture-seeding | built |
| 24 | BUILD | `scripts/Orders-07-empty-creditlimit.scm` (phase 4, lead; defect from T-02's first run) | Customers.Customer.CreditLimit default 0; SUB_Order_Submit refuses an empty limit with a sentence; ACT_Customer_RaiseCreditLimit empty-safe; SEED_Fixture / ACT_Assert_Customers fixed | 12, 23 | mendixcli-app-rules, fixture-seeding | built |
| 25 | BUILD | `scripts/Orders-08-look-fixes.scm` (phase 4, LOOK fixes L-1..L-3) | Order_Overview / Order_Edit on Atlas_TopBar; labelled order rows, Open; total only when submitted; line shows quantity | 13, 17-19 | ui-loop, module-review | built |
| 26 | BUILD | `scripts/Catalog-04-look-fixes.scm` (phase 4, LOOK fixes L-1, L-4, L-5; app rule 9) | Product_Overview on Atlas_TopBar; labelled price/active; Deactivate only on active rows; indexes Product.Name, Product.Active | 4, 17 | ui-loop, mendixcli-app-rules | built |
| 27 | BUILD | `scripts/Customers-04-look-fixes.scm` (phase 4, LOOK fix L-1) | Customer_Overview on Atlas_TopBar | 7, 18 | ui-loop | built |

Row 17-19 state `partial`: MxBuild PASS (`bin/mendix-gate.sh all close`, 31 s, GATE-LOG.tsv); LOOK + CONFIRM NOT RUN:
the app may not be started in this phase (port 8080 is another process's); the next phase starts it.
Row 22: run in phase 3 for the record (verdict in `docs/progress/TIMELOG.md`); it cannot pass before rows 20-21.

## Per-row gate evidence, phase 4 (lead, 2026-11-27; finding F3-14)

Stage 5 counts a done BUILD row only with a passing `bin/mendix-gate.sh check <row number | scripts/<name>.scm name>`
line. Decision (no per-row evidence faked):
- **Re-checked under the script label, because the row's script is still the current state of what it wrote** (each
  check is a whole-model `mendix check`; the label says which row it vouches for): row 3 `Catalog-02-deactivate`,
  row 10 `lead-02-creditlimit-readonly` (CreditLimit ReadOnly for CustomerAdmin and the raise flow's entity access
  off still hold after row 24), row 11 `Orders-01-domain`, row 14 `Orders-04-demo-seed`, row 15 `Orders-05-navigation`.
  Rows 23-27 were gated under their own labels when applied.
- **Superseded rows, NOT re-checked:** row 2 (Catalog.Product indexes added by row 26), row 4 (Product_Overview
  changed by row 26), row 5 (Customer: CreditLimit access by row 10, default by row 24), row 6 (raise flow replaced by
  row 24), row 7 (Customer_Overview layout by row 27), row 12 (SUB_Order_Submit replaced by row 24), row 13 (order
  pages changed by row 25). Their documents' current state is gated under rows 24-27.
- **Merged-branch rows 2-7:** verified by `diagnostics-of` on the branch (hand-backs), first saved-model gate
  `check merge-layer1` (phase 3). The Stage 5 gate reports what it reports for them.
