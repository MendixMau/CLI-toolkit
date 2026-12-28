# Two Mendix Apps, One Contract: a complete pair that ran

**Applies to:** any Mendix CLI project in which one of your own apps reads a record from another. Mendix 11.18, CLI
0.9.0-beta.
**Purpose:** forms and commands to copy. The reasons are in `rest-between-mendix-apps.md`, the folder and the register in
`multi-app-system.md`, a second version of the contract in `multi-app-release.md`.

Ran 2026-12-28: an order app publishes one order over REST, a stock app reads it and keeps a copy. In the browser, as a
stock keeper: the order appeared; after a cancellation in the order app the page said "Cancelled, version 2"; with the
order app stopped it kept the row and said "Orders as of ..., orders app not reachable". Names are the example's own.

**Left out on purpose:** lists, pages of results, `since`, writing back, a scheduled read, a page in the order app, single
sign-on. An order is made at startup and cancelled by calling a flow.

## 1. The system folder

`system.tsv` (TAB between the columns):

```
# name	path	role	url
order-app	order-app	publisher	http://localhost:8085
stock-app	stock-app	consumer	http://localhost:8086
```

`contracts/orders-v1.openapi.json`, the only place where the fields are written by hand. Commit it before the first row:

```json
{
  "openapi": "3.0.3",
  "info": {
    "title": "Orders",
    "version": "1.0.0",
    "description": "Owner: order-app. Pull only. A reader keeps a copy keyed on number and ignores a recordVersion not higher than the one it holds. recordVersion goes up by 1 on every change of any field here. 401 bad or missing sign-in, 404 unknown number.",
    "x-publisher": "order-app",
    "x-consumers": ["stock-app"]
  },
  "servers": [{ "url": "/rest/orders/v1" }],
  "paths": {
    "/orders/{Number}": {
      "get": {
        "operationId": "getOrder",
        "x-json-structure": "JSON_Order",
        "parameters": [{ "name": "Number", "in": "path", "required": true, "schema": { "type": "string" } }],
        "responses": {
          "200": {
            "description": "The order",
            "content": {
              "application/json": {
                "example": {
                  "contractVersion": "1.0.0",
                  "generatedAt": "2026-12-28T10:00:00.000Z",
                  "number": "ORD-0001",
                  "customer": "Northwind",
                  "state": "Open",
                  "quantity": 12,
                  "recordVersion": 1,
                  "changedAt": "2026-12-28T09:30:00.000Z"
                }
              }
            }
          },
          "401": { "description": "No or wrong sign-in" },
          "404": { "description": "Unknown number", "content": { "application/json": { "example": { "code": "not_found", "message": "No order ORD-9999" } } } }
        }
      }
    }
  }
}
```

`.gitignore`, before the first `git add`: `order-app/`, `stock-app/`, `reader.pw`, `curlrc`, one per line.

Each app: `git init`, then `bin/init-project.sh <system>/order-app --blank "OrderHub"` (and `stock-app`, "StockHub"), then its own row
scripts through `bin/row.sh apply`.

## 2. Order app, the publisher

