(import (scheme base) (mendix))
;; Row 11: the late mark compares with the start of the UTC day in every browser time zone
(for-each (lambda (c) (if (string-contains (or (property (widget-value c "columnClass") 'expression) "") "KeepUntil")
    (set-widget-value! c "columnClass" "if $currentObject/State = LostFound.ENUM_ItemState.Stored and $currentObject/KeepUntil < trimToDaysUTC([%CurrentDateTime%]) then 'lf-late' else ''")))
  (grid-columns (widget 'LostFound.Item_Overview 'itemGrid)))
(list (map (lambda (c) (property (widget-value c "columnClass") 'expression)) (grid-columns (widget 'LostFound.Item_Overview 'itemGrid))) (diagnostics 'LostFound 'error))
