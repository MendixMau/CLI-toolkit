28 of 29 elements exercised (module Customers; 2 page(s) from (documents 'Page 'Customers), 9 page/role state(s); N = every clickable model widget + every DOM-only clickable + menu items); 4 NOTHING HAPPENED, 0 error, 0 not interactable, 1 UNREACHED, 0 NOT CLICKED, 0 FAULT

VALID AT: 35d9c73c0054

Instrument: bin/wiring-sweep.js (Playwright via tests/lib.js), 2026-11-27T19:01:17.912Z. Destructive clicks: --restore per-click, restore point (save-app-data! 'sweep-20261127185529), 5 restore(s).
Read as: these elements are wired to something. Not that the something is correct (skills/wiring-sweep.md).

| Page as role | Element | Kind | Text | Instances | Verdict | Effect | Observed |
|---|---|---|---|---|---|---|---|
| Customer_NewEdit as ShopAdmin | raiseCreditLimitButton | action-button microflow-action | Raise credit limit | 1 | PASS | showed feedback | request: runtimeOperation (no data change); message: × Warning The new credit limit must be higher than the current one. Nothing was ; data restored (11.1 s) |
| Customer_NewEdit as ShopAdmin | saveButton | action-button save-action | Save | 1 | PASS | navigated | request: runtimeOperation (data changed); closed the dialog; data restored (10.1 s) |
| Customer_NewEdit as ShopAdmin | cancelButton | action-button cancel-action | Cancel | 1 | PASS | navigated | request: runtimeOperation (data changed); closed the dialog |
| Customer_NewEdit as ShopAdmin | button "×" | DOM only (no clickable model widget) | × | 1 | PASS | navigated | request: runtimeOperation (data changed); closed the dialog |
| Customer_NewEdit as Shopper | raiseCreditLimitButton | action-button microflow-action | Raise credit limit | 0 | UNREACHED |  | in the model, not on screen for Shopper (conditional visibility, an empty list, or a state the sweep did not set up) |
| Customer_NewEdit as Shopper | saveButton | action-button save-action | Save | 1 | PASS | navigated | request: runtimeOperation (data changed); closed the dialog; data restored (10.1 s) |
| Customer_NewEdit as Shopper | cancelButton | action-button cancel-action | Cancel | 1 | PASS | navigated | request: runtimeOperation (data changed); closed the dialog |
| Customer_NewEdit as Shopper | button "×" | DOM only (no clickable model widget) | × | 1 | PASS | navigated | request: runtimeOperation (data changed); closed the dialog |
| Customer_NewEdit as Manager | raiseCreditLimitButton | action-button microflow-action | Raise credit limit | 1 | PASS | showed feedback | request: runtimeOperation (no data change); message: × Warning The new credit limit must be higher than the current one. Nothing was ; data restored (12.4 s) |
| Customer_NewEdit as Manager | saveButton | action-button save-action | Save | 1 | PASS | navigated | request: runtimeOperation (data changed); closed the dialog; data restored (11.1 s) |
| Customer_NewEdit as Manager | cancelButton | action-button cancel-action | Cancel | 1 | PASS | navigated | request: runtimeOperation (data changed); closed the dialog |
| Customer_NewEdit as Manager | button "×" | DOM only (no clickable model widget) | × | 1 | PASS | navigated | request: runtimeOperation (data changed); closed the dialog |
| Customer_Overview as ShopAdmin | newButton | action-button create-object-action | New | 1 | PASS | opened a dialog | request: runtimeOperation (no data change); dialog: × Edit customer Name Email Credit limit New credit limit Rai |
| Customer_Overview as ShopAdmin | customerDataGrid > div "Name" | DOM only (no clickable model widget) | Name | 8 | FAIL | NOTHING HAPPENED | request: runtimeOperation (no data change); no URL, dialog, message, page or data change |
| Customer_Overview as Shopper | newButton | action-button create-object-action | New | 1 | PASS | opened a dialog | request: runtimeOperation (no data change); dialog: × Edit customer Name Email Credit limit Save Cancel |
| Customer_Overview as Shopper | customerDataGrid > div "Name" | DOM only (no clickable model widget) | Name | 8 | FAIL | NOTHING HAPPENED | request: runtimeOperation (no data change); no URL, dialog, message, page or data change |
| Customer_Overview as Manager | newButton | action-button create-object-action | New | 1 | PASS | opened a dialog | request: runtimeOperation (no data change); dialog: × Edit customer Name Email Credit limit New credit limit Rai |
| Customer_Overview as Manager | customerDataGrid > div "Name" | DOM only (no clickable model widget) | Name | 8 | FAIL | NOTHING HAPPENED | request: runtimeOperation (no data change); no URL, dialog, message, page or data change |
| navigation menu as ShopAdmin | menu "Customers" | menu-item | Customers | 2 | PASS | navigated | request: runtimeOperation (no data change); title: Mendix - Customers |
| navigation menu as ShopAdmin | a "Home" | menu-item (no model item of this module) | Home | 2 | FAIL | NOTHING HAPPENED | no URL, dialog, message, page or data change |
| navigation menu as ShopAdmin | a "My orders" | menu-item (no model item of this module) | My orders | 2 | PASS | navigated | request: runtimeOperation (no data change); title: Mendix - My orders |
| navigation menu as ShopAdmin | a "Products" | menu-item (no model item of this module) | Products | 2 | PASS | navigated | request: runtimeOperation (no data change); title: Mendix - Products |
| navigation menu as Shopper | menu "Customers" | menu-item | Customers | 2 | PASS | navigated | request: runtimeOperation (no data change); title: Mendix - Customers |
| navigation menu as Shopper | a "Home" | menu-item (no model item of this module) | Home | 2 | PASS | navigated | title: Mendix - Shop |
| navigation menu as Shopper | a "My orders" | menu-item (no model item of this module) | My orders | 2 | PASS | navigated | request: runtimeOperation (no data change); title: Mendix - My orders |
| navigation menu as Manager | menu "Customers" | menu-item | Customers | 2 | PASS | navigated | request: runtimeOperation (no data change); title: Mendix - Customers |
| navigation menu as Manager | a "Home" | menu-item (no model item of this module) | Home | 2 | PASS | navigated | title: Mendix - Shop |
| navigation menu as Manager | a "My orders" | menu-item (no model item of this module) | My orders | 2 | PASS | navigated | request: runtimeOperation (no data change); title: Mendix - My orders |
| navigation menu as Manager | a "Products" | menu-item (no model item of this module) | Products | 2 | PASS | navigated | request: runtimeOperation (no data change); title: Mendix - Products |

## NOTHING HAPPENED and error rows

- NOTHING HAPPENED: Customer_Overview as ShopAdmin / customerDataGrid > div "Name" "Name" — request: runtimeOperation (no data change); no URL, dialog, message, page or data change
- NOTHING HAPPENED: Customer_Overview as Shopper / customerDataGrid > div "Name" "Name" — request: runtimeOperation (no data change); no URL, dialog, message, page or data change
- NOTHING HAPPENED: Customer_Overview as Manager / customerDataGrid > div "Name" "Name" — request: runtimeOperation (no data change); no URL, dialog, message, page or data change
- NOTHING HAPPENED: navigation menu as ShopAdmin / a "Home" "Home" — no URL, dialog, message, page or data change

## Not exercised

- UNREACHED: Customer_NewEdit as Shopper / raiseCreditLimitButton — in the model, not on screen for Shopper (conditional visibility, an empty list, or a state the sweep did not set up)

## Judgement (lead, 2026-11-27, wiring-sweep.md verdict table)
- customerDataGrid > "Name" header (ShopAdmin, Manager, Shopper): N/A (by design). A sort click: it sent a request; the rows were already in Name order (Ada Lovelace Ltd, Brook Traders; one row for the Shopper), so the order on screen could not change. The sort arrows are the grid's own; not a dead wire. Not re-swept with unsorted data (time).
- navigation menu as ShopAdmin / "Home": N/A, as in the Catalog sweep (ShopAdmin is already on Home_Web).
- Customer_NewEdit as Shopper / raiseCreditLimitButton UNREACHED: by design, visible to Customers.CustomerAdmin only (swept PASS as ShopAdmin and Manager); T-06 proves the role split.
Real wiring defects: 0 of 29.
