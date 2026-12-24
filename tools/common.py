from dsl import *
ED=('Editor',); SA=('SiteAdmin',); PUB=('Reader','Editor')
def toast(txt): return RAW(f'show-message information {q("{1}")} {q(txt)} (non-blocking)')
def say(ok,txt): return [CALL('SUB_Say',Ctx='$Ctx',Ok=ok,Text=txt)]
def bad(txt): return [CALL('SUB_Say',Ctx='$Ctx',Ok='false',Text=txt),RET_()]
def no(txt,flag=True): return [CH('Form',refresh=True,Message=txt,**({'MessageOk':'false'} if flag else {})),RET_()]
def ok(txt): return [CH('Form',refresh=True,Message=txt,MessageOk='true')]
NR="'You do not have the right to do this on this weblog.'"
def auth(l,h='$Ctx/Handle',err=None): return [CALL('SUB_Authorize','W',Handle=h,Need='WeblogLevel.'+l),IF('$W = empty',err or bad(NR))]
def fauth(l,flag=True): return auth(l,'$Form/Handle',no(NR,flag))
CUSTOM_OFF="'Custom themes are switched off on this server.'"
def design(err): return [CALL('SUB_ConfigOn','CustomOn',Name="'themes.customtheme.allowed'"),IF('not($CustomOn)',err(CUSTOM_OFF))]
def popup(name,ent,role='Editor'): return f"(create-page! 'Blog '(page {name} (layout Atlas_Core.PopupLayout) (parameter Form Blog.{ent}) (parameter Ctx Blog.PageContext) (placeholder Main)))\n(allow! 'Blog.{name} 'Blog.{role})\n"
def strpage(name,*ps,role='Editor'):
  return f"(create-page! 'Blog '(page {name} (layout Atlas_Core.Atlas_TopBar) {' '.join(f'(parameter {p} String)' for p in ps)} (placeholder Main)))\n"+(f"(for-each (lambda (p) (transform! p (lambda (x) (with x 'parameterType '(DataTypes$StringType))))) (descendants 'Blog.{name} 'Pages$PageParameter))\n" if ps else '')+f"(allow! 'Blog.{name} 'Blog.{role})\n"
TAIL="(filter (lambda (d) (equal? (cadr d) 'error)) (diagnostics 'Blog))\n"
