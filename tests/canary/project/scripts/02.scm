(import (scheme base) (mendix))
;; Row 02: the fee rule, the save flow that uses it, and the testflow on the rule
(create-microflow! 'Desk
  '(microflow SUB_Parcel_Fee
     (parameter Parcel Desk.Parcel)
     (returns Decimal)
     (1 decision "$Parcel/Weight != empty and $Parcel/Weight > 10" (true 2) (false 3) (caption "Heavy?"))
     (2 end "12.50")
     (3 end "5.00")))
(create-microflow! 'Desk
  '(microflow ACT_Parcel_Save
     (parameter Parcel Desk.Parcel)
     (1 decision "$Parcel/Code != empty and trim($Parcel/Code) != ''" (true 4) (false 2) (caption "Code given?"))
     (2 show-message error "Enter a code.")
     (3 end)
     (4 call Desk.SUB_Parcel_Fee (Parcel "$Parcel") (result Fee))
     (5 change Parcel (set Desk.Parcel.Fee "$Fee") (commit) (refresh))
     (6 close-page)
     (7 end)))
(create-microflow! 'Desk
  '(testflow Desk.TEST_Parcel_Fee
     (1 create Heavy Desk.Parcel (set Desk.Parcel.Weight "10.01"))
     (2 call Desk.SUB_Parcel_Fee (Parcel "$Heavy") (result HeavyFee))
     (3 assert "$HeavyFee = 12.50" "Heavy: expected 12.50, got {1}" "toString($HeavyFee)")
     (4 create Edge Desk.Parcel (set Desk.Parcel.Weight "10"))
     (5 call Desk.SUB_Parcel_Fee (Parcel "$Edge") (result EdgeFee))
     (6 assert "$EdgeFee = 5.00" "10 kg: expected 5.00, got {1}" "toString($EdgeFee)")
     (7 end)))
(allow! 'Desk.ACT_Parcel_Save 'Desk.Clerk)
(list (microflow-view 'Desk.ACT_Parcel_Save) (diagnostics 'Desk 'error))
