"""Page notation helpers: widgets are Scheme text; post-steps set what the notation cannot say."""
from dsl import *
import re
class Pg:
    def __init__(s): s.n={}; s.post=[]
P_=Pg(); CUR='X'
def nm(base):
    base=re.sub(r'[^A-Za-z0-9]','',base.title()) or 'Item'; base=base[0].lower()+base[1:40]
    P_.n[base]=P_.n.get(base,0)+1; return base if P_.n[base]==1 else f'{base}{P_.n[base]}'
def post(x): P_.post.append(x)
def tail(cls=None,vis=None,dyn=None): return (f' (class {q(cls)})' if cls else '')+(f' (visible {q(vis)})' if vis else '')
def dync(n,d):
    if d: post(f"(set-widget! (widget 'Blog.{CUR} '{n}) '(dynamicClasses {q(d)}))")
def box(*w,cls=None,vis=None,dyn=None,name='box'):
    n=nm(name); dync(n,dyn); return f"(container {n} {' '.join(w)}{tail(cls,vis)})"
def txt(s,*at,mode='paragraph',cls=None,vis=None,dyn=None,name=None):
    n=nm(name or 'text '+re.sub(r'\{.*?\}','',s)[:24]); dync(n,dyn); m=f' {mode}' if mode else ''
    return f"(dynamic-text {n} {q(s)} {' '.join(at)}{m}{tail(cls,vis)})"
def A(e,a): return f'Blog.{e}.{a}'
def act(mfname,**kw): return f"(microflow-action Blog.{mfname} "+' '.join(f'({k} {v})' for k,v in kw.items())+')'
def row(w): return f'(list-row {w})'
def par(p): return f'(page-parameter {p})'
def ex(e): return f'(expression {q(e)})'
def go(page,**kw): return f"(show-page-action Blog.{page} "+' '.join(f'({k} {ex(v)})' for k,v in kw.items())+')'
def btn(cap,action,cls='fw-btn',vis=None,style=None,name=None):
    return f"(action-button {nm(name or 'btn '+cap)} {q(cap)} {action}{' '+style if style else ''}{tail(cls,vis)})"
def lbtn(cap,at,action,cls='fw-link',vis=None,dyn=None,name=None): # caption from an attribute
    n=nm(name or 'link'); post(f"(set-widget! (widget 'Blog.{CUR} '{n}) '(caption {q(cap)} {' '.join(chr(39)+a if False else a for a in at)}))"); dync(n,dyn)
    return f"(action-button {n} \"Open\" {action}{tail(cls,vis)})"
def field(kind,e,a,label,cls=None,vis=None,area=0,ph=None):
    n=nm('in '+a); r=f"({kind} {n} {A(e,a)} {q(label)}{tail(cls,vis)})"
    if area: post(f"(transform! (widget 'Blog.{CUR} '{n}) (lambda (x) (with x 'numberOfLines {area})))")
    if ph: post(f"(set-widget! (widget 'Blog.{CUR} '{n}) '(placeholderTemplate {q(ph)}))")
    return r
def tb(e,a,l,**k): return field('text-box',e,a,l,**k)
def ta(e,a,l,lines=4,**k): return field('text-area',e,a,l,area=lines,**k)
def ck(e,a,l,**k): return field('check-box',e,a,l,**k)
def pw(e,a,l):
    n=nm('in '+a); post(f"(transform! (widget 'Blog.{CUR} '{n}) (lambda (x) (with x 'isPasswordBox #t)))"); return f"(text-box {n} {A(e,a)} {q(l)})"
def dt(e,a,l): return field('date-picker',e,a,l)
def en(e,a,l,vis=None): return field('radio-buttons',e,a,l,vis=vis)
def cb(e,a,l,vis=None): # enumeration as combo box
    n=nm('in '+a); post(f"(set-widget-value! (widget 'Blog.{CUR} '{n}) \"clearable\" \"false\")"); return f"(combo-box {n} {A(e,a)} (label {q(l)}){tail(None,vis)})"
def choice(e,l,dv,ds=None,assoc=None,vis=None):
    assoc=assoc or e+'_Choice'; n=nm('pick '+l); ds=ds or ('DS_Choices' if e=='PageContext' else 'DS_Choices_'+e); p='Ctx' if e=='PageContext' else 'Form'
    post(f"(set-widget-value! (widget 'Blog.{CUR} '{n}) \"optionsSourceAssociationDataSource\" (microflow-source 'Blog.{ds} '({p} (list-row {dv}))))\n(set-widget-value! (widget 'Blog.{CUR} '{n}) \"optionsSourceAssociationCaptionAttribute\" 'Blog.Choice.Label)\n(set-widget-value! (widget 'Blog.{CUR} '{n}) \"clearable\" \"false\")")
    return f"(combo-box {n} Blog.{assoc} Blog.Choice.Label (label {q(l)}){tail(None,vis)})"
