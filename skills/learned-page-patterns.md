# Page Patterns: a Page That Builds and Still Does Not Work

**Applies to:** any Mendix CLI project (forms checked on 0.9.0-beta, Mendix 11.18).
**Purpose:** the rules for a page with a list, a grid or inputs. Each fault below passes the dry run, `app check` and the
build, and a user meets it on the first day.

**Not here:** wireframe, tokens and gallery (`ui-preflight-pages.md`), headings and gaps (`design-spacing.md`), containers
side by side (`oneshot-page-structure-patterns.md`), a list that shows nothing (`empty-widget-triage.md`), building a Data
grid 2 (server skill `mendix-pages`, `references/data-grid.md`).

Tags as in `learned-microflow-patterns.md`: **RUN**, **DRY**, **FIELD**.

## 1. Someone can get there

Every new page gets its entry in the same step: a menu item for an overview, a button or row click for a detail page.
Three questions, answered per page:

1. Who opens it?
2. Does that button or menu item exist after this step?
3. May that role see both the page and the way to it?

A page with a parameter cannot be a menu item (CE1571, **DRY**). A popup as menu item is accepted and opens as a dead end
(**FIELD**). A page nobody opens is only an info line of the check (CI8445). *Failure:* pages no user could reach, found by
nobody because the tests typed the address.

A popup's title bar is its heading: no second heading in the body (`design-spacing.md` §3 has the exception).

## 2. Every role that types may write

Make this list before the page is called done. One line per input on the page, for **every role that opens the page**:

| Input (entity.attribute) | Role | Types in it, or only reads? | Right today | Change needed |
|---|---|---|---|---|
| `Desk.Line.Qty` | Counter | types | read | write on `Qty` |
| `Desk.Line.Qty` | Planner | reads | read | none |
| `Desk.TicketFilter.Txt` (non-persistable) | Planner | types | create, read | write on `Txt` |

- **"Read" today and "types" on the page is a gap.** Say the change out loud and make it in the same step as the page.
- **A non-persistable object needs write rights too**, on each attribute that has an input. Create is not write.
- Give write on that attribute only, not on the whole entity.

```scheme
(grant! 'Desk.Line 'Desk.Counter 'read-only '(members (Qty read-write)))
(grant! 'Desk.TicketFilter 'Desk.Planner 'none 'create '(members (Txt read-write)))
(list (entity-access-view 'Desk.Line) (entity-access-view 'Desk.TicketFilter))
```

Read the result with `(entity-access-view 'Desk.Line)`, which names the attribute. `(role-matrix 'Desk)` only says "write"
for the entity as a whole. **DRY**

*Failure:* the input is grey for every normal user, and works for the builder, who signed in as administrator. No check
reports it. In a trial, 9 of 9 designs missed one of the two rights: the rights table in the task said "read", so nobody
asked who types. Done when: inputs × roles listed N of N, and each typing role has typed once in the running app.

## 3. Inputs in a list

An input inside a list view can be typed in only when that list view is editable. In nested lists: **every** list view on
the path, not only the inner one.

- A new `(list-view …)` written with a text box in it becomes editable by itself. With only a **combo box** in it, it stays
  read-only, and so does an existing list view that gets an input added. **DRY**
- Read it: `(property (widget 'Desk.Line_Edit 'lines) 'editable)`. Set it: `(set-widget! (widget …) '(editable #t))`.
- Making the input itself editable does nothing.

*Failure:* the input was drawn, a click changed nothing (`aria-readonly`). **FIELD**

## 4. Every list has an order

Every list, grid and nested list on a database source has an explicit sort. Without one the database may give another
order per page of the grid: rows appear twice or never.

```scheme
(create-page! 'Desk
  '(page Ticket_Overview (layout Atlas_Core.Atlas_Default) (title "Tickets")
     (placeholder Main
       (list-view tickets (database-source Desk.Ticket (sort Desk.Ticket.Name))
         (dynamic-text ticketName "{1}" Desk.Ticket.Name)
         (list-view lines (database-source Desk.Line "[Desk.Line_Ticket = '[%CurrentObject%]']" (sort Desk.Line.Title))
           (dynamic-text lineTitle "{1}" Desk.Line.Title))))))
```

A list view on an association source cannot sort: use the constrained database source above. `createdDate` can only be
shown or sorted on when the entity stores it (CE7710). Lists sorted N of N.

## 5. A button above a grid

It acts on the grid's **selection**, not on a current row. Two steps, and the grid needs both:

