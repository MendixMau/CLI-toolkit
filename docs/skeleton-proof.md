7 of 7 skeleton steps proven

The slice is UC-02 (add an establishment): entity `Establishment`, flow `ACT_Establishment_Save`, pages `Establishment_Overview`
and `Establishment_Edit`, one menu item, the demo user of a team lead. It was built by rows 2, 3, 4 and 7.

| # | Step | Evidence |
|---|---|---|
| 1 | Dry run, apply, save, check at 0 errors | `docs/progress/GATE-LOG.tsv`, `04-establishments` PASS |
| 2 | The app runs | `bin/warm-app.sh up`: http://localhost:8080 answers, sign-in page 200 |
| 3 | Demo data and demo users load | 17 users, 7 establishments, 10 inspections, 52 answers after a start with fresh data |
| 4 | Journey T-02 passes | 4 of 4 steps PASS, `tests/results.jsonl` |
| 5 | The control fails | the same journey with a renamed menu item: FAIL, `menu: no visible, uncovered menu item` |
| 6 | Data | `1 Establishment where Code = 'E-008'`, name `Lantern Noodle House`, address `6 Lamp Street` |
| 7 | Look | `docs/looks/00-skeleton.png` |

Look, four questions. Does it follow the design system: yes, tokens, cards and badges of `design/ds.css`. Is the next action clear:
yes, one primary button. Is something cut or overlapping: no at 1280 and 390. Does it differ from the wireframe: contacts show the
full name only, because a user name of another account is not readable for these roles.
