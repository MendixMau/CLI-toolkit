(create-page! 'Base 'Home 'Atlas_Core.Atlas_Default
(import (scheme base) (mendix))
;; Row 45: the template's leftover page and role.
(define ur (car (select (car (documents 'ProjectSecurity)) (selector ProjectSecurity (part userRoles) (where (= name 'Administrator))))))
(transform! ur (lambda (d) (with d 'moduleRoles (filter (lambda (r) (not (eq? (qualified-name r) 'MyFirstModule.User))) roles))))
(remove-element! (ref 'MyFirstModule.Home_Web))
(remove-element! (ref 'MyFirstModule.User))
(list (project-diagnostics 'error))
