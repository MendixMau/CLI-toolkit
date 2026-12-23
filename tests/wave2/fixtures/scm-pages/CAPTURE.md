# scm-pages — captured inputs

Row scripts copied 2026-12-23 from three private builds on the Mendix CLI route, whole lines, cut to the page
statements and what they refer to. Nothing in the .scm files is hand-written, except one subtitle text made neutral.

| File | Form it holds | Pages |
|---|---|---|
| `03-folder-and-list.scm` | `(create-page! (folder 'M "…") 'P …)` and `(create-list-page! 'M.Entity … '(name P))` | MasterData.CostCenter_NewEdit, MasterData.CostCenter_Overview |
| `08-folder-variable.scm` | the container is a variable set from another variable | PurchaseRequests.LineItem_NewEdit, PurchaseRequests.PurchaseRequest_NewEdit |
| `20-page-sexpr.scm` | nested create-folder!, and the page as a quoted or quasi-quoted `(page P …)` | CardOps.CardOverview, CardOps.CardTaskQueue |
| `45-module-name-and-removal.scm` | `(create-page! 'M 'P …)`; removal of a page no script created | Core.Home |

Field count, same day: the reader finds every `create-page!` / `create-list-page!` of the five builds at hand
(29, 19, 12, 23 and 6 pages), none with an unreadable module.
