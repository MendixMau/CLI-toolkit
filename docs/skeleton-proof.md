7 of 7 skeleton steps proven

Slice: Inspection, action Plan, page Inspections with its form, nav item Inspections, demo user lead.amara. Runner: `tests/skeleton.js`.
The slice was proven on 2026-12-26 09:11 UTC, after the modules were built and not before the first one: rows 02 to 05 had used the same loop (check, start, look), but this file with its broken control was late.

1. Script and gate: rows clean, `bin/mendix-gate.sh check` 0 errors (docs/progress/GATE-LOG.tsv).
2. App up: `/login.html` 200.
3. Journey: `node tests/skeleton.js` PASS.
4. Broken control: `node tests/skeleton.js --broken` (nav item renamed) FAIL: `no visible, uncovered menu item "Inspektions"`.
5. Data: `1 Inspection where InspectionNumber = 'I-0011'`.
6. Look: `docs/looks/00-skeleton.png`. Does it look like the design: yes. Is everything readable and uncut: yes. Is the next action obvious: yes, Plan. What looks wrong: the hint under Inspector sits too close to the buttons (fixed in the next look batch).
7. Register line in PROJECT.md.
