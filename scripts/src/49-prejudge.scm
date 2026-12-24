;; Row 49: findings of the pre-judge check

;; from 24-comments.scm
(define nl "
")
(define (lines . parts) (apply string-append parts))
(define snippet-here '(snippet-call commentsCall Entries.SNIP_Comments (Filter (context))))
(define (comments-view source) `(data-view commentFilter ,source (snippet-call commentsCall Entries.SNIP_Comments)))
(flows! 'Entries "Comments"
  (mf 'SUB_Comment_Mails '((Comment Entries.Comment) (Reasons String) (WasPending Boolean)) #f '(note "Author mail, subscriber mail, approval mail, in this order; each is one would-be-sent row") '(retrieve Entry (over Comment Entries.Comment_Entry)) '(retrieve Weblog (over Entry Entries.Entry_Weblog)) '(retrieve Author (over Entry Entries.Entry_Creator)) '(call Platform.SUB_Settings_Get (result Settings)) '(java-action Platform.AppUrl (result Root)) '(call Entries.SUB_Entry_Url (Weblog "$Weblog") (Entry "$Entry") (result EntryUrl)) '(call Entries.SUB_Comment_Subscribers (Comment "$Comment") (Entry "$Entry") (result Receivers)) '(aggregate ReceiverTotal Count Receivers)
     '(create-variable AuthorMail String "if $Author = empty or $Author/Email = empty then '' else $Author/Email") '(create-variable FromAddress String "if $Weblog/EmailAddress != empty and trim($Weblog/EmailAddress) != '' then $Weblog/EmailAddress else $AuthorMail") '(create-variable IsPending Boolean "$Comment/Status = Entries.CommentStatus.Pending")
     '(create-variable Subject String "(if $IsPending then 'Pending Blog Comment: ' else if ($Comment/Status = Entries.CommentStatus.Approved and $ReceiverTotal > 1) or $Comment/Email = $AuthorMail then 'RE: Comment: ' else 'Comment: ') + $Entry/Title")
     `(create-variable CommonBody String ,(lines "(if $Comment/Name = empty or trim($Comment/Name) = '' then 'An anonymous user wrote: ' else $Comment/Name + ' wrote: ') + '" nl nl "' + $Comment/Content + '" nl nl "----" nl "Respond to this comment at: " nl "' + $EntryUrl + '#comments" nl "'"))
     `(create-variable ReasonText String ,(lines "if $Reasons = empty or $Reasons = '' then '' else 'This comment failed validation for these reasons:" nl nl "' + replaceAll(trim($Reasons), '" nl "', '" nl nl "') + '" nl nl nl nl "'"))
     `(if "$Author != empty and $Author/Active and $AuthorMail != '' and ($IsPending or ($Settings/CommentsEmailNotify and $Weblog/EmailComments))" (then (call Platform.SUB_Mail_Add (Handle "$Weblog/Handle") (FromAddress "$FromAddress") (ToAddress "$AuthorMail") (CcAddress "''") (BccAddress "''") (Subject "$Subject") (Body ,(lines "$ReasonText + $CommonBody + '" nl "----" nl "Commenter''s email address: ' + $Comment/Email + '" nl nl "Link to comment management page: " nl "' + $Root + '/p/manage/' + $Weblog/Handle + '/entry/' + urlEncode($Entry/Anchor) + '/comments" nl "'")))))
     '(if "$Comment/Status = Entries.CommentStatus.Approved and $Settings/CommentsEmailNotify and $ReceiverTotal > 0" (then (create-variable Bcc String "''") (for R Receivers (change-variable Bcc "$Bcc + (if $Bcc = '' then '' else ', ') + $R/Value")) (call Platform.SUB_Mail_Add (Handle "$Weblog/Handle") (FromAddress "$FromAddress") (ToAddress "''") (CcAddress "''") (BccAddress "$Bcc") (Subject "$Subject") (Body "$CommonBody"))))
     `(if "$WasPending and $Comment/Status = Entries.CommentStatus.Approved and $Comment/Email != empty and $Comment/Email != ''" (then (call Platform.SUB_Mail_Add (Handle "$Weblog/Handle") (FromAddress "$FromAddress") (ToAddress "$Comment/Email") (CcAddress "''") (BccAddress "''") (Subject "'Comment Approved'") (Body ,(lines "'Comment Approved" nl nl "' + $EntryUrl + '#comments'")))))))

;; from 06-platform.scm
(define S "Platform.SiteSettings.")
(define texts '("SiteName" "SiteShortName" "SiteDescription" "SiteAdminEmail" "UploadTypesAllowed" "UploadTypesForbid" "SiteBannedWords"))
(define flags '("SuspendPingProcessing" "RegistrationEnabled" "EmailActivation" "AllowUserWeblogCreation" "CommentsEnabled" "IgnoreSpam" "CommentsEmailNotify" "ModerationRequired" "UploadsEnabled" "CustomThemeAllowed"))
(define int-rx "'^[+-]?[0-9]{1,9}$'")
(define (fv v) (string-append "(if $Form/" v " = empty then '' else $Form/" v ")"))
(define (option entity code) `(retrieve ,(if (eqv? entity 'Platform.ZoneOption) 'Zone 'LocaleChoice) (from ,entity) (where ,(string-append "[Code = " code "]")) (first)))
(define (nav name caption page) (link name caption (open page)))
(define (sf a) (sym F a))
(define (tb a label) `(text-box ,(sym a "Input") ,(sf (symbol->string a)) ,label))
(define (activate-body code) `(data-view activateForm (microflow-source Platform.DS_Activate (Code ,code)) ,(msg 'Platform.ActivateForm)
  ,(vis "$currentObject/IsDone" (box 'doneCard "fw-card" (txt 'doneText "Your user account is activated.") (box 'doneActions "fw-actions fw-end" (primary 'activatedSignIn "Sign in" '(nanoflow-action Platform.NAN_SignIn)))))
  ,(vis "not($currentObject/IsDone)" (box 'codeCard "fw-card" '(text-box codeInput Platform.ActivateForm.ActivationCode "Activation code") (box 'codeActions "fw-actions fw-end" (primary 'activateButton "Activate" (call 'Platform.ACT_Account_Activate)))))))
(flows! 'Platform "Common"
  (mf 'DS_Activate '((Code String)) 'Platform.ActivateForm '(new Form Platform.ActivateForm (ActivationCode "$Code")) '(if "$Code != empty and trim($Code) != ''" (then (call Platform.SUB_Account_Activate (Form "$Form")))) '(return "$Form"))
  (mf 'SUB_Account_Activate '((Form Platform.ActivateForm)) #f '(create-variable Code String "if $Form/ActivationCode = empty then '' else trim($Form/ActivationCode)")
     '(if "$Code = ''" (then (upd Form Platform.ActivateForm (ErrorText "'Activation code is missing. '")) (return))) '(retrieve Account (from Platform.Account) (where "[ActivationCode = $Code]") (first))
     '(if "$Account = empty" (then (upd Form Platform.ActivateForm (ErrorText "'Invalid activation code. You must have already activated your account. If not, please contact the administrator of this site for assistance. '")) (return)))
     '(upd Account Platform.Account (System.User.Active "true") (ActivationCode "empty") (commit)) '(upd Form Platform.ActivateForm (IsDone "true") (ErrorText "''")))
  (mf 'ACT_Account_Activate '((Form Platform.ActivateForm)) #f '(call Platform.SUB_Account_Activate (Form "$Form")) '(upd Form Platform.ActivateForm (refresh))))
(set-widget! (widget 'Reader.EntryView 'questionText) '(content "Please answer this simple math question: {1} + {2} ="))
(for-each (lambda (n) (remove-element! (widget 'Reader.Home n))) '(guestActions memberActions))
(set-widget! (widget 'Weblogs.WeblogCreate 'createCard) '(visible "$currentObject/ErrorText = empty or $currentObject/ErrorText != 'Sorry, the administrator has disabled creation of new weblogs.'"))
(for-each (lambda (p) (set-widget! (widget p 'notFoundHome) '(buttonStyle Primary))) '(Reader.EntryView Reader.SNIP_Blog Reader.SearchResults))
(append (errors 'Entries) (errors 'Platform) (errors 'Reader) (errors 'Weblogs))
