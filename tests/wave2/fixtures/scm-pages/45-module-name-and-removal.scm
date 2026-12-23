(create-page! 'Core 'Home 'Atlas_Core.Atlas_Default
(import (scheme base) (mendix))
;; Row 45b — QA minor: MyFirstModule.User (template role) out of the Administrator user role; its only page, the unused
;; template Home_Web, goes with it.
(define ur (car (select (car (documents 'ProjectSecurity)) (selector ProjectSecurity (part userRoles) (where (= name 'Administrator))))))
(define roles (cdr (assq 'moduleRoles (cdr (element ur 1)))))
(transform! ur (lambda (d) (with d 'moduleRoles (filter (lambda (r) (not (eq? (qualified-name r) 'MyFirstModule.User))) roles))))
(remove-element! (ref 'MyFirstModule.Home_Web))
(remove-element! (ref 'MyFirstModule.User))
(list (project-diagnostics 'error))
