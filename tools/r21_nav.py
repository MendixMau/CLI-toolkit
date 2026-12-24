from common import *
load_domain(); t=''; F='Navigation'
t+="(create-folder! 'Blog \"Navigation\")\n"
for n,ps,r in [('EntryPage',['Handle','Anchor'],'Reader'),('Search',['Handle','Words'],'Reader'),('MediaEdit',['Handle','MediaId'],'Editor'),('MediaAdd',['Handle','DirectoryId'],'Editor'),('TemplateEdit',['Handle','TemplateId'],'Editor'),('Resign',['Handle'],'Editor'),('WeblogRemove',['Handle'],'Editor')]: t+=strpage(n,*ps,role=r)
t+="(allow! 'Blog.Blog '(Blog.Reader Blog.Editor))\n(allow! 'Blog.EntryPage 'Blog.Editor)\n(allow! 'Blog.Search 'Blog.Editor)\n"
def nav(n,params,page,roles=ED,**kw): return mf('NAV_'+n,params,None,[SHOW(page,**kw)],roles,F)
W={'Row':'WeblogRow'}; HR='$Row/Handle'
t+=nav('Blog',W,'Blog',PUB,Handle=HR)+nav('Blog_OfRow',{'Row':'EntryRow'},'Blog',PUB,Handle=HR)+nav('EntryPage',{'Row':'EntryRow'},'EntryPage',PUB,Handle=HR,Anchor='$Row/Anchor')+nav('EntryPage_OfComment',{'Row':'CommentRow'},'EntryPage',Handle=HR,Anchor='$Row/Anchor')
t+=nav('Blog_OfEntry',{'View':'EntryView'},'Blog',PUB,Handle='$View/Handle')+nav('EntryPage_OfForm',{'Form':'EntryForm'},'EntryPage',Handle='$Form/Handle',Anchor='$Form/Anchor')
t+=nav('EntryEdit',{'Row':'EntryRow'},'EntryEdit',Handle=HR,EntryId='toString($Row/RecId)')+nav('EntryEdit_Recent',{'Form':'EntryForm','Row':'LinkRow'},'EntryEdit',Handle='$Form/Handle',EntryId='toString($Row/RecId)')+nav('Comments_OfForm',{'Form':'EntryForm'},'Comments',Handle='$Form/Handle',EntryId='toString($Form/RecId)')
t+=nav('Menu_NewEntry',W,'EntryEdit',Handle=HR,EntryId="'new'")+nav('Menu_Entries',W,'Entries',Handle=HR)+nav('Menu_Comments',W,'Comments',Handle=HR,EntryId="'0'")+nav('Menu_Theme',W,'Theme',Handle=HR)+nav('Menu_Templates',W,'Templates',Handle=HR)+nav('Menu_Settings',W,'Settings',Handle=HR)+nav('Menu_Resign',W,'Resign',Handle=HR)
t+=nav('User',{'Row':'UserRow'},'AdminUserEdit',SA,UserId='toString($Row/RecId)')+nav('PlanetGroup',{'Row':'GroupRow'},'AdminPlanetGroup',SA,GroupHandle='$Row/Handle')
C={'Ctx':'PageContext'}
t+=nav('MediaEdit',{'Ctx':'PageContext','Row':'MediaRow'},'MediaEdit',Handle='$Ctx/Handle',MediaId='toString($Row/RecId)')+nav('MediaAdd',C,'MediaAdd',Handle='$Ctx/Handle',DirectoryId='toString($Ctx/FocusId)')+nav('TemplateEdit',{'Ctx':'PageContext','Row':'TemplateRow'},'TemplateEdit',Handle='$Ctx/Handle',TemplateId='toString($Row/RecId)')
t+=nav('BlogAdmin',C,'Blog',Handle='$Ctx/Handle')
def words(n,params,h,w): return mf(n,params,None,[V('Words','String',f"if {w} = empty or trim(replaceAll({w}, '[/\\\\\\\\]', ' ')) = '' then '-' else trim(replaceAll({w}, '[/\\\\\\\\]', ' '))"),SHOW('Search',Handle=h,Words='$Words')],PUB,F)
t+=words('ACT_Search_FromHome',{'View':'SiteView'},"'-'",'$View/Words')+words('ACT_Search_FromBlog',{'View':'BlogView'},'$View/Handle','$View/Words')
t+=TAIL
write('21-navigation',t,'Microflows that open a page for a row')
