(import (scheme base) (mendix))
; User bar: full name and role of the signed-in person (must-have 1); menu items of Core
(set-page! 'AppShell.SNIP_UserBar '(snippet AppShell.SNIP_UserBar
  (list-view currentUserList (database-source Core.Profile "[id = '[%CurrentUser%]']")
    (dynamic-text currentUserName "{1}, {2}" Core.Profile.FullName Core.Profile.RoleName text))
  (action-button signOutButton "Sign out" (sign-out-action))))
(add-menu-item! 'Responsive "Administration" 'Core.Administration)
(add-menu-item! 'Responsive "Audit trail" 'Core.AuditTrail)
