"""Page notation: Python functions that write create-page!/set-page! forms. Sources: scripts/gen/p_*.py. See README.md."""
import re,sys
from meta import *
CNT={}; cur={'name':None,'n':CNT,'post':[]}; OUT=[]
def nm(p):
    if cur.get('name') is None: CNT[p]=CNT.get(p,0)+1; return 'g%s%d'%(p,CNT[p])
    cur['n'][p]=cur['n'].get(p,0)+1; return '%s%d'%(p,cur['n'][p])
def A(a):
    """'Entity.Attr' | 'Entity|Assoc>Attr' (path) | '=expression', each with :date :dt :n0 :n1 :n2"""
    f=None
    m=re.match(r'(.*):(date|dt|n0|n1|n2|plain)$',a,re.S)
    if m: a,f=m.groups()
    if a.startswith('='): r='(expression %s)'%q(macros(a[1:]))
    elif '|' in a:
        e,p=a.split('|'); parts=p.split('>'); r='(path'; e=ent(e)
        for x in parts[:-1]:
            qn,pa,c=ASS[x]; e=c if pa==e else pa; r+=' %s %s'%(qn,e)
        r+=' %s)'%member(e,parts[-1])
    else:
        e,x=a.rsplit('.',1); r=member(ent(e),x)
    s={'date':'"dd MMM yyyy"','dt':'"dd MMM yyyy HH:mm"','n0':'(decimal-precision 0) (group-digits #t)','n1':'(decimal-precision 1) (group-digits #t)','n2':'(decimal-precision 2) (group-digits #t)','plain':'(decimal-precision 0) (group-digits #f)'}
    return '(format %s %s)'%(r,s[f]) if f else r
def O(cls=None,vis=None,dyn=None,roles=None):
    r=''
    if cls: r+=' (class %s)'%q(cls)
    if dyn: r+=' (dynamic-classes %s)'%q(macros(dyn))
    if vis: r+=' (visible %s)'%q(macros(vis))
    return r
def role(name,roles):
    if roles: cur['post'].append("(set-widget! (widget '%s '%s) '(visible-to %s))"%(cur['name'],name,' '.join(roles.split())))
def T(t,*a,cls=None,vis=None,mode='paragraph',dyn=None,roles=None,n=None):
    n=n or nm('txt'); role(n,roles)
    return '(dynamic-text %s %s %s %s%s)'%(n,q(t),' '.join(A(x) for x in a),mode,O(cls,vis,dyn))
def H1(t,*a,**k): return T(t,*a,mode='h1',**k)
def H2(t,*a,**k): return T(t,*a,mode='h2',**k)
def B(*w,cls=None,vis=None,dyn=None,roles=None,n=None):
    n=n or nm('box'); role(n,roles)
    return '(container %s%s %s)'%(n,O(cls,vis,dyn),' '.join(w))
def act(s,k='page'):
    if s=='save': return '(save-action)'
    if s=='cancel': return '(cancel-action)'
    if s=='signout': return '(sign-out-action)'
    m=re.match(r'(mf|page|nf):([\w.]+)(?:\((.*)\))?$',s); h={'mf':'microflow-action','page':'show-page-action','nf':'nanoflow-action'}[m.group(1)]
    maps=''
    for p in split(m.group(3) or ''):
        a,v=p.split('=',1); v=v.strip()
        maps+=' (%s %s)'%(a.strip(),'(page-parameter %s)'%v[1:] if v[0]=='$' else '(list-row %s)'%v[1:] if v[0]=='@' else '(expression %s)'%q(macros(v)))
    return '(%s %s%s)'%(h,m.group(2),maps)
def BTN(cap,action,style='default',n=None,cls=None,vis=None,dyn=None,roles=None,ask=None):
    n=n or nm('btn'); role(n,roles)
    if ask: cur['post'].append("(ask! (widget '%s '%s) %s %s)"%(cur['name'],n,q(ask),q(cap)))
    return '(action-button %s %s %s%s%s)'%(n,q(cap),act(action),'' if style=='default' else ' '+style,O(cls,vis,dyn))
