(import (scheme base) (mendix))
; Row 03: native tests of the working-day rule (BR-01). 25 Dec 2026 is a Friday; 15 Jul 2027 a Thursday and a holiday in the demo data.
(create-microflow! 'Core '(testflow Core.TEST_WorkingDays
 (1 call Core.SUB_WorkingDays_Add (Day "parseDateTimeUTC('2026-12-25','yyyy-MM-dd')") (Count "2") (result R1))
 (2 assert "formatDateTimeUTC($R1,'yyyy-MM-dd') = '2026-12-29'" "Expected 2026-12-29, got {1}" "formatDateTimeUTC($R1,'yyyy-MM-dd')")
 (3 call Core.SUB_WorkingDay_MoveTo (Day "parseDateTimeUTC('2026-12-26','yyyy-MM-dd')") (result R2))
 (4 assert "formatDateTimeUTC($R2,'yyyy-MM-dd') = '2026-12-28'" "Expected 2026-12-28, got {1}" "formatDateTimeUTC($R2,'yyyy-MM-dd')")
 (5 call Core.SUB_WorkingDays_Between (FromDay "parseDateTimeUTC('2026-12-25','yyyy-MM-dd')") (ToDay "parseDateTimeUTC('2027-01-04','yyyy-MM-dd')") (result R3))
 (6 assert "$R3 = 6" "Expected 6, got {1}" "toString($R3)")
 (7 create Off Core.Holiday (set Core.Holiday.HolidayDate "parseDateTimeUTC('2031-07-15','yyyy-MM-dd')") (set Core.Holiday.Name "'Test day'") (commit))
 (8 call Core.SUB_WorkingDays_Add (Day "parseDateTimeUTC('2031-07-14','yyyy-MM-dd')") (Count "1") (result R4))
 (9 assert "formatDateTimeUTC($R4,'yyyy-MM-dd') = '2031-07-16'" "Expected 2031-07-16, got {1}" "formatDateTimeUTC($R4,'yyyy-MM-dd')")
 (10 delete Off)
 (11 end)))
