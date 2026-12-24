from dsl import *
load_domain(); t=''
ALLR=('Reader','Editor')
t+="(create-constant! 'Blog 'SiteAddress 'String \"http://localhost:8080\")\n"
t+="""(create-view-entity! 'Blog 'TagCount "SELECT t.Name AS TagName, w.Handle AS WeblogHandle, COUNT(t.ID) AS Total FROM Blog.WeblogEntryTag AS t JOIN t/Blog.WeblogEntryTag_WeblogEntry/Blog.WeblogEntry AS e JOIN e/Blog.WeblogEntry_Weblog/Blog.Weblog AS w WHERE e.Status = 'Published' GROUP BY t.Name, w.Handle")
(create-view-entity! 'Blog 'SiteTagCount "SELECT t.Name AS TagName, COUNT(t.ID) AS Total FROM Blog.WeblogEntryTag AS t JOIN t/Blog.WeblogEntryTag_WeblogEntry/Blog.WeblogEntry AS e WHERE e.Status = 'Published' GROUP BY t.Name")
"""
for f in 'Shared Reader Accounts Writing Comments Media Design Settings Admin Tasks Seed'.split(): t+=f"(create-folder! 'Blog \"{f}\")\n"
F='Shared'
t+=mf('SUB_Config',{'Name':'String'},'String',[GET('P','RuntimeConfigProperty','[Name=$Name]'),IF('$P != empty and $P/Value != empty',[RET_('$P/Value')],[RET_("''")])],folder=F)
t+=mf('SUB_ConfigOn',{'Name':'String'},'Boolean',[CALL('SUB_Config','Value',Name='$Name'),RET_("$Value = 'true'")],folder=F)
t+=mf('SUB_CurrentAccount',{},'Account',[GET('Me','Account',"[id='[%CurrentUser%]']"),RET_('$Me')],folder=F)
t+=mf('SUB_IsSiteAdmin',{},'Boolean',[GET('Me','System.User',"[id='[%CurrentUser%]'][Active=true()][System.UserRoles/System.UserRole/Name='Administrator']"),RET_('$Me != empty')],folder=F)
t+=mf('SUB_Authorize',{'Handle':'String','Need':'enum WeblogLevel'},'Weblog',[
  GET('W','Weblog','[Handle=$Handle]'), IF('$W = empty',[RET_('empty')]),
  CALL('SUB_IsSiteAdmin','SA'), IF('$SA',[RET_('$W')]),
  GET('P','WeblogPermission',"[WeblogPermission_Weblog=$W][IsPending=false()][WeblogPermission_Account='[%CurrentUser%]'][WeblogPermission_Account/Account/Active=true()]"),
  IF('$P = empty',[RET_('empty')]),
  IF('$P/Level = WeblogLevel.Admin or ($P/Level = WeblogLevel.Author and $Need != WeblogLevel.Admin) or $Need = WeblogLevel.Limited',[RET_('$W')],[RET_('empty')])],folder=F)
t+=mf('SUB_Touch',{'W':'Weblog'},None,[CH('W',True,LastModified='[%CurrentDateTime%]')],folder=F)
t+=mf('SUB_Say',{'Ctx':'PageContext','Ok':'Boolean','Text':'String'},None,[CH('Ctx',refresh=True,Message='$Text',MessageOk='$Ok')],folder=F)
t+=mf('SUB_EntryAddress',{'Handle':'String','Anchor':'String'},'String',[RET_("@Blog.SiteAddress + '/p/blog/' + $Handle + '/entry/' + urlEncode($Anchor)")],folder=F)
t+=mf('SUB_DaysNumber',{'Days':'enum CommentDays'},'Integer',[RET_('if $Days = CommentDays.NotAllowed then -1 else if $Days = CommentDays.D3 then 3 else if $Days = CommentDays.D7 then 7 else if $Days = CommentDays.D14 then 14 else if $Days = CommentDays.D30 then 30 else if $Days = CommentDays.D60 then 60 else if $Days = CommentDays.D90 then 90 else 0')],folder=F)
t+=mf('SUB_DaysChoice',{'Days':'Integer'},'enum CommentDays',[RET_('if $Days = -1 then CommentDays.NotAllowed else if $Days = 3 then CommentDays.D3 else if $Days = 7 then CommentDays.D7 else if $Days = 14 then CommentDays.D14 else if $Days = 30 then CommentDays.D30 else if $Days = 60 then CommentDays.D60 else if $Days = 90 then CommentDays.D90 else CommentDays.NoLimit')],folder=F)
t+=mf('SUB_WouldBeSent',{'Kind':'enum SentKind','Handle':'String','FromAddress':'String','ToAddresses':'String','Cc':'String','Bcc':'String','Subject':'String','Body':'String'},None,[
  NEW('R','WouldBeSent',True,Kind='$Kind',CreatedOn='[%CurrentDateTime%]',WeblogHandle='$Handle',FromAddress='$FromAddress',ToAddresses='$ToAddresses',CcAddresses='$Cc',BccAddresses='$Bcc',Subject='$Subject',Body='$Body')],folder=F)
t+=mf('SUB_AddHit',{'W':'Weblog'},None,[GET('H','WeblogHitCount','[WeblogHitCount_Weblog=$W]'),
  IF('$H = empty',[NEW('H2','WeblogHitCount',True,DailyHits='1',WeblogHitCount_Weblog='$W')],[CH('H',True,DailyHits='$H/DailyHits + 1')])],folder=F)
