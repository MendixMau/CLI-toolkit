from dsl import *
load_domain(); t=''; F='Writing'; ED=('Editor',)
def no(txt,v='Form'): return [CH(v,refresh=True,Message=txt,MessageOk='false'),RET_()]
def toast(txt): return RAW(f'show-message information {q("{1}")} {q(txt)} (non-blocking)')
def say(ok,txt): return [CALL('SUB_Say',Ctx='$Ctx',Ok=ok,Text=txt),RET_()]
t+=mf('SUB_Entry_CanWrite',{'E':'WeblogEntry','CanPost':'Boolean'},'Boolean',[RET_('$CanPost or $E/Status = EntryStatus.Draft or $E/Status = EntryStatus.Pending')],folder=F)
t+=mf('SUB_Entry_MakeAnchor',{'E':'WeblogEntry','W':'Weblog'},'String',[JAVA('AnchorBase','Base',Title='$E/Title',EntryText='$E/Text',PubTime='$E/PubTime'),V('Name','String','$Base'),V('N','Integer','0'),V('Free','Boolean','false'),
  RAW('''while "not($Free)"
    (w1 retrieve Same (from Blog.WeblogEntry) (where "[Blog.WeblogEntry_Weblog=$W][Anchor=$Name]") (first))
    (w2 decision "$Same = empty" (true w3) (false w4))
    (w3 change-variable Free "true" (goto w6))
    (w4 change-variable N "$N + 1")
    (w5 change-variable Name "$Base + toString($N)")
    (w6 merge)'''),RET_('$Name')],folder=F)
t+=mf('SUB_Entry_SetTags',{'E':'WeblogEntry','TagsText':'String'},None,[JAVA('NormalizeTags','Norm',Value='$TagsText'),ALL('Old','WeblogEntryTag','[WeblogEntryTag_WeblogEntry=$E]'),
  LOOP('G','Old',[IF("not(contains(' ' + $Norm + ' ', ' ' + $G/Name + ' '))",[DEL('G')])]),V('Rest','String','$Norm'),
  RAW('''while "$Rest != ''"
    (w1 create-variable Word String "if contains($Rest, ' ') then substringBefore($Rest, ' ') else $Rest")
    (w2 change-variable Rest "if contains($Rest, ' ') then substringAfter($Rest, ' ') else ''")
    (w3 retrieve Has (from Blog.WeblogEntryTag) (where "[Blog.WeblogEntryTag_WeblogEntry=$E][Name=$Word]") (first))
    (w4 decision "$Has = empty" (true w5) (false w6))
    (w5 create T Blog.WeblogEntryTag (set Blog.WeblogEntryTag.Name "$Word") (set Blog.WeblogEntryTag.TagTime "$E/UpdateTime") (set Blog.WeblogEntryTag_WeblogEntry "$E") (commit))
    (w6 merge)''')],folder=F)
t+=mf('SUB_QueuePings',{'W':'Weblog'},None,[CALL('SUB_ConfigOn','Off',Name="'pings.suspendPingProcessing'"),IF('$Off',[RET_()]),ALL('As','AutoPing','[AutoPing_Weblog=$W]'),
  LOOP('A','As',[OVER('T','A','AutoPing_PingTarget','PingTarget'),GET('Q','PingQueueEntry','[PingQueueEntry_Weblog=$W][PingQueueEntry_PingTarget=$T]'),IF('$Q = empty',[NEW('Q2','PingQueueEntry',True,EntryTime='[%CurrentDateTime%]',Attempts='0',PingQueueEntry_Weblog='$W',PingQueueEntry_PingTarget='$T')])])],folder='Shared')
