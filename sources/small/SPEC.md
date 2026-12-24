# Lost & Found Desk: specification

Version 1.0. Rule numbers (BR-nn), use cases (UC-nn) and screens (SC-nn) are referred to throughout.

## 1. Purpose

Merrowby Light Rail (a fictional tram operator) keeps what passengers leave behind. Each depot has a desk where found items are registered, stored and handed back. Passengers who lost something phone the service line, where an agent writes a loss report. Today this is a set of spreadsheets, one per desk. The app replaces them.

**In scope:** found items, loss reports, reserving an item for a report, handover with a storage fee, moving items between desks, disposal of items nobody collected, categories.
**Not in scope:** taking the payment itself, e-mail or text messages, photos, printing, managing users and desks (these are demo data and need no screen), any link to another system.

## 2. Roles

| Role | Who | In short |
|---|---|---|
| Agent | Service-line staff; belong to no desk | Search found items of every desk (read only); register loss reports and look after their own |
| Clerk | Counter staff; each belongs to exactly one desk | Everything with the items of their own desk, except disposal |
| Supervisor | Responsible for all desks; belong to no desk | Everything a clerk can do, for every desk, plus disposal, waiving a fee and categories |

A user has exactly one role. Nothing is visible without signing in.

## 3. Data

Mandatory fields are marked *. Text fields are 200 characters at most, descriptions 1000. A text that holds only spaces counts as empty.

**Desk**: name*, code* (three capital letters, unique).

**Staff member**: user name*, full name*, role*, desk (clerks only).

**Category**: name* (unique, upper and lower case treated as equal), retention days* (whole number 1 to 365), base fee* (EUR 0.00 to 15.00, two decimals), valuable* (yes/no), active* (yes/no; yes when created).

**Found item**: number (set by the app, BR-01), title*, description, category*, found date*, found place*, desk*, target desk (only while In transit), state, keep-until date (set by the app, BR-03), registered by, registered at, loss report it is reserved for (none or one), disposal outcome and disposal date (only when Disposed).

**Loss report**: number (set by the app: `R-` and a serial of at least four digits, one series for all, for example `R-0007`), passenger name*, contact* (free text: phone number or e-mail), category*, description*, lost date* (not in the future), state, registered by, registered at.

**Handover** (one for each returned item): item, receiver name*, identity document seen* (one of: Passport, Identity card, Driving licence; its number is never recorded), fee calculated, fee charged, waiver reason, handed over by, handed over at.

**History line**: item, date and time, user, event (BR-14), detail text.

### States of a found item

| State | Event | Who | Condition | Next state | Effect |
|---|---|---|---|---|---|
| (none) | Register | Clerk, Supervisor | BR-02 | Stored | Number and keep-until date set |
| Stored | Edit | Clerk of the desk, Supervisor | BR-05 | Stored | |
| Stored | Reserve | Clerk of the desk, Supervisor | BR-06 | Reserved | Report becomes Matched |
| Reserved | Cancel reservation | Clerk of the desk, Supervisor | | Stored | Report becomes Open again |
| Stored | Send to other desk | Clerk of the desk, Supervisor | BR-10 | In transit | Target desk set |
| In transit | Confirm receipt | Clerk of the target desk, Supervisor | | Stored | Desk becomes the target desk; target desk emptied |
| Stored or Reserved | Hand over | Clerk of the desk, Supervisor | BR-08 | Returned | Handover written; the report, if any, becomes Returned |
| Stored | Dispose | Supervisor | BR-09 | Disposed | Outcome and today's date written |

Every combination that is not in the table is not possible.

### States of a loss report

Open (start), Matched (an item is reserved for it), Returned (that item was handed over; final), Withdrawn (final). Open to Withdrawn is done by the user who registered the report or by a supervisor (BR-12).

## 4. Business rules

**BR-01 Item number.** `<desk code>-<year>-<serial>`, for example `MIL-2026-0004`. The desk is the desk where the item is registered, the year is that of the registration date, the serial has at least four digits and counts up by one per desk and per year, starting at 0001. A refused registration uses no number. Demo items count: the next number follows the highest existing one. The number never changes, not even when the item moves to another desk.

