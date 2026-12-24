;; Row 47: the top bar as in the wireframe: your profile and, for site administrators, server administration; the name says who administers the site
(add-widget! (widget 'Platform.SNIP_TopBar 'barRight) (action-button 'profileLink "Your profile" (show-page-action 'Platform.Profile)) (list 'before (widget 'Platform.SNIP_TopBar 'signOutLink)))
(set-widget! (widget 'Platform.SNIP_TopBar 'profileLink) '(class "btn-link fw-link fw-wide") '(visible "$currentObject/IsSignedIn"))
(add-widget! (widget 'Platform.SNIP_TopBar 'barRight) (action-button 'adminLink "Server administration" (show-page-action 'Platform.SiteSettings_Edit)) (list 'before (widget 'Platform.SNIP_TopBar 'signOutLink)))
(set-widget! (widget 'Platform.SNIP_TopBar 'adminLink) '(class "btn-link fw-link fw-wide") '(visible "$currentObject/IsSignedIn and $currentObject/IsSiteAdmin"))
(add-widget! (widget 'Platform.SNIP_TopBar 'barRight) (dynamic-text 'roleText "Site administrator") (list 'before (widget 'Platform.SNIP_TopBar 'registerLink)))
(set-widget! (widget 'Platform.SNIP_TopBar 'roleText) '(class "fw-badge") '(visible "$currentObject/IsSignedIn and $currentObject/IsSiteAdmin"))
(errors 'Platform)
