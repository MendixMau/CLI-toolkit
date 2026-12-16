(import (scheme base) (mendix))
;; rerun-guards.scm — test-ui-kit.sh U8: after field-app.scm, a String attribute named *Status on the grid (must NOT get a
;; badge class) and a page a build put on Atlas_TopBar after the first run (must NOT move on a re-run).
(add-attributes! 'MyFirstModule.Request '((ReviewStatus String)))
(add-grid-column! (widget 'MyFirstModule.Request_Overview "requestDataGrid") 'MyFirstModule.Request.ReviewStatus)
(create-list-page! 'MyFirstModule.Request 'Atlas_Core.Atlas_TopBar '(name Request_TopOverview) '(attributes Number ReviewStatus))
