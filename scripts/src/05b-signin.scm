;; Row 7 (sign-in part): Sign in goes to the sign-in page of the app
(create-javascript-action! (folder 'Platform "Common") '(javascript-action Platform.OpenAddress (parameters (address String)) (returns Void) (platform web)))
(create-microflow! (folder 'Platform "Common") '(nanoflow NAN_SignIn (1 javascript-action Platform.OpenAddress (address "'/login.html'")) (2 end)))
(allow! 'Platform.NAN_SignIn '(Platform.Guest Platform.User))
(let ((w (widget 'Platform.SNIP_TopBar 'signInLink))) (add-widget! (widget 'Platform.SNIP_TopBar 'barRight) (list 'before w) (with (action-button 'signInButton "Sign in" (nanoflow-action 'Platform.NAN_SignIn)) 'appearance '(Appearance (class "btn-link fw-link")))) (remove-element! (widget 'Platform.SNIP_TopBar 'signInLink)))
(set-widget! (widget 'Platform.SNIP_TopBar 'signInButton) '(visible "not($currentObject/IsSignedIn)"))
(create-folder! 'Entries "Editor")
(create-javascript-action! (folder 'Entries "Editor") '(javascript-action Entries.FormatText (parameters (kind String)) (returns Void) (platform web)))
(errors 'Platform 'Entries)
