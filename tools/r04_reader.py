from dsl import *
load_domain(); t=''; ALLR=('Reader','Editor'); F='Reader'
NOW="'[%CurrentDateTime%]'"
t+=mf('DS_SiteView',{},'SiteView',[CALL('SUB_Config','N',Name="'site.name'"),CALL('SUB_Config','D',Name="'site.description'"),NEW('V','SiteView',SiteName='$N',Description='$D'),RET_('$V')],ALLR,F)
def rows(src,name,ret_empty=False): pass
def site_rows(name,xp,limit,pre=()):
    return mf(name,{},'[EntryRow]',[*pre,ALL('Es','WeblogEntry',xp,[('PubTime','Descending')],("0",limit)),LIST('Rows','EntryRow'),
      LOOP('E','Es',[CALL('SUB_EntryRow','R',E='$E'),OVER('W','E','WeblogEntry_Weblog','Weblog'),JAVA('FormatInZone','D',Moment='$E/PubTime',Zone='$W/TimeZoneId',Pattern="'dd MMM yyyy'"),CH('R',PubText='$D'),ADD('Rows','$R')]),RET_('$Rows')],ALLR,F)
t+=site_rows('DS_Home_Pinned',"[PinnedToMain=true()][Status='Published']","5")
t+=site_rows('DS_Home_Entries',"[Status='Published'][WeblogEntry_Weblog/Weblog/Visible=true()][PubTime>=$Since]","25",[V('Since','DateTime','addDays([%CurrentDateTime%], -365)')])
t+=mf('SUB_WeblogRow',{'W':'Weblog'},'WeblogRow',[NEW('R','WeblogRow',RecId='$W/RecNo',Handle='$W/Handle',Name='$W/Name',Tagline='$W/Tagline',Address="@Blog.SiteAddress + '/p/blog/' + $W/Handle",IsCustomTheme="$W/EditorTheme = 'custom'"),RET_('$R')],folder='Shared')
t+=mf('DS_Home_Weblogs',{},'[WeblogRow]',[ALL('Ws','Weblog','[Visible=true()][Active=true()]',[('DateCreated','Descending')]),LIST('Rows','WeblogRow'),LOOP('W','Ws',[CALL('SUB_WeblogRow','R',W='$W'),ADD('Rows','$R')]),RET_('$Rows')],ALLR,F)
t+=mf('DS_Home_Hot',{},'[WeblogRow]',[V('Since','DateTime','addDays([%CurrentDateTime%], -365)'),ALL('Hs','WeblogHitCount','[DailyHits>0][WeblogHitCount_Weblog/Weblog/Visible=true()][WeblogHitCount_Weblog/Weblog/Active=true()][WeblogHitCount_Weblog/Weblog/LastModified>$Since]',[('DailyHits','Descending')],("0","25")),LIST('Rows','WeblogRow'),
  LOOP('H','Hs',[OVER('W','H','WeblogHitCount_Weblog','Weblog'),CALL('SUB_WeblogRow','R',W='$W'),CH('R',Hits='$H/DailyHits'),ADD('Rows','$R')]),RET_('$Rows')],ALLR,F)
# weblog home
t+=mf('SUB_Blog_PageSize',{'W':'Weblog'},'Integer',[CALL('SUB_Config','M',Name="'site.pages.maxEntries'"),RET_('min($W/EntryDisplayCount, parseInteger($M, 30))')],folder=F)
XP="[WeblogEntry_Weblog=$W][Status='Published'][PubTime<="+NOW+"][$Cat = '' or WeblogEntry_WeblogCategory/WeblogCategory/Name=$Cat][$Tag = '' or WeblogEntryTag_WeblogEntry/WeblogEntryTag/Name=$Tag]"
catag=[V('Cat','String',"if $View/CategoryName = empty then '' else $View/CategoryName"),V('Tag','String',"if $View/TagName = empty then '' else $View/TagName")]
t+=mf('SUB_Blog_Refresh',{'View':'BlogView'},None,[GET('W','Weblog','[Handle=$View/Handle][Visible=true()]'),IF('$W = empty',[CH('View',refresh=True,Found='false'),RET_()]),CALL('SUB_Blog_PageSize','Size',W='$W'),*catag,
  ALL('All','WeblogEntry',XP),COUNT('N','All'),CH('View',refresh=True,HasMore='($View/PageNo + 1) * $Size < $N',FilterLabel="if $Cat != '' then 'Entries in category ' + $Cat else if $Tag != '' then 'Entries with tag ' + $Tag else ''"),CALL('SUB_AddHit',W='$W')],folder=F)
