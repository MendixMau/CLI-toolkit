(import (scheme base) (mendix))
; Row 48: menu, start page of auditors and the daily run at 02:00 UTC. Applied once.
(add-menu-item! 'Responsive "Dashboard" 'Oversight.Dashboard)
(add-menu-item! 'Responsive "Export" 'Oversight.Export)
(add-menu-item! 'Responsive "Daily processing" 'Oversight.DailyRun)
(set-home-page! 'Responsive 'Oversight.Dashboard 'Auditor)
(create-scheduled-event! 'Oversight 'SCE_DailyProcessing 'Oversight.SE_Daily_Process (daily-schedule 2 0) 'enabled)
