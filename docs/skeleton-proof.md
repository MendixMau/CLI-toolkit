7 of 7 skeleton steps proven

The slice is Establishment: the first real entity of the app, not a throw-away one. Proven on 2026-12-24.

1. Entity with access: `Core.Establishment`, rows in `scripts/02-roles-core-domain.scm`; `(entity-access-view 'Core.Establishment)` shows read rights with a row rule per role.
2. Own microflow: `Core.ACT_Establishment_Save`, `(microflow-view …)`; it creates and commits.
3. Page served: `/dist/pages/Core.Establishment_Overview.js` answers 200.
4. Menu item: "Establishments" in `(navigation-view 'Responsive)`.
5. Demo user signed in: lead.amara, by journey T-02.
6. Gate: `bin/warm-app.sh check` with 0 errors (docs/progress/GATE-LOG.tsv, rows 03, 10 and 29).
7. Journey: T-02 step "add" PASS (tests/results.jsonl), screenshot docs/progress/snapshots/scenarios/T-02-T-02-add-pass.png opened.
