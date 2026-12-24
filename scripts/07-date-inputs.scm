(import (scheme base) (mendix))
;; Row 07: date inputs in one unambiguous format, 24 Dec 2026
(for-each (lambda (w) (transform! w (lambda (d) (with d 'formattingInfo '(Pages$FormattingInfo (dateFormat Custom) (customDateFormat "dd MMM yyyy")))))
                      (set-widget! w (list 'placeholderTemplate "For example 24 Dec 2026")))
  (list (widget 'LostFound.Item_Form 'foundDateInput) (widget 'LostFound.Report_Form 'lostDateInput)))
(diagnostics 'LostFound 'error)
