;; After seed.scm: no anonymous access, the three outside roles gone, and the security level below Production.
(import (scheme base) (mendix))
(set-anonymous-access! #f)
(for-each (lambda (r) (remove-element! (car (filter (lambda (u) (equal? (property u 'name) r)) (part (car (documents 'ProjectSecurity)) 'userRoles))))) '("Visitor" "Partner" "Desk7"))
(set-security-level! 'prototype)
(save!)
