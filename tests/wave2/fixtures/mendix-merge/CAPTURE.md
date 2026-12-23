# `mendix legacy merge` captures (Mendix CLI 0.9.0-beta, Mendix 11.18.0, Linux x64, 2026-12-23)

Verbatim CLI output from blank apps (`mendix app create --app-name Shop`, demo users removed, one constant
`MyFirstModule.Note` added), copied three times (base, mine, theirs), one `script run` with `(save!)` per side, then
`mendix legacy merge base/Shop.mpr mine/Shop.mpr theirs/Shop.mpr`. Read by `tests/wave2/test-mendix-merge.sh`.

| Files | MINE did | THEIRS did | merge exit, marker |
|---|---|---|---|
| `loss-*` | `User` role: `FeedbackModule.User` taken off, `ModA.Clerk` added | `User` role: `ModB.Clerk` added; security level production | 2, yes |
| `clean-*` | one menu item | one menu item; `User` role: `FeedbackModule.User` taken off | 0, no |
| `same-*` | `Note` set to "mine" | `Note` set to "theirs" | 2, yes |

- `base.json`, `<case>-mine.json` (before the merge), `-theirs.json`, `-result.json`: `mendix legacy dump-mpr <mpr> --unit-type
  'Projects$Module,Security$ProjectSecurity,Navigation$NavigationDocument,Constants$Constant'` (the whole dump is 17 MB; the
  script itself dumps everything).
- `loss-repaired.json`: the same dump after `(add-module-roles! 'User '(ModB.Clerk)) (set-security-level! 'production) (save!)` on
  the merged app.
- `<case>-merge.txt`: the merge's output. `<case>-check.txt`: `mendix app check <mine> --gnu --fail-on error` after it, exit 0 each time.
