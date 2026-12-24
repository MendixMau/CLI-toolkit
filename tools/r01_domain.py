from dsl import *
import json,os
E={}; A={}; EN={}
def P(name,attrs,gen=None): E[name]={'attrs':dict(attrs),'gen':[gen] if gen else None,'p':True}
def N(name,attrs): E[name]={'attrs':dict(attrs),'gen':None,'p':False}
s=lambda n=255:f'String {n}'; U='String unlimited'; B=lambda d='false':f'Boolean (default "{d}")'; I=lambda d='0':f'Integer (default "{d}")'; D='DateTime'; X='AutoNumber (default "1")'
EN={'WeblogLevel':'(Limited "Limited") (Author "Author") (Admin "Admin")','EntryStatus':'(Draft "Draft") (Published "Published") (Pending "Pending") (Scheduled "Scheduled")',
'CommentStatus':'(Approved "Approved") (Disapproved "Disapproved") (Spam "Spam") (Pending "Pending")',
'TemplateAction':'(Weblog "Weblog") (Permalink "Permalink") (Search "Search") (TagsIndex "Tag index") (Stylesheet "Stylesheet") (Custom "Custom")',
'SentKind':'(Mail "Mail") (Ping "Ping")','CommentDays':'(NotAllowed "Not allowed") (NoLimit "No limit") (D3 "3 days") (D7 "7 days") (D14 "14 days") (D30 "30 days") (D60 "60 days") (D90 "90 days")',
'EntryStateFilter':'(Any "All") (Draft "Draft") (Published "Published") (Pending "Pending") (Scheduled "Scheduled")','EntrySort':'(UpdateTime "Update time") (PubTime "Publication time")',
'CommentStateFilter':'(Any "All") (Pending "Pending") (Approved "Approved") (Disapproved "Disapproved") (Spam "Spam")',
'MediaSort':'(ByName "Name") (ByDate "Date uploaded") (ByType "Type")','MediaTypeFilter':'(Any "Any") (Image "Image") (Video "Video") (Audio "Audio") (Others "Others")',
'SizeOperator':'(GreaterThan "Greater than") (AtLeast "At least") (EqualTo "Equal to") (AtMost "At most") (LessThan "Less than")','SizeUnit':'(Bytes "Bytes") (KB "KB") (MB "MB")',
'AccountFilter':'(Any "All") (Enabled "Enabled") (Disabled "Disabled")','ThemeKind':'(Shared "A shared theme") (CustomTheme "A custom theme")',
'MemberChoice':'(Admin "Admin") (Author "Author") (Limited "Limited") (Remove "Remove")'}
en=lambda n,d=None:f'Enumeration Blog.{n}'+(f' (default "{d}")' if d else '')
# stored records
P('Account',dict(RecNo=X,ScreenName=s(),FullName=s(),Email=s(),LocaleCode=s(20),TimeZoneId=s(50),DateCreated=D,ActivationCode=s(100),NameLower=s(200)),'System.User')
P('Weblog',dict(RecNo=X,Handle=s(),Name=s(),Tagline=s(),About=U,IconPath=s(),EmailAddress=s(),LocaleCode=s(20),TimeZoneId=s(50),EditorTheme=s(),Visible=B('true'),Active=B('true'),AllowComments=B('true'),EmailComments=B(),ModerateComments=B(),DefaultAllowComments=B('true'),DefaultCommentDays=I(),EntryDisplayCount=I('15'),BannedWords=U,DateCreated=D,LastModified=D))
P('WeblogPermission',dict(RecNo=X,Level=en('WeblogLevel'),IsPending=B(),DateCreated=D))
P('WeblogCategory',dict(RecNo=X,Name=s(),Description=s(),Image=s(),Position=I()))
P('WeblogEntry',dict(RecNo=X,Title=s(),Text=U,Summary=U,SearchDescription=s(),Anchor=s(),PubTime=D,UpdateTime=D,Status=en('EntryStatus','Draft'),AllowComments=B('true'),CommentDays=I('7'),PinnedToMain=B(),LocaleCode=s(20)))
P('WeblogEntryTag',dict(Name=s(),TagTime=D))
P('WeblogEntryComment',dict(RecNo=X,Name=s(),Email=s(),Url=s(),Content=U,PostTime=D,Status=en('CommentStatus','Approved'),Notify=B(),RemoteHost=s()))
P('WeblogBookmarkFolder',dict(RecNo=X,Name=s()))
P('WeblogBookmark',dict(RecNo=X,Name=s(),Description=s(),Url=s(),Image=s(),FeedUrl=s(),Priority=I()))
P('MediaFileDirectory',dict(RecNo=X,Name=s(),Description=s()))
P('MediaFile',dict(RecNo=X,Description=s(),CopyrightText=s(1023),SharedForGallery=B(),ContentType=s(),FileLength='Long (default "0")',Width=I('-1'),Height=I('-1'),DateUploaded=D,LastUpdated=D,ThumbData=U),'System.FileDocument')
P('MediaFileTag',dict(Name=s()))
P('WeblogTemplate',dict(RecNo=X,Name=s(),Action=en('TemplateAction'),Description=s(),Link=s(),Navbar=B(),Hidden=B(),LastModified=D,Contents=U))
P('SharedTheme',dict(ThemeKey=s(),Name=s(),Description=U))
P('SharedThemeTemplate',dict(Name=s(),Action=en('TemplateAction'),Description=s(),Link=s(),Navbar=B(),Hidden=B(),Contents=U,Position=I()))
P('PingTarget',dict(RecNo=X,Name=s(),PingUrl=s(),AutoEnabled=B()))
P('AutoPing',{})
P('PingQueueEntry',dict(EntryTime=D,Attempts=I()))
P('RuntimeConfigProperty',dict(Name=s(),Value=U))
P('WeblogHitCount',dict(DailyHits=I()))
P('Planet',dict(Handle=s(),Title=s()))
P('PlanetGroup',dict(RecNo=X,Handle=s(),Title=s()))
P('Subscription',dict(RecNo=X,Title=s(),FeedUrl=s()))
P('WouldBeSent',dict(RecNo=X,Kind=en('SentKind'),CreatedOn=D,WeblogHandle=s(),FromAddress=s(),ToAddresses=U,CcAddresses=U,BccAddresses=U,Subject=s(1000),Body=U))
P('TimeZoneRef',dict(Code=s(50))); P('LocaleRef',dict(Code=s(20),Label=s()))
def a(n,p,c,opt=''): A[n]=(p,c,opt)
CD='(child-delete-behavior delete-me-and-references)'
for n,p,c in [('WeblogPermission_Weblog','WeblogPermission','Weblog'),('WeblogPermission_Account','WeblogPermission','Account'),('WeblogCategory_Weblog','WeblogCategory','Weblog'),('WeblogEntry_Weblog','WeblogEntry','Weblog'),('WeblogEntryTag_WeblogEntry','WeblogEntryTag','WeblogEntry'),('WeblogEntryComment_WeblogEntry','WeblogEntryComment','WeblogEntry'),('WeblogBookmarkFolder_Weblog','WeblogBookmarkFolder','Weblog'),('WeblogBookmark_WeblogBookmarkFolder','WeblogBookmark','WeblogBookmarkFolder'),('MediaFileDirectory_Weblog','MediaFileDirectory','Weblog'),('MediaFile_MediaFileDirectory','MediaFile','MediaFileDirectory'),('MediaFileTag_MediaFile','MediaFileTag','MediaFile'),('WeblogTemplate_Weblog','WeblogTemplate','Weblog'),('SharedThemeTemplate_SharedTheme','SharedThemeTemplate','SharedTheme'),('AutoPing_Weblog','AutoPing','Weblog'),('AutoPing_PingTarget','AutoPing','PingTarget'),('PingQueueEntry_Weblog','PingQueueEntry','Weblog'),('PingQueueEntry_PingTarget','PingQueueEntry','PingTarget'),('WeblogHitCount_Weblog','WeblogHitCount','Weblog'),('PlanetGroup_Planet','PlanetGroup','Planet')]: a(n,p,c,CD)
a('Weblog_Creator','Weblog','Account'); a('Weblog_DefaultCategory','Weblog','WeblogCategory'); a('WeblogEntry_WeblogCategory','WeblogEntry','WeblogCategory'); a('WeblogEntry_Creator','WeblogEntry','Account'); a('MediaFile_Creator','MediaFile','Account'); a('Subscription_PlanetGroup','Subscription','PlanetGroup','many-to-many')
# view objects of the screens (not stored)
N('SessionInfo',dict(SiteName=s(),UserLabel=s(600),SignedIn=B(),SiteAdmin=B(),RegistrationOpen=B()))
N('PageContext',dict(Handle=s(),WeblogName=s(),Address=s(600),Active=s(40),Allowed=B(),CanPost=B(),CanAdmin=B(),SiteAdmin=B(),DesignOn=B(),Message=U,MessageOk=B(),PageNo=I(),HasMore=B(),Total=I(),FocusId='Long (default "0")',FocusName=s(),Note=U,Flag=B(),SearchOn=B(),
  FilterText=s(),FilterTags=s(),FilterFrom='DateTime (localize #f)',FilterUntil='DateTime (localize #f)',EntryState=en('EntryStateFilter','Any'),EntrySort=en('EntrySort','UpdateTime'),CommentState=en('CommentStateFilter','Any'),MediaSort=en('MediaSort','ByName'),MediaType=en('MediaTypeFilter','Any'),SizeOperator=en('SizeOperator','GreaterThan'),SizeValue='Long (default "0")',SizeUnit=en('SizeUnit','Bytes'),AccountState=en('AccountFilter','Any')))
