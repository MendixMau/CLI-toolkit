(if (not (exists? 'Enforcement.SCE_Daily)) (create-scheduled-event! (fld 'Enforcement "DailyProcessing") 'SCE_Daily 'Enforcement.SE_Daily (daily-schedule 2 0) 'enabled))
(if (not (exists? 'Inspections.SCE_Sync)) (create-scheduled-event! (fld 'Inspections "Laboratory") 'SCE_Sync 'Inspections.SE_Sync (minutes-schedule 10) 'enabled))
