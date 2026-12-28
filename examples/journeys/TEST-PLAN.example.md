# Test plan: booking app (example)

In a project this is `docs/progress/TEST-PLAN.md`. `node bin/journeys-run.js --plan` reads it. Requirement names every criterion
of `examples/brd/F101-booking-requests.brd.json` the journey really tests, one by one (`skills/coverage-ledger.md`). No journey
can show that nothing of the catalogue is stored (F101/useCases/1/postconditions/0): in the model its entities are not persistable.

| Id | Module | Kind | Run | Requirement | Actors | Journey | Positive control | Needs |
|---|---|---|---|---|---|---|---|---|
| T-01 | Booking | journey | | F101/useCases/0/mainFlow/0 | requester | Signs in and lands on Equipment | an approver walks it: red at home | |
| T-02 | Booking | journey | | F101/useCases/0/acceptanceCriteria/0, F101/useCases/0/acceptanceCriteria/1, F101/useCases/0/acceptanceCriteria/2, F101/useCases/0/postconditions/0, F101/useCases/0/postconditions/1 | requester, approver | Books the tapped item; the approver sees it | another row tapped: red at open; reason filled: refuse; no submit: submit; other item asked for, or a second request made: stored; unknown title: read back | |
| T-03 | Booking | journey | | F101/useCases/0/acceptanceCriteria/3 | requester | Cancels a request; nothing is stored | Submit tapped instead: red at cancel | |
| T-04 | Booking | journey | | F101/useCases/1/acceptanceCriteria/0, F101/useCases/1/acceptanceCriteria/1, F101/useCases/1/postconditions/0 | approver | Reads the supplier catalogue and refreshes it | another page opened: red at read; no Refresh: refresh | |
| T-05 | Booking | journey | | F101/useCases/0/acceptanceCriteria/4 | requester, requester2 | A second requester sees their own request and not the first one's, on the page and from the server | the first requester walks it: red at list; the app without the rule: red at list, and server finds one of the other's | |
| T-06 | Booking | testflow | bin/warm-app.sh test Booking.TEST_Request_SubmitOnce | F101/useCases/0/acceptanceCriteria/5 | | A submitted request cannot be submitted again | the status decision always true: red | |

Smoke set: T-01

Seed counts: equipment 3