```scheme
(create-page! 'Desk
  '(page Ticket_Board (layout Atlas_Core.Atlas_Default) (title "Board")
     (placeholder Main
       (container gridBar (dynamic-text boardTitle "Tickets" h1))
       (widget CustomWidget ticketGrid "com.mendix.widget.web.datagrid.Datagrid"
         (source (database-source Desk.Ticket (sort Desk.Ticket.Name))) (columns Desk.Ticket.Name Desk.Ticket.Status)))))
(set-widget-value! (widget 'Desk.Ticket_Board 'ticketGrid) "itemSelection" 'single)
(add-widget! (widget 'Desk.Ticket_Board 'gridBar)
  (action-button 'closeTicket "Close ticket" (microflow-action 'Desk.ACT_Ticket_Close '(Ticket (list-row ticketGrid)))))
```

| Wrong | Result (**DRY**) |
|---|---|
| `(list-row ticketGrid)` while the grid has no selection set | CE0115 |
| no argument | CE1571 |
| `$currentObject` | CE7823, not in scope |

Say what the button does with nothing selected. An attribute of the page's own object above the grid comes from the page
parameter, not from a bare name.

## 6. Grid details

- **Filters** sit in the grid or gallery, never as a plain text box above it. The attribute is named by the entity that
  declares it: the name of a document is `System.FileDocument.Name`, also on your own specialization.
- **Reset and export.** `DataWidgets.Reset_All_Filters` and `DataWidgets.Export_To_Excel` take the grid's widget name as a
  text. A name that does not exist passes every check (**DRY**) and the button does nothing: click both once, and again after
  a widget is renamed.
- **No grid or flex class** on the container around a data grid; it breaks the grid's own layout.
- **No list view in a grid cell.** Every cell then shows its own "Load more" and "No items". Put the list on a detail page.
- **No count over an association in a list or gallery template.** A client expression has no `count()`. Store the number on
  the row and let ONE flow recount it (never plus one), or use a view entity. Not tried again on this route.
- **A button only one role sees:** grant `execute` on its microflow to that role; the page then leaves the button out for
  the others. A sentence that names the button stays visible: reword it. Check it as each role, never as administrator, on a
  record where the granted role does see the button; otherwise the record's state hid it. *Failure: "no Reopen button"
  passed on a closed record.* (Earlier field builds; not tried again on this route.)
- **Nesting:** at most two data widgets inside each other. The third asks the database once per row of the second.
- **Widths.** *Auto-fit* only for icon and button columns: text columns shrank to 32 px. Text columns fill the rest.
- **Phone.** Shrink only text that may be cut. Numbers, dates and status labels keep their full width; the grid scrolls
  inside its card, or the phone gets cards. *Failure:* one rule that shrank every cell made 20 of 20 status labels spill
  out at 390 px. Measure per cell, at 390 and 1280. The recipe (**FIELD**; names in `<…>` come from your theme and wireframe):

```scss
.td > .td-custom-content:has(.<text-class>) { min-width: 0; }   /* may be cut */
.widget-datagrid-grid .th,
.widget-datagrid-grid .td:has(.<id-class>, .<status-class>, .<time-class>) { min-width: max-content; }
.widget-datagrid-content { overflow-x: auto; }
.widget-datagrid-grid { min-width: <grid minimum in the wireframe>; }
```

## 7. Data source

Use the object the page already has, or an association from it. A microflow source only when you filter, add up or cross
two associations. When a flow changes what such a list shows, it needs a refresh: `learned-microflow-patterns.md` §3.

- **A data view source is one association hop.** Two hops: nest a data view per hop, or a microflow source. Naming a second
  association in `(association-source …)` is refused (MML2003, or CE7710). **DRY**
- **Text at the top level of a snippet has no context object** (CE1365): give the snippet a parameter and bind to that, or wrap
  the text in a data view on `(parameter-source Ticket Desk.Ticket)`. **DRY**

## 8. Built from the specification

Go through the specification field by field, not through the picture: a prototype leaves fields out. Pick the right input
at once (choice for an enumeration, date picker for a date). Fields on the page N of N, compared with the specification.
An entity made for a form and shown on no page is a gap too.

A placeholder on a page says which plan row replaces it, in the plan and not on the screen.

## 9. A round of page fixes

1. One shared style change first, then the pages. A theme change fixes N pages; N page scripts drift.
2. Look again only at the pages that changed, N of N.
3. Four faults that came in with fix rounds, checked before the apply:

| Fault | Check |
|---|---|
| the page-width class sits on the layout, so that menu and top bar are squeezed into it | it sits on a container inside the page |
| `.d-none` loses to a class that sets `display`, and the hidden label shows | hide with conditional visibility |
| text columns on auto-fit | §6 |
| a focus ring around the first menu item on every page load | `learned-css-that-never-applied.md` |

4. A script that writes a whole page also writes its layout back. After a change of layout, fix it in the old scripts too.
   *Failure:* 4 of 7 screens lost the menu when older page scripts ran again. **FIELD**

In a hand-over, name a widget by its full path: page, section, container, widget, property.

## Done when

Per page: way in (3 of 3 answers), inputs × roles N of N, lists sorted N of N, fields N of N. Then sign in as each role that
uses the page and do its one task.
