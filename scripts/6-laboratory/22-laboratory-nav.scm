(import (scheme base) (mendix))
(add-menu-item! 'Responsive "Laboratory log" 'Laboratory.LabLog_Overview)
(create-scheduled-event! 'Laboratory 'SCE_Lab_Synchronise 'Laboratory.SE_Lab_Synchronise (minutes-schedule 10) 'enabled)