def refcb(e,what,l):
    cap='Label' if what=='LocaleRef' else 'Code'; n=nm('pick '+l)
    post(f"(set-widget-value! (widget 'Blog.{CUR} '{n}) \"optionsSourceAssociationDataSource\" (database-source 'Blog.{what} \"\" '(sort Blog.{what}.{cap})))\n(set-widget-value! (widget 'Blog.{CUR} '{n}) \"optionsSourceAssociationCaptionAttribute\" 'Blog.{what}.{cap})\n(set-widget-value! (widget 'Blog.{CUR} '{n}) \"clearable\" \"false\")")
    return f"(combo-box {n} Blog.{e}_{what} Blog.{what}.{cap} (label {q(l)}))"
def dv(name,mfname,*w,cls=None,vis=None,**kw): P_.n[name]=1; return f"(data-view {name} (microflow-source Blog.{mfname} {' '.join(f'({k} {v})' for k,v in kw.items())}) {' '.join(w)}{tail(cls,vis)})"
def lv(name,mfname,*w,cls='fw-list',vis=None,**kw): P_.n[name]=1; return f"(list-view {name} (microflow-source Blog.{mfname} {' '.join(f'({k} {v})' for k,v in kw.items())}) {' '.join(w)}{tail(cls,vis)})"
def html(e,a,cls,vis=None,tpl='{1}',more=()):
    n=nm('html '+a); post(f"(set-widget-value! (widget 'Blog.{CUR} '{n}) \"tagContentMode\" \"innerHTML\")\n(set-widget-value! (widget 'Blog.{CUR} '{n}) \"tagContentHTML\" {q(tpl)} '{A(e,a)} {' '.join(chr(39)+A(e,m) for m in more)})")
    return f"(widget CustomWidget {n} \"com.mendix.widget.web.htmlelement.HTMLElement\"{tail(cls,vis)})"
def upload(name='upload'):
    n=nm('upload box'); post(f"(add-widget! (widget 'Blog.{CUR} '{n}) '(Pages$FileManager (name \"fileField\") (appearance (Appearance)) (type Upload) (maxFileSize 25)))\n(set-widget! (widget 'Blog.{CUR} 'fileField) '(label \"File\"))")
    return f"(container {n})"
def msg(e,ok=True): 
    g="$currentObject/Message != empty and $currentObject/Message != ''"
    return (txt('{1}',A(e,'Message'),cls='fw-msg',vis=g+' and $currentObject/MessageOk',name='messageOk') if ok else '')+' '+txt('{1}',A(e,'Message'),cls='fw-msg fw-msg-no',vis=g+(' and not($currentObject/MessageOk)' if ok else ''),name='messageProblem')
def page(name,url,params,roles,title,body,layout='Shell',cls='',popup=False):
    ps=' '.join(f'(parameter {p} {t})' for p,t in params)
    spec=f"(page {name} (layout Blog.{layout}) {ps} (title {q(title)}) (placeholder Main {body}))" if not popup else f"(page {name} (layout Atlas_Core.PopupLayout) {ps} (title {q(title)}) (placeholder Main {body}))"
    strs=[p for p,t in params if t=='String']; again=spec
    for p in strs: again=again.replace(f'(parameter {p} String)',f'(parameter {p} Blog.SiteView)',1)
    prep=f"(transform! 'Blog.{name} (lambda (p) (with p 'url \"\"))) (for-each (lambda (p) (if (memq (string->symbol (property p 'name)) '({' '.join(strs)})) (transform! p (lambda (x) (with x 'parameterType '(DataTypes$ObjectType (entity Blog.SiteView))))))) (descendants 'Blog.{name} 'Pages$PageParameter)) "
    t=f"(define (put-{name}) (if (pair? (find-name {q('Blog.'+name)} 'Page)) (begin {prep}(set-page! 'Blog.{name} '{again[:again.index('(placeholder Main')]}(placeholder Main))) (set-page! 'Blog.{name} '{again})) (create-page! 'Blog '{spec})))\n(put-{name})\n"
    if strs: t+=f"(for-each (lambda (p) (if (memq (string->symbol (property p 'name)) '({' '.join(strs)})) (transform! p (lambda (x) (with x 'parameterType '(DataTypes$StringType)))))) (descendants 'Blog.{name} 'Pages$PageParameter))\n"
    t+='\n'.join(P_.post)+'\n'
    t+=f"(for-each (lambda (d) (transform! d (lambda (x) (with x 'labelWidth 0)))) (descendants 'Blog.{name} 'Pages$DataView))\n(for-each (lambda (d) (transform! d (lambda (x) (with (with x 'pageSize 1000) 'editable #t)))) (descendants 'Blog.{name} 'Pages$ListView))\n"
    if url: t+=f"(transform! 'Blog.{name} (lambda (p) (with p 'url {q(url)})))\n"
    t+=f"(allow! 'Blog.{name} '({' '.join('Blog.'+r for r in roles)}) 'replace)\n"
    P_.n.clear(); P_.post.clear(); return t
def start(name): global CUR; CUR=name; P_.n.clear(); P_.post.clear()
