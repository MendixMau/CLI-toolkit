;; Row 44: second look: the address of an entry as a path, Register in the bar for visitors
(add-widget! (widget 'Entries.EntryEdit 'stateCard) (dynamic-text 'addressPath "Address: {1}" '(expression "substring($currentObject/Address, max(0, find($currentObject/Address, '/p/')))")) (list 'before (widget 'Entries.EntryEdit 'addressText)))
(remove-element! (widget 'Entries.EntryEdit 'addressText))
(set-widget! (widget 'Entries.EntryEdit 'addressPath) '(name addressText) '(class "fw-meta fw-block") '(visible "$currentObject/IsSaved"))
(add-widget! (widget 'Platform.SNIP_TopBar 'barRight) (action-button 'registerLink "Register" (show-page-action 'Platform.Register)) (list 'before (widget 'Platform.SNIP_TopBar 'signInButton)))
(set-widget! (widget 'Platform.SNIP_TopBar 'registerLink) '(class "btn-link fw-link") '(visible "not($currentObject/IsSignedIn) and $currentObject/IsRegistrationOpen"))
(list (widget-names 'Platform.SNIP_TopBar) (errors 'Entries) (errors 'Platform))