N('Choice',dict(ChoiceId='Long (default "0")',Label=s(),Code=s()))
N('SiteView',dict(SiteName=s(),Description=U,Words=s()))
N('BlogView',dict(Found=B(),Handle=s(),Name=s(),Tagline=s(),Words=s(),CategoryName=s(),TagName=s(),FilterLabel=s(600),PageNo=I(),HasMore=B()))
N('WeblogRow',dict(RecId='Long (default "0")',Handle=s(),Name=s(),Tagline=s(),Address=s(600),RoleLabel=s(40),CanPost=B(),CanAdmin=B(),CanResign=B(),DesignOn=B(),IsCustomTheme=B(),EntryCount=I(),CommentCount=I(),Hits=I()))
N('EntryRow',dict(RecId='Long (default "0")',Handle=s(),Anchor=s(),Title=s(),WeblogName=s(),AuthorName=s(),CategoryName=s(),PubText=s(100),UpdateText=s(100),StatusLabel=s(40),StatusClass=s(40),TagsText=U,Html=U,HasMore=B(),CommentLabel=s(100),IsPublished=B()))
N('TagRow',dict(Name=s(),Total=I()))
N('LinkRow',dict(RecId='Long (default "0")',Name=s(),Description=s(),Url=s(),Picked=B(),IsFocus=B()))
N('EntryView',dict(Found=B(),Handle=s(),Anchor=s(),WeblogName=s(),Title=s(),MetaText=s(1000),TagsText=U,Html=U,CommentLabel=s(100),CommentsOpen=B()))
N('CommentForm',dict(Handle=s(),Anchor=s(),Name=s(),Email=s(),Url=s(),Content=U,Notify=B(),ShowNotify=B(),Question=s(),SumCode=s(),Answer=s(20),Message=U,MessageOk=B()))
N('CommentRow',dict(RecId='Long (default "0")',Name=s(),Email=s(),Url=s(),Content=U,PostText=s(100),StatusLabel=s(40),StatusClass=s(40),RemoteHost=s(),EntryTitle=s(),Handle=s(),Anchor=s(),IsSpam=B()))
N('CommentTextForm',dict(RecId='Long (default "0")',Handle=s(),Content=U,Message=U))
N('AccountForm',dict(RecId='Long (default "0")',UserName=s(200),ScreenName=s(),FullName=s(),Email=s(),Password1=s(),Password2=s(),ActivationCode=s(100),IsEnabled=B('true'),IsAdministrator=B(),Message=U,MessageOk=B(),IsNew=B(),Open=B('true')))
N('ActivateForm',dict(ActivationCode=s(100),Message=U,MessageOk=B(),NeedsCode=B()))
N('WeblogForm',dict(Name=s(),Handle=s(),Tagline=s(),Email=s(),Message=U,Open=B()))
N('EntryForm',dict(RecId='Long (default "0")',Handle=s(),Title=s(),Text=U,Summary=U,TagsText=U,SearchDescription=s(),PubDate='DateTime (localize #f)',PubClock=s(20),CommentDays=en('CommentDays','NoLimit'),Pinned=B(),StatusLabel=s(40),StatusClass=s(40),SavedText=s(200),ZoneName=s(50),Address=s(600),Anchor=s(),CanPost=B(),SiteAdmin=B(),IsPublished=B(),IsSaved=B(),Allowed=B(),CommentCount=I(),Message=U,MessageOk=B()))
N('CategoryRow',dict(RecId='Long (default "0")',Name=s(),Description=s(),IsDefault=B(),InUse=B(),CanRemove=B()))
N('CategoryForm',dict(RecId='Long (default "0")',Handle=s(),Name=s(),Description=s(),Image=s(),InUse=B(),Message=U))
N('BookmarkForm',dict(RecId='Long (default "0")',FolderId='Long (default "0")',Handle=s(),Name=s(),Url=s(),Description=s(),Image=s(),FeedUrl=s(),Message=U))
N('NameForm',dict(RecId='Long (default "0")',Handle=s(),Name=s(),Message=U))
N('MediaRow',dict(RecId='Long (default "0")',Name=s(),Facts=s(),ThumbData=U,IsImage=B(),Picked=B(),DirectoryName=s()))
N('MediaForm',dict(RecId='Long (default "0")',Handle=s(),Name=s(),Description=U,CopyrightText=U,TagsText=s(),SharedForGallery=B(),Facts=s(),ThumbData=U,IsImage=B(),Message=U,MessageOk=B(),Allowed=B()))
N('ThemeForm',dict(Handle=s(),ThemeKind=en('ThemeKind','Shared'),ImportTheme=B(),FirstTime=B(),CurrentName=s(),Message=U,MessageOk=B()))
N('StylesheetForm',dict(Handle=s(),Contents=U,HasOwn=B(),IsShared=B(),HasThemeSheet=B(),Message=U,MessageOk=B()))
N('TemplateRow',dict(RecId='Long (default "0")',Name=s(),ActionLabel=s(40),Description=s(),IsRequired=B(),IsHidden=B(),CanRemove=B()))
N('TemplateForm',dict(RecId='Long (default "0")',Handle=s(),Name=s(),Description=s(),Link=s(),Hidden=B(),Navbar=B(),Contents=U,ActionLabel=s(40),IsRequired=B(),IsCustom=B(),Message=U,MessageOk=B(),Allowed=B()))
N('SettingsForm',dict(Handle=s(),Name=s(),Tagline=s(),IconPath=s(),About=U,Email=s(),EntryDisplayCount=I('15'),IsActive=B(),AllowComments=B(),EmailComments=B(),ShowEmailComments=B(),ModerateComments=B(),ShowModerate=B(),DefaultAllowComments=B(),DefaultCommentDays=en('CommentDays','NoLimit'),ApplyDefaults=B(),BannedWords=U,Message=U,MessageOk=B()))
N('MemberRow',dict(RecId='Long (default "0")',Label=s(600),StateLabel=s(40),Role=en('MemberChoice')))
N('InviteForm',dict(Handle=s(),UserName=s(200),StartsWith=s(),Role=en('WeblogLevel','Limited'),Message=U,MessageOk=B(),Searched=B()))
N('PingRow',dict(RecId='Long (default "0")',Name=s(),PingUrl=s(),IsOn=B()))
N('PingTargetForm',dict(RecId='Long (default "0")',Name=s(),PingUrl=s(),Message=U))
N('ConfigForm',dict(SiteName=s(),ShortName=s(),Description=U,AdminEmail=s(),SuspendPings=B(),RegistrationEnabled=B(),EmailActivation=B(),AllowWeblogCreation=B(),MaxEntries=s(40),CommentsEnabled=B(),IgnoreSpam=B(),EmailNotify=B(),ModerationRequired=B(),UploadsEnabled=B(),TypesAllowed=U,TypesForbidden=U,FileMaxSize=s(40),DirMaxSize=s(40),CustomThemeAllowed=B(),BannedWords=U,Message=U,MessageOk=B()))
N('UserRow',dict(RecId='Long (default "0")',UserName=s(200),Email=s(),ScreenName=s(),IsEnabled=B()))
N('GroupRow',dict(RecId='Long (default "0")',Handle=s(),Title=s()))
N('GroupForm',dict(RecId='Long (default "0")',Handle=s(),Title=s(),SubscriptionUrl=s(),IsDefault=B(),IsSaved=B(),Message=U,MessageOk=B()))
N('SentRow',dict(KindLabel=s(20),CreatedText=s(100),WeblogHandle=s(),FromAddress=s(),ToAddresses=U,CcAddresses=U,BccAddresses=U,Subject=s(1000),Body=U))
N('TaskView',dict(Waiting=I(),Suspended=B(),Message=U,MessageOk=B()))
for n,p,c in [('Choice_Owner','Choice','PageContext'),('PageContext_Choice','PageContext','Choice'),('EntryForm_Choice','EntryForm','Choice'),('CategoryForm_Choice','CategoryForm','Choice'),('MediaForm_Choice','MediaForm','Choice'),('ThemeForm_Choice','ThemeForm','Choice'),('SettingsForm_Choice','SettingsForm','Choice'),('WeblogForm_Choice','WeblogForm','Choice'),
 ('AccountForm_TimeZoneRef','AccountForm','TimeZoneRef'),('AccountForm_LocaleRef','AccountForm','LocaleRef'),('WeblogForm_TimeZoneRef','WeblogForm','TimeZoneRef'),('WeblogForm_LocaleRef','WeblogForm','LocaleRef'),('SettingsForm_TimeZoneRef','SettingsForm','TimeZoneRef'),('SettingsForm_LocaleRef','SettingsForm','LocaleRef'),
 ('MemberRow_PageContext','MemberRow','PageContext'),('LinkRow_PageContext','LinkRow','PageContext'),('MediaRow_PageContext','MediaRow','PageContext'),
 ('Choice_EntryForm','Choice','EntryForm'),('Choice_CategoryForm','Choice','CategoryForm'),('Choice_MediaForm','Choice','MediaForm'),('Choice_ThemeForm','Choice','ThemeForm'),('Choice_SettingsForm','Choice','SettingsForm'),('Choice_WeblogForm','Choice','WeblogForm')]: a(n,p,c)
