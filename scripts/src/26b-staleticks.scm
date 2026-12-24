;; Fix: ticks of rows shown before counted for the next delete or move
(flows! 'Entries "Media"
  (mf 'SUB_MediaView_Show '((View Entries.MediaView) (IsSearch Boolean) (PageNumber Integer)) #f '(note "Ticks of files shown before must not count for the next action") '(retrieve OldRows (over View Entries.MediaRow_View)) '(delete OldRows) '(upd View Entries.MediaView (IsSearch "$IsSearch") (PageNumber "$PageNumber") (ErrorText "''")) '(call Entries.SUB_MediaRows (View "$View")) '(upd View Entries.MediaView (refresh))))
(flows! 'Weblogs "Blogroll"
  (mf 'SUB_Blogroll_Show '((View Weblogs.BlogrollView) (Folder Weblogs.BookmarkFolder)) #f '(retrieve OldRows (over View Weblogs.LinkRow_View)) '(delete OldRows) '(retrieve Weblog (over View Weblogs.BlogrollView_Weblog)) '(retrieve Links (from Weblogs.Bookmark) (where "[Weblogs.Bookmark_BookmarkFolder = $Folder]") (first)) '(retrieve Other (from Weblogs.BookmarkFolder) (where "[Weblogs.BookmarkFolder_Weblog = $Weblog][id != $Folder]") (first))
    '(upd View Weblogs.BlogrollView (FolderName "$Folder/Name") (IsDefault "$Folder/Name = 'default'") (HasLinks "$Links != empty") (HasOthers "$Other != empty") (Weblogs.BlogrollView_Folder "$Folder") (Weblogs.BlogrollView_Target "empty") (refresh))))
(list (errors 'Entries) (errors 'Weblogs))
