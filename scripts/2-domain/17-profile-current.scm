(import (scheme base) (mendix))
; The %CurrentUser% token fails in a system session (start-up, scheduled event), so ask $currentUser first: empty there.
(set-microflow! 'Core.SUB_Profile_Current '(microflow SUB_Profile_Current (returns Core.Profile)
 (1 decision "$currentUser = empty" (true 2) (false 3))
 (2 end "empty")
 (3 create-variable UserName String "$currentUser/Name")
 (4 retrieve Profile (from Core.Profile) (where "[Name = $UserName]") (first))
 (5 end "$Profile")))
