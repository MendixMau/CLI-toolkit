;; Fix: the list asked for rows of a refused screen and logged an error
(flows! 'Entries "Comments"
  (mf 'DS_CommentRows '((Filter Entries.CommentFilter)) '(list Entries.CommentRow) '(create-list None Entries.CommentRow) '(if "$Filter = empty" (then (return "$None"))) '(if "$Filter/IsRefused" (then (return "$None"))) '(call Entries.SUB_CommentRows (Filter "$Filter") (result Rows)) '(return "$Rows")))
(errors 'Entries)