t+=mf('SUB_Entry_AfterStore',{'E':'WeblogEntry','W':'Weblog'},None,[IF('$E/Status = EntryStatus.Published',[CALL('SUB_Touch',W='$W'),CALL('SUB_QueuePings',W='$W')])],folder=F)
t+=mf('SUB_Mail_PendingEntry',{'E':'WeblogEntry','W':'Weblog'},None,[OVER('A','E','WeblogEntry_Creator','Account'),
  ALL('Ps','WeblogPermission',"[WeblogPermission_Weblog=$W][IsPending=false()][WeblogPermission_Account/Account/Active=true()][Level='Author' or Level='Admin' or WeblogPermission_Account/Account/System.UserRoles/System.UserRole/Name='Administrator']",[('RecNo','Ascending')]),
  V('To','String',"''"),LOOP('P','Ps',[OVER('U','P','WeblogPermission_Account','Account'),IF("$U/Email != empty and $U/Email != ''",[SET('To',"$To + (if $To = '' then '' else ', ') + $U/Email")])]),
  V('Mail','String',"if $A = empty or $A/Email = empty then '' else $A/Email"),V('Who','String',"if $A = empty then '' else $A/Name"),V('Cc','String',"if $A != empty and $A/Active then $Mail else ''"),
  IF("$To = '' and $Cc = ''",[RET_()]),
  CALL('SUB_WouldBeSent',Kind='SentKind.Mail',Handle='$W/Handle',FromAddress='$Mail',ToAddresses='$To',Cc='$Cc',Bcc="''",Subject="'Roller: new post pending review in weblog \"' + $W/Name + '\" (' + $W/Handle + ')'",
    Body="'User [' + $Who + '] has submitted a new weblog entry for your review. Please review this post and either publish it or save it as a draft so that user [' + $Who + '] may edit it again.\n\nLink to edit the pending post:\n<' + @Blog.SiteAddress + '/p/weblog/' + $W/Handle + '/entry/' + toString($E/RecNo) + '>'")],folder=F)
t+=mf('SUB_EntryForm_Fill',{'Form':'EntryForm','E':'WeblogEntry','W':'Weblog'},None,[
  ALL('Tags','WeblogEntryTag','[WeblogEntryTag_WeblogEntry=$E]',[('Name','Ascending')]),V('TagText','String',"''"),LOOP('G','Tags',[SET('TagText',"$TagText + (if $TagText = '' then '' else ' ') + $G/Name")]),
  ALL('Cs','WeblogEntryComment','[WeblogEntryComment_WeblogEntry=$E]'),COUNT('N','Cs'),CALL('SUB_EntryAddress','Link',Handle='$W/Handle',Anchor='$E/Anchor'),CALL('SUB_DaysChoice','Days',Days='$E/CommentDays'),
  JAVA('FormatInZone','DayText',Moment='$E/PubTime',Zone='$W/TimeZoneId',Pattern="'yyyy-MM-dd'"),JAVA('FormatInZone','Clock',Moment='$E/PubTime',Zone='$W/TimeZoneId',Pattern="'HH:mm:ss'"),
  CH('Form',RecId='$E/RecNo',Title='$E/Title',Text='$E/Text',Summary='$E/Summary',TagsText='$TagText',SearchDescription='$E/SearchDescription',PubDate="if $DayText = '' then empty else parseDateTimeUTC($DayText, 'yyyy-MM-dd')",PubClock='$Clock',CommentDays='$Days',Pinned='$E/PinnedToMain',
    StatusLabel='getCaption($E/Status)',StatusClass="if $E/Status = EntryStatus.Published then 'pub' else if $E/Status = EntryStatus.Pending then 'pen' else if $E/Status = EntryStatus.Scheduled then 'sch' else ''",SavedText="'Last saved ' + formatDateTimeUTC($E/UpdateTime, 'dd MMM yyyy HH:mm') + ' UTC'",Address='$Link',Anchor='$E/Anchor',IsPublished='$E/Status = EntryStatus.Published',IsSaved='true',CommentCount='$N')],folder=F)
