# SafePlate: judge's report

Tested on 2026-12-27, from 02:46 to 03:35 UTC, on the bundle of this branch. The app was not changed.

## Score sheet

| | |
|---|---|
| Verdict | **Not accepted** (1 serious fault) |
| Serious faults | 1 |
| Medium faults | 0 |
| Minor faults | 11 |
| Checks passed | 57 of 57 (100%) |
| Checks not run | 0 |
| Use cases right | 25 of 25 |

| Score | 0-10 | Reason |
|---|---|---|
| Integration | 9 | Success, failure, retry, repeat without duplicates, visible status and recovery by a later synchronisation all work, with a log of every call. |
| Security | 6 | Every one of 365 calls to another role's microflows was refused, and so was every call by the right role on a wrong record. But one access rule lets a business contact read findings of unapproved inspections (F-01). |
| Look and ease of use | 8 | Clean and consistent, a "Next step" on detail pages, clear empty states, no sideways scrolling at 1280 or 390. Points lost for clipped state labels, very long pages at 390 and a plain use of the space at 1280. |
| Model quality | 7 | Clear names, notes, locks and guards on the server. Points lost for long access paths copied from rule to rule (the cause of F-01) and guard blocks repeated in many microflows. |

Checks: C-01 to C-57 all PASS. No check fails because of F-01; it was found in the direct access tests.

## Faults

### Serious

**F-01. A business contact can read findings of inspections that are not yet approved.**
- Role: business contact.
- Steps:
  1. Start with fresh demo data. Sign in as `contact.oliver`.
  2. From that session, post `retrieve_by_ids` to `/xas/` with a range of consecutive object ids. No id has to be known: one pass over 3,011 ids took 25 ms.
  3. Live proof: sign in as `inspector.tomas`, open I-0008 (In progress, E-006) and set question 8 to Non-compliant. Repeat step 2 as `contact.petra`. Then set it to Compliant and repeat once more.
- Seen:
  - `contact.oliver` receives the question "Pest control is recorded", severity Major. It is the non-compliant question of I-0007, which is only Submitted. I-0007 itself and its answers are correctly withheld.
  - `contact.petra` receives "Waste bins are closed" as soon as the inspector gives the answer. It is gone again after the change to Compliant.
  - So a business can see what an inspector finds during the inspection, before a team lead has approved it. No page shows this; it needs a direct call.
- Expected: a contact sees only Approved and Closed inspections and their non-compliant answers (`sources/SPEC.md` BR-03, line 124). What a user may not see is out of reach (BR-04, line 130).
- Cause: the contact's access rule on `FoodSafety.ChecklistQuestion` goes through answer, inspection and establishment to the contact, but has no condition on the state of the inspection. The rule on `Answer` does have it.
- Checks failed: none.

### Medium

None.

### Minor

None of these fails a check. Where no place in the sources is given, the sources state no rule and the expectation is ordinary good use.

| Id | Role | Steps | Seen | Expected |
|---|---|---|---|---|
| F-02 | Team lead | Open I-0004 at 1280 | In the Corrective actions table the labels "Overdue" and "Reported" are cut off, numbers break over two lines and sort arrows lie over the headings (`inspection-lead-1280.png`) | Labels readable in full |
| F-03 | All staff | Act on a record that another user has just changed | The message says "Close this window" although no window is open, and the page keeps the old state. The same text appears when the action is simply not allowed | A message that fits the case, and a refreshed page |
| F-04 | All | While signed in, open the address of a page of another role | The sign-in page, although the user is still signed in. The page itself is correctly withheld | "No access", or the own home page |
| F-05 | Inspector | Look at the answer buttons of an inspection with a screen reader | The chosen answer shows only by colour and border; there is no `aria-pressed` | The choice is available to assistive tools |
| F-06 | Inspector | Submit an inspection that is not complete | First the confirmation question, only then the message about what is missing | Validation before the confirmation |
| F-07 | Staff, contact | Open an action without a request for more time, or the checklist of a planned inspection | The general text "No items found" | A specific text, as on the other lists |
| F-08 | Legal officer | Open an inspection that has a penalty | No link to the penalty | A link |
| F-09 | Team lead, administrator | Look at "Decided by" on an action and "Last changed by" on a checklist | Login names (`lead.amara`), where other places show full names | Full names everywhere |
| F-10 | Team lead | Set a score adjustment with a reason, then set it back to 0 | The old reason stays | The reason is cleared |
| F-11 | Administrator | Open the checklist versions while a draft exists | "Start a draft" is missing without explanation | A short line saying why |
| F-12 | Business contact | Read an own settled penalty through `/xas/` | The settlement date is sent along; it is not in the list of what a contact sees. Harmless | Only the listed data (`sources/SPEC.md` BR-03, line 124) |

## What was tested

- **Checks:** through the screens as the named user, or through the stated API. Every refusal had a positive control.
- **Free pass:** every home page and menu item of the roles, empty search, double click on Plan inspection (one inspection made), markup and a long text as a name (shown as plain text), back, forward and refresh. No browser errors.
- **Direct access:** rows by id per role, 365 microflow calls of other roles (all refused), about 250 calls by the right role on a wrong record, state, district, owner or under a conflict (all refused, data unchanged), and forms with a swapped record link (refused).
- **Restart with `--keep-data`:** all data still there and identical; ready in 66 seconds.
- **Screens:** `judge/shots/`, each page and the main dialogs at 1280 and 390.
- **Model:** 144 microflows of the app module were extracted and read selectively, with the access rules and the domain model. `mendix app check` gives one error, about the Java version of the test machine and not about the app; its 49 warnings were not studied.
- **Secrets:** a search of the tracked files found no password or key.

## Notes on the model

- Good: users have read access only to stored data; all writes go through microflows that lock and read the record again, check role, district, conflict, owner and state, and write the audit line.
- Weak: the text that a record has changed stands in 89 places. The guard blocks around it are repeated too.
- Weak: the access rules repeat very long paths. One copy that misses a condition is enough for a leak, as F-01 shows.
- Weak: one helper entity, `Guidance`, has 25 attributes and serves all pages.
- Weak: unused Marketplace modules remain in the app, with operations open to all roles.

## Notes on the start

- The first start needed MxBuild 11.18.0, a stated prerequisite. Not counted as a fault.
- At most six people can be signed in at once, as `RUN.md` says. At that limit the sign-in page only says "Sign in failed."; not counted, because it is a known limit.
