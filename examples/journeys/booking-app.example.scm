;; booking-app.example.scm: the small invented app the journeys beside this file walk. Module Booking, two roles,
;; four pages, seed data written at startup. The BRD it serves: examples/brd/F101-booking-requests.brd.json.
;;
;; HOW TO APPLY, in a scratch project (never in your own app: the journeys are the example, not this app):
;;   <toolkit>/bin/init-project.sh <dir> --blank BookingDesk     then, in <dir>, declare it a small app in PROJECT.md:
;;   Build type: poc                                             (the build-ready gate refuses model changes until then)
;;   bin/mendix-serve.sh start
;;   python3 bin/mcp-call.py apply --file <this file>
;;   python3 bin/mcp-call.py apply '(save!)'
;; The three demo users are not in here, because their password would be: see examples/README.md, "Run them".

(create-module! 'Booking)
(add-module-role! 'Booking.Requester "Asks for equipment and sees their own requests")
(add-module-role! 'Booking.Approver "Sees every request and the supplier catalogue")
(add-user-role! 'Requester '(System.User Booking.Requester))
(add-user-role! 'Approver '(System.User Booking.Approver))

(add-domain! '(domain Booking
  (entities
    (Equipment (attributes (EquipmentCode String 20) (Name String 100) (Active Boolean (default "true"))))
    (BookingRequest (attributes (RequestNumber AutoNumber (default "1")) (Title String 100) (Status Enumeration Booking.ENUM_RequestStatus (default "Draft"))))
    ;; The supplier's answer. Not stored: the service owns it, so a journey over it has no rows to read back.
    (CatalogueView (attributes (LoadCount Integer (default "0"))) (persistable #f))
    (CatalogueEntry (attributes (SupplierCode String 20) (Name String 100)) (persistable #f)))
  (associations (BookingRequest_Equipment Booking.BookingRequest Booking.Equipment)
                (BookingRequest_Requester Booking.BookingRequest System.User)
                (CatalogueEntry_CatalogueView Booking.CatalogueEntry Booking.CatalogueView))
  (enumerations (ENUM_RequestStatus Draft Submitted))))
(grant! 'Booking.Equipment '(Booking.Requester Booking.Approver) 'read-only)
;; A requester reads their own requests, and changes the reason only while the request is a draft (BR-2, BR-3)
(grant! 'Booking.BookingRequest 'Booking.Requester 'read-only
  '(xpath "[Booking.BookingRequest_Requester = '[%CurrentUser%]']"))
(grant! 'Booking.BookingRequest 'Booking.Requester 'read-only
  '(xpath "[Booking.BookingRequest_Requester = '[%CurrentUser%]' and Status = 'Draft']") '(members (Title read-write)))
(grant! 'Booking.BookingRequest 'Booking.Approver 'read-only)
(grant! 'Booking.CatalogueView 'Booking.Approver 'read-only)
(grant! 'Booking.CatalogueEntry 'Booking.Approver 'read-only)

;; ---- seed: runs at every start, adds each equipment item once
(create-microflow! 'Booking
  '(microflow SUB_Equipment_Ensure (parameter Code String) (parameter Name String)
     (1 retrieve Known (from Booking.Equipment) (where "[EquipmentCode = $Code]") (first))
     (2 decision "$Known = empty" (true 3) (false 5) (caption "Not there yet?"))
     (3 create NewEquipment Booking.Equipment (set Booking.Equipment.EquipmentCode "$Code") (set Booking.Equipment.Name "$Name") (commit))
     (4 end)
     (5 end)))
(create-microflow! 'Booking
  '(microflow ASU_Booking (returns Boolean)
     (1 call Booking.SUB_Equipment_Ensure (Code "'EQ-01'") (Name "'Laser level'"))
     (2 call Booking.SUB_Equipment_Ensure (Code "'EQ-02'") (Name "'Pressure tester'"))
     (3 call Booking.SUB_Equipment_Ensure (Code "'EQ-03'") (Name "'Thermal camera'"))
     (4 end "true")))
(set-setting! 'afterStartupMicroflow 'Booking.ASU_Booking)

;; ---- the request form, opened from an equipment row: the tapped item travels in the new request
(create-page! 'Booking
  '(page Request_Overview (layout Atlas_Core.Atlas_Default) (title "Requests")
     (placeholder Main
       (dynamic-text requestTitle "Requests" h1)
       (list-view requestList (database-source Booking.BookingRequest (sort Booking.BookingRequest.RequestNumber descending))
         (dynamic-text requestText "{1}, {2}" Booking.BookingRequest.Title Booking.BookingRequest.Status)))))
(create-microflow! 'Booking
  '(microflow VAL_Request_Submit (parameter Request Booking.BookingRequest) (returns Boolean)
     (1 decision "$Request/Status = Booking.ENUM_RequestStatus.Draft" (true 2) (false 6) (caption "Still a draft?"))
     (2 decision "$Request/Title != empty and trim($Request/Title) != ''" (true 3) (false 4) (caption "Title given?"))
     (3 end "true")
     (4 feedback Request Booking.BookingRequest.Title "Say what you need it for.")
     (5 end "false")
     (6 feedback Request Booking.BookingRequest.Title "This request was submitted already.")
     (7 end "false")))
;; T-06: no page offers a second submit, so the rule is tested where it stands. A draft passes, a submitted request does not
(create-microflow! 'Booking
  '(testflow TEST_Request_SubmitOnce
     (1 create Draft Booking.BookingRequest (set Booking.BookingRequest.Title "'Test'"))
     (2 call Booking.VAL_Request_Submit (Request "$Draft") (result DraftPasses))
     (3 create Submitted Booking.BookingRequest (set Booking.BookingRequest.Title "'Test'") (set Booking.BookingRequest.Status "Booking.ENUM_RequestStatus.Submitted"))
     (4 call Booking.VAL_Request_Submit (Request "$Submitted") (result SubmittedPasses))
     (5 assert "$DraftPasses and not($SubmittedPasses)" "Expected true and false, got {1} and {2}" "toString($DraftPasses)" "toString($SubmittedPasses)")
     (6 end)))
(create-microflow! 'Booking
  '(microflow ACT_Request_Submit (parameter Request Booking.BookingRequest)
     (1 call Booking.VAL_Request_Submit (Request "$Request") (result Valid))
     (2 decision "$Valid" (true 3) (false 7) (caption "Complete?"))
     (3 change Request (set Booking.BookingRequest.Status "Booking.ENUM_RequestStatus.Submitted") (commit) (refresh))
     (4 close-page)
     (5 show-page Booking.Request_Overview)
     (6 end)
     (7 end)))
(create-page! 'Booking
  '(page Request_New (layout Atlas_Core.PopupLayout) (title "New request")
     (parameter Request Booking.BookingRequest)
     (placeholder Main
       (data-view requestView (parameter-source Request Booking.BookingRequest)
         (dynamic-text equipmentText "{1} {2}" (path Booking.BookingRequest_Equipment Booking.Equipment Booking.Equipment.EquipmentCode)
           (path Booking.BookingRequest_Equipment Booking.Equipment Booking.Equipment.Name) h4)
         (container titleContainer
           (text-box titleTextBox Booking.BookingRequest.Title (label "What do you need it for?")))
         footer
         (action-button cancelButton "Cancel" (cancel-action))
         (action-button submitButton "Submit request"
           (microflow-action Booking.ACT_Request_Submit (Request (page-parameter Request))) primary)))))
;; Room for the message under the field. Without it the message closes when the field is left, the button moves up under
;; the finger, and the first tap on Submit does nothing: T-02 went red on exactly that in the first run of this app.
;; An inline style only because this file is the whole app; in your project it is a class in the theme (.ds-field in
;; examples/stylegallery/ds.css).
(set-widget! (widget 'Booking.Request_New 'titleContainer) '(appearance (Appearance (style "min-height: 128px"))))
(create-microflow! 'Booking
  '(microflow ACT_Request_New (parameter Equipment Booking.Equipment)
     (1 create NewRequest Booking.BookingRequest (set Booking.BookingRequest_Equipment "$Equipment")
        (set Booking.BookingRequest_Requester "$currentUser"))
     (2 show-page Booking.Request_New (Request "$NewRequest"))
     (3 end)))
(create-page! 'Booking
  '(page Equipment_Overview (layout Atlas_Core.Atlas_Default) (title "Equipment")
     (placeholder Main
       (dynamic-text equipmentTitle "Equipment" h1)
       (list-view equipmentList (database-source Booking.Equipment "[Active = true()]")
         (dynamic-text equipmentName "{1} {2}" Booking.Equipment.EquipmentCode Booking.Equipment.Name)
         (action-button bookButton "Book" (microflow-action Booking.ACT_Request_New (Equipment (list-row equipmentList))) primary)))))

;; ---- the supplier catalogue: a fixed answer stands in for the service
(create-microflow! 'Booking
  '(microflow DS_CatalogueView_New (returns Booking.CatalogueView)
     (1 create View Booking.CatalogueView (set Booking.CatalogueView.LoadCount "1"))
     (2 end "$View")))
(create-microflow! 'Booking
  '(microflow DS_CatalogueEntry_List (parameter View Booking.CatalogueView) (returns (list Booking.CatalogueEntry))
     (1 create-list Entries Booking.CatalogueEntry)
     (2 create Entry1 Booking.CatalogueEntry (set Booking.CatalogueEntry.SupplierCode "'SUP-100'") (set Booking.CatalogueEntry.Name "'Moisture meter'")
        (set Booking.CatalogueEntry_CatalogueView "$View"))
     (3 change-list Entries add "$Entry1")
     (4 create Entry2 Booking.CatalogueEntry (set Booking.CatalogueEntry.SupplierCode "'SUP-200'") (set Booking.CatalogueEntry.Name "'Sound meter'")
        (set Booking.CatalogueEntry_CatalogueView "$View"))
     (5 change-list Entries add "$Entry2")
     (6 end "$Entries")))
(create-microflow! 'Booking
  '(microflow ACT_Catalogue_Refresh (parameter View Booking.CatalogueView)
     (1 change View (set Booking.CatalogueView.LoadCount "$View/LoadCount + 1") (refresh))
     (2 end)))
(create-page! 'Booking
  '(page Catalogue_Overview (layout Atlas_Core.Atlas_Default) (title "Supplier catalogue")
     (placeholder Main
       (dynamic-text catalogueTitle "Supplier catalogue" h1)
       (data-view catalogueView (microflow-source Booking.DS_CatalogueView_New)
         (dynamic-text loadText "Loaded {1} times" Booking.CatalogueView.LoadCount)
         (action-button refreshButton "Refresh" (microflow-action Booking.ACT_Catalogue_Refresh (View (expression "$currentObject"))))
         (list-view catalogueList (microflow-source Booking.DS_CatalogueEntry_List (View (expression "$currentObject")))
           (dynamic-text catalogueText "{1} {2}" Booking.CatalogueEntry.SupplierCode Booking.CatalogueEntry.Name))))))

;; ---- who may open what, home pages, menu
(for-each (lambda (d) (allow! d '(Booking.Requester)))
  '(Booking.Equipment_Overview Booking.Request_New Booking.ACT_Request_New Booking.ACT_Request_Submit))
(allow! 'Booking.Request_Overview '(Booking.Requester Booking.Approver))
(for-each (lambda (d) (allow! d '(Booking.Approver)))
  '(Booking.Catalogue_Overview Booking.DS_CatalogueView_New Booking.DS_CatalogueEntry_List Booking.ACT_Catalogue_Refresh))
(set-home-page! 'Responsive 'Booking.Equipment_Overview 'Requester)
(set-home-page! 'Responsive 'Booking.Request_Overview 'Approver)
(add-menu-item! 'Responsive "Equipment" 'Booking.Equipment_Overview)
(add-menu-item! 'Responsive "Requests" 'Booking.Request_Overview)
(add-menu-item! 'Responsive "Supplier catalogue" 'Booking.Catalogue_Overview)
