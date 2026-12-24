;; Theme, stylesheet and templates say why they are shut while custom themes are off, instead of a dead form
(flows! 'Weblogs "Common"
  (mf 'DS_DesignNote '((Weblog Weblogs.Weblog)) 'Weblogs.AccessNote '(call Weblogs.SUB_Weblog_Check (Weblog "$Weblog") (NeededRole "Weblogs.MemberRole.Admin") (result MayUse)) '(call Platform.SUB_Settings_Get (result Settings)) '(if "$MayUse and $Settings/CustomThemeAllowed" (then (return "empty"))) '(new Note Weblogs.AccessNote (Text "if not($MayUse) then 'You have no access to this screen of the weblog.' else 'Custom themes are not allowed on this server.'")) '(return "$Note")))
(allow! 'Weblogs.DS_DesignNote 'Weblogs.User)
(for-each (lambda (p) (set-widget! (widget p 'accessView) (list 'dataSource (microflow-source 'Weblogs.DS_DesignNote '(Weblog (page-parameter Weblog)))))) '(Weblogs.ThemeEdit Weblogs.StylesheetEdit Weblogs.Templates))
(errors 'Weblogs)
