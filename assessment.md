# Assessment: SafePlate sources

| Area | Finding |
|---|---|
| Inventory | 4 files: 3 Markdown, 1 Python mock. All read whole |
| Functional | 25 use cases, 52 rules, 4 state tables, 15 screens; complete and consistent, worked examples for score and penalty |
| Data | 17 entities with mandatory marks and lengths; exact demo data with dates relative to the load day |
| Integration | One REST service with a full contract and six failure modes |
| Security | Row rules per role plus conflicts of interest that override them (BR-03, BR-06); the hardest part |
| Non-functional | Local start from a copy, embedded database, UTC everywhere; volumes not stated |

**Risks:** (1) row security with conflicts on seven entities; (2) two users at the same moment (BR-51); (3) calls to a slow laboratory inside a transaction; (4) dates relative to working days in the demo data; (5) one hidden password route for 17 demo users.