# one upload object: the platform's file field needs a stored file document
P('UploadedFile',{},'System.FileDocument'); a('UploadedFile_Account','UploadedFile','Account')
json.dump({'ent':E,'assoc':{k:v[:2] for k,v in A.items()}},open(os.path.join(os.path.dirname(__file__),'domain.json'),'w'))
t="(create-module! 'Blog)\n"
for r,d in [('Reader','Reads the public pages and posts comments'),('Editor','Signed-in writer: rights per weblog are checked in every microflow'),('SiteAdmin','Administers the whole server')]: t+=f"(add-module-role! 'Blog.{r} {q(d)})\n"
t+="(add-domain! '(domain Blog\n (enumerations\n"+'\n'.join(f'  ({k} {v})' for k,v in EN.items())+")\n (entities\n"
for n,e in E.items():
    at=' '.join(f'({k} {v})' for k,v in e['attrs'].items())
    t+=f"  ({n} "+('(persistable #f) ' if not e['p'] else '')+(f"(generalization {e['gen'][0]}) " if e['gen'] else '')+(f'(attributes {at})' if at else '')+')\n'
t+=" )\n (associations\n"+'\n'.join(f'  ({k} Blog.{v[0]} Blog.{v[1]}'+(' many-to-many' if v[2]=='many-to-many' else '')+')' for k,v in A.items())+")))\n"
for k,v in A.items():
    if v[2] and v[2]!='many-to-many': t+=f"(change-association! 'Blog.{k} '{v[2]})\n"
