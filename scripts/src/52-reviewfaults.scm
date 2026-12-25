;; Row 52: faults of the independent review: a media search needs a criterion, the side menu marks "New entry" only for a new entry
(flows! 'Entries "Media"
  (mf 'SUB_MediaView_SearchCheck '((View Entries.MediaView)) 'Boolean '(note "As in the source: a search needs a name, a type, tags or a size above 0; the list on the screen stays")
    '(create-variable SizeText String "if $View/SizeText = empty then '' else trim($View/SizeText)")
    '(create-variable Problem String "if $SizeText != '' and not(isMatch($SizeText, '[0-9]{1,10}')) then 'The size must be a whole number.' else if (if $View/NameText = empty then '' else trim($View/NameText)) = '' and (if $View/TagText = empty then '' else trim($View/TagText)) = '' and ($View/TypeChoice = empty or $View/TypeChoice = Entries.MediaType.Any) and ($SizeText = '' or isMatch($SizeText, '0+')) then 'Please enter one or more criteria for search.' else ''")
    '(if "$Problem != ''" (then (upd View Entries.MediaView (ErrorText "$Problem") (refresh))))
    '(return "$Problem = ''")))
(define (searching name page) (mf name '((View Entries.MediaView)) #f '(call Entries.SUB_MediaView_SearchCheck (View "$View") (result MaySearch)) `(if "$MaySearch" (then (call Entries.SUB_MediaView_Show (View "$View") (IsSearch "true") (PageNumber ,page))))))
(flows! 'Entries "Media" (searching 'ACT_Media_Search "1") (searching 'ACT_Media_Next "$View/PageNumber + 1") (searching 'ACT_Media_Previous "max(1, $View/PageNumber - 1)"))
(set-widget! (widget 'Entries.EntryEdit 'pageHeading) '(dynamic-classes "if $currentObject/IsRefused then 'is-refused' else if $currentObject/IsSaved then 'is-existing' else 'is-new'"))
(errors 'Entries)
