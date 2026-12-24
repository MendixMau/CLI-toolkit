;; An unlicensed runtime stops at 6 sessions, visitors included: idle ones make room
(create-java-action! 'Platform '(java-action Platform.FreeSeats (parameters ) (returns Boolean)))
(transform! 'Platform.FreeSeats (lambda (a) (with a 'documentation "Ends the longest idle sessions when the runtime is about to reach its limit of 6 (no licence), visitors without account first, so that the next visitor gets a page instead of an error.")))
(set-microflow! 'Platform.DS_TopBar '(microflow DS_TopBar (returns Platform.TopBar) (1 java-action Platform.FreeSeats (result Freed))
  (2 call Platform.SUB_Settings_Get (result Settings)) (3 call Platform.SUB_IsSiteAdmin (result IsAdmin)) (4 retrieve Me (from System.User) (where "[id = '[%CurrentUser%]']") (first))
  (5 create Bar Platform.TopBar (set Platform.TopBar.SiteName "$Settings/SiteShortName") (set Platform.TopBar.UserName "if $Me != empty then $Me/Name else ''") (set Platform.TopBar.IsSignedIn "$Me != empty and not($Me/IsAnonymous)") (set Platform.TopBar.IsSiteAdmin "$IsAdmin") (set Platform.TopBar.IsRegistrationOpen "$Settings/RegistrationEnabled"))
  (6 end "$Bar")))
(errors 'Platform)