```scheme
(import (scheme base) (mendix))
(create-module! 'Ordering)
(add-module-role! 'Ordering.Planner "")
(add-module-role! 'Ordering.Reader "Machine only: the published orders API")
(add-user-role! 'Planner '(System.User Ordering.Planner))
(add-user-role! 'OrderReader '(System.User Ordering.Reader))
(create-constant! 'Ordering 'StockReader_Password 'String "")
(add-domain! '(domain Ordering
  (entities (Order (attributes (Number String 20) (Customer String 100) (State String 20) (Quantity Integer) (RecordVersion Integer (default "1")) (ChangedAt DateTime)))
            (OrderMessage (attributes (ContractVersion String 20) (GeneratedAt DateTime) (Number String 20) (Customer String 100) (State String 20) (Quantity Integer) (RecordVersion Integer) (ChangedAt DateTime)) (persistable #f)))))
(add-validation-rule! 'Ordering.Order 'Number 'unique "This order number exists already.")
(grant! 'Ordering.Order 'Ordering.Planner 'read-write)
(grant! 'Ordering.OrderMessage 'Ordering.Reader 'read-only)
;; >>> here the output of: <toolkit>/bin/contract-check.sh form contracts/orders-v1.openapi.json getOrder <Module>
(create-export-mapping! 'Ordering
  '(export-mapping EMM_Order (structure Ordering.JSON_Order)
     (object Ordering.OrderMessage (path "(Object)") (handling parameter)
       (value ContractVersion (path "(Object)|contractVersion"))
       (value GeneratedAt (path "(Object)|generatedAt"))
       (value Number (path "(Object)|number"))
       (value Customer (path "(Object)|customer"))
       (value State (path "(Object)|state"))
       (value Quantity (path "(Object)|quantity"))
       (value RecordVersion (path "(Object)|recordVersion"))
       (value ChangedAt (path "(Object)|changedAt")))))
(create-microflow! 'Ordering
  '(microflow PRS_Order_Get (parameter Number String) (parameter HttpResponse System.HttpResponse) (returns String)
     (1 retrieve Order (from Ordering.Order) (where "[Number = $Number]") (first))
     (2 decision "$Order != empty" (true 3) (false 7) (caption "Order known?"))
     (3 create Message Ordering.OrderMessage (set Ordering.OrderMessage.ContractVersion "'1.0.0'") (set Ordering.OrderMessage.GeneratedAt "[%CurrentDateTime%]")
        (set Ordering.OrderMessage.Number "$Order/Number") (set Ordering.OrderMessage.Customer "$Order/Customer") (set Ordering.OrderMessage.State "$Order/State")
        (set Ordering.OrderMessage.Quantity "$Order/Quantity") (set Ordering.OrderMessage.RecordVersion "$Order/RecordVersion") (set Ordering.OrderMessage.ChangedAt "$Order/ChangedAt"))
     (4 export-with-mapping Body Ordering.EMM_Order Message)
     (5 change HttpResponse (set System.HttpResponse.StatusCode "200"))
     (6 end "$Body")
     (7 change HttpResponse (set System.HttpResponse.StatusCode "404"))
     (8 end "'{\"code\":\"not_found\",\"message\":\"Unknown order number\"}'")))
(create-published-rest-service! 'Ordering
  '(published-rest-service OrdersApi (location "rest/orders/v1") (version "1.0.0") (roles Ordering.Reader) (authentication basic)
     (resource orders (operation get "{Number}" Ordering.PRS_Order_Get))))
(allow! 'Ordering.PRS_Order_Get '(Ordering.Reader))
;; one change of any published field = version + 1 and a new ChangedAt
(create-microflow! 'Ordering
  '(microflow SUB_Order_Seed (returns Boolean)
     (1 retrieve Order (from Ordering.Order) (where "[Number = 'ORD-0001']") (first))
     (2 decision "$Order = empty" (true 3) (false 5) (caption "Not there yet?"))
     (3 create Order1 Ordering.Order (set Ordering.Order.Number "'ORD-0001'") (set Ordering.Order.Customer "'Northwind'") (set Ordering.Order.State "'Open'") (set Ordering.Order.Quantity "12") (set Ordering.Order.ChangedAt "[%CurrentDateTime%]") (commit))
     (4 end "true")
     (5 end "true")))
(create-microflow! 'Ordering
  '(microflow ACT_Order_Cancel
     (1 retrieve Order (from Ordering.Order) (where "[Number = 'ORD-0001']") (first))
     (2 change Order (set Ordering.Order.State "'Cancelled'") (set Ordering.Order.RecordVersion "$Order/RecordVersion + 1") (set Ordering.Order.ChangedAt "[%CurrentDateTime%]") (commit))
     (3 end)))
;; the service account: closed until the machine supplies a password
(create-microflow! 'Ordering
  '(microflow SUB_ServiceAccount_Ensure (returns Boolean)
     (1 decision "trim(@Ordering.StockReader_Password) != ''" (true 2) (false 8) (caption "Password supplied?"))
     (2 retrieve Known (from Administration.Account) (where "[Name = 'stock-reader']") (first))
     (3 decision "$Known = empty" (true 4) (false 7) (caption "Account missing?"))
     (4 retrieve Role (from System.UserRole) (where "[Name = 'OrderReader']") (first))
     (5 create Account Administration.Account (set System.User.Name "'stock-reader'") (set Administration.Account.FullName "'Stock app, reads orders'") (set System.User.Password "@Ordering.StockReader_Password") (set System.UserRoles "$Role") (commit))
     (6 end "true")
     (7 end "true")
     (8 log warning "'Ordering'" "Service account stock-reader stays closed: constant StockReader_Password is empty")
     (9 end "true")))
(create-microflow! 'Ordering
  '(microflow ASU_Ordering (returns Boolean)
     (1 call Ordering.SUB_ServiceAccount_Ensure (result Ready))
     (2 call Ordering.SUB_Order_Seed (result Seeded))
     (3 end "$Ready and $Seeded")))
(set-setting! 'afterStartupMicroflow 'Ordering.ASU_Ordering)
```