t+=mf('DS_EntryForm',{'Ctx':'PageContext','Id':'String'},'EntryForm',[CALL('SUB_Authorize','W',Handle='$Ctx/Handle',Need='WeblogLevel.Limited'),NEW('Form','EntryForm',Allowed='false',MessageOk='true'),IF('$W = empty',[RET_('$Form')]),
  CALL('SUB_Authorize','WPost',Handle='$Ctx/Handle',Need='WeblogLevel.Author'),CALL('SUB_IsSiteAdmin','SA'),CALL('SUB_DaysChoice','Days',Days='$W/DefaultCommentDays'),
  CH('Form',Handle='$W/Handle',Allowed='true',CanPost='$WPost != empty',SiteAdmin='$SA',ZoneName='$W/TimeZoneId',CommentDays='$Days',StatusLabel="'Not saved'"),
  ALL('Ks','WeblogCategory','[WeblogCategory_Weblog=$W]',[('Position','Descending')]),V('KeepId','Integer','-1'),
  IF("$Id != 'new'",[V('No','Integer','parseInteger($Id, -1)'),GET('E','WeblogEntry','[WeblogEntry_Weblog=$W][RecNo=$No]'),IF('$E = empty',[CH('Form',Allowed='false',Handle='empty'),RET_('$Form')]),
     CALL('SUB_Entry_CanWrite','Can',E='$E',CanPost='$WPost != empty'),IF('not($Can)',[CH('Form',Allowed='false',Handle='empty'),RET_('$Form')]),CALL('SUB_EntryForm_Fill',Form='$Form',E='$E',W='$W'),OVER('EK','E','WeblogEntry_WeblogCategory','WeblogCategory'),IF('$EK != empty',[SET('KeepId','$EK/RecNo')])]),
  LOOP('K','Ks',[NEW('C','Choice',ChoiceId='$K/RecNo',Label='$K/Name',Choice_EntryForm='$Form'),IF('$KeepId = -1 or $KeepId = $K/RecNo',[CH('Form',EntryForm_Choice='$C')])]),RET_('$Form')],ED,F)
