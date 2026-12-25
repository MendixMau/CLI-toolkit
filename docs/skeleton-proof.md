7 of 7 skeleton steps proven

Proven on the real slice "a team lead adds an establishment", after the three modules were built and not before the first one: the
rows went through one apply per module with the check gate, and the slice was then used as the first journey (T-01).

1. Entity and access: Core.Establishment with a rule for each of six roles (`scripts/r02-core-domain.scm`).
2. Own microflow that writes: Core.SUB_Establishment_Save (`scripts/r04-establishments.scm`), checked by T-01 "one line each in the audit trail".
3. Page: Core.Establishment_Edit, opened from Inspections.Establishment_Overview; opened in the browser by T-01.
4. Menu item: Establishments, clicked by T-01 as `lead.amara`.
5. Demo user signed in: `lead.amara`, `inspector.elke`, `auditor.selma` in T-01.
6. Gate: `check` PASS with 0 errors after every row (docs/progress/GATE-LOG.tsv).
7. Journey: T-01 PASS (tests/results.jsonl). It can fail: `node tests/control.js` puts in a wrong name and a wrong menu item and both turn red.
   Screenshot: docs/looks/00-skeleton.png. Clear purpose, right order, nothing clipped, matches the design: yes to all four.
