(import (scheme base) (mendix))
(define (fld m n) (if (member n (folders m)) (folder m n) (create-folder! m n)))
(define (put-flow! m f qn spec) (if (exists? qn) (set-microflow! qn spec) (create-microflow! (fld m f) spec)))
(define (put-page! m f qn spec) (if (exists? qn) (set-page! qn spec) (create-page! (fld m f) spec)))
(define (widget-named? p n) (pair? (filter (lambda (w) (eq? (string->symbol (property w 'name)) n)) (select p (selector Pages$Page (descendant Pages$ActionButton))))))
(define (path-attr! obj key steps attr)
  (set-widget-value! obj key attr)
  (for-each (lambda (r) (transform! r (lambda (d) (with d 'entityRef (list 'DomainModels$IndirectEntityRef (cons 'steps (map (lambda (s) (list 'DomainModels$EntityRefStep (list 'association (car s)) (list 'destinationEntity (cadr s)))) steps)))))))
    (select (widget-value obj key) (selector CustomWidgets$WidgetValue (part attributeRef)))))
(put-flow! 'Core "Foundation" 'Core.SUB_Lock
  '(microflow Core.SUB_Lock
    (1 retrieve M (from Core.Mutex) (first))
    (3 decision "$M = empty" (true 4) (false 2))
    (4 create N Core.Mutex (set Core.Mutex.Tick "1") (commit))
    (5 end)
    (2 merge)
    (6 change M (set Core.Mutex.Tick "$M/Tick + 1") (commit))
    (7 end)))
(put-flow! 'Core "Foundation" 'Core.SUB_Today
  '(microflow Core.SUB_Today
    (returns DateTime)
    (1 end "trimToDaysUTC([%CurrentDateTime%])")))
(put-flow! 'Core "Foundation" 'Core.SUB_Actor
  '(microflow Core.SUB_Actor
    (returns String)
    (1 end "if $currentUser = empty then 'system' else $currentUser/Name")))
(put-flow! 'Core "Foundation" 'Core.SUB_Me
  '(microflow Core.SUB_Me
    (returns Core.UserProfile)
    (2 decision "$currentUser = empty" (true 3) (false 1))
    (3 end "empty")
    (1 merge)
    (4 retrieve Me (from Core.UserProfile) (where "[Core.UserProfile_Account = $currentUser]") (first))
    (5 end "$Me")))
(put-flow! 'Core "Foundation" 'Core.SUB_Audit
  '(microflow Core.SUB_Audit
    (parameter Kind (enum Core.ENUM_RecordKind))
    (parameter Number String)
    (parameter EventName String)
    (parameter OldState String)
    (parameter NewState String)
    (parameter Detail String)
    (1 call Core.SUB_Actor (result Actor))
    (2 create Line Core.AuditLine (set Core.AuditLine.At "[%CurrentDateTime%]") (set Core.AuditLine.UserName "$Actor") (set Core.AuditLine.RecordKind "$Kind") (set Core.AuditLine.RecordNumber "$Number") (set Core.AuditLine.EventName "$EventName") (set Core.AuditLine.OldState "$OldState") (set Core.AuditLine.NewState "$NewState") (set Core.AuditLine.Detail "$Detail") (commit))
    (3 end)))
(put-flow! 'Core "Foundation" 'Core.SUB_NextNumber
  '(microflow Core.SUB_NextNumber
    (parameter Kind String)
    (parameter Prefix String)
    (parameter Digits Integer)
    (returns String)
    (1 retrieve Cnt (from Core.Counter) (where "[Kind = $Kind]") (first))
    (2 create-variable Next Integer "1")
    (4 decision "$Cnt = empty" (true 5) (false 6))
    (5 create NewCnt Core.Counter (set Core.Counter.Kind "$Kind") (set Core.Counter.LastNumber "1") (commit) (goto 3))
    (6 change-variable Next "$Cnt/LastNumber + 1")
    (7 change Cnt (set Core.Counter.LastNumber "$Next") (commit) (goto 3))
    (3 merge)
    (8 create-variable Txt String "toString($Next)")
    (9 while "length($Txt) < $Digits"
       (10 change-variable Txt "'0' + $Txt"))
    (11 end "$Prefix + '-' + $Txt")))