**BR-02 Registering.** The found date is not in the future and at most 30 days before today (30 days ago is allowed, 31 is not). A clerk's item always belongs to the clerk's own desk; the clerk cannot choose. A supervisor must choose the desk. Only active categories can be chosen.

**BR-03 Keep-until date.** Found date plus the retention days of the category. The app sets it when the item is registered and again when its found date or category is changed. Users cannot type it. Changing the retention days of a category does not change the keep-until date of items that already exist.

**BR-04 Storage fee.** Let *d* be the number of days from the found date to the day of handover. If *d* is 7 or less, the fee is EUR 0.00. If *d* is 8 or more, the fee is the base fee of the category (its value at the moment of handover) plus EUR 0.50 for each started week after day 7. The fee is never more than EUR 15.00.

| d | started weeks after day 7 | base fee 2.50 | base fee 14.50 |
|---|---|---|---|
| 0 to 7 | 0 | 0.00 | 0.00 |
| 8 to 14 | 1 | 3.00 | 15.00 |
| 15 to 21 | 2 | 3.50 | 15.00 (15.50 before the maximum) |
| 22 to 28 | 3 | 4.00 | 15.00 |

**BR-05 Editing an item.** Title, description, category, found date and found place can be changed only while the item is Stored. BR-02 applies to a found date that is changed: the 30 days are counted back from the registration date. An item may keep a category that has since become inactive.

**BR-06 Reserving.** An item can be reserved for a loss report when the item is Stored, the report is Open, both have the same category, and the lost date of the report is not later than the found date of the item. An item has at most one report and a report at most one item at a time.

**BR-07 Cancelling a reservation** puts the item back to Stored and the report back to Open. Both can be reserved again.

**BR-08 Handing over.** Receiver name and identity document are mandatory. For a reserved item the receiver name starts as the passenger name of the report and can be changed (a relative may collect). An item of a valuable category can be handed over only when it is Reserved. The app shows the fee of BR-04 before the user confirms. Nobody can type another amount. If the fee at the moment of confirming differs from the fee shown (the base fee was changed meanwhile), nothing is written, the new fee is shown and the user confirms again. A supervisor can waive the fee: the fee charged becomes EUR 0.00, the fee calculated is kept, and a waiver reason is mandatory. Clerks cannot waive. When the calculated fee is EUR 0.00 there is nothing to waive.

**BR-09 Disposal.** A supervisor can dispose of an item only when it is Stored and today is later than its keep-until date (on the keep-until date itself it is not yet possible). The outcome is Donated, Sold or Destroyed. Items of a valuable category cannot be Destroyed.

**BR-10 Moving to another desk.** Only a Stored item can be sent, and only to a different desk. While In transit it still belongs to the sending desk and nobody can edit, reserve, hand over or dispose of it. Only the target desk (or a supervisor) can confirm receipt. There is no cancelling: the target desk confirms receipt and, if needed, sends the item back.

**BR-11 Who sees what.**
- *Items:* an agent sees the items of every desk and their history, but not the handover (receiver, document, fee). A clerk sees only items that belong to their own desk, in every state, and items that are In transit to their own desk. A supervisor sees all items.
- *Loss reports:* an agent sees only the reports they registered themselves. A clerk sees all Open reports, the reports they registered themselves, and reports whose reserved or returned item belongs to their desk. A supervisor sees all reports.
- *A report number on an item:* everyone who sees an item may see the number of its report, on the item and in its history. The other data of the report, and opening it, are only for users who may see that report.
- *Categories:* everyone sees category names in lists and choices; the category screen (SC-09) is for supervisors only.
- What a user may not see is not shown in lists, counts, search results or choices, and cannot be reached by an address either.

**BR-12 Loss reports.** All three roles can register a report, with an active category. The user who registered it, or a supervisor, can change its passenger name, contact, category, description and lost date, and withdraw it, only while it is Open. A corrected report may keep a category that has since become inactive; a newly chosen category must be active. Withdrawing asks for confirmation.

**BR-13 Final states.** A Returned or Disposed item and a Returned or Withdrawn report can still be read but not changed by anyone.

