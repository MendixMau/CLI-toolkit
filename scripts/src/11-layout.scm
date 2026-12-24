;; Row 11: the layout has no feedback button; it belongs to a service this app does not use.
(for-each remove-element! (filter (lambda (w) (equal? (property w 'name) "snippetCall1")) (descendants 'AppShell.App_Layout 'SnippetCallWidget)))
(list (map (lambda (w) (property w 'name)) (descendants 'AppShell.App_Layout 'SnippetCallWidget)) (diagnostics 'AppShell 'error))