t+=mf('DS_BlogView',{'Handle':'String'},'BlogView',[GET('W','Weblog','[Handle=$Handle][Visible=true()]'),IF('$W = empty',[NEW('No','BlogView',Found='false'),RET_('$No')]),
  NEW('View','BlogView',Found='true',Handle='$W/Handle',Name='$W/Name',Tagline='$W/Tagline',PageNo='0'),CALL('SUB_Blog_Refresh',View='$View'),RET_('$View')],ALLR,F)
t+=mf('DS_Blog_Entries',{'View':'BlogView'},'[EntryRow]',[LIST('Rows','EntryRow'),GET('W','Weblog','[Handle=$View/Handle][Visible=true()]'),IF('$W = empty',[RET_('$Rows')]),CALL('SUB_Blog_PageSize','Size',W='$W'),*catag,
  ALL('Es','WeblogEntry',XP,[('PubTime','Descending')],("$View/PageNo * $Size","$Size")),LOOP('E','Es',[CALL('SUB_EntryRow','R',E='$E'),CH('R',PubText="$R/PubText + ' (' + $W/TimeZoneId + ')'"),ADD('Rows','$R')]),RET_('$Rows')],ALLR,F)
t+=mf('DS_Blog_Categories',{'View':'BlogView'},'[LinkRow]',[LIST('Rows','LinkRow'),ALL('Ks','WeblogCategory','[WeblogCategory_Weblog/Weblog/Handle=$View/Handle]',[('Position','Ascending')]),LOOP('K','Ks',[NEW('R','LinkRow',RecId='$K/RecNo',Name='$K/Name',IsFocus='$K/Name = $View/CategoryName'),ADD('Rows','$R')]),RET_('$Rows')],ALLR,F)
t+=mf('DS_Blog_Tags',{'View':'BlogView'},'[TagRow]',[LIST('Rows','TagRow'),ALL('Ts','TagCount','[WeblogHandle=$View/Handle]',[('TagName','Ascending')]),LOOP('T','Ts',[NEW('R','TagRow',Name='$T/TagName',Total='$T/Total'),ADD('Rows','$R')]),RET_('$Rows')],ALLR,F)
t+=mf('DS_Blog_Links',{'View':'BlogView'},'[LinkRow]',[LIST('Rows','LinkRow'),ALL('Bs','WeblogBookmark',"[WeblogBookmark_WeblogBookmarkFolder/WeblogBookmarkFolder/Name='default'][WeblogBookmark_WeblogBookmarkFolder/WeblogBookmarkFolder/WeblogBookmarkFolder_Weblog/Weblog/Handle=$View/Handle]",[('Priority','Ascending')]),LOOP('B','Bs',[NEW('R','LinkRow',RecId='$B/RecNo',Name='$B/Name',Description='$B/Description',Url='$B/Url'),ADD('Rows','$R')]),RET_('$Rows')],ALLR,F)
t+=mf('ACT_Blog_Category',{'View':'BlogView','Row':'LinkRow'},None,[CH('View',CategoryName='$Row/Name',TagName='empty',PageNo='0'),CALL('SUB_Blog_Refresh',View='$View')],ALLR,F)
t+=mf('ACT_Blog_Tag',{'View':'BlogView','Row':'TagRow'},None,[CH('View',TagName='$Row/Name',CategoryName='empty',PageNo='0'),CALL('SUB_Blog_Refresh',View='$View')],ALLR,F)
t+=mf('ACT_Blog_ShowAll',{'View':'BlogView'},None,[CH('View',TagName='empty',CategoryName='empty',PageNo='0'),CALL('SUB_Blog_Refresh',View='$View')],ALLR,F)
t+=mf('ACT_Blog_Newer',{'View':'BlogView'},None,[CH('View',PageNo='max(0, $View/PageNo - 1)'),CALL('SUB_Blog_Refresh',View='$View')],ALLR,F)
t+=mf('ACT_Blog_Older',{'View':'BlogView'},None,[IF('$View/HasMore',[CH('View',PageNo='$View/PageNo + 1')]),CALL('SUB_Blog_Refresh',View='$View')],ALLR,F)
# search
FOUND=[LIST('Hits','WeblogEntry'),ALL('Es','WeblogEntry',"[Status='Published'][$View/Handle = '-' or WeblogEntry_Weblog/Weblog/Handle=$View/Handle][WeblogEntry_Weblog/Weblog/Visible=true()]",[('PubTime','Descending')]),
  LOOP('E','Es',[ALL('Cs','WeblogEntryComment',"[WeblogEntryComment_WeblogEntry=$E][Status='Approved']"),V('CText','String',"''"),LOOP('Cm','Cs',[SET('CText',"$CText + ' , ' + $Cm/Content")]),
    JAVA('MatchesAllWords','Hit',Words='$View/Words',EntryTitle='$E/Title',EntryText='$E/Text',CommentText='$CText'),IF('$Hit',[ADD('Hits','$E')])]),RET_('$Hits')]