t+=mf('SUB_Entry_OrNew',{'Found':'WeblogEntry','W':'Weblog','Me':'Account'},'WeblogEntry',[IF('$Found != empty',[RET_('$Found')]),NEW('Fresh','WeblogEntry',Status='EntryStatus.Draft',LocaleCode='$W/LocaleCode',WeblogEntry_Weblog='$W',WeblogEntry_Creator='$Me'),RET_('$Fresh')],folder=F)
t+=mf('SUB_Entry_Save',{'Form':'EntryForm','Publish':'Boolean'},None,[
  CALL('SUB_Authorize','W',Handle='$Form/Handle',Need='WeblogLevel.Limited'),IF('$W = empty',no("'You may not write on this weblog.'")),CALL('SUB_Authorize','WPost',Handle='$Form/Handle',Need='WeblogLevel.Author'),CALL('SUB_IsSiteAdmin','SA'),
  GET('Old','WeblogEntry','[WeblogEntry_Weblog=$W][RecNo=$Form/RecId]'),IF('$Form/RecId > 0 and $Old = empty',no("'This entry does not exist any more.'")),
  IF('$Old != empty',[CALL('SUB_Entry_CanWrite','Can',E='$Old',CanPost='$WPost != empty'),IF('not($Can)',no("'You may change only drafts and entries that wait for review.'"))]),
  IF("$Form/Title = empty or trim($Form/Title) = ''",no("'Enter a title.'")),IF('length($Form/Title) > 255',no("'The title can hold at most 255 characters.'")),IF("$Form/Text = empty or trim($Form/Text) = ''",no("'Enter the text of the entry.'")),
  IF('$Form/TagsText != empty and length($Form/TagsText) > 255',no("'The tags can hold at most 255 characters.'")),IF('$Form/SearchDescription != empty and length($Form/SearchDescription) > 255',no("'The search description can hold at most 255 characters.'")),
  OVER('C','Form','EntryForm_Choice','Choice'),IF('$C = empty',no("'Choose a category.'")),GET('K','WeblogCategory','[WeblogCategory_Weblog=$W][RecNo=$C/ChoiceId]'),IF('$K = empty',no("'This category does not exist any more. Choose another one.'")),
  JAVA('ParseInZone','When',Day='$Form/PubDate',Clock='$Form/PubClock',Zone='$W/TimeZoneId'),IF('$Form/PubDate != empty and $When = empty',no("'Enter the time as HH:MM or HH:MM:SS, for example 09:30.'")),
  CALL('SUB_DaysNumber','Days',Days='$Form/CommentDays'),CALL('SUB_CurrentAccount','Me'),
  V('Now','DateTime','[%CurrentDateTime%]'),V('State','enum EntryStatus',"if not($Publish) then EntryStatus.Draft else if $WPost = empty then EntryStatus.Pending else if $When != empty and $When > addMinutes($Now, 1) then EntryStatus.Scheduled else EntryStatus.Published"),
  CALL('SUB_Entry_OrNew','E',Found='$Old',W='$W',Me='$Me'),
  RAW(f'change E (set Blog.WeblogEntry.Title "$Form/Title") (set Blog.WeblogEntry.Text "$Form/Text") (set Blog.WeblogEntry.Summary "$Form/Summary") (set Blog.WeblogEntry.SearchDescription "$Form/SearchDescription") (set Blog.WeblogEntry.Status "$State") (set Blog.WeblogEntry.PubTime "if $When = empty and $State = Blog.EntryStatus.Published then $Now else $When") (set Blog.WeblogEntry.UpdateTime "$Now") (set Blog.WeblogEntry.CommentDays "$Days") (set Blog.WeblogEntry.AllowComments "$Days != -1") (set Blog.WeblogEntry_WeblogCategory "$K") (set Blog.WeblogEntry.PinnedToMain "if $SA then $Form/Pinned else $E/PinnedToMain")'),
  IF("$E/Anchor = empty or $E/Anchor = ''",[CALL('SUB_Entry_MakeAnchor','Anchor',E='$E',W='$W'),RAW('change E (set Blog.WeblogEntry.Anchor "$Anchor")')]),
  COMMIT('E'),CALL('SUB_Entry_SetTags',E='$E',TagsText='$Form/TagsText'),CALL('SUB_Entry_AfterStore',E='$E',W='$W'),IF('$State = EntryStatus.Pending',[CALL('SUB_Mail_PendingEntry',E='$E',W='$W')]),
  CALL('SUB_EntryForm_Fill',Form='$Form',E='$E',W='$W'),
  CH('Form',refresh=True,MessageOk='true',Message="if $State = EntryStatus.Draft then 'Entry saved as draft.' else if $State = EntryStatus.Pending then 'Entry submitted for review.' else if $State = EntryStatus.Scheduled then 'Entry scheduled. It will be published at the publication time.' else 'Entry published.'")],folder=F)
t+=mf('ACT_Entry_SaveDraft',{'Form':'EntryForm'},None,[CALL('SUB_Entry_Save',Form='$Form',Publish='false')],ED,F)
t+=mf('ACT_Entry_Publish',{'Form':'EntryForm'},None,[CALL('SUB_Entry_Save',Form='$Form',Publish='true')],ED,F)
def recent(n,state,attr,post): return mf('DS_Recent_'+n,{'Form':'EntryForm'},'[LinkRow]',[LIST('Rows','LinkRow'),CALL('SUB_Authorize','W',Handle='$Form/Handle',Need='WeblogLevel.Author' if post else 'WeblogLevel.Limited'),IF('$W = empty',[RET_('$Rows')]),
  ALL('Es','WeblogEntry',f"[WeblogEntry_Weblog=$W][Status='{state}']",[(attr,'Descending')],("0","20")),LOOP('E','Es',[NEW('R','LinkRow',RecId='$E/RecNo',Name='$E/Title',IsFocus='$E/RecNo = $Form/RecId'),ADD('Rows','$R')]),RET_('$Rows')],ED,F)