# access, in the same script as the entities
PUB=['SessionInfo','SiteView','BlogView','WeblogRow','EntryRow','TagRow','LinkRow','EntryView','CommentForm','CommentRow','AccountForm','ActivateForm','PageContext','Choice']
ADM=['PingTargetForm','ConfigForm','UserRow','GroupRow','GroupForm','SentRow','TaskView']
for n,e in E.items():
    if e['p']: continue
    r="'(Blog.Reader Blog.Editor)" if n in PUB else ("'Blog.SiteAdmin" if n in ADM else "'Blog.Editor")
    ro=[k for k in e['attrs'] if not(k=='Handle' and n in('WeblogForm','GroupForm')) and k in('RecId','Handle','Allowed','SiteAdmin','CanPost','CanAdmin','IsSaved','Html','Address','SumCode')]
    t+=f"(grant! 'Blog.{n} {r} 'read-write"+(f" '(members {' '.join(f'({k} read-only)' for k in ro)})" if ro else '')+")\n"
t+="(grant! 'Blog.TimeZoneRef '(Blog.Reader Blog.Editor) 'read-only)\n(grant! 'Blog.LocaleRef '(Blog.Reader Blog.Editor) 'read-only)\n"
t+="""(grant! 'Blog.UploadedFile 'Blog.Editor 'read-write 'create-anywhere '(xpath "[Blog.UploadedFile_Account = '[%CurrentUser%]']"))
(grant! 'Blog.MediaFile 'Blog.Editor 'none '(members (Name read-only) (Contents read-only)) '(xpath "[Blog.MediaFile_MediaFileDirectory/Blog.MediaFileDirectory/Blog.MediaFileDirectory_Weblog/Blog.Weblog/Blog.WeblogPermission_Weblog/Blog.WeblogPermission[IsPending = false() and (Level = 'Author' or Level = 'Admin')]/Blog.WeblogPermission_Account = '[%CurrentUser%]']"))
(grant! 'Blog.MediaFile 'Blog.SiteAdmin 'none '(members (Name read-only) (Contents read-only)))
"""
for e,x in [('Weblog','Handle'),('WeblogEntry','Anchor'),('WeblogEntry','Status PubTime'),('WeblogEntry','RecNo'),('WeblogEntryTag','Name'),('WeblogEntryComment','PostTime'),('Account','NameLower'),('RuntimeConfigProperty','Name'),('WouldBeSent','CreatedOn')]:
    t+=f"(add-index! 'Blog.{e} "+' '.join(f"'{k}" for k in x.split())+")\n"
t+="""(rename! 'User 'Editor)
(add-module-roles! 'Editor '(Blog.Reader Blog.Editor))
(add-module-roles! 'Administrator '(Blog.Reader Blog.Editor Blog.SiteAdmin System.User))
(add-user-role! 'Anonymous '(System.User Blog.Reader))
(set-anonymous-access! 'Anonymous)
(layout-domain-model! 'Blog)
(list (role-matrix 'Blog) (filter (lambda (d) (equal? (cadr d) 'error)) (diagnostics 'Blog)))
"""
write('01-domain',t,'Domain model, roles and access of the Blog module')
