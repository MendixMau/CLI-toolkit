(import (scheme base) (mendix))
; Home pages, menu, password rule (the sources ask only for "not empty"), and the template's sample module goes
(set-home-page! 'Responsive 'Blog.Home)
(set-home-page! 'Responsive 'Blog.MainMenu 'Administrator)
(set-home-page! 'Responsive 'Blog.MainMenu 'Editor)
(transform! 'Responsive (lambda (r) (with r 'menuItemCollection '(MenuItemCollection))))
(set-password-policy! 1)
(remove-element! (car (find-name "MyFirstModule" (quote Module))))
(list (navigation-view 'Responsive) (security-view) (filter (lambda (d) (equal? (cadr d) 'error)) (diagnostics 'Blog)))
