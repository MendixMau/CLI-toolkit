(import (scheme base) (mendix))
;; Row 03: the overview and the edit page, the menu item and the two roles' home page
(create-page! 'Desk
  '(page Desk.Parcel_Edit
     (layout Atlas_Core.PopupLayout)
     (parameter Parcel Desk.Parcel)
     (title "Parcel")
     (placeholder Main
       (data-view parcelView (parameter-source Parcel Desk.Parcel)
         (text-box codeBox Desk.Parcel.Code "Code")
         (text-box weightBox Desk.Parcel.Weight "Weight (kg)")
         footer
         (action-button saveButton "Save" (microflow-action Desk.ACT_Parcel_Save (Parcel (page-parameter Parcel))) primary)
         (action-button cancelButton "Cancel" (cancel-action))))))
(create-page! 'Desk
  '(page Desk.Parcel_Overview
     (layout AppShell.App_Layout)
     (title "Parcels")
     (placeholder Main
       (dynamic-text heading "Parcels" h2)
       (action-button newButton "New parcel" (create-object-action Desk.Parcel Desk.Parcel_Edit) primary)
       (list-view parcelList (database-source Desk.Parcel (sort Desk.Parcel.Code descending))
         (dynamic-text parcelLine "{1} | {2}" Desk.Parcel.Code Desk.Parcel.Fee paragraph)))))
(allow! 'Desk.Parcel_Overview '(Desk.Clerk Desk.Viewer))
(allow! 'Desk.Parcel_Edit 'Desk.Clerk)
(set-home-page! 'Responsive 'Desk.Parcel_Overview 'Clerk)
(set-home-page! 'Responsive 'Desk.Parcel_Overview 'Viewer)
(list (page-view 'Desk.Parcel_Overview) (diagnostics 'Desk 'error))
