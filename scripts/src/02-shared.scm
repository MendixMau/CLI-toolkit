;; Row 02: shared logic. Working days (BR-01), locks (BR-51), numbers, audit lines (BR-48), who may act (BR-03, BR-06).
(deftext TODAY "trimToDaysUTC([%CurrentDateTime%])")
(if (not (has? 'JavaAction 'Food.NewUuid))
  (begin
    (create-java-action! (fold "Java") '(java-action NewUuid (parameters) (returns String)))
    (create-java-action! (fold "Java") '(java-action ReadDemoPassword (parameters) (returns String)))
    (create-java-action! (fold "Java") '(java-action WriteTextFile (parameters (Content String) (File (Object Food.ExportFile)) (FileName String)) (returns Boolean)))))

(flow Food.SUB_WorkingDay_Is "Shared" (params (Day DateTime)) Boolean (roles)
  (retrieve Holidays (from Food.Holiday) (where "[HolidayDate = $Day]"))
  (aggregate HolidayCount Count Holidays)
  (return "$HolidayCount = 0 and formatDateTimeUTC($Day, 'u') != '6' and formatDateTimeUTC($Day, 'u') != '7'"))

(flow Food.SUB_WorkingDay_Next "Shared" (params (Day DateTime)) DateTime (roles)
  (create-variable Result DateTime "$Day")
  (call Food.SUB_WorkingDay_Is (Day "$Result") (result FirstIsWorkingDay))
  (create-variable Found Boolean "$FirstIsWorkingDay")
  (while "not($Found)"
    (change-variable Result "addDaysUTC($Result, 1)")
    (call Food.SUB_WorkingDay_Is (Day "$Result") (result IsWorkingDay))
    (change-variable Found "$IsWorkingDay"))
  (return "$Result"))

(flow Food.SUB_WorkingDay_Add "Shared" (params (Day DateTime) (Days Integer)) DateTime (roles)
  (create-variable Result DateTime "$Day")
  (create-variable Counted Integer "0")
  (while "$Counted < $Days"
    (change-variable Result "addDaysUTC($Result, 1)")
    (call Food.SUB_WorkingDay_Is (Day "$Result") (result IsWorkingDay))
    (change-variable Counted "if $IsWorkingDay then $Counted + 1 else $Counted"))
  (return "$Result"))

(flow Food.SUB_WorkingDay_Subtract "Shared" (params (Day DateTime) (Days Integer)) DateTime (roles)
  (create-variable Result DateTime "$Day")
  (create-variable Counted Integer "0")
  (while "$Counted < $Days"
    (change-variable Result "addDaysUTC($Result, -1)")
    (call Food.SUB_WorkingDay_Is (Day "$Result") (result IsWorkingDay))
    (change-variable Counted "if $IsWorkingDay then $Counted + 1 else $Counted"))
  (return "$Result"))

(flow Food.SUB_WorkingDay_Count "Shared" (params (AfterDay DateTime) (UntilDay DateTime)) Integer (roles)
  (retrieve Holidays (from Food.Holiday) (where "[HolidayDate > $AfterDay and HolidayDate <= $UntilDay]"))
  (create-variable Day DateTime "$AfterDay")
  (create-variable Counted Integer "0")
  (while "$Day < $UntilDay"
    (change-variable Day "addDaysUTC($Day, 1)")
    (find Holiday Holidays "$currentObject/HolidayDate = $Day")
    (change-variable Counted "if $Holiday = empty and formatDateTimeUTC($Day, 'u') != '6' and formatDateTimeUTC($Day, 'u') != '7' then $Counted + 1 else $Counted"))
  (return "$Counted"))

(flow Food.SUB_Lock "Shared" (params (LockKey String)) Void (roles)
  (note "Changing the lock row makes a second transaction on the same record wait until this one is finished; every flow reads its record again after this call.")
  (retrieve Lock (from Food.RecordLock) (where "[LockKey = $LockKey]") (first))
  (if "$Lock = empty"
    (then (create NewLock Food.RecordLock (set LockKey "$LockKey") (set Counter "0") (set Flip "true") (commit)))
    (else (change Lock (set Flip "not($Lock/Flip)") (commit)))))

(flow Food.SUB_Number_Next "Shared" (params (Prefix String) (Digits Integer)) String (roles)
  (create-variable Key String "'number-' + $Prefix")
  (call Food.SUB_Lock (LockKey "$Key"))
  (retrieve Lock (from Food.RecordLock) (where "[LockKey = $Key]") (first))
  (change Lock (set Counter "$Lock/Counter + 1") (commit))
  (create-variable Text String "toString($Lock/Counter)")
  (return "$Prefix + '-' + (if length($Text) < $Digits then substring('0000', 0, $Digits - length($Text)) else '') + $Text"))

(flow Food.SUB_Me "Shared" (params) Food.UserProfile (roles)
  (retrieve Me (from Food.UserProfile) (where "[Food.UserProfile_User = $currentUser]") (first))
  (return "$Me"))

(flow Food.SUB_Audit "Shared" (params (Kind (enum Food.ENUM_RecordKind)) (RecordNumber String) (Event String) (OldState String) (NewState String) (Detail String)) Void (roles)
  (call Food.SUB_Me (result Me))
  (create Line Food.AuditLine (set LoggedAt "[%CurrentDateTime%]") (set UserName "if $Me = empty then 'system' else $Me/UserName") (set Kind "$Kind") (set RecordNumber "$RecordNumber")
    (set Event "$Event") (set OldState "$OldState") (set NewState "$NewState") (set Detail "$Detail") (commit)))

(flow Food.SUB_Conflict_IsActive "Shared" (params (Establishment Food.Establishment) (User Food.UserProfile)) Boolean (roles)
  (retrieve Conflicts (from Food.Conflict) (where "[Food.Conflict_Establishment = $Establishment and Food.Conflict_User = $User and EndDate = empty]"))
  (aggregate ConflictCount Count Conflicts)
  (return "$ConflictCount > 0"))

(flow Food.SUB_Access_MayAct "Shared" (params (Establishment Food.Establishment) (Me Food.UserProfile)) Boolean (roles)
  (note "BR-03 and BR-06: the user belongs to the district (inspector, team lead), is linked (contact) or is a legal officer, and has no active conflict.")
  (if "$Me = empty or $Establishment = empty" (then (return "false")))
  (call Food.SUB_Conflict_IsActive (Establishment "$Establishment") (User "$Me") (result HasConflict))
  (if "$HasConflict" (then (return "false")))
  (if "$Me/Role = Food.ENUM_Role.LegalOfficer" (then (return "true")))
  (if "$Me/Role = Food.ENUM_Role.BusinessContact"
    (then
      (retrieve Links (from Food.ContactLink) (where "[Food.ContactLink_Establishment = $Establishment and Food.ContactLink_Contact = $Me]"))
      (aggregate LinkCount Count Links)
      (return "$LinkCount > 0")))
  (return "($Me/Role = Food.ENUM_Role.Inspector or $Me/Role = Food.ENUM_Role.TeamLead) and $Me/Food.UserProfile_District/Food.District/Name = $Establishment/Food.Establishment_District/Food.District/Name"))

(flow Food.SUB_Establishment_Lock "Shared" (params (Establishment Food.Establishment)) Void (roles)
  (call Food.SUB_Lock (LockKey "$Establishment/Code")))
(diagnostics 'Food 'error)