t+=mf('DS_Session',{},'SessionInfo',[CALL('SUB_CurrentAccount','Me'),CALL('SUB_Config','Site',Name="'site.name'"),CALL('SUB_ConfigOn','Reg',Name="'users.registration.enabled'"),CALL('SUB_IsSiteAdmin','SA'),
  NEW('S','SessionInfo',SiteName='$Site',SignedIn='$Me != empty',SiteAdmin='$SA',RegistrationOpen='$Reg',UserLabel="if $Me = empty then '' else $Me/ScreenName + (if $SA then ', administrator' else ', editor')"),RET_('$S')],ALLR,F)
t+=mf('DS_PageContext',{'Handle':'String','Need':'String','Active':'String'},'PageContext',[
  CALL('SUB_Authorize','W',Handle='$Handle',Need="if $Need = 'Admin' then WeblogLevel.Admin else if $Need = 'Author' then WeblogLevel.Author else WeblogLevel.Limited"),
  CALL('SUB_ConfigOn','Custom',Name="'themes.customtheme.allowed'"),
  IF("$W = empty or (not($Custom) and ($Active = 'theme' or $Active = 'stylesheet' or $Active = 'templates'))",[NEW('No','PageContext',Allowed='false',Active='$Active'),RET_('$No')]),
  CALL('SUB_Authorize','WPost',Handle='$Handle',Need='WeblogLevel.Author'),CALL('SUB_Authorize','WAdmin',Handle='$Handle',Need='WeblogLevel.Admin'),CALL('SUB_IsSiteAdmin','SA'),
  NEW('C','PageContext',Handle='$W/Handle',WeblogName='$W/Name',Active='$Active',Allowed='true',CanPost='$WPost != empty',CanAdmin='$WAdmin != empty',SiteAdmin='$SA',DesignOn='$WAdmin != empty and $Custom',Address="@Blog.SiteAddress + '/p/blog/' + $W/Handle",MessageOk='true'),
  RET_('$C')],('Editor',),F)
t+=mf('DS_AdminContext',{'Active':'String'},'PageContext',[NEW('C','PageContext',Active='$Active',Allowed='true',SiteAdmin='true',MessageOk='true'),RET_('$C')],('SiteAdmin',),F)
t+=mf('DS_Choices',{'Ctx':'PageContext'},'[Choice]',[OVER('L','Ctx','Choice_Owner','Choice'),RET_('$L')],('Editor',),F)
for n in 'EntryForm CategoryForm MediaForm ThemeForm SettingsForm WeblogForm'.split():
  t+=mf('DS_Choices_'+n,{'Form':n},'[Choice]',[OVER('L','Form','Choice_'+n,'Choice'),RET_('$L')],('Editor',),F)
t+=mf('SUB_EntryRow',{'E':'WeblogEntry'},'EntryRow',[
  OVER('W','E','WeblogEntry_Weblog','Weblog'),OVER('A','E','WeblogEntry_Creator','Account'),OVER('K','E','WeblogEntry_WeblogCategory','WeblogCategory'),
  ALL('Tags','WeblogEntryTag','[WeblogEntryTag_WeblogEntry=$E]',[('Name','Ascending')]),V('TagText','String',"''"),LOOP('G','Tags',[SET('TagText',"$TagText + (if $TagText = '' then '' else ' ') + $G/Name")]),
  ALL('Comments','WeblogEntryComment',"[WeblogEntryComment_WeblogEntry=$E][Status='Approved']"),COUNT('N','Comments'),
  JAVA('FormatInZone','Pub',Moment='$E/PubTime',Zone='$W/TimeZoneId',Pattern="'dd MMM yyyy HH:mm'"),
  JAVA('RemoveHtml','Plain',Value='$E/Text'),
  V('Shown','String',"if $E/Summary != empty and trim($E/Summary) != '' then $E/Summary else $E/Text"),
  NEW('R','EntryRow',RecId='$E/RecNo',Handle='$W/Handle',Anchor='$E/Anchor',WeblogName='$W/Name',AuthorName="if $A = empty then '' else $A/ScreenName",CategoryName="if $K = empty then '' else $K/Name",
    Title="if $E/Title != empty and trim($E/Title) != '' then $E/Title else substring($Plain, 0, min(length($Plain), 255))",PubText='$Pub',UpdateText="formatDateTimeUTC($E/UpdateTime, 'dd MMM yyyy HH:mm')",
    StatusLabel='getCaption($E/Status)',StatusClass="if $E/Status = EntryStatus.Published then 'pub' else if $E/Status = EntryStatus.Pending then 'pen' else if $E/Status = EntryStatus.Scheduled then 'sch' else ''",
    TagsText='$TagText',Html='$Shown',HasMore="$E/Summary != empty and trim($E/Summary) != '' and $E/Text != empty and $E/Text != ''",CommentLabel="toString($N) + (if $N = 1 then ' comment' else ' comments')",IsPublished='$E/Status = EntryStatus.Published'),
  RET_('$R')],folder=F)
t+="(filter (lambda (d) (equal? (cadr d) 'error)) (diagnostics 'Blog))\n"
write('03-shared',t,'Rights check, settings, session, page context and the rows every list uses')