## 3. Stock app, the reader

```scheme
(import (scheme base) (mendix))
(create-module! 'Stock)
(add-module-role! 'Stock.Keeper "")
(add-user-role! 'Keeper '(System.User Stock.Keeper))
(add-module-roles! 'Administrator '(Stock.Keeper))
(add-module-roles! 'User '(Stock.Keeper))
(create-constant! 'Stock 'OrderApi_Url 'String "http://localhost:8085/rest/orders/v1")
(create-constant! 'Stock 'OrderApi_User 'String "stock-reader")
(create-constant! 'Stock 'OrderApi_Password 'String "")
(add-domain! '(domain Stock
  (entities (OrderMessage (attributes (ContractVersion String 20) (GeneratedAt DateTime) (Number String 20) (Customer String 100) (State String 20) (Quantity Integer) (RecordVersion Integer) (ChangedAt DateTime)) (persistable #f))
            (OrderCopy (attributes (Number String 20) (Customer String 100) (State String 20) (Quantity Integer) (RecordVersion Integer) (ChangedAt DateTime) (AsOf DateTime)))
            (OrderFeed (attributes (OrderNumber String 20) (LastSuccessAt DateTime) (SourceTime DateTime) (LastError String 200) (LastErrorAt DateTime) (CredentialsRejected Boolean) (StatusText String 400))))))
(add-validation-rule! 'Stock.OrderCopy 'Number 'unique "One copy per order.")
(grant! 'Stock.OrderCopy 'Stock.Keeper 'read-only)
(grant! 'Stock.OrderFeed 'Stock.Keeper 'read-only '(members (OrderNumber read-write)))
;; >>> here the output of: <toolkit>/bin/contract-check.sh form contracts/orders-v1.openapi.json getOrder <Module>
(create-import-mapping! 'Stock
  '(import-mapping IMM_Order (structure Stock.JSON_Order)
     (object Stock.OrderMessage (path "(Object)")
       (value ContractVersion (path "(Object)|contractVersion"))
       (value GeneratedAt (path "(Object)|generatedAt"))
       (value Number (path "(Object)|number"))
       (value Customer (path "(Object)|customer"))
       (value State (path "(Object)|state"))
       (value Quantity (path "(Object)|quantity"))
       (value RecordVersion (path "(Object)|recordVersion"))
       (value ChangedAt (path "(Object)|changedAt")))))
;; the version guard: a copy only moves forward
(create-microflow! 'Stock
  '(microflow SUB_OrderCopy_Store (parameter Message Stock.OrderMessage) (returns Boolean)
     (1 retrieve Copy (from Stock.OrderCopy) (where "[Number = $Message/Number]") (first))
     (2 decision "$Copy = empty" (true 3) (false 5) (caption "First time seen?"))
     (3 create NewCopy Stock.OrderCopy (set Stock.OrderCopy.Number "$Message/Number") (set Stock.OrderCopy.Customer "$Message/Customer") (set Stock.OrderCopy.State "$Message/State") (set Stock.OrderCopy.Quantity "$Message/Quantity") (set Stock.OrderCopy.RecordVersion "$Message/RecordVersion") (set Stock.OrderCopy.ChangedAt "$Message/ChangedAt") (set Stock.OrderCopy.AsOf "$Message/GeneratedAt") (commit))
     (4 end "true")
     (5 decision "$Message/RecordVersion > $Copy/RecordVersion" (true 6) (false 8) (caption "Newer than ours?"))
     (6 change Copy (set Stock.OrderCopy.Customer "$Message/Customer") (set Stock.OrderCopy.State "$Message/State") (set Stock.OrderCopy.Quantity "$Message/Quantity") (set Stock.OrderCopy.RecordVersion "$Message/RecordVersion") (set Stock.OrderCopy.ChangedAt "$Message/ChangedAt") (set Stock.OrderCopy.AsOf "$Message/GeneratedAt") (commit))
     (7 end "true")
     (8 end "false")))
(create-microflow! 'Stock
  '(microflow SUB_Order_Fetch (parameter Feed Stock.OrderFeed) (returns Stock.OrderMessage)
     (1 call-rest get "{1}/orders/{2}" "@Stock.OrderApi_Url" "urlEncode($Feed/OrderNumber)" (header "Accept" "'application/json'") (auth "@Stock.OrderApi_User" "@Stock.OrderApi_Password") (timeout "10") (result Body string)
        (on-error custom-without-roll-back 4))
     (2 import-with-mapping Message Stock.IMM_Order Body (on-error custom-without-roll-back 7))
     (3 end "$Message")
     (4 change Feed (set Stock.OrderFeed.LastErrorAt "[%CurrentDateTime%]") (set Stock.OrderFeed.CredentialsRejected "$latestHttpResponse != empty and $latestHttpResponse/StatusCode = 401")
        (set Stock.OrderFeed.LastError "if $latestHttpResponse = empty then 'not reachable' else 'answered ' + toString($latestHttpResponse/StatusCode)"))
     (5 log warning "'Stock'" "Order {1} not read: {2}" "$Feed/OrderNumber" "$Feed/LastError")
     (6 end "empty")
     (7 change Feed (set Stock.OrderFeed.LastErrorAt "[%CurrentDateTime%]") (set Stock.OrderFeed.LastError "'answer not understood'"))
     (8 log error "'Stock'" "Order {1}: {2}" "$Feed/OrderNumber" "$latestError/Message")
     (9 end "empty")))
(create-microflow! 'Stock
  '(microflow SUB_OrderFeed_Read (parameter Feed Stock.OrderFeed)
     (1 call Stock.SUB_Order_Fetch (Feed "$Feed") (result Message))
     (2 decision "$Message != empty" (true 3) (false 6) (caption "Read?"))
     (3 call Stock.SUB_OrderCopy_Store (Message "$Message") (result Stored))
     (4 change Feed (set Stock.OrderFeed.LastSuccessAt "[%CurrentDateTime%]") (set Stock.OrderFeed.SourceTime "$Message/GeneratedAt") (set Stock.OrderFeed.LastError "empty") (set Stock.OrderFeed.LastErrorAt "empty") (set Stock.OrderFeed.CredentialsRejected "false")
        (set Stock.OrderFeed.StatusText "'Orders as of ' + formatDateTime($Message/GeneratedAt, 'yyyy-MM-dd HH:mm:ss') + (if $Stored then ', copy updated' else ', nothing new')") (commit))
     (5 end)
     (6 change Feed (set Stock.OrderFeed.StatusText "(if $Feed/SourceTime = empty then 'Never read' else 'Orders as of ' + formatDateTime($Feed/SourceTime, 'yyyy-MM-dd HH:mm:ss')) + ', orders app ' + $Feed/LastError") (commit))
     (7 end)))
(create-microflow! 'Stock
  '(microflow SUB_OrderFeed_Get (returns Stock.OrderFeed)
     (1 retrieve Feed (from Stock.OrderFeed) (first))
     (2 decision "$Feed != empty" (true 3) (false 4) (caption "Feed row there?"))
     (3 end "$Feed")
     (4 create NewFeed Stock.OrderFeed (set Stock.OrderFeed.OrderNumber "'ORD-0001'") (set Stock.OrderFeed.StatusText "'Never read'") (commit))
     (5 end "$NewFeed")))
(create-microflow! 'Stock
  '(microflow SUB_OrderFeed_ReadNow
     (1 call Stock.SUB_OrderFeed_Get (result Feed))
     (2 call Stock.SUB_OrderFeed_Read (Feed "$Feed"))
     (3 end)))
(create-microflow! 'Stock
  '(microflow ACT_OrderFeed_Read (parameter Feed Stock.OrderFeed)
     (1 call Stock.SUB_OrderFeed_Read (Feed "$Feed"))
     (2 change Feed (refresh))
     (3 end)))
(create-page! 'Stock
  '(page Order_Overview (layout Atlas_Core.Atlas_Default) (title "Orders to pick")
     (placeholder Main
       (dynamic-text pageTitle "Orders to pick" h1)
       (data-view feedView (microflow-source Stock.SUB_OrderFeed_Get)
         (text-box numberTextBox Stock.OrderFeed.OrderNumber (label "Order number"))
         (action-button readButton "Read now" (microflow-action Stock.ACT_OrderFeed_Read (Feed (expression "$currentObject"))) primary)
         (dynamic-text statusText "{1}" Stock.OrderFeed.StatusText))
       (list-view copyList (database-source Stock.OrderCopy)
         (dynamic-text copyText "{1}: {2}, {3} pieces, {4}, version {5}" Stock.OrderCopy.Number Stock.OrderCopy.Customer Stock.OrderCopy.Quantity Stock.OrderCopy.State Stock.OrderCopy.RecordVersion)))))
(for-each (lambda (d) (allow! d '(Stock.Keeper))) '(Stock.SUB_OrderFeed_Get Stock.ACT_OrderFeed_Read Stock.Order_Overview))
(set-home-page! 'Responsive 'Stock.Order_Overview)
(add-menu-item! 'Responsive "Orders to pick" 'Stock.Order_Overview)
```

