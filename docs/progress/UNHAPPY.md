# The final unhappy pass: one case per failure class, whole app, on the release package

Run: `node tests/unhappy.js [F-1 ...]` against the package that `run/start.sh` started.

| Id | Case | Main path it shows on | Requirement or rule |
|---|---|---|---|
| F-1 | Blank, spaces, wrong format, one past the column, markup | Write an entry; post a comment | F004/useCases/0/acceptanceCriteria/0, F006/useCases/0/acceptanceCriteria/1 |
| F-2 | Double click on a create and a submit; rows and mails counted | Create a weblog; post a comment | F003/useCases/1/acceptanceCriteria/2, MIGRATION-SCOPE.md section 7 (double click) |
| F-3 | The requests of an administrator and an Author sent again as a Limited member and as a visitor | Users, would be sent, entries, comments, members | F001/useCases/3/acceptanceCriteria/5, F003/useCases/8/acceptanceCriteria/0 |
| F-4 | A second tab acts on a comment and an entry that are gone | Comments; entry editor | F006/useCases/2/acceptanceCriteria/1, F004/useCases/4/acceptanceCriteria/0 |
| F-5 | Back after a save, then save again | New entry | F004/useCases/0/acceptanceCriteria/1 |
| F-6 | Addresses of closed pages as a visitor | 8 addresses | F003/useCases/8/acceptanceCriteria/0 |
| F-7 | 390 pixels wide: home and main page of three roles | Main menu, editor, administration | F007/useCases/5/acceptanceCriteria/0 |
| F-8 | Deleting a row takes that row only | Comments of an entry | F006/useCases/2/acceptanceCriteria/1 |
| F-9 | No built-in administrator with a known password, no developer page in the package | Sign in | app rule 8 |
| F-10 | 50 seeded random actions per role, no error page | visitor, Author, Admin, site administrator | house rule |

Not applicable: case 11 of the skill (two approval steps by one person): the app has no approval of two steps.
Race cases (app rule 1) run beside it as T-133: same handle, same title, same waiting comment, three times each.
