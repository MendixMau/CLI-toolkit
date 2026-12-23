# scm-pages: forms captured, every name and text invented

The structure of each statement (form, argument order, nesting, quoting, line breaks) was taken 2026-12-23 from row
scripts of private builds on the Mendix CLI route. Every module, page, entity, widget, folder, text and comment in it is
invented; nothing here can be looked up in a build. Template names (Atlas_Core, Administration, MyFirstModule) are Mendix's.

| File | Form it holds | Pages |
|---|---|---|
| `03-folder-and-list.scm` | `(create-page! (folder 'M "…") 'P …)` and `(create-list-page! 'M.Entity … '(name P))` | Catalog.Item_Edit, Catalog.Item_Overview |
| `08-folder-variable.scm` | the container is a variable set from another variable; cut inside the last statement | Orders.Line_Edit, Orders.Order_Edit |
| `20-page-sexpr.scm` | nested create-folder!, and the page as a quoted or quasi-quoted `(page P …)` | Shop.TicketOverview, Shop.TicketQueue |
| `45-module-name-and-removal.scm` | `(create-page! 'M 'P …)`; removal of a page no script created | Base.Home |
| `60-copies.scm` | `copy-document!` into a module, a module picked from `(modules)` and a folder; `create-document!` of a layout (no page) | Orders.People_Overview, Base.Users_Overview, Orders.Order_Copy |