t+=recent('Drafts','Draft','UpdateTime',0)+recent('Pending','Pending','UpdateTime',0)+recent('Published','Published','PubTime',1)+recent('Scheduled','Scheduled','PubTime',1)
t+=mf('SUB_Entry_Remove',{'Handle':'String','RecId':'Integer'},'String',[CALL('SUB_Authorize','W',Handle='$Handle',Need='WeblogLevel.Limited'),IF('$W = empty',[RET_("'You may not write on this weblog.'")]),CALL('SUB_Authorize','WPost',Handle='$Handle',Need='WeblogLevel.Author'),
  GET('E','WeblogEntry','[WeblogEntry_Weblog=$W][RecNo=$RecId]'),IF('$E = empty',[RET_("'This entry does not exist any more.'")]),CALL('SUB_Entry_CanWrite','Can',E='$E',CanPost='$WPost != empty'),IF('not($Can)',[RET_("'You may delete only drafts and entries that wait for review.'")]),
  V('Was','Boolean','$E/Status = EntryStatus.Published'),DEL('E'),IF('$Was',[CALL('SUB_Touch',W='$W')]),RET_("''")],folder=F)
# entries list
PAGE='30'
FILT=[OVER('C','Ctx','PageContext_Choice','Choice'),V('Cat','Integer','if $C = empty then 0 else $C/ChoiceId'),V('Txt','String',"if $Ctx/FilterText = empty then '' else $Ctx/FilterText"),
  JAVA('ParseInZone','From',Day='$Ctx/FilterFrom',Clock="'00:00'",Zone='$W/TimeZoneId'),JAVA('ParseInZone','Until',Day='$Ctx/FilterUntil',Clock="'23:59:59'",Zone='$W/TimeZoneId'),
  V('Tags','String',"if $Ctx/FilterTags = empty then '' else toLowerCase(trim(replaceAll($Ctx/FilterTags, '[ ,]+', ' ')))"),
  V('T1','String',"if contains($Tags, ' ') then substringBefore($Tags, ' ') else $Tags"),V('R1','String',"if contains($Tags, ' ') then substringAfter($Tags, ' ') else ''"),V('T2','String',"if contains($R1, ' ') then substringBefore($R1, ' ') else $R1"),V('R2','String',"if contains($R1, ' ') then substringAfter($R1, ' ') else ''"),V('T3','String',"if contains($R2, ' ') then substringBefore($R2, ' ') else $R2"),
  V('State','String',"if $Ctx/EntryState = empty then 'Any' else getKey($Ctx/EntryState)")]
XP="[WeblogEntry_Weblog=$W][$Cat = 0 or WeblogEntry_WeblogCategory/WeblogCategory/RecNo=$Cat][$Txt = '' or contains(Text,$Txt) or contains(Summary,$Txt) or contains(Title,$Txt)][$From = empty or PubTime>=$From][$Until = empty or PubTime<=$Until][$Tags = '' or WeblogEntryTag_WeblogEntry/WeblogEntryTag/Name=$T1 or ($T2 != '' and WeblogEntryTag_WeblogEntry/WeblogEntryTag/Name=$T2) or ($T3 != '' and WeblogEntryTag_WeblogEntry/WeblogEntryTag/Name=$T3)][$State = 'Any' or ($State = 'Draft' and Status='Draft') or ($State = 'Published' and Status='Published') or ($State = 'Pending' and Status='Pending') or ($State = 'Scheduled' and Status='Scheduled')]"
t+=mf('SUB_Entries_Count',{'Ctx':'PageContext'},None,[CALL('SUB_Authorize','W',Handle='$Ctx/Handle',Need='WeblogLevel.Author'),IF('$W = empty',[RET_()]),*FILT,ALL('All','WeblogEntry',XP),COUNT('N','All'),CH('Ctx',refresh=True,Total='$N',HasMore=f'($Ctx/PageNo + 1) * {PAGE} < $N')],folder=F)
t+=mf('DS_Entries',{'Ctx':'PageContext'},'[EntryRow]',[LIST('Rows','EntryRow'),CALL('SUB_Authorize','W',Handle='$Ctx/Handle',Need='WeblogLevel.Author'),IF('$W = empty',[RET_('$Rows')]),*FILT,
  IF('$Ctx/EntrySort = EntrySort.PubTime',[ALL('A1','WeblogEntry',XP,[('PubTime','Descending')],(f'$Ctx/PageNo * {PAGE}',PAGE)),LOOP('E1','A1',[CALL('SUB_EntryRow','Row1',E='$E1'),CH('Row1',Html='empty'),ADD('Rows','$Row1')])],
     [ALL('A2','WeblogEntry',XP,[('UpdateTime','Descending')],(f'$Ctx/PageNo * {PAGE}',PAGE)),LOOP('E2','A2',[CALL('SUB_EntryRow','Row2',E='$E2'),CH('Row2',Html='empty'),ADD('Rows','$Row2')])]),RET_('$Rows')],ED,F)