t+=mf('SUB_Search',{'View':'BlogView'},'[WeblogEntry]',FOUND,folder=F)
t+=mf('DS_SearchView',{'Handle':'String','Words':'String'},'BlogView',[NEW('View','BlogView',Handle="'-'",Words="if $Words = '-' then '' else $Words",Found='true',PageNo='0',Name="'all weblogs'"),
  IF("$Handle != '-'",[GET('W','Weblog','[Handle=$Handle][Visible=true()]'),IF('$W = empty',[CH('View',Found='false'),RET_('$View')]),CH('View',Handle='$W/Handle',Name='$W/Name')]),CALL('SUB_Search','Hits',View='$View'),COUNT('N','Hits'),CH('View',HasMore='$N > 10'),RET_('$View')],ALLR,F)
t+=mf('DS_Search_Rows',{'View':'BlogView'},'[EntryRow]',[LIST('Rows','EntryRow'),CALL('SUB_Search','Hits',View='$View'),V('From','Integer','$View/PageNo * 10'),V('I','Integer','0'),LOOP('E','Hits',[IF('$I >= $From and $I < $From + 10',[CALL('SUB_EntryRow','R',E='$E'),OVER('W','E','WeblogEntry_Weblog','Weblog'),JAVA('FormatInZone','D',Moment='$E/PubTime',Zone='$W/TimeZoneId',Pattern="'dd MMM yyyy'"),CH('R',PubText='$D'),ADD('Rows','$R')]),SET('I','$I + 1')]),RET_('$Rows')],ALLR,F)
def pg(n,d): return mf(n,{'View':'BlogView'},None,[CALL('SUB_Search','Hits',View='$View'),COUNT('N','Hits'),V('P','Integer',d),CH('View',refresh=True,PageNo='$P',HasMore='($P + 1) * 10 < $N')],ALLR,F)
t+=pg('ACT_Search_Newer','max(0, $View/PageNo - 1)')+pg('ACT_Search_Older','if $View/HasMore then $View/PageNo + 1 else $View/PageNo')
# entry page
t+=mf('DS_EntryView',{'Handle':'String','Anchor':'String'},'EntryView',[GET('E','WeblogEntry',"[WeblogEntry_Weblog/Weblog/Handle=$Handle][WeblogEntry_Weblog/Weblog/Visible=true()][Anchor=$Anchor][Status='Published'][PubTime<="+NOW+"]"),
  IF('$E = empty',[NEW('No','EntryView',Found='false'),RET_('$No')]),OVER('W','E','WeblogEntry_Weblog','Weblog'),CALL('SUB_EntryRow','R',E='$E'),CALL('SUB_CommentsOpen','Open',E='$E'),CALL('SUB_AddHit',W='$W'),
  NEW('View','EntryView',Found='true',Handle='$W/Handle',Anchor='$E/Anchor',WeblogName='$W/Name',Title='$R/Title',MetaText="$R/PubText + ' (' + $W/TimeZoneId + ')' + (if $R/AuthorName = '' then '' else ' by ' + $R/AuthorName) + ' in ' + $R/CategoryName",TagsText='$R/TagsText',Html="if $E/Text != empty and $E/Text != '' then $E/Text else $E/Summary",CommentLabel='$R/CommentLabel',CommentsOpen='$Open'),RET_('$View')],ALLR,F)
