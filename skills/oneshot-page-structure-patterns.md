# Page Structure Patterns: Containers, Direction and Blocks

**Applies to:** any Mendix CLI project (forms checked on 0.9.0-beta, Mendix 11.18, Atlas).
**Purpose:** make a page look laid out at the first try, instead of a stack of widgets. Also the repair guide when texts run
together, buttons stack, or a page reads as one grey block.

**Not here:** gaps and the page header (`design-spacing.md` owns the numbers), classes and tokens (`ui-preflight-pages.md`),
colours and badges (the project's own theme).

**No check sees any of this.** Dry run, `app check`, build and `(page-view …)` say nothing about a direction that is
missing. Only the rendered page does.

## The rule

**A container with two or more widgets in it has no safe default direction.** Leave it out and they stack under each other
without a gap; it takes nothing from its parent. So every such container says how its children lie.

## Five decisions per page

1. **The layout, on purpose.** Two pages of one module on two layouts look like two apps, and nothing reports it. Take the
   layout of the project's shell; compare with `(page-view 'Desk.Other_Page)`. *Failure:* each page took over the layout
   of whatever page was copied.
2. **The header texts.** Crumb, title and subtitle each get a container, or one container around the group that has a
   direction. *Failure:* title, subtitle and status on one line without a space.
3. **One technique for siblings.** Side by side goes with a layout grid (columns with widths) or with *Flex container* on
   the container. Both are fine. Not fine: a filter group with a direction next to a button group without one; the
   filters lie in a row and the buttons stack.
4. **A card per block.** Every part the wireframe draws as its own section (a box, a line, a section heading) gets a card:
   the project's own card class if the design system has one, else the Atlas *Card style*. *Failure:* four blocks with only
   a gap between them read as one wall of text. The other way is wrong too: no card around something the wireframe does
   not set apart.
5. **Space.** First the scale of `design-spacing.md`, then an own class for what is left.

## The forms

```scheme
(create-page! 'Desk
  '(page Ticket_Detail (layout Atlas_Core.Atlas_Default) (parameter Ticket Desk.Ticket) (title "Ticket")
     (placeholder Main
       (data-view ticketView (parameter-source Ticket Desk.Ticket)
         (container headerBlock
           (dynamic-text ticketTitle "{1}" Desk.Ticket.Name h1)
           (dynamic-text ticketNote "{1}" Desk.Ticket.Note))
         (container actionBar
           (action-button saveTicket "Save" (save-action) primary)
           (action-button cancelTicket "Cancel" (cancel-action)))))))
(set-design-property! (widget 'Desk.Ticket_Detail 'headerBlock) "Flex container" "Vertical (column)")
(set-design-property! (widget 'Desk.Ticket_Detail 'headerBlock) "Item gap" "Small")
(set-design-property! (widget 'Desk.Ticket_Detail 'headerBlock) "Card style" #t)
(set-design-property! (widget 'Desk.Ticket_Detail 'actionBar) "Flex container" "Horizontal (row)")
(set-design-property! (widget 'Desk.Ticket_Detail 'actionBar) "Item gap" "Medium")
```

The names belong to the theme of the app: read them with `(design-properties 'DivContainer)`, do not write them from
memory. A wrong option (`"Row"` for `"Horizontal (row)"`) is reported as CE6085.

## What you see, what is missing

| On the screen | Cause |
|---|---|
| widgets stacked, no gap | container with two or more children and no direction |
| one group in a row, its neighbour stacked | only one of the two has a direction |
| texts run together | no container around each text or around the group |
| the page looks like it is from another app | another layout than its sibling pages |
| everything one grey block | sections without a card |
| a class on a snippet call does nothing | a snippet call has no element of its own: put the class on a container around it |

## Done when

- Containers with two or more children: N of N have a direction.
- Sibling groups: no pair with a direction on one side only.
- Sections in the wireframe: N of N set apart on the page.
- The rendered page was looked at, at 390 and 1280. A read of the model is not a look.
