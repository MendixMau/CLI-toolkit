# fast-look fixtures — captured input

EssentialsBank is our own demo app, a Mendix migration of the public MIT-licensed rubyforgood/human-essentials; it is
not a client name.

Nothing here is hand-written except one derived case: test U drops Transfer_Detail's visits from the captured run and
adds the `norecipe` line look-capture.js writes for a page whose parameter has no recipe. `test-fast-look.sh` reads these files; the only runtime edit is the run's `commit`,
rewritten to the test project's own HEAD so the report's `VALID AT` resolves.

| File | Source | What the test asserts on it |
|---|---|---|
| `dom-check-2db486e.jsonl` | Speed experiment E2, final capture of EssentialsBank at 2db486e (`capture.js` + `dom-check.js`, N=8, 392 visits, 2026-12-20), verbatim | `groups`: 368 shot, 24 refused, 31 (check, page) groups, 25 of them pagerFew; J3-03, J3-01, R3-05 and the Partner_Overview 900 cut at the widths and roles E2 reported |
| `model/base/app`, `model/head/app` | EssentialsBank at 57e9bf8 and 2db486e (`git archive app/EssentialsBank.mpr app/mprcontents`), reduced by `capture-model-subset.py` to the units four pages reach (Inventory.Audit_Start, Inventory.Audit_ConfirmFinalize, Catalog.Kit_Allocate, Catalog.ItemCategory_NewEdit) plus the domain models, project security/settings and container chains; the `.mpr` is the real file with the other Unit rows deleted. Unit files are byte copies. | `diff`: 6 changed units, 2 render pages, Kit_Allocate action tier (E5's P18 result on the full model: 17 units, 6 of 52 pages) |
| `scss/2a29e8b-565ff12.diff`, `scss/files.txt`, `scss/app/theme/web/_essentials.scss` | the same repository: `git diff -U0 2a29e8b 565ff12 -- '*.scss'`, its name list, and the SCSS file at 565ff12 | the popup rule maps to the 4 popup pages; 6 mixin calls name grids the subset does not hold, so the pass goes full (on the full model the same diff maps to 19 of 51 pages, E5) |
| `run-inventory/results.jsonl`, `inventory.json`, `meta.json` | the PR's field run: `bin/fast-look.sh Inventory` on a scratch copy of EssentialsBank (13 pages, admin + staff, 1280/900/390, 63 visits, 2026-12-21); `meta.json` without its local `root` path | `report`: 13 of 13 pages with a 1280 and a 390 citation each; the look obligation reads PASS at 0/0 and FAIL on an open P2, in both layouts; five refusals |

Re-capture the model subset: `python3 capture-model-subset.py <base-app> <head-app> <out> <Page,...>`.
Screenshots are not golden input (nothing parses their pixels): the test writes 12 KB placeholders at the cited paths.
