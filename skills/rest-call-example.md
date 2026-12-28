# A REST call in Mendix CLI forms: one complete example that ran

**Applies to:** any Mendix CLI project that calls a REST service and shows the answer. Mendix 11.18, CLI 0.9.0-beta.
**Purpose:** forms to copy for the call, the mapping, the error path, the test and the page. The reasons are in
`rest-integration-first-time-right.md`; this file is only the worked example.

Ran 2026-12-28 on a blank app against a small local API: a planner signed in, searched, got one row, got none, and got a
message when the service refused. Names (`Carrier`, `Route`) are the example's own. Replace the address, the JSON and the
entities; keep the shape. Dry run it through MCP `read` first.

## The script

```scheme
;; 1. Address, role, and objects: the page's filter, and one entity per JSON object. The parent owns the links
(create-module! 'Carrier)
(add-module-role! 'Carrier.Planner "")
(add-user-role! 'Planner '(System.User Carrier.Planner))
(create-constant! 'Carrier 'RouteApi_Url 'String "http://localhost:4710")
(add-domain! '(domain Carrier
  (entities (RouteFilter (attributes (Name String 100) (TotalItems Integer (default "0")) (Message String 200)) (persistable #f))
            (RoutePage (attributes) (persistable #f))
            (PageInfo (attributes (TotalItems Integer)) (persistable #f))
            (Route (attributes (Code String 20) (Name String 100) (Km Decimal)) (persistable #f)))
  (associations (RouteFilter_RoutePage Carrier.RouteFilter Carrier.RoutePage)
                (RoutePage_PageInfo Carrier.RoutePage Carrier.PageInfo)
                (RoutePage_Route Carrier.RoutePage Carrier.Route many-to-many))))
(grant! 'Carrier.RouteFilter 'Carrier.Planner 'read-only '(members (Name read-write)))
(grant! 'Carrier.RoutePage 'Carrier.Planner 'read-only)   ; the object in between: without this the list stays empty
(grant! 'Carrier.Route 'Carrier.Planner 'read-only)

;; 2. Structure from a real answer, and the mapping onto our own entities
(create-json-structure! 'Carrier 'JSON_RoutePage
  "{\"pagination\":{\"page\":1,\"pageSize\":20,\"totalItems\":2,\"totalPages\":1},\"items\":[{\"code\":\"AB1\",\"name\":\"North loop\",\"km\":12.5}]}")
(create-import-mapping! 'Carrier
  '(import-mapping IMM_RoutePage (structure Carrier.JSON_RoutePage)
     (object Carrier.RoutePage (path "(Object)")
       (object Carrier.PageInfo (path "(Object)|pagination") (association Carrier.RoutePage_PageInfo)
         (value TotalItems (path "(Object)|pagination|totalItems")))
       (object Carrier.Route (path "(Object)|items|(Object)") (association Carrier.RoutePage_Route)
         (value Code (path "(Object)|items|(Object)|code"))
         (value Name (path "(Object)|items|(Object)|name"))
         (value Km (path "(Object)|items|(Object)|km"))))))

;; 3. One flow reads the answer (testable without the network), one makes the call, one serves the page
(create-microflow! 'Carrier
  '(microflow SUB_RoutePage_Read (parameter Body String) (returns Carrier.RoutePage)
     (1 import-with-mapping RoutePage Carrier.IMM_RoutePage Body (on-error custom-without-roll-back 3))
     (2 end "$RoutePage")
     (3 log error "'Carrier'" "[3E] answer not read: {1}" "$latestError/Message")
     (4 end "empty")))
(create-microflow! 'Carrier
  '(microflow SUB_RoutePage_Fetch (parameter Name String) (returns Carrier.RoutePage)
     (1 create-variable Url String "@Carrier.RouteApi_Url + '/routes?name=' + urlEncode(if $Name = empty then '' else $Name)")
     (2 log info "'Carrier'" "[1] GET {1}" "$Url")
     (3 call-rest get "{1}" "$Url" (header "Accept" "'application/json'") (timeout "10") (result Body string)
        (on-error custom-without-roll-back 7))
     (4 log info "'Carrier'" "[2] {1} characters" "toString(length($Body))")
     (5 call Carrier.SUB_RoutePage_Read (Body "$Body") (result RoutePage))
     (6 end "$RoutePage")
     (7 log error "'Carrier'" "[2E] call failed: {1}" "$latestError/Message")
     (8 end "empty")))
(create-microflow! 'Carrier
  '(microflow SUB_RouteFilter_Fill (parameter RouteFilter Carrier.RouteFilter)
     (1 call Carrier.SUB_RoutePage_Fetch (Name "$RouteFilter/Name") (result RoutePage))
     (2 decision "$RoutePage != empty" (true 3) (false 6) (caption "Answer read?"))
     (3 retrieve PageInfo (over RoutePage Carrier.RoutePage_PageInfo))
     (4 change RouteFilter (set Carrier.RouteFilter_RoutePage "$RoutePage")
        (set Carrier.RouteFilter.TotalItems "$PageInfo/TotalItems")
        (set Carrier.RouteFilter.Message "if $PageInfo/TotalItems = 0 then 'No route matches this name.' else ''"))
     (5 end)
     (6 change RouteFilter (set Carrier.RouteFilter_RoutePage "empty") (set Carrier.RouteFilter.TotalItems "0")
        (set Carrier.RouteFilter.Message "'The route service did not answer. Try again in a minute.'"))
     (7 end)))
(create-microflow! 'Carrier
  '(microflow ACT_Route_Search (parameter RouteFilter Carrier.RouteFilter)
     (1 call Carrier.SUB_RouteFilter_Fill (RouteFilter "$RouteFilter"))
     (2 change RouteFilter (refresh))
     (3 end)))
(create-microflow! 'Carrier
  '(microflow DS_RouteFilter_New (returns Carrier.RouteFilter)
     (1 create RouteFilter Carrier.RouteFilter)
     (2 call Carrier.SUB_RouteFilter_Fill (RouteFilter "$RouteFilter"))
     (3 end "$RouteFilter")))
(create-microflow! 'Carrier
  '(microflow DS_Route_List (parameter RouteFilter Carrier.RouteFilter) (returns (list Carrier.Route))
     (1 retrieve RoutePage (over RouteFilter Carrier.RouteFilter_RoutePage))
     (2 decision "$RoutePage != empty" (true 3) (false 5) (caption "Page read?"))
     (3 retrieve Routes (over RoutePage Carrier.RoutePage_Route))
     (4 end "$Routes")
     (5 create-list NoRoutes Carrier.Route)
     (6 end "$NoRoutes")))
;; 4. The test: a captured answer, one number that tells the branches apart
(create-microflow! 'Carrier
  '(testflow TEST_RoutePage_Read
     (1 call Carrier.SUB_RoutePage_Read (Body "'{\"pagination\":{\"totalItems\":2},\"items\":[{\"code\":\"AB1\",\"name\":\"North loop\",\"km\":12.5},{\"code\":\"AB2\",\"name\":\"South loop\",\"km\":8}]}'") (result RoutePage))
     (2 assert "$RoutePage != empty" "nothing read")
     (3 retrieve PageInfo (over RoutePage Carrier.RoutePage_PageInfo))
     (4 retrieve Routes (over RoutePage Carrier.RoutePage_Route))
     (5 aggregate Count Count Routes)
     (6 assert "$Count * 100 + $PageInfo/TotalItems = 202" "Expected 202, got {1}: hundreds are rows, units the total" "toString($Count * 100 + $PageInfo/TotalItems)")
     (7 end)))
;; 5. The page
(create-page! 'Carrier
  '(page Route_Overview (layout Atlas_Core.Atlas_Default) (title "Routes")
     (placeholder Main
       (dynamic-text pageTitle "Routes" h1)
       (data-view filterView (microflow-source Carrier.DS_RouteFilter_New)
         (text-box nameTextBox Carrier.RouteFilter.Name (label "Name"))
         (action-button searchButton "Search" (microflow-action Carrier.ACT_Route_Search (RouteFilter (expression "$currentObject"))) primary)
         (dynamic-text messageText "{1}" Carrier.RouteFilter.Message)
         (dynamic-text totalText "Routes found: {1}" Carrier.RouteFilter.TotalItems)
         (list-view routeList (microflow-source Carrier.DS_Route_List (RouteFilter (expression "$currentObject")))
           (dynamic-text routeText "{1} {2}, {3} km" Carrier.Route.Code Carrier.Route.Name Carrier.Route.Km))))))
(for-each (lambda (d) (allow! d '(Carrier.Planner)))
  '(Carrier.ACT_Route_Search Carrier.DS_RouteFilter_New Carrier.DS_Route_List Carrier.Route_Overview))
(set-home-page! 'Responsive 'Carrier.Route_Overview)
(add-menu-item! 'Responsive "Routes" 'Carrier.Route_Overview)
```

Security must be on, and every user role that reaches the home page needs a module role here, or the build stops on CE2729.

## What it showed in the browser

| Service | Page |
|---|---|
| answers | `Routes found: 2`, two rows |
| answers with one match | `Routes found: 1`, one row |
| answers with nothing | `No route matches this name.` |
| refuses (503) | `The route service did not answer. Try again in a minute.` and the log line `[2E]` |

## Three faults this example really had

| Seen | Cause | Fix |
|---|---|---|
| "Routes found: 2" above an empty list; no error, the testflow green, 0 diagnostics | the role had no right on `RoutePage`, the object between the filter and the rows; its link was dropped on the way through the browser | grant every object on the path, also the ones no widget shows |
| CW0040 on the page | the data source microflow changed an object **with refresh** | the shared flow changes without refresh, the button's flow refreshes |
| `would fall through into step 5, which is a branch target` | a branch that ends by joining another one | add `(goto n)` to its last step |

The refused call was made with the link proxy (`e2e-harness-base.md`, "Unhappy-path parts"), and the empty list was only
visible to a signed-in planner: check a REST page as the role that uses it.

Not in the example: authentication (`learned-constants-and-secrets.md`), paging, and a retry. NOT RUN here: a service that
answers after the 10 s timeout.