t+=mf('SUB_CommentsOpen',{'E':'WeblogEntry'},'Boolean',[CALL('SUB_ConfigOn','On',Name="'users.comments.enabled'"),OVER('W','E','WeblogEntry_Weblog','Weblog'),IF('not($On) or not($W/AllowComments) or not($E/AllowComments)',[RET_('false')]),
  IF('$E/CommentDays = empty or $E/CommentDays = 0',[RET_('true')]),RET_('[%CurrentDateTime%] < addDays((if $E/PubTime != empty then $E/PubTime else $E/UpdateTime), $E/CommentDays)')],folder=F)
F='Comments'
t+=mf('SUB_CommentForm_NewQuestion',{'Form':'CommentForm'},None,[JAVA('RandomBelow','A',Bound='10'),JAVA('RandomBelow','B',Bound='100'),JAVA('SumCode','H',Sum='$A + $B',Salt="$Form/Handle + '/' + $Form/Anchor"),CH('Form',Question="'Please answer this simple math question: ' + toString($A) + ' + ' + toString($B) + ' ='",SumCode='$H',Answer='empty')],folder=F)
t+=mf('SUB_CommentForm_Count',{'Form':'CommentForm'},None,[ALL('Ms','WeblogEntryComment',"[Status='Approved'][WeblogEntryComment_WeblogEntry/WeblogEntry/Anchor=$Form/Anchor][WeblogEntryComment_WeblogEntry/WeblogEntry/WeblogEntry_Weblog/Weblog/Handle=$Form/Handle]"),COUNT('N','Ms'),CH('Form',CountLabel="if $N = 1 then '1 comment' else toString($N) + ' comments'")],folder=F)
t+=mf('DS_CommentForm',{'View':'EntryView'},'CommentForm',[CALL('SUB_ConfigOn','N',Name="'users.comments.emailnotify'"),NEW('Form','CommentForm',Handle='$View/Handle',Anchor='$View/Anchor',ShowNotify='$N',MessageOk='true'),CALL('SUB_CommentForm_NewQuestion',Form='$Form'),CALL('SUB_CommentForm_Count',Form='$Form'),RET_('$Form')],ALLR,F)
t+=mf('SUB_CommentRow',{'M':'WeblogEntryComment'},'CommentRow',[OVER('E','M','WeblogEntryComment_WeblogEntry','WeblogEntry'),OVER('W','E','WeblogEntry_Weblog','Weblog'),
  NEW('R','CommentRow',RecId='$M/RecNo',Name="if $M/Name != empty and $M/Name != '' then $M/Name else if $M/RemoteHost != empty and $M/RemoteHost != '' then $M/RemoteHost else 'unknown'",Email='$M/Email',Url="if $M/Url = empty then '' else $M/Url",Content='$M/Content',PostText="formatDateTimeUTC($M/PostTime, 'dd MMM yyyy HH:mm') + ' UTC'",
   StatusLabel='getCaption($M/Status)',StatusClass="if $M/Status = CommentStatus.Approved then 'pub' else if $M/Status = CommentStatus.Pending then 'pen' else if $M/Status = CommentStatus.Spam then 'bad' else ''",RemoteHost='$M/RemoteHost',EntryTitle='$E/Title',Handle='$W/Handle',Anchor='$E/Anchor',IsSpam='$M/Status = CommentStatus.Spam'),RET_('$R')],folder=F)
