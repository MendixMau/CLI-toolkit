;; The same every minute and at the start: sessions of closed browsers survive a restart
(create-microflow! (folder 'Platform "Common") '(microflow SE_FreeSeats (1 java-action Platform.FreeSeats (result Freed)) (2 end)))
(create-scheduled-event! (folder 'Platform "Common") 'FreeSeats 'Platform.SE_FreeSeats (minutes-schedule 1) 'enabled)
(set-microflow! 'DemoData.ASU_Startup '(microflow ASU_Startup (note "After startup: reference data and settings when missing, then the demo data; idle sessions of the run before end") (returns Boolean) (1 retrieve AnyZone (from Platform.ZoneOption) (first)) (2 decision "$AnyZone = empty" (true 3) (false 4)) (3 java-action Platform.FillOptions (result Filled)) (4 merge) (5 call Weblogs.SUB_Themes_Load) (6 call Platform.SUB_Settings_Get (result Settings)) (7 call DemoData.ACT_Demo_Load) (8 call Platform.SE_FreeSeats) (9 end "true")))
(list (errors 'Platform) (errors 'DemoData))