(put-flow! 'Core "Foundation" 'Core.SUB_Clean
  '(microflow Core.SUB_Clean
    (parameter Text String)
    (returns String)
    (1 end "if $Text = empty then '' else trim($Text)")))
(put-flow! 'Core "Foundation" 'Core.SUB_IsWorkingDay
  '(microflow Core.SUB_IsWorkingDay
    (parameter Day DateTime)
    (returns Boolean)
    (2 decision "parseInteger(formatDateTimeUTC($Day, 'u')) > 5" (true 3) (false 1))
    (3 end "false")
    (1 merge)
    (4 retrieve H (from Core.Holiday) (where "[Day = $Day]") (first))
    (5 end "$H = empty")))
(put-flow! 'Core "Foundation" 'Core.SUB_ToWorkingDay
  '(microflow Core.SUB_ToWorkingDay
    (parameter Day DateTime)
    (returns DateTime)
    (1 create-variable D DateTime "$Day")
    (2 call Core.SUB_IsWorkingDay (Day "$D") (result Ok))
    (3 create-variable Found Boolean "$Ok")
    (4 while "not($Found)"
       (5 change-variable D "addDaysUTC($D, 1)")
       (6 call Core.SUB_IsWorkingDay (Day "$D") (result Ok2))
       (7 change-variable Found "$Ok2"))
    (8 end "$D")))
(put-flow! 'Core "Foundation" 'Core.SUB_AddWorkingDays
  '(microflow Core.SUB_AddWorkingDays
    (parameter Day DateTime)
    (parameter N Integer)
    (returns DateTime)
    (1 create-variable D DateTime "$Day")
    (2 create-variable Left Integer "$N")
    (3 while "$Left > 0"
       (4 change-variable D "addDaysUTC($D, 1)")
       (5 call Core.SUB_IsWorkingDay (Day "$D") (result Ok))
       (7 decision "$Ok" (true 8) (false 6))
       (8 change-variable Left "$Left - 1" (goto 6))
       (6 merge)
       (9 continue))
    (10 end "$D")))
(put-flow! 'Core "Foundation" 'Core.SUB_AddWorkingDaysBack
  '(microflow Core.SUB_AddWorkingDaysBack
    (parameter Day DateTime)
    (parameter N Integer)
    (returns DateTime)
    (1 create-variable D DateTime "$Day")
    (2 create-variable Left Integer "$N")
    (3 while "$Left > 0"
       (4 change-variable D "addDaysUTC($D, -1)")
       (5 call Core.SUB_IsWorkingDay (Day "$D") (result Ok))
       (7 decision "$Ok" (true 8) (false 6))
       (8 change-variable Left "$Left - 1" (goto 6))
       (6 merge)
       (9 continue))
    (10 end "$D")))
(put-flow! 'Core "Foundation" 'Core.SUB_CountWorkingDays
  '(microflow Core.SUB_CountWorkingDays
    (parameter AfterDay DateTime)
    (parameter UpTo DateTime)
    (returns Integer)
    (1 create-variable D DateTime "$AfterDay")
    (2 create-variable N Integer "0")
    (3 while "$D < $UpTo"
       (4 change-variable D "addDaysUTC($D, 1)")
       (5 call Core.SUB_IsWorkingDay (Day "$D") (result Ok))
       (7 decision "$Ok" (true 8) (false 6))
       (8 change-variable N "$N + 1" (goto 6))
       (6 merge)
       (9 continue))
    (10 end "$N")))
(put-flow! 'Core "Foundation" 'Core.SUB_HasConflict
  '(microflow Core.SUB_HasConflict
    (parameter Establishment Core.Establishment)
    (parameter Profile Core.UserProfile)
    (returns Boolean)
    (1 retrieve C (from Core.Conflict) (where "[Core.Conflict_Establishment = $Establishment and Core.Conflict_User = $Profile and IsActive = true()]") (first))
    (2 end "$C != empty")))
