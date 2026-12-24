import pages; from pages import *
load_domain(); t=''; PUB=('Reader','Editor'); ED=('Editor',)
def snip(name,params,body):
    ps=' '.join(f'(parameter {p} Blog.{e})' for p,e in params)
    r=f"(create-snippet! 'Blog '(snippet {name} {ps} {body}))\n"+'\n'.join(P_.post)+f"\n(for-each (lambda (d) (transform! d (lambda (x) (with x 'labelWidth 0)))) (descendants 'Blog.{name} 'Pages$DataView))\n"; P_.n.clear(); P_.post.clear(); return r
# stubs so that the bars can point at pages made later
stubs=[('Home',[]),('Register',[]),('AdminConfig',[]),('Entries',['Handle']),('Comments',['Handle','EntryId']),('Categories',['Handle']),('Blogroll',['Handle']),('Theme',['Handle']),('Stylesheet',['Handle']),('Templates',['Handle']),('Settings',['Handle']),('Members',['Handle']),('Pings',['Handle']),('Maintenance',['Handle']),('Blog',['Handle']),('AdminUsers',[]),('AdminComments',[]),('AdminPingTargets',[]),('AdminPlanetGroups',[]),('AdminPlanetGroup',['GroupHandle']),('AdminTasks',[]),('AdminWouldBeSent',[])]
from common import strpage
for n,ps in stubs: t+=strpage(n,*ps,role='SiteAdmin' if n.startswith('Admin') else 'Editor')
pages.CUR='SNIP_TopBar'
S="$currentObject/SignedIn"
t+=snip('SNIP_TopBar',[],dv('sessionView','DS_Session',box(
  btn('Fernwater Blogs','(show-page-action Blog.Home)','fw-brand',name='brand'),btn('Main menu','(show-page-action Blog.MainMenu)','fw-toplink fw-to-menu',vis=S),btn('Administration','(show-page-action Blog.AdminConfig)','fw-toplink fw-to-admin',vis='$currentObject/SiteAdmin'),
  box(cls='fw-space',name='space'),txt('{1}',A('SessionInfo','UserLabel'),mode='',cls='fw-user',vis=S,name='userLabel'),btn('Sign out','(sign-out-action)','fw-toplink',vis=S),btn('Sign in','(open-link-action "/login.html")','fw-toplink',vis=f'not({S})'),btn('Register','(show-page-action Blog.Register)','fw-toplink',vis=f'not({S}) and $currentObject/RegistrationOpen'),cls='fw-top',name='topBar')))
def nav(cap,page,key,vis=None,**kw):
    n=nm('nav '+cap); post(f"(set-widget! (widget 'Blog.{pages.CUR} '{n}) '(dynamicClasses {q(chr(39).join(['if $currentObject/Active = ',key,' then ','fw-on',' else ','','']))}))")
    return f"(action-button {n} {q(cap)} {go(page,**kw)}{tail('fw-navlink',vis)})"
H={'Handle':'$Ctx/Handle'}; CP='$currentObject/CanPost'; CA='$currentObject/CanAdmin'; DO='$currentObject/DesignOn'
pages.CUR='SNIP_WeblogNav'
t+=snip('SNIP_WeblogNav',[('Ctx','PageContext')],f"(data-view navView (parameter-source (snippet-parameter Ctx) Blog.PageContext) "+box(
  txt('{1}',A('PageContext','WeblogName'),cls='fw-navname',name='weblogName'),lbtn('{1}',[A('PageContext','Handle')],go('Blog',**H),'fw-link fw-navhandle',name='weblogAddress'),
  txt('Weblog',mode='h3'),nav('New entry','EntryEdit','entry',EntryId="'new'",**H),nav('Entries','Entries','entries',CP,**H),nav('Comments','Comments','comments',CP,EntryId="'0'",**H),nav('Categories','Categories','categories',CP,**H),nav('Blogroll','Blogroll','blogroll',CA,**H),nav('Media files','Media','media',CP,DirectoryId="'0'",**H),
  txt('Design',mode='h3',vis=DO),nav('Theme','Theme','theme',DO,**H),nav('Stylesheet','Stylesheet','stylesheet',DO,**H),nav('Templates','Templates','templates',DO,**H),
  txt('Settings',mode='h3',vis=CA,name='headSettings'),nav('Settings','Settings','settings',CA,**H),nav('Members','Members','members',CA,**H),nav('Pings','Pings','pings',CA,**H),nav('Maintenance','Maintenance','maintenance',CA,**H),cls='fw-side',name='side')+')')
pages.CUR='SNIP_AdminNav'
t+=snip('SNIP_AdminNav',[('Ctx','PageContext')],f"(data-view navView (parameter-source (snippet-parameter Ctx) Blog.PageContext) "+box(
  txt('Administration',mode='h3'),nav('Server settings','AdminConfig','admin-config'),nav('Users','AdminUsers','admin-users'),nav('Comments','AdminComments','admin-comments'),nav('Ping targets','AdminPingTargets','admin-pings'),nav('Scheduled tasks','AdminTasks','admin-tasks'),nav('Would be sent','AdminWouldBeSent','admin-sent'),
  txt('Planet',mode='h3'),nav('Default group','AdminPlanetGroup','admin-planet-all',GroupHandle="'all'"),nav('Groups','AdminPlanetGroups','admin-planet'),cls='fw-side',name='side')+')')
t+="""(create-document! 'Blog '(Layout (name "Shell") (content (WebLayoutContent (layoutType Responsive) (widgets (DivContainer (name "shell") (appearance (Appearance (class "fw-shell"))) (widgets (Placeholder (name "Main") (appearance (Appearance))))))))))
(add-widget! (widget 'Blog.Shell 'shell) (snippet-call 'topBarCall 'Blog.SNIP_TopBar) (list 'before (car (descendants 'Blog.Shell 'Pages$Placeholder))))
(list (page-view 'Blog.Shell) (filter (lambda (d) (equal? (cadr d) 'error)) (diagnostics 'Blog)))
"""
write('20-shell',t,'Own layout with the top bar, weblog and administration navigation')
