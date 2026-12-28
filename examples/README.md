# examples/

Worked examples to read and copy. One invented domain, a desk that lends out equipment, so nothing here comes from a project.
Open them when a guide sends you here; no session loads them by itself.

| Path | What it shows | Explained in |
|---|---|---|
| `brd/F101-booking-requests.brd.json` | a small complete BRD that passes the checks of `bin/brd-report.sh` | `skills/brd-generation.md` |
| `journeys/journeys.js` | five journeys, from the smallest one to a full one with a second person, and who may see what; copy the shape | `skills/journey-examples.md` |
| `journeys/controls.js` | the same walks with one thing wrong each, and the claim that must notice it | `skills/journey-examples.md` |
| `journeys/TEST-PLAN.example.md` | the plan those journeys belong to, tied to the BRD's criteria | `skills/journey-examples.md` |
| `journeys/booking-app.example.scm` | the app they walk: two roles, four pages, seed data | its own first lines |
| `stylegallery/design-system.html`, `stylegallery/ds.css` | a finished design system page: buttons, form with messages, table, empty state, figures, dialog; light and dark, desktop and phone. Some pieces are extra to the example app; the page names them. Open the file in a browser | `skills/design-artifacts.md` |

## Run them

About six minutes. In a scratch folder, never in your own app. The journeys need Playwright: use the one that is there
(`npm root -g`, or ask) with `export PLAYWRIGHT_PATH=<its folder>`; only when there is none, `npm i -D playwright` in the new app.

```bash
<toolkit>/bin/init-project.sh booking --blank BookingDesk && cd booking
echo 'Build type: poc' >> PROJECT.md                     # a declared small app: the build-ready gate lets the model change
bin/mendix-serve.sh start
python3 bin/mcp-call.py apply --file <toolkit>/examples/journeys/booking-app.example.scm
export DEMO_PW="$(python3 -c 'import secrets; print("Demo-" + secrets.token_urlsafe(12) + "-7q")')"
python3 bin/mcp-call.py apply "(begin (add-demo-user! 'requester \"$DEMO_PW\" 'Administration.Account '(Requester))
  (add-demo-user! 'requester2 \"$DEMO_PW\" 'Administration.Account '(Requester))
  (add-demo-user! 'approver \"$DEMO_PW\" 'Administration.Account '(Approver)) (set-demo-users! #t) (save!))" > /dev/null
echo '{ "requester": "requester", "requester2": "requester2", "approver": "approver" }' > tests/users.json
cp <toolkit>/examples/journeys/journeys.js <toolkit>/examples/journeys/controls.js tests/
cp <toolkit>/examples/journeys/TEST-PLAN.example.md docs/progress/TEST-PLAN.md
bin/warm-app.sh check && bin/warm-app.sh up               # http://localhost:8080
node bin/journeys-run.js                                  # 11 PASS, 0 FAIL
node tests/controls.js                                    # controls: 11 of 11 caught
bin/warm-app.sh test Booking.TEST_Request_SubmitOnce      # T-06, a testflow: 1 passed
bin/warm-app.sh down
```

**The control for T-05 is the app without the rule.** Before `down`: take the limit out, and T-05 must go red.

```bash
python3 bin/mcp-call.py apply "(begin (revoke! 'Booking.BookingRequest 'Booking.Requester)
  (grant! 'Booking.BookingRequest 'Booking.Requester 'read-only '(members (Title read-write))) (save!))"
bin/warm-app.sh up && node bin/journeys-run.js T-05       # FAIL: sees the other's true
```

The demo password is now in this app's model: throw the folder away, do not commit it.