(put-flow! 'Core "Foundation" 'Core.SUB_MayAct
  '(microflow Core.SUB_MayAct
    (parameter Establishment Core.Establishment)
    (parameter Role (enum Core.ENUM_Role))
    (returns Boolean)
    (1 call Core.SUB_Me (result Me))
    (3 decision "$Me = empty or $Establishment = empty" (true 4) (false 2))
    (4 end "false")
    (2 merge)
    (6 decision "$Me/Role != $Role" (true 7) (false 5))
    (7 end "false")
    (5 merge)
    (8 call Core.SUB_HasConflict (Establishment "$Establishment") (Profile "$Me") (result Conflicted))
    (10 decision "$Conflicted" (true 11) (false 9))
    (11 end "false")
    (9 merge)
    (13 decision "$Role = Core.ENUM_Role.Contact" (true 14) (false 12))
    (14 retrieve Link (from Core.ContactLink) (where "[Core.ContactLink_Establishment = $Establishment and Core.ContactLink_Contact = $Me]") (first))
    (15 end "$Link != empty")
    (12 merge)
    (17 decision "$Role = Core.ENUM_Role.Lead or $Role = Core.ENUM_Role.Inspector" (true 18) (false 16))
    (18 retrieve MyDistrict (over Me Core.UserProfile_District))
    (19 retrieve ItsDistrict (over Establishment Core.Establishment_District))
    (20 end "$MyDistrict != empty and $MyDistrict = $ItsDistrict")
    (16 merge)
    (21 end "true")))
(put-flow! 'Core "Foundation" 'Core.SUB_FormId
  '(microflow Core.SUB_FormId
    (returns String)
    (1 end "formatDateTimeUTC([%CurrentDateTime%], 'yyyyMMddHHmmssSSS') + ' ' + (if $currentUser = empty then 'system' else $currentUser/Name)")))
(put-flow! 'Core "Foundation" 'Core.SUB_FormOnce
  '(microflow Core.SUB_FormOnce
    (parameter FormId String)
    (returns Boolean)
    (2 decision "$FormId = empty or $FormId = ''" (true 3) (false 1))
    (3 end "false")
    (1 merge)
    (4 retrieve Old (from Core.UsedForm) (where "[FormId = $FormId]") (first))
    (6 decision "$Old != empty" (true 7) (false 5))
    (7 end "false")
    (5 merge)
    (8 create U Core.UsedForm (set Core.UsedForm.FormId "$FormId") (commit))
    (9 end "true")))
(put-flow! 'Core "Foundation" 'Core.SUB_SayChanged
  '(microflow Core.SUB_SayChanged
    (1 show-message warning "This record has changed since you opened it, or you may no longer do this. Nothing was saved. Open the record again to see how it is now.")
    (2 end)))
(put-flow! 'Core "Foundation" 'Core.SUB_Settings
  '(microflow Core.SUB_Settings
    (returns Core.Settings)
    (1 retrieve S (from Core.Settings) (first))
    (2 end "$S")))
(put-flow! 'Core "Foundation" 'Core.TEST_WorkingDays
  '(testflow Core.TEST_WorkingDays
    (1 create-variable Thu DateTime "dateTimeUTC(2026, 12, 24)")
    (2 call Core.SUB_AddWorkingDays (Day "$Thu") (N "2") (result A))
    (3 assert "$A = dateTimeUTC(2026, 12, 28)" "2 working days after Thursday 24 Dec is Monday 28 Dec")
    (4 call Core.SUB_ToWorkingDay (Day "dateTimeUTC(2026, 12, 26)") (result B))
    (5 assert "$B = dateTimeUTC(2026, 12, 28)" "Saturday moves to Monday")
    (6 call Core.SUB_ToWorkingDay (Day "$Thu") (result C))
    (7 assert "$C = $Thu" "a working day stays")
    (8 call Core.SUB_CountWorkingDays (AfterDay "dateTimeUTC(2026, 12, 18)") (UpTo "$Thu") (result N))
    (9 assert "$N = 4" "18 Dec (Friday) to 24 Dec is 4 working days, got {1}" "toString($N)")
    (10 call Core.SUB_AddWorkingDays (Day "dateTimeUTC(2027, 7, 14)") (N "1") (result H))
    (11 assert "$H = dateTimeUTC(2027, 7, 16)" "15 July 2027 is a holiday")
    (12 call Core.SUB_AddWorkingDays (Day "dateTimeUTC(2026, 12, 31)") (N "1") (result Y))
    (13 assert "$Y = dateTimeUTC(2027, 1, 1)" "across the year boundary")
    (14 end)))
(list 'errors (map (lambda (m) (length (diagnostics m 'error))) '(Core Inspections Enforcement)))
