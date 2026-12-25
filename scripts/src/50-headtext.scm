;; Row 50: no empty line above the filter of the comments of a weblog
(set-widget! (widget 'Entries.SNIP_Comments 'headText) '(visible "$currentObject/HeadText != empty and $currentObject/HeadText != ''"))
(errors 'Entries)
