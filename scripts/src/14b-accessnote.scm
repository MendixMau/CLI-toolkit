;; The access note rendered as an empty red bar: a dynamic text without a value still holds a space
(for-each (lambda (p) (set-widget! (widget p 'accessText) '(visible "$currentObject/Text != empty and $currentObject/Text != ''")))
  '(Weblogs.Bookmarks Weblogs.BookmarksImport Weblogs.ThemeEdit Weblogs.StylesheetEdit Weblogs.Templates Weblogs.Pings Weblogs.WeblogSettings Weblogs.Members Weblogs.Maintenance))
(errors 'Weblogs)
