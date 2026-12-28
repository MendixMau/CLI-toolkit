# page-checks fixtures: captured input

One field run, 2026-12-28: `bin/fast-look.sh FoodSafety` (38 pages, 6 roles, 133 visits, Mendix CLI 0.9.0-beta, axe-core 4.14.1)
on a scratch copy of a trial app about a fictional food safety office. Planted in the copy: on Holiday_Overview the title
widget is no H1, a text box has an empty label, a button has no caption, and the page title is another page's; LabLog_Overview has
an empty title; three holidays named "Test 1", "Test 2" and "lorem ipsum" were typed in the running app.

| File | Source | Edited |
|---|---|---|
| `results.jsonl` | the run's rows of 9 pages for 4 roles, byte for byte | rows left out, none changed |
| `results-no-axe.jsonl` | a second capture of 2 pages with axe-core not installed | none |
| `results-lost.jsonl` | a `--all` run of the same day with two recipes broken on purpose: Conflict_Overview waits for a grid only admin has, Audit_Overview goes to a page that does not exist; the rows of 3 pages | none |
| `inventory.json`, `meta.json` | the same run | reduced to the 9 pages; the test sets `commit` to its own HEAD |
| `Holiday_Overview.html`, `Checklist_Overview.html` | the live DOM of a planted and a clean page | scripts and svg removed; the demo users' names replaced |
| `login.html`, `Message_Box.html` | the live DOM of the sign-in page and of the home page after `/p/no-such-page` | the same |

Cases D4 to D8 change one element of the captured clean page in the test itself.