def LINK(attr,action,n=None):
    n=n or nm('link'); cur['post'].append("(link! (widget '%s '%s) '%s)"%(cur['name'],n,A(attr))); return '(action-button %s "Open" %s)'%(n,act(action))
def HEAD(title,*btns): 
    return B(title if title.startswith('(') else H1(title),*btns,cls='sp-pagehead')
def CARD(title,*w,**k):
    t=[H2(title)] if title and not title.startswith('(') else [title] if title else []
    return B(*(t+list(w)),cls='sp-card '+k.pop('cls',''),**k)
def FACT(label,t,*a,badge=None,vis=None):
    v=T(t,*a,cls='sp-factvalue') if not badge else BADGE(badge)
    return B(T(label,cls='sp-label'),v,cls='sp-fact',vis=vis)
def BADGE(a,vis=None):
    """a = Entity.EnumAttr, shown as a coloured badge"""
    e,x=a.rsplit('.',1); return T('{1}',a,cls='ham-badge',dyn="'ham-status-' + (if $currentObject/%s = empty then 'None' else getKey($currentObject/%s))"%(x,x),mode='text',vis=vis)
def FACTS(*w): return B(*w,cls='sp-facts')
def ACTS(*w,**k): return B(*w,cls='sp-actions',**k)
def DV(param,entity,*w,n=None,cls=None): 
    n=n or 'dv'+param; return '(data-view %s (parameter-source %s %s)%s %s)'%(n,param,ent(entity),O(cls),' '.join(w))
def DVM(mf,*w,n=None,cls=None):
    m=re.match(r'([\w.]+)(?:\((.*)\))?$',mf); 
    a=act('mf:'+mf).replace('microflow-action','microflow-source',1)
    return '(data-view %s %s%s %s)'%(n or nm('dvm'),a,O(cls),' '.join(w))
def DVA(assoc,*w,n=None):
    return '(data-view %s (association-source %s %s) %s)'%(n or nm('dva'),ASS[assoc][0],ASS[assoc][2],' '.join(w))
def LV(src,entity,*w,n=None,cls='sp-itemlist',click=None,size=50):
    """src: '[xpath] sort A desc, B' | 'mf:Name(..)' | 'over:Assoc'"""
    n=n or nm('list'); e=ent(entity)
    assert not click
    cur['post'].append("(transform! (widget '%s '%s) (lambda (w) (with w 'pageSize %d)))"%(cur['name'],n,size))
    return '(list-view %s %s%s %s)'%(n,src_(src,e),O(cls),' '.join(w))
def src_(src,e):
    if src.startswith('mf:'): return act(src).replace('microflow-action','microflow-source',1)
    if src.startswith('over:'): return '(association-source %s %s)'%(ASS[src[5:]][0],e)
    m=re.match(r'(\[.*\])?\s*(?:sort (.*))?$',src,re.S)
    r='(database-source %s'%e
    if m.group(1): r+=' %s'%q(macros(m.group(1)))
    if m.group(2):
        if not m.group(1): r+=' ""'
        for x in split(m.group(2),','): r+=' (sort %s%s)'%(member(e,x.split()[0]),' descending' if x.endswith(' desc') else '')
    return r+')'
