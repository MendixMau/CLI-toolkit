;; Row 48: small findings of the final look

;; from 21-entries.scm
(define (over var assoc) `(retrieve Weblog (over ,var ,assoc)))
(define (state-name v) (string-append "getCaption(" v ")"))
(define time-ok "isMatch($TimeText, '\\s*([01]?[0-9]|2[0-3])(:[0-5]?[0-9]){0,2}\\s*')")
(define filter-weblog (over 'Filter 'Entries.EntryFilter_Weblog))
(define (row-category . more) (append '((retrieve Weblog (over Row Entries.CategoryRow_Weblog)) (retrieve Category (over Row Entries.CategoryRow_Category))) more))
(define (format-button name caption kind) `(action-button ,name ,caption (nanoflow-action ,(sym "Entries.NAN_Format_" kind)) (class "btn-link")))
(flows! 'Entries "Common"
  (mf 'SUB_EntryForm_Fill '((Form Entries.EntryForm) (Entry Entries.Entry) (Weblog Weblogs.Weblog)) #f '(note "Shows the entry as stored") '(call Entries.SUB_Entry_TagText (Entry "$Entry") (result TagText)) '(retrieve Category (over Entry Entries.Entry_Category)) '(java-action Platform.DayInZone (Moment "$Entry/PublishedAt") (ZoneId "$Weblog/TimeZoneId") (result Day)) '(java-action Platform.FormatInZone (Moment "$Entry/PublishedAt") (ZoneId "$Weblog/TimeZoneId") (Pattern "'HH:mm:ss'") (result Clock))
     '(retrieve Comments (from Entries.Comment) (where "[Entries.Comment_Entry = $Entry]")) '(aggregate CommentTotal Count Comments) '(call Entries.SUB_Entry_Url (Weblog "$Weblog") (Entry "$Entry") (result Url))
     '(upd Form Entries.EntryForm (Title "$Entry/Title") (Text "$Entry/Text") (Summary "$Entry/Summary") (Tags "$TagText") (PublishDay "$Day") (PublishTime "if $Entry/PublishedAt = empty then '' else $Clock") (CommentDays "$Entry/CommentDays") (PinnedToMain "$Entry/PinnedToMain") (SearchDescription "$Entry/SearchDescription") (StateText "getCaption($Entry/State)") (UpdatedText "'Last updated ' + formatDateTimeUTC($Entry/UpdatedAt, 'dd MMM yyyy HH:mm') + ' UTC'") (Address "$Url") (IsSaved "true") (IsPublished "$Entry/State = Entries.EntryState.Published")
        (CommentsCaption "if $CommentTotal = 0 then 'Comments: none' else 'Comments [' + toString($CommentTotal) + ']'") (HasComments "$CommentTotal > 0") (ErrorText "''") (Entries.EntryForm_Entry "$Entry") (Entries.EntryForm_Category "$Category") (refresh)))
  (mf 'DS_EntryForm '((Weblog Weblogs.Weblog) (Anchor String)) 'Entries.EntryForm '(call Weblogs.SUB_Weblog_Check (Weblog "$Weblog") (NeededRole "Weblogs.MemberRole.Limited") (result MayUse)) '(if "not($MayUse)" (then (return "empty"))) '(call Weblogs.SUB_Weblog_Check (Weblog "$Weblog") (NeededRole "Weblogs.MemberRole.Author") (result MayPost)) '(call Platform.SUB_IsSiteAdmin (result IsAdmin)) '(java-action Platform.NewCode (result Token))
     '(new Form Entries.EntryForm (ZoneCode "$Weblog/TimeZoneId") (MayPost "$MayPost") (MayPin "$IsAdmin") (StateText "'Not saved'") (PublishTime "''") (CommentDays "if $Weblog/DefaultCommentDays = empty then Weblogs.CommentWindow.Unlimited else $Weblog/DefaultCommentDays") (FormToken "$Token") (Entries.EntryForm_Weblog "$Weblog"))
     '(if "$Anchor = '-'" (then (retrieve First (from Weblogs.Category) (where "[Weblogs.Category_Weblog = $Weblog]") (sort (Weblogs.Category.Position Ascending)) (first)) (upd Form Entries.EntryForm (Entries.EntryForm_Category "$First")) (return "$Form")))
     '(retrieve Entry (from Entries.Entry) (where "[Entries.Entry_Weblog = $Weblog][Anchor = $Anchor]") (first)) '(create-variable IsWritable Boolean "false") '(if "$Entry != empty" (then (call Entries.SUB_Entry_IsWritable (Entry "$Entry") (Weblog "$Weblog") (result Writable)) (change-variable IsWritable "$Writable")))
     '(if "$IsWritable" (then (call Entries.SUB_EntryForm_Fill (Form "$Form") (Entry "$Entry") (Weblog "$Weblog"))) (else (upd Form Entries.EntryForm (IsRefused "true")))) '(return "$Form")))
(add-widget! (widget 'Entries.MediaFileAdd 'uploadCard) (dynamic-text 'fileLabel "File") (list 'before (widget 'Entries.MediaFileAdd 'uploadHint))) (set-widget! (widget 'Entries.MediaFileAdd 'fileLabel) '(class "fw-file"))
(set-widget! (widget 'Platform.Welcome 'welcomeSignIn) '(visible "not($currentObject/IsPendingActivation)")) (set-widget! (widget 'Platform.Welcome 'welcomeActivate) '(buttonStyle Primary))
(set-widget! (widget 'Weblogs.MainMenu 'aboutText) '(visible "$currentObject/About != empty and trim($currentObject/About) != ''"))
(set-widget! (widget 'Entries.Entries 'publishedText) '(dynamic-classes "if $currentObject/PublishedText = empty or trim($currentObject/PublishedText) = '' then 'is-none' else ''"))
(append (errors 'Entries) (errors 'Platform) (errors 'Weblogs))
