# `mendix legacy merge` captures (Mendix CLI 0.9.0-beta, Mendix 11.18.0, Linux x64, 2026-12-23)

Verbatim CLI output from blank apps (`mendix app create --app-name Shop`, demo users removed, one constant
`MyFirstModule.Note` added), copied three times (base, mine, theirs), one `script run` with `(save!)` per side, then
`mendix legacy merge base/Shop.mpr mine/Shop.mpr theirs/Shop.mpr`. Read by `tests/wave2/test-mendix-merge.sh`.

| Files | MINE did | THEIRS did | merge exit, marker |
|---|---|---|---|
| `loss-*` | `User` role: `FeedbackModule.User` taken off, `ModA.Clerk` added | `User` role: `ModB.Clerk` added; security level production | 2, yes |
| `clean-*` | one menu item | one menu item; `User` role: `FeedbackModule.User` taken off | 0, no |
| `same-*` | `Note` set to "mine" | `Note` set to "theirs" | 2, yes |
| `order-*` | enumeration `Status` (A B C D) set to B A C D | set to A B D C | 2, yes |
| `order1-*` | one menu item | set to B A C D | 0, no |
| `names-*` | the four module roles of `User` in another order | in a third order | 2, yes |

- `base.json`, `<case>-mine.json` (before the merge), `-theirs.json`, `-result.json`: `mendix legacy dump-mpr <mpr> --unit-type
  'Projects$Module,Security$ProjectSecurity,Navigation$NavigationDocument,Constants$Constant'` (the whole dump is 17 MB; the
  script itself dumps everything).
- `loss-repaired.json`: the same dump after `(add-module-roles! 'User '(ModB.Clerk)) (set-security-level! 'production) (save!)` on
  the merged app.
- `<case>-merge.txt`: the merge's output. `<case>-check.txt`: `mendix app check <mine> --gnu --fail-on error` after it, exit 0 each time.
- `order-*`, `order1-*`, `names-*`: a second blank app, with the enumeration and its own `-base.json`; dumps of `Projects$Module` with
  `Enumerations$Enumeration` (`--module-names MyFirstModule`) or `Security$ProjectSecurity`.
- `order-conflicts.sqlite`, `names-conflicts.sqlite`: the merged `.mpr` itself with every `Unit` row but the conflicted one deleted and
  vacuumed; the script reads `Unit.ContentsConflicts` from it.