def IN(kind,a,label,hint=None,n=None,**k):
    """kind: text area radio check date datetime combo"""
    e,x=a.rsplit('.',1); f=member(ent(e),x); n=n or 'in'+x
    h={'text':'text-box','area':'text-area','radio':'radio-buttons','check':'check-box'}.get(kind)
    if h:
        w='(%s %s %s %s)'%(h,n,f,q(label))
        if kind in('text','area'): cur['post'].append("(live! (widget '%s '%s))"%(cur['name'],n))
    elif kind in('date','datetime'): w='(date-picker %s %s %s (format %s))'%(n,f,q(label),'date' if kind=='date' else 'date-time'); cur['post'].append("(datefmt! (widget '%s '%s) %s)"%(cur['name'],n,q('dd MMM yyyy' if kind=='date' else 'dd MMM yyyy HH:mm')))
    elif kind=='combo': w='(combo-box %s %s (label %s))'%(n,f,q(label)); combo(n,label)
    elif kind=='pick': # association: a = Form.Assoc>Attr
        raise SystemExit('use PICK')
    return B(w,T(hint,cls='sp-label'),cls='sp-field',**k) if hint else (B(w,cls='sp-field',**k))
def combo(n,label,ph='Choose...'):
    w="(widget '%s '%s)"%(cur['name'],n)
    cur['post'].append('(set-widget-value! %s "emptyOptionText" %s)'%(w,q(ph)))
    if '*' in label: cur['post'].append('(set-widget-value! %s "clearable" "false")'%w)
def PICK(assoc,attr,label,src=None,n=None,hint=None,ph='Choose...'):
    qn,p,c=ASS[assoc]; n=n or 'pick'+assoc.split('_')[1]
    if src: cur['post'].append("(set-widget-value! (widget '%s '%s) \"optionsSourceAssociationDataSource\" %s)"%(cur['name'],n,qsrc(src_(src,c))))
    combo(n,label,ph)
    return B('(combo-box %s %s %s (label %s))'%(n,qn,member(c,attr),q(label)),*([T(hint,cls='sp-label')] if hint else []),cls='sp-field')
def qsrc(s):
    # source form as a call: quote symbols
    s=re.sub(r'\((database-source|association-source|microflow-source|microflow-action|show-page-action) ([\w.]+)',r"(\1 '\2",s)
    s=re.sub(r' \(sort',r" '(sort",s); return re.sub(r" \((\w+) \((page-parameter|list-row|expression) ",r" '(\1 (\2 ",s)
def qw(s):
    return "(car `(,@(widgets-of '%s)))"%s
