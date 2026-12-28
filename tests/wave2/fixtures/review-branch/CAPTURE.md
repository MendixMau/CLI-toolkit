# `mendix legacy diff` capture (Mendix CLI 0.9.0-beta, Mendix 11.18.0, Linux x64, 2026-12-28)

Read by `tests/wave2/test-review-branch.sh`. A blank app (`mendix app create --app-name Shop`) with one module `Orders` made
through `mendix script run` with `(save!)`, committed as the base; then these changes, committed as the branch:

- the Clerk rule on `Orders.Order`: limit `[Total < 1000]` taken off, delete allowed, `Total` read to read and write
- attribute `Note` removed, saved, and added again (String 50); attribute `Paid` added
- `SUB_Total` renamed `SUB_Order_Total` (called by `ACT_Order_Close`), `SUB_Old` removed, `SUB_Check` moved to a new folder
  `Checks`, `SUB_New` added and opened to Clerk, `ACT_Order_Close` opened to Manager
- the default of constant `ApiKey` changed, a demo user with a password added (both values invented here)
- the documentation of a JavaScript action in the Marketplace module `WebActions` changed

| File | What |
|---|---|
| `changes.json` | verbatim output of `mendix legacy diff base/app/Shop.mpr head/app/Shop.mpr changes.json` on the two whole apps, exit 0 |
| `base/`, `head/` | the two models reduced to the units in that list and the units that contain them: the other `.mxunit` files and their rows in the `.mpr` were taken out (17 MB each). What is left is byte for byte what the CLI saved |

## `made-again/`: a second capture, for steps made again, values that must not be shown, and data loss

Same CLI, Mendix version and day. A blank app with one module `Vault`, and on the branch, through `mendix script run`:

- `ACT_Lock`: four steps replaced with `(change-step! ...)`: a change, a variable named Password, a REST call (address with a key and
  with a user, three headers), a log message that became a message on the screen
- `SUB_Order`: the three items of one change in another order, nothing else; `SUB_Ask`: the whole flow written again with `set-microflow!`
- the constants and custom settings of configuration `Default`, the headers of the consumed REST service `Api`
- entity `Lock`: types and lengths of five attributes; entity `Basket`: no longer persistable

Every password, key and token in it was invented for this capture and starts with `fake`. `changes.json` is the verbatim output
of the same command (exit 0) on the two whole apps; `base/` and `head/` were reduced in the same way as above.
