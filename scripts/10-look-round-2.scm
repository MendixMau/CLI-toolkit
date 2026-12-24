(import (scheme base) (mendix))
;; Row 10, look round 2: number columns as wide as their text
(for-each (lambda (g) (set-widget-value! (car (grid-columns g)) "width" "autoFit"))
  (list (widget 'LostFound.Item_Overview 'itemGrid) (widget 'LostFound.Report_Overview 'reportGrid) (widget 'LostFound.Disposal_Overview 'disposalGrid) (widget 'LostFound.Item_Reserve 'fittingGrid)))
(diagnostics 'LostFound 'error)
