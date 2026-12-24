(import (scheme base) (mendix))
;; A handle is typed on the forms for a new weblog and a planet group; both microflows check it again on the server
(change-member-access! 'Blog.WeblogForm 'Blog.Editor 'Handle 'read-write)
(change-member-access! 'Blog.GroupForm 'Blog.SiteAdmin 'Handle 'read-write)
(filter (lambda (d) (equal? (cadr d) 'error)) (diagnostics 'Blog))
