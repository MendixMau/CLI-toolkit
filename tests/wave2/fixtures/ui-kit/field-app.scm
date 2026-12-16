(import (scheme base) (mendix))
;; field-app.scm — the X3 field-proof app on top of a blank app that bin/ui-kit.sh already shaped (2026-12-16).
;; A typical HAM module: an entity with 8 columns and a status enum, a list page and a detail page made by the stock
;; forms ON THE STOCK ATLAS LAYOUT (as a build row would), 3 menu items without icons, 9 seed rows, a demo user.
;; No layout, icon or badge work here: bin/ui-starter.scm, re-run after this row, moves the pages, gives the icons and
;; the status-column badge class; the app's theme partial adds one @include ham-status line per status key.
(create-enumeration! 'MyFirstModule 'ENUM_RequestStatus '(Draft Submitted Approved Rejected Ordered))
(add-entity! 'MyFirstModule 'Request)
(add-attributes! 'MyFirstModule.Request
  '((Number String) (Title String) (Supplier String) (Department String) (Requester String) (Amount Decimal)
    (Status Enumeration MyFirstModule.ENUM_RequestStatus) (Submitted DateTime)))
(grant! 'MyFirstModule.Request 'MyFirstModule.User 'ReadWrite 'create 'delete)
(create-form-page! 'MyFirstModule.Request 'Atlas_Core.PopupLayout '(name Request_NewEdit) '(title "Request"))
(create-list-page! 'MyFirstModule.Request 'Atlas_Core.Atlas_Default '(name Request_Overview) '(title "All requests")
  '(edit-page MyFirstModule.Request_NewEdit)
  '(attributes Number Title Supplier Department Requester Amount Status Submitted))
(allow-page! 'MyFirstModule.Request_Overview '(MyFirstModule.User))
(allow-page! 'MyFirstModule.Request_NewEdit '(MyFirstModule.User))
(add-menu-item! 'Responsive "All requests" 'MyFirstModule.Request_Overview)
(add-menu-item! 'Responsive "Approvals" 'MyFirstModule.Request_Overview)
(add-menu-item! 'Responsive "Suppliers" 'MyFirstModule.Request_Overview)
(create-microflow! 'MyFirstModule
  '(microflow ASU_SeedRequests
     (returns Boolean)
     (1 retrieve Existing (from MyFirstModule.Request) (first))
     (2 decision "$Existing = empty" (true 3) (false 13))
     (3 create R1 MyFirstModule.Request (set MyFirstModule.Request.Number "'PR-01001'") (set MyFirstModule.Request.Title "'Ergonomic office chairs for the support team'") (set MyFirstModule.Request.Supplier "'Northwind Office Supplies'") (set MyFirstModule.Request.Department "'Customer Support'") (set MyFirstModule.Request.Requester "'Anna de Vries'") (set MyFirstModule.Request.Amount "2480.50") (set MyFirstModule.Request.Status "MyFirstModule.ENUM_RequestStatus.Submitted") (set MyFirstModule.Request.Submitted "[%BeginOfCurrentDay%]") (commit))
     (4 create R2 MyFirstModule.Request (set MyFirstModule.Request.Number "'PR-01002'") (set MyFirstModule.Request.Title "'Laptop refresh for finance analysts'") (set MyFirstModule.Request.Supplier "'Contoso Hardware'") (set MyFirstModule.Request.Department "'Finance'") (set MyFirstModule.Request.Requester "'Bram Jansen'") (set MyFirstModule.Request.Amount "18950.00") (set MyFirstModule.Request.Status "MyFirstModule.ENUM_RequestStatus.Approved") (set MyFirstModule.Request.Submitted "[%BeginOfCurrentDay%]") (commit))
     (5 create R3 MyFirstModule.Request (set MyFirstModule.Request.Number "'PR-01003'") (set MyFirstModule.Request.Title "'Annual licence renewal, design tools'") (set MyFirstModule.Request.Supplier "'Fabrikam Software'") (set MyFirstModule.Request.Department "'Marketing'") (set MyFirstModule.Request.Requester "'Chris Bakker'") (set MyFirstModule.Request.Amount "7200.00") (set MyFirstModule.Request.Status "MyFirstModule.ENUM_RequestStatus.Rejected") (set MyFirstModule.Request.Submitted "[%BeginOfCurrentDay%]") (commit))
     (6 create R4 MyFirstModule.Request (set MyFirstModule.Request.Number "'PR-01004'") (set MyFirstModule.Request.Title "'Standing desks, second floor'") (set MyFirstModule.Request.Supplier "'Northwind Office Supplies'") (set MyFirstModule.Request.Department "'Operations'") (set MyFirstModule.Request.Requester "'Dana Visser'") (set MyFirstModule.Request.Amount "5320.00") (set MyFirstModule.Request.Status "MyFirstModule.ENUM_RequestStatus.Ordered") (set MyFirstModule.Request.Submitted "[%BeginOfCurrentDay%]") (commit))
     (7 create R5 MyFirstModule.Request (set MyFirstModule.Request.Number "'PR-01005'") (set MyFirstModule.Request.Title "'Conference travel, spring summit'") (set MyFirstModule.Request.Supplier "'Adventure Works Travel'") (set MyFirstModule.Request.Department "'Sales'") (set MyFirstModule.Request.Requester "'Eva Smit'") (set MyFirstModule.Request.Amount "3100.00") (set MyFirstModule.Request.Status "MyFirstModule.ENUM_RequestStatus.Draft") (set MyFirstModule.Request.Submitted "[%BeginOfCurrentDay%]") (commit))
     (8 create R6 MyFirstModule.Request (set MyFirstModule.Request.Number "'PR-01006'") (set MyFirstModule.Request.Title "'Replacement network switches, data room'") (set MyFirstModule.Request.Supplier "'Contoso Hardware'") (set MyFirstModule.Request.Department "'IT Infrastructure'") (set MyFirstModule.Request.Requester "'Fleur Mulder'") (set MyFirstModule.Request.Amount "12400.00") (set MyFirstModule.Request.Status "MyFirstModule.ENUM_RequestStatus.Submitted") (set MyFirstModule.Request.Submitted "[%BeginOfCurrentDay%]") (commit))
     (9 create R7 MyFirstModule.Request (set MyFirstModule.Request.Number "'PR-01007'") (set MyFirstModule.Request.Title "'Coffee machine service contract'") (set MyFirstModule.Request.Supplier "'Woodgrove Facilities'") (set MyFirstModule.Request.Department "'Facilities'") (set MyFirstModule.Request.Requester "'Gijs de Boer'") (set MyFirstModule.Request.Amount "960.00") (set MyFirstModule.Request.Status "MyFirstModule.ENUM_RequestStatus.Approved") (set MyFirstModule.Request.Submitted "[%BeginOfCurrentDay%]") (commit))
     (10 create R8 MyFirstModule.Request (set MyFirstModule.Request.Number "'PR-01008'") (set MyFirstModule.Request.Title "'Onboarding kits, new hires Q1'") (set MyFirstModule.Request.Supplier "'Northwind Office Supplies'") (set MyFirstModule.Request.Department "'People and Culture'") (set MyFirstModule.Request.Requester "'Hanna Peters'") (set MyFirstModule.Request.Amount "1875.25") (set MyFirstModule.Request.Status "MyFirstModule.ENUM_RequestStatus.Ordered") (set MyFirstModule.Request.Submitted "[%BeginOfCurrentDay%]") (commit))
     (11 create R9 MyFirstModule.Request (set MyFirstModule.Request.Number "'PR-01009'") (set MyFirstModule.Request.Title "'Security audit, external'") (set MyFirstModule.Request.Supplier "'Litware Consulting'") (set MyFirstModule.Request.Department "'IT Infrastructure'") (set MyFirstModule.Request.Requester "'Ivo Hendriks'") (set MyFirstModule.Request.Amount "24000.00") (set MyFirstModule.Request.Status "MyFirstModule.ENUM_RequestStatus.Draft") (set MyFirstModule.Request.Submitted "[%BeginOfCurrentDay%]") (commit))
     (12 end "true")
     (13 end "true")))
(set-setting! 'afterStartupMicroflow 'MyFirstModule.ASU_SeedRequests)
(add-demo-user! 'demo_anna "@@DEMO_PW@@" 'Administration.Account 'User)
;; field run only: the app on 8096/8097 (other builds hold 8081-8093)
(transform! (locate (ref (settings-part 'ConfigurationSettings)) (selector ConfigurationSettings (part configurations) (where (= name 'Default))))
  (lambda (c) (with (with (with c 'runtimePortNumber 8096) 'adminPortNumber 8097) 'applicationRootUrl "http://localhost:8096/")))
(list (widget-names 'MyFirstModule.Request_Overview) (diagnostics-of 'MyFirstModule 'error))