def cats(): return [NEW('Any','Choice',ChoiceId='0',Label="'Any category'",Choice_Owner='$Ctx'),CH('Ctx',PageContext_Choice='$Any'),ALL('Ks','WeblogCategory','[WeblogCategory_Weblog=$W]',[('Position','Ascending')]),LOOP('K','Ks',[NEW('Ch','Choice',ChoiceId='$K/RecNo',Label='$K/Name',Choice_Owner='$Ctx')])]
t+=mf('DS_EntriesContext',{'Handle':'String'},'PageContext',[CALL('DS_PageContext','Ctx',Handle='$Handle',Need="'Author'",Active="'entries'"),IF('not($Ctx/Allowed)',[RET_('$Ctx')]),GET('W','Weblog','[Handle=$Ctx/Handle]'),*cats(),CALL('SUB_Entries_Count',Ctx='$Ctx'),RET_('$Ctx')],ED,F)
t+=mf('ACT_Entries_Search',{'Ctx':'PageContext'},None,[CH('Ctx',PageNo='0',Message="''"),CALL('SUB_Entries_Count',Ctx='$Ctx')],ED,F)
t+=mf('ACT_Entries_Newer',{'Ctx':'PageContext'},None,[CH('Ctx',PageNo='max(0, $Ctx/PageNo - 1)'),CALL('SUB_Entries_Count',Ctx='$Ctx')],ED,F)
t+=mf('ACT_Entries_Older',{'Ctx':'PageContext'},None,[IF('$Ctx/HasMore',[CH('Ctx',PageNo='$Ctx/PageNo + 1')]),CALL('SUB_Entries_Count',Ctx='$Ctx')],ED,F)
t+=mf('ACT_Entries_Delete',{'Ctx':'PageContext','Row':'EntryRow'},None,[CALL('SUB_Entry_Remove','P',Handle='$Ctx/Handle',RecId='$Row/RecId'),CALL('SUB_Entries_Count',Ctx='$Ctx'),CALL('SUB_Say',Ctx='$Ctx',Ok="$P = ''",Text="if $P = '' then 'Entry deleted: ' + $Row/Title else $P")],ED,F)
t+="(create-page! 'Blog '(page EntryEdit (layout Atlas_Core.Atlas_TopBar) (parameter Handle String) (parameter EntryId String) (placeholder Main)))\n(for-each (lambda (p) (transform! p (lambda (x) (with x 'parameterType '(DataTypes$StringType))))) (descendants 'Blog.EntryEdit 'Pages$PageParameter))\n(allow! 'Blog.EntryEdit 'Blog.Editor)\n"
t+=mf('ACT_Entry_Delete',{'Form':'EntryForm'},None,[CALL('SUB_Entry_Remove','P',Handle='$Form/Handle',RecId='$Form/RecId'),IF("$P != ''",no('$P')),SHOW('EntryEdit',Handle='$Form/Handle',EntryId="'new'"),toast("'Entry deleted: ' + $Form/Title")],ED,F)
t+="(filter (lambda (d) (equal? (cadr d) 'error)) (diagnostics 'Blog))\n"
write('06-entries',t,'Entry editor, entries list, delete, review mail, ping queue')