The version rule as a testflow, no network. It leaves its row behind: add a step that deletes it.

```scheme
;; consumer logic without the network: first, repeat, newer, late older message
(create-microflow! 'Stock
  '(testflow TEST_OrderCopy_VersionGuard
     (1 create M Stock.OrderMessage (set Stock.OrderMessage.Number "'TEST-1'") (set Stock.OrderMessage.State "'Open'") (set Stock.OrderMessage.RecordVersion "1"))
     (2 call Stock.SUB_OrderCopy_Store (Message "$M") (result First))
     (3 call Stock.SUB_OrderCopy_Store (Message "$M") (result Repeat))
     (4 change M (set Stock.OrderMessage.State "'Cancelled'") (set Stock.OrderMessage.RecordVersion "3"))
     (5 call Stock.SUB_OrderCopy_Store (Message "$M") (result Newer))
     (6 change M (set Stock.OrderMessage.State "'Open'") (set Stock.OrderMessage.RecordVersion "2"))
     (7 call Stock.SUB_OrderCopy_Store (Message "$M") (result Late))
     (8 retrieve Copies (from Stock.OrderCopy) (where "[Number = 'TEST-1']"))
     (9 aggregate Count Count Copies)
     (10 head Copy Copies)
     (11 assert "$First and not($Repeat) and $Newer and not($Late)" "stored: first {1}, repeat {2}, newer {3}, late {4}" "toString($First)" "toString($Repeat)" "toString($Newer)" "toString($Late)")
     (12 assert "$Count = 1 and $Copy/State = 'Cancelled' and $Copy/RecordVersion = 3" "copies {1}, state {2}" "toString($Count)" "$Copy/State")
     (13 end)))
```