def GRID(name,entity,src,cols,empty,click=None,filters=(),size=20,cls=None):
    e=ent(entity); P=cur['name']; g=name; po=cur['post']
    po.append("(define %s (add-pluggable-widget! (widget '%s '%sBox) data-grid-id '%s))"%(g,P,g,g))
    po.append('(set-widget-value! %s "datasource" %s)'%(g,qsrc(src_(src,e))))
    po.append('(set-widget-value! %s "pageSize" "%d")(set-widget-value! %s "columnsFilterable" "false")'%(g,size,g))
    for i,c in enumerate(cols):
        key,hd,spec=c[:3]; opt=c[3] if len(c)>3 else ''
        cn='%s_c%d'%(g,i)
        po.append('(define %s (add-widget-object! (widget-value %s "columns")))(set-widget-value! %s "header" %s)'%(cn,g,cn,q(hd)))
        klass="'l-%s%s'"%(key,' sp-nowrap' if 'nowrap' in opt else '')
        if isinstance(spec,(list,tuple)):
            po.append('(set-widget-value! %s "showContentAs" "customContent")(set-widget-value! %s "sortable" "false")(set-widget-value! %s "content" %s)'%(cn,cn,cn,' '.join("(mk '%s)"%w for w in spec)))
        else:
            badge=spec.endswith(':badge'); sp=spec[:-6] if badge else spec
            base=re.sub(r':(date|dt|n0|n1|n2|plain)$','',sp)
            simple=re.match(r'\w+$',base)
            if badge and simple: klass="'l-%s ham-badge-cell ham-status-' + (if $currentObject/%s = empty then 'None' else getKey($currentObject/%s))"%(key,base,base)
            if simple:
                po.append('(set-widget-value! %s "attribute" \'%s)'%(cn,member(e,base)))
                if sp!=base: po.append('(set-widget-value! %s "showContentAs" "dynamicText")(set-widget-value! %s "dynamicText" "{1}" \'%s)'%(cn,cn,A(entity+'.'+sp)))
            elif sp.startswith('='): po.append('(set-widget-value! %s "showContentAs" "dynamicText")(set-widget-value! %s "sortable" "false")(set-widget-value! %s "dynamicText" "{1}" \'%s)'%(cn,cn,cn,A(sp)))
            else:
                po.append('(set-widget-value! %s "showContentAs" "dynamicText")(set-widget-value! %s "sortable" "false")(set-widget-value! %s "dynamicText" "{1}" \'%s)'%(cn,cn,cn,A(entity+'|'+sp)))
        if 'right' in opt: po.append('(set-widget-value! %s "alignment" "right")'%cn)
        if 'fit' in opt or 'nowrap' in opt: po.append('(set-widget-value! %s "width" "autoFit")'%cn)
        po.append('(set-widget-value! %s "columnClass" %s)'%(cn,q(klass)))
    if click: po.append('(set-widget-value! %s "onClick" %s)'%(g,qsrc(act(click))))
    po.append('(set-widget-value! %s "showEmptyPlaceholder" "custom")(set-widget-value! %s "emptyPlaceholder" (mk \'%s))'%(g,g,T(empty,cls='sp-empty',n=g+'Empty')))
    if filters:
        for i,f in enumerate(filters):
            k,at,cap=f[:3]; w='%s_f%d'%(g,i); wn='%sFilter%d'%(g,i+1)
            wid={'text':'com.mendix.widget.web.datagridtextfilter.DatagridTextFilter','drop':'com.mendix.widget.web.datagriddropdownfilter.DatagridDropdownFilter','ref':'com.mendix.widget.web.datagriddropdownfilter.DatagridDropdownFilter','date':'com.mendix.widget.web.datagriddatefilter.DatagridDateFilter'}[k]
            po.append('(define %s (add-pluggable-widget! (widget-value %s "filtersPlaceholder") "%s" \'%s))'%(w,g,wid,wn))
            if k=='ref':
                qn,pa,ch=ASS[at.split('>')[0]]
                po.append('(set-widget-value! %s "baseType" "ref")(set-widget-value! %s "refEntity" \'%s)(set-widget-value! %s "refOptions" (database-source \'%s \'(sort %s)))(set-widget-value! %s "refCaption" \'%s)(set-widget-value! %s "emptyOptionCaption" %s)(set-widget-value! %s "ariaLabel" %s)(set-widget-value! %s "emptySelectionCaption" %s)'%(w,w,qn,w,ch,member(ch,at.split('>')[1]),w,member(ch,at.split('>')[1]),w,q(cap),w,q(cap),w,q(cap)))
            elif k=='drop': po.append('(set-widget-value! %s "attrChoice" "linked")(set-widget-value! %s "attr" \'%s)(set-widget-value! %s "emptyOptionCaption" %s)(set-widget-value! %s "ariaLabel" %s)(set-widget-value! %s "emptySelectionCaption" %s)'%(w,w,member(e,at),w,q(cap),w,q(cap),w,q(cap)))
            else:
                po.append('(set-widget-value! %s "attrChoice" "linked")'%w)
                for a in at.split():
                    if '>' in a:
                        qn,pa,ch=ASS[a.split('>')[0]]
                        po.append('(path-filter! %s \'%s \'%s \'%s)'%(w,qn,ch,member(ch,a.split('>')[1])))
                    else: po.append('(set-widget-value! (add-widget-object! (widget-value %s "attributes")) "attribute" \'%s)'%(w,member(e,a)))
                po.append('(set-widget-value! %s "placeholder" %s)'%(w,q(cap)))
                po.append('(set-widget-value! %s "screenReaderInputCaption" %s)'%(w,q(cap)))
                if k=='text': po.append('(set-widget-value! %s "defaultFilter" "contains")(set-widget-value! %s "adjustable" "false")'%(w,w))
    po.append('(set-keys! %s)'%g)
    return '(container %sBox (class "sp-grid%s"))'%(g,' '+cls if cls else '')