**BR-14 History.** Each event of an item adds exactly one history line with the time, the user who did it and the event name: `Registered`, `Edited`, `Reserved`, `Reservation cancelled`, `Sent`, `Received`, `Returned`, `Disposed`. The detail names the report number for Reserved and Reservation cancelled, the target desk for Sent, and the outcome for Disposed; for the other events it may be empty. The detail of Returned never holds receiver, document or fee. Lines are shown newest first; at equal times the later event comes first. Saving a correction without any change may or may not add an `Edited` line. Nobody can change or delete them.

**BR-15 Stale data and double clicks.** Every action checks the state at the moment it is carried out, not the state on the screen. If the item or report has meanwhile changed state so that the action is no longer allowed, the action is refused with a message that says the record has changed, and nothing is written. A handover is also refused with this message if the state of the item or its reserved report is no longer the one shown when the hand-over screen was opened. If two users save edits of the same Stored item, either the later save wins or it is refused; both are fine. Pressing a button twice quickly must not create two items, two reports or two handovers.

Whenever a rule refuses something, the user sees a message or a field marking in plain English that says what is wrong, what was typed stays on the screen, and nothing is saved. It is equally fine not to offer an action at all to a user or in a state where it is not allowed.

## 5. Use cases

| No. | Use case | Roles | Screens | Rules |
|---|---|---|---|---|
| UC-01 | Sign in and see what needs attention | all | SC-01 | BR-11 |
| UC-02 | Register a found item | Clerk, Supervisor | SC-04 | BR-01, 02, 03, 14, 15 |
| UC-03 | Search and filter found items | all | SC-02, SC-03 | BR-11 |
| UC-04 | Correct a found item | Clerk, Supervisor | SC-04 | BR-03, 05, 13 |
| UC-05 | Register, correct and withdraw a loss report | all | SC-05, SC-06 | BR-11, 12, 15 |
| UC-06 | Reserve an item for a loss report, or cancel that | Clerk, Supervisor | SC-03 | BR-06, 07 |
| UC-07 | Hand an item over and settle the fee | Clerk, Supervisor | SC-07 | BR-04, 08, 13, 15 |
| UC-08 | Send an item to another desk and confirm its receipt | Clerk, Supervisor | SC-03 | BR-10 |
| UC-09 | Dispose of items past their keep-until date | Supervisor | SC-08 | BR-09, 13 |
| UC-10 | Manage categories | Supervisor | SC-09 | BR-03, 11 |

## 6. Screens

The names are for reference; other names and other ways to divide the screens are fine as long as every use case can be done.

**SC-01 Start.** Five counts, each of them a link to the list it counts. Counts follow what the user may see (BR-11).
1. Items Stored. 2. Items Reserved. 3. Items In transit: for a clerk only those on their way *to* the clerk's own desk; for agents and supervisors all. 4. Items past their keep-until date: Stored and today later than the keep-until date. 5. Loss reports that are Open.
The list that opens holds exactly the records counted, also for count 3 of a clerk and for count 4 in every role.

**SC-02 Found items.** Table with number, title, category, found date, found place, desk, state and keep-until date; newest found date first. One search box finds items whose number, title, description or found place contains the typed text, upper and lower case treated as equal. Filters for state, category and desk (desk only for agents and supervisors; the category filter also offers inactive categories). Search and filters work together.

**SC-03 Item detail.** All fields, the reserved report, the history, and the actions the user may do now. For a returned item also the handover (not for agents). To reserve, the user chooses from a list that holds only reports that fit BR-06.

**SC-04 Register or correct an item.** Shows the keep-until date after saving at the latest.

**SC-05 Loss reports.** Table with number, passenger name, category, lost date, state and registered by; newest registration first (at equal times the higher number first); filter on state; search in number, passenger name and description, in the same way as SC-02.

**SC-06 Loss report.** All fields, and the number of the reserved or returned item if there is one and the user may see it.

**SC-07 Hand over.** Item, number of days *d*, fee, receiver, document; for supervisors the waiver.

**SC-08 Due for disposal.** Supervisor only: all Stored items past their keep-until date, oldest keep-until date first; dispose of one item at a time.

**SC-09 Categories.** Supervisor only: list, add, edit, activate and deactivate. Categories are not deleted. An inactive category cannot be chosen for new items or reports; existing ones keep it.

Amounts are shown in EUR with two decimals.
