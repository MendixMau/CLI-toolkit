(import (scheme base) (mendix))
(change-layout! 'MyFirstModule.Home_Web 'Atlas_Core.Atlas_Default)   ; the page of the runtime's own administrator, who has no role here
;; the role under the name in the top bar
(if (null? (select 'AppShell.SNIP_UserBar (selector Pages$Snippet (descendant Pages$ListView) (where (= name 'currentRoleList)))))
    (add-widget! (ref 'AppShell.SNIP_UserBar 'Snippet)
      (list-view 'currentRoleList (database-source 'Core.UserProfile "[Core.UserProfile_Account = '[%CurrentUser%]']")
        (dynamic-text 'currentUserRole "{1}" '(expression "getCaption($currentObject/Role)")))
      (list 'before (widget 'AppShell.SNIP_UserBar 'signOutButton))))
(list 'errors (map (lambda (m) (length (diagnostics m 'error))) '(AppShell Core MyFirstModule)))