## 4. Ports, passwords, start

Each app gets its own ports; the order app 8085 and 8095 with the same form:

```scheme
(transform!
  (locate (ref (settings-part 'ConfigurationSettings))
    (selector ConfigurationSettings (part configurations) (where (= name 'Default))))
  (lambda (c) (with (with (with c 'runtimePortNumber 8086) 'adminPortNumber 8096) 'applicationRootUrl "http://stock-app.localhost:8086/")))
```

The password is in no file of either app. One value, given to both through the environment of their servers:

```bash
umask 077; [ -s reader.pw ] || { openssl rand -base64 18 | tr -d '\n'; printf 'x9A!\n'; } > reader.pw    # in .gitignore
IFS= read -r SHARED < reader.pw
(cd order-app && MX_Ordering_StockReader_Password=$SHARED bin/mendix-serve.sh start)
(cd stock-app && MX_Stock_OrderApi_Password=$SHARED bin/mendix-serve.sh start)
(cd order-app && bin/mcp-call.py apply '(start-app!)'); (cd stock-app && bin/mcp-call.py apply '(start-app!)')
```

## 5. Prove it

```bash
<toolkit>/bin/contract-check.sh check        # from the system folder; 2 of 2 app sides, exit 0
printf 'user = "stock-reader:%s"\n' "$(cat reader.pw)" > curlrc     # so the password is not in the process list
ask() { curl -s "$@" -o /dev/null -w '%{http_code}\n' http://localhost:8085/rest/orders/v1/orders/ORD-0001; }
ask; ask -u stock-reader:wrong; ask -K curlrc; rm -f curlrc          # 401 401 200; curlrc holds the password, so it goes
cd stock-app
bin/mcp-call.py apply "(run-microflow! 'Stock.SUB_OrderFeed_ReadNow)"
bin/mcp-call.py apply '(list (app-query "SELECT Number, State, RecordVersion FROM Stock.OrderCopy") (app-query "SELECT StatusText FROM Stock.OrderFeed"))'
```

Then change the order (`Ordering.ACT_Order_Cancel`), read again, read a third time ("nothing new"), stop the order app and
read once more. Look at the page as a demo user
with the role Keeper (`(add-demo-user! 'keeper "<password>" 'Administration.Account '(Keeper))`), not as the
administrator.

## What went wrong on the way

| Error | Cause and form |
|---|---|
| CE0290 on the export mapping | its root object needs `(handling parameter)` |
| CE7710 on `System.HttpMessage.StatusCode` | the attribute is `System.HttpResponse.StatusCode` |
| CE2729 on the home page | every user role that can land there needs a module role that may open it: `add-module-roles!` for Administrator and User |
| `delete!` refused (MML2005) | that is the list function; `(remove-element! (ref 'M.X))` removes a document |
| CE6208, only in a shell of your own | that shell has no Java 25; `bin/mendix-gate.sh check` finds it by itself |
