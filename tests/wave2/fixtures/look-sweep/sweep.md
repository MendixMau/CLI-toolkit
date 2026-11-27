12 of 12 elements exercised (module Requisitions; 4 page(s) from (documents 'Page 'Requisitions), 5 page/role state(s); N = every clickable model widget + every DOM-only clickable + menu items); 0 NOTHING HAPPENED, 0 error, 0 not interactable, 0 UNREACHED, 0 NOT CLICKED, 0 FAULT

VALID AT: 3b2da558c176

Instrument: bin/wiring-sweep.js (Playwright via tests/lib.js), 2026-11-27T17:39:46.922Z. Destructive clicks: --restore per-click, restore point (save-app-data! 'sweep-20261127173704), 4 restore(s).
Read as: these elements are wired to something. Not that the something is correct (skills/wiring-sweep.md).

| Page as role | Element | Kind | Text | Instances | Verdict | Effect | Observed |
|---|---|---|---|---|---|---|---|
| Requisition_Edit as Requester | saveButton | action-button save-action | Save | 1 | PASS | showed feedback | request: runtimeOperation (no data change); message: Enter a title.; data restored (10.6 s) |
| Requisition_Edit as Requester | cancelButton | action-button cancel-action | Close | 1 | PASS | navigated | request: runtimeOperation (data changed); closed the dialog |
| Requisition_Edit as Requester | submitButton | action-button microflow-action | Submit | 1 | PASS | showed feedback | request: runtimeOperation (no data change); message: × Warning Choose a department before you submit. OK; data restored (8.5 s) |
| Requisition_Edit as Requester | button "×" | DOM only (no clickable model widget) | × | 1 | PASS | navigated | request: runtimeOperation (data changed); closed the dialog |
| Approver_Home as Approver | approveButton | action-button microflow-action | Approve | 2 | PASS | changed data | request: runtimeOperation (data changed); data restored (10.4 s) |
| Approver_Home as Approver | rejectButton | action-button microflow-action | Reject | 2 | PASS | changed data | request: runtimeOperation (data changed); data restored (9.6 s) |
| Requester_Home as Requester | newButton | action-button create-object-action | New | 1 | PASS | opened a dialog | request: runtimeOperation (no data change); dialog: × Requisition Status: Draft Title Amount Department Save Clo |
| Requester_Home as Requester | editButton | action-button show-page-action | Open | 8 | PASS | opened a dialog | request: runtimeOperation (no data change); dialog: × Requisition Status: Rejected Title Amount Department Opera |
| navigation menu as Requester | menu "My requisitions" | menu-item | My requisitions | 2 | PASS | navigated | request: runtimeOperation (no data change); title: Mendix - My requisitions |
| navigation menu as Requester | menu "Departments" | menu-item | Departments | 2 | PASS | navigated | request: runtimeOperation (no data change); title: Mendix - Departments |
| navigation menu as Approver | menu "To decide" | menu-item | To decide | 2 | PASS | navigated | request: runtimeOperation (no data change); title: Mendix - Requisitions to decide |
| navigation menu as Approver | menu "Departments" | menu-item | Departments | 2 | PASS | navigated | request: runtimeOperation (no data change); title: Mendix - Departments |

## NOTHING HAPPENED and error rows

- none

## Not exercised

- none
