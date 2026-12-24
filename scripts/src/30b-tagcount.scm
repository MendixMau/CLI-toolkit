;; Fix: a tag used twice was shown with one too many
(define own-blog '(call Weblogs.SUB_Weblog_Find (Handle "$View/Handle") (result Weblog)))
(flows! 'Reader "Weblog"
  (mf 'DS_BlogTags '((View Reader.BlogView)) '(list Reader.LinkItem) '(note "Counts published entries only") '(create-list Items Reader.LinkItem) own-blog '(if "$Weblog = empty" (then (return "$Items"))) '(retrieve Tags (from Entries.EntryTag) (where "[Entries.EntryTag_Entry/Entries.Entry[State = 'Published' and PublishedAt <= '[%CurrentDateTime%]' and Entries.Entry_Weblog = $Weblog]]") (sort (Entries.EntryTag.Name Ascending)))
     '(for T Tags (find Known Items "$currentObject/Name = $T/Name") (if "$Known = empty" (then (new Item Reader.LinkItem (Name "$T/Name") (Handle "$Weblog/Handle") (Caption "$T/Name + ' (1)'") (Total "1") (IsCurrent "$T/Name = $View/TagName")) (change-list Items add "$Item")) (else (create-variable NewTotal Integer "$Known/Total + 1") (upd Known Reader.LinkItem (Total "$NewTotal") (Caption "$T/Name + ' (' + toString($NewTotal) + ')'"))))) '(return "$Items")))
(errors 'Reader)
