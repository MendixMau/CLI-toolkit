# Ownership — Shop (layer 1 setup, 2026-11-27)

Rule (HAM `mendix-project/references/several-agents.md` "Who owns what"; kit `skills/dispatching.md`): an agent writes
only in what it owns; ownership is by module; navigation, project security, project settings and any domain model
several agents depend on have exactly one owner, the lead. A helper that needs a change in a document it does not own
writes a REQUEST in its hand-back; it never makes the change.

| Document / area | Owner | Branch | Note |
|---|---|---|---|
| `Catalog` domain model (Category, Product, Product_Category) + its access rules | helper-catalog | h-catalog | claimed on h-catalog |
| `Catalog` module security: grants, page and microflow access | helper-catalog | h-catalog | claimed on h-catalog. The ROLES themselves (CatalogManager, CatalogViewer) were made by the lead: do not add, rename or remove a role (REQUEST) |
| `Catalog` microflows (ACT_Product_Deactivate, ...) | helper-catalog | h-catalog | new documents |
| `Catalog` pages (Product_Overview, Product_NewEdit) | helper-catalog | h-catalog | new documents |
| `Customers` domain model (Customer) + its access rules | helper-customers | h-customers | claimed on h-customers |
| `Customers` module security: grants, page and microflow access | helper-customers | h-customers | claimed; roles CustomerAdmin, Customer made by the lead (REQUEST to change) |
| `Customers` microflows (ACT_Customer_RaiseCreditLimit, ...) | helper-customers | h-customers | new documents |
| `Customers` pages (Customer_Overview, Customer_NewEdit) | helper-customers | h-customers | new documents |
| `Orders` module: everything (domain model, roles, microflows, pages, `Orders.Home_Web`) | lead | main / lead branch | layer 2, after the merge of layer 1. `Orders` is the template's renamed `MyFirstModule` |
| Project security: level (CheckEverything), user roles ShopAdmin / Manager / Shopper and their module-role mapping, admin role name, password policy | lead | main | |
| Demo users (demo_administrator → ShopAdmin, demo_user → Shopper; more to add) | lead | main | |
| Navigation: menu, home pages, role home pages, not-found page | lead | main | |
| Project settings, configurations, custom settings, constants, languages | lead | main | |
| Theme / SCSS, seed data (e.g. the first categories), after-startup flow | lead | main | |
| Marketplace / platform modules (Administration, Atlas_*, DataWidgets, ...) | lead (read-only for helpers) | — | |
| Merge, `(save!)`, gates, app start, git commits of the model | lead | main | |

## User-role mapping (lead, ASSUMED: see ASSUMPTIONS.md)

| User role | Module roles |
|---|---|
| ShopAdmin | System.Administrator, Administration.Administrator, Orders.Shopper, Catalog.CatalogManager, Customers.CustomerAdmin |
| Manager | System.User, Administration.User, FeedbackModule.User, Orders.Shopper, Catalog.CatalogManager, Customers.CustomerAdmin |
| Shopper | System.User, Administration.User, FeedbackModule.User, Orders.Shopper, Catalog.CatalogViewer, Customers.Customer |

## How ownership is enforced at merge (probed: `evidence/ownership-probe.txt`)

1. **Claims (vendor mechanism).** On each helper branch the lead ran `(claim-document! <module domain model>)` and
   `(claim-document! <module security>)`. If anyone changes those documents on main before the merge, `(merge! b 'check)`
   answers `(conflicts b 1 (claimed-unit ...))` instead of combining. Probed: refused as described.
2. **A helper writing OUTSIDE its module is not caught by a claim** (`'check` said `(mergeable ...)` for a branch that
   also wrote another module's domain model). So the lead merges a helper branch **by documents only**:
   `(merge! 'h-catalog (list 'documents <every Catalog document and folder the branch added or changed>))`, then
   `(drop-branch! 'h-catalog)` **without** `'discard`. If the helper wrote anything else, `drop-branch!` refuses with
   MML5002 "has steps its parent doesn't", and the lead reads the branch before deciding. Probed: refused as described.
3. Merge order for layer 1: h-catalog, then h-customers (independent; any order), each after
   `(view-branch 'b (diagnostics-of 'M '(error warning)))` and `(merge! 'b 'check)`. Then `(project-diagnostics 'error)`,
   one `(save!)`, `bin/mendix-gate.sh build`.
