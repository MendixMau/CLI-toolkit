;; field-groups.scm: after ../ui-kit/field-app.scm. Two menu groups and a page on the top bar layout (Mendix allows 2 menu levels there, CE0549).
(add-menu-item! 'Responsive "Supplier list" 'MyFirstModule.Request_Overview "Administration")
(add-menu-item! 'Responsive "Cost centres" 'MyFirstModule.Request_Overview "Administration")
(add-menu-item! 'Responsive "Archive" 'MyFirstModule.Request_Overview "Reports")
(create-list-page! 'MyFirstModule.Request 'Atlas_Core.Atlas_TopBar '(name Request_TopBar) '(title "Top bar") '(attributes Number Title Status))
(allow! 'MyFirstModule.Request_TopBar '(MyFirstModule.User))
(set-menu-item-target! 'Responsive "Suppliers" 'MyFirstModule.Request_TopBar)