t+=mf('DS_Entry_Comments',{'Form':'CommentForm'},'[CommentRow]',[LIST('Rows','CommentRow'),ALL('Ms','WeblogEntryComment',"[Status='Approved'][WeblogEntryComment_WeblogEntry/WeblogEntry/Anchor=$Form/Anchor][WeblogEntryComment_WeblogEntry/WeblogEntry/Status='Published'][WeblogEntryComment_WeblogEntry/WeblogEntry/WeblogEntry_Weblog/Weblog/Handle=$Form/Handle]",[('PostTime','Ascending')]),
  LOOP('M','Ms',[CALL('SUB_CommentRow','R',M='$M'),CH('R',Email='empty',RemoteHost='empty'),ADD('Rows','$R')]),RET_('$Rows')],ALLR,F)
def no(txt): return [CH('Form',refresh=True,Message=txt,MessageOk='false'),RET_()]
t+=mf('ACT_Comment_Post',{'Form':'CommentForm'},None,[
  GET('E','WeblogEntry',"[WeblogEntry_Weblog/Weblog/Handle=$Form/Handle][WeblogEntry_Weblog/Weblog/Visible=true()][Anchor=$Form/Anchor][Status='Published']"),IF('$E = empty',no("'This entry does not exist any more.'")),
  CALL('SUB_CommentsOpen','Open',E='$E'),IF('not($Open)',no("'Comments are closed for this entry.'")),
  JAVA('IsValidAddress','MailOk',Kind="'commentemail'",Value='$Form/Email'),IF('not($MailOk)',no("'The e-mail address is invalid.'")),
  V('Url','String',"if $Form/Url = empty then '' else toLowerCase(trim($Form/Url))"),IF("$Url != ''",[IF("not(startsWith($Url, 'http://')) and not(startsWith($Url, 'https://'))",[SET('Url',"'http://' + $Url")]),JAVA('IsValidAddress','UrlOk',Kind="'commenturl'",Value='$Url'),IF('not($UrlOk) or length($Url) > 255',no("'The URL is invalid.'"))]),
  IF("length(trim($Form/Name)) > 255 or length($Form/Email) > 255",no("'The name and the e-mail address can hold at most 255 characters.'")),
  IF("$Form/Content = empty or trim($Form/Content) = ''",no("'Enter a comment.'")),
  JAVA('SumCode','H',Sum="parseInteger(trim($Form/Answer), -1)",Salt="$Form/Handle + '/' + $Form/Anchor"),IF("$Form/SumCode = empty or $H != $Form/SumCode",no("'The response is not correct. Please try again.'")),
  OVER('W','E','WeblogEntry_Weblog','Weblog'),CALL('SUB_Config','SiteWords',Name="'spam.bannedwordslist'"),JAVA('CommentProblem','Why',Content='$Form/Content',Name='$Form/Name',Email='$Form/Email',Url='$Url',WeblogRules='$W/BannedWords',SiteRules='$SiteWords'),
  CALL('SUB_ConfigOn','Moderate',Name="'users.moderation.required'"),CALL('SUB_ConfigOn','Ignore',Name="'comments.ignoreSpam.enabled'"),JAVA('RemoteAddress','Host'),
  V('State','enum CommentStatus',"if $Why != '' then CommentStatus.Spam else if $W/ModerateComments or $Moderate then CommentStatus.Pending else CommentStatus.Approved"),
  IF("$State != CommentStatus.Spam or not($Ignore)",[NEW('M','WeblogEntryComment',True,Name='$Form/Name',Email='$Form/Email',Url='$Url',Content='$Form/Content',PostTime='[%CurrentDateTime%]',Status='$State',Notify='$Form/Notify and $Form/ShowNotify',RemoteHost='$Host',WeblogEntryComment_WeblogEntry='$E'),CALL('SUB_Touch',W='$W'),CALL('SUB_Mail_Comment',M='$M',Reasons='$Why')]),
  CALL('SUB_CommentForm_NewQuestion',Form='$Form'),CALL('SUB_CommentForm_Count',Form='$Form'),
  CH('Form',refresh=True,Name='empty',Email='empty',Url='empty',Content='empty',Notify='false',MessageOk='$State != CommentStatus.Spam',Message="if $State = CommentStatus.Spam then 'Your comment was marked as spam and will not be displayed. ' + $Why else if $State = CommentStatus.Pending then 'Your comment has been submitted to the moderator for approval.' else 'Your comment has been accepted.'")],ALLR,F)
