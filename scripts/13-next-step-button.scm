(import (scheme base) (mendix))
;; Row 13, look round 3: exactly one button stands out, the one the next step names
(define id (lambda (n) (widget 'LostFound.Item_Detail n)))
(set-widget! (id 'handOverButton) '(dynamicClasses "if $currentObject/CanDispose then 'lf-quiet' else ''"))
(set-widget! (id 'reserveButton) '(dynamicClasses "if not($currentObject/CanHandOver) and not($currentObject/CanDispose) then 'lf-main' else ''"))
(set-widget! (id 'disposeButton) '(dynamicClasses "'lf-main'"))
(diagnostics 'LostFound 'error)