def page(name,title,roles,*body,params={},popup=False,url=None):
    pass
class PAGE:
    """with PAGE(name,title,roles,...) as p: p(widgets...)"""
    def __init__(s,name,title,roles,params={},popup=False,url=None,nav=None):
        global cur
        assert not cur['post'],cur['post']
        cur={'name':name,'n':{},'post':[]}; s.a=(name,title,roles,params,popup,url); s.nav=nav
    def __call__(s,*body):
        name,title,roles,params,popup,url=s.a
        ps=' '.join('(parameter %s %s)'%(k,ent(v)) for k,v in params.items())
        root=B(*body,cls='sp-popup-body sp-stack' if popup else 'sp-main sp-stack'+(' nav-'+s.nav if s.nav else ''),n='pageRoot')
        OUT.append("(pg! '%s '(page %s (layout %s) %s (title %s) (placeholder Main\n  %s)))"%(name,name,'Atlas_Core.PopupLayout' if popup else 'AppShell.App_Layout',ps,q(title),root))
        late=lambda x:x.startswith(('(link!','(ask!','(set-widget! ')); OUT.extend([x for x in cur['post'] if not late(x)]+[x for x in cur['post'] if late(x)])
        if url: OUT.append("(transform! '%s (lambda (p) (with p 'url %s)))"%(name,q(url)))
        mod=name.split('.')[0]
        OUT.append("(set-allowed-roles! '%s '(%s))"%(name,' '.join(r if '.' in r else mod+'.'+r for r in roles.split())))
        globals()['cur']={'name':None,'n':CNT,'post':[]}
def FORM(*w): return B(*w,cls='sp-form')
def snippet(name,params,*w):
    pass
HD='''(import (scheme base) (mendix))
; Generated from %s by scripts/gen/pg.py
(define (mod-of name)
  (let ((s (symbol->string name))) (let loop ((i 0)) (if (char=? (string-ref s i) #\\.) (string->symbol (substring s 0 i)) (loop (+ i 1))))))
(define (pg! name datum) (if (exists? name) (set-page! name datum) (create-page! (mod-of name) datum)))
(define (q-arg a) (if (pair? a) (case (car a) ((microflow-action nanoflow-action show-page-action save-action cancel-action) (mk a)) (else a)) a))
(define (mk w)
  (case (car w)
    ((dynamic-text) (dress (apply dynamic-text (keep (cdr w))) (cdr w)))
    ((action-button) (dress (apply action-button (map q-arg (keep (cdr w)))) (cdr w)))
    ((container) (dress (apply container (map (lambda (x) (if (pair? x) (mk x) x)) (keep (cdr w)))) (cdr w)))
    ((microflow-action) (apply microflow-action (cdr w)))
    ((nanoflow-action) (apply nanoflow-action (cdr w)))
    ((show-page-action) (apply show-page-action (cdr w)))
    (else (error "mk cannot build" (car w)))))
(define (opt? x) (and (pair? x) (memq (car x) '(class visible dynamic-classes))))
(define (keep l) (cond ((null? l) '()) ((opt? (car l)) (keep (cdr l))) (else (cons (car l) (keep (cdr l))))))
(define (dress w l)
  (let loop ((l l) (w w))
    (cond ((null? l) w) ((opt? (car l)) (loop (cdr l) (dress1 w (car l)))) (else (loop (cdr l) w)))))
'''
def write(srcname,dst):
    open(dst,'w').write(HD%srcname+open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'pg-lib.scm')).read()+'\n'.join(OUT)+'\n'); print('ok',dst,len(OUT))