NL="'\n'"
t+=mf('SUB_Mail_Comment',{'M':'WeblogEntryComment','Reasons':'String'},None,[
  CALL('SUB_ConfigOn','On',Name="'users.comments.emailnotify'"),IF('$M/Status != CommentStatus.Pending and not($On)',[RET_()]),
  OVER('E','M','WeblogEntryComment_WeblogEntry','WeblogEntry'),OVER('W','E','WeblogEntry_Weblog','Weblog'),OVER('A','E','WeblogEntry_Creator','Account'),
  LIST('Subs','Choice'),
  IF('$M/Status = CommentStatus.Approved',[ALL('Cs','WeblogEntryComment',"[WeblogEntryComment_WeblogEntry=$E][Status='Approved']",[('PostTime','Ascending')]),
    LOOP('K','Cs',[IF("$K/Email != empty and $K/Email != ''",[RAW('find Old Subs "$currentObject/Label = $K/Email"',Old='Choice'),
      IF('$K/Notify and $K/Email != $M/Email',[IF("$Old = empty and isMatch($K/Email, '.*@.*[.].{2,}')",[NEW('S','Choice',Label='$K/Email'),ADD('Subs','$S')])],[IF('$Old != empty',[RAW('change-list Subs remove "$Old"')])])])])]),
  RAW('sort Sorted Subs (Blog.Choice.Label Ascending)',Sorted='Choice'),V('Bcc','String',"''"),LOOP('B','Sorted',[SET('Bcc',"$Bcc + (if $Bcc = '' then '' else ', ') + $B/Label")]),COUNT('N','Subs'),
  JAVA('EscapeHtml','T',Value='$E/Title'),V('AuthorMail','String',"if $A = empty or $A/Email = empty then '' else $A/Email"),V('From','String',"if $W/EmailAddress != empty and $W/EmailAddress != '' then $W/EmailAddress else $AuthorMail"),
  V('Subject','String',"(if $M/Status = CommentStatus.Pending then 'Pending Blog Comment: ' else if $N > 1 or $M/Email = $AuthorMail then 'RE: Comment: ' else 'Comment: ') + $T"),
  CALL('SUB_EntryAddress','Link',Handle='$W/Handle',Anchor='$E/Anchor'),
  V('Body','String',"(if $M/Name != empty and $M/Name != '' then $M/Name + ' wrote: ' else 'An anonymous user wrote: ') + '\n\n' + $M/Content + '\n\n----\nRespond to this comment at: \n' + $Link"),
  IF('($M/Status = CommentStatus.Pending or $W/EmailComments) and $A != empty and $A/Active',[CALL('SUB_WouldBeSent',Kind='SentKind.Mail',Handle='$W/Handle',FromAddress='$From',ToAddresses='$AuthorMail',Cc="''",Bcc="''",Subject='$Subject',
     Body="(if $Reasons = '' then '' else 'This comment failed validation for these reasons:\n\n' + $Reasons + '\n\n') + $Body + '\n\n----\nCommenter''s email address: ' + $M/Email + '\n\nLink to comment management page: \n' + @Blog.SiteAddress + '/p/weblog/' + $W/Handle + '/comments/' + toString($E/RecNo)")]),
  IF("$Bcc != ''",[CALL('SUB_WouldBeSent',Kind='SentKind.Mail',Handle='$W/Handle',FromAddress='$From',ToAddresses="''",Cc="''",Bcc='$Bcc',Subject='$Subject',Body='$Body')])],folder=F)
t+="(filter (lambda (d) (equal? (cadr d) 'error)) (diagnostics 'Blog))\n"
write('04-reader',t,'Public reader, search, comment form and comment mails')
