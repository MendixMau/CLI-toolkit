# Hand-over

One document per use case: UC-01 to UC-10. How to run: `RUN.md`. Test output: `docs/progress/JOURNEY.md`. Screens: `docs/looks/`.

## Not built
- **Real SSO.** Sign-in is a stand-in with eight demo users. It needs a test tenant, a client id and a redirect URL.
- Screens for users and desks, payment, e-mail, photos, printing (out of scope in the specification).

## Pages by role
| Page | Agent | Clerk | Supervisor |
|---|---|---|---|
| Start, Found items, Item, Loss reports, Loss report and its form | yes | yes | yes |
| Item form, Hand over, Reserve, Cancel reservation, Send, Confirm receipt | no | yes | yes |
| Dispose, Due for disposal, Categories | no | no | yes |

## Rules no screen can trigger
- "Your role can look at items but not change them", "Only a supervisor can dispose / waive a fee": the buttons are not offered. The server checks them; not tested.
- "The item is already at this desk": the own desk is not in the list.

## Remove before real use
- The demo users and demo data: start without `DEMO_PW` on an empty database (then nobody can sign in until SSO exists).

## Open, each with an owner
| Point | Owner |
|---|---|
| Approve the access rules (`docs/progress/ACCESS.md`): NOT approved by a person | Product owner |
| Confirm the ASSUMED decisions in `PROJECT.md` | Product owner |
| Mendix licence: the trial allows 6 sessions and stops after some hours | IT |

## Skipped, as the POC route says
Project intake interview, StyleGallery page, Mendix testflows, five-rung journey proof, stage gates. The security warnings of the check gate are the two internal tables without access rules (NumberSeries, ActionLock): no role may read them, on purpose.
