"""Page builder: functions return page-view notation; grids are added after the page (Data grid 2)."""
import re,os
DG='com.mendix.widget.web.datagrid.Datagrid'
class Page:
    def __init__(s,qn,folder,title,params=(),roles=(),popup=False,url=None):
        s.qn,s.folder,s.title,s.params,s.roles,s.popup,s.url=qn,folder,title,params,roles,popup,url; s.m=qn.split('.')[0]; s.post=[]; s.n=0; s.body=[]; s.used=set(); s.grids=[]
    def nm(s,base):
        b=re.sub(r'\W+',' ',base).title().replace(' ','') or 'W'; b=b[0].lower()+b[1:40]; n=b; i=2
        while n in s.used: n=f'{b}{i}'; i+=1
        s.used.add(n); return n
    def vis(s,v):
        if not v: return ''
        return f' (visible "{esc(v)}")'
    def roles_(s,r): return f' (visible-to {" ".join(s.m+"."+x for x in r)})' if r else ''
    def c(s,cls,*kids,vis=None,name=None,to=None):
        return f'(container {name or s.nm(cls or "box")} (class "{cls}"){s.vis(vis)}{s.roles_(to)}\n {chr(10).join(kids)})'
    def t(s,text,*ps,mode='paragraph',cls='',vis=None,name=None,dyn=None,to=None):
        p=''.join(f' (expression "{esc(x)}")' for x in ps)
        return f'(dynamic-text {name or s.nm("txt "+text)} "{text}"{p} {mode}'+(f' (class "{cls}")' if cls else '')+(f' (dynamic-classes "{esc(dyn)}")' if dyn else '')+s.vis(vis)+s.roles_(to)+')'
    def btn(s,cap,act,style='default',cls='',vis=None,name=None,to=None):
        return f'(action-button {name or s.nm("btn "+cap)} "{cap}" {act} {style}'+(f' (class "{cls}")' if cls else '')+s.vis(vis)+s.roles_(to)+')'
    def dv(s,src,*kids,foot=(),name=None,cls=''):
        return f'(data-view {name or s.nm("dv")} {src}'+(f' (class "{cls}")' if cls else '')+f'\n {chr(10).join(kids)}'+(f'\n footer {" ".join(foot)}' if foot else '')+')'
    def badge(s,attr,vis=None,obj='$currentObject',none=None):
        e=f"if {obj}/{attr} = empty then '{none or ''}' else getCaption({obj}/{attr})"
        return s.t('{1}',e,mode='text',cls='ham-badge',dyn=f"if {obj}/{attr} = empty then '' else 'ham-status-' + getKey({obj}/{attr})",vis=vis,name=s.nm('badge '+attr.split('/')[-1]))
    def kv(s,*items,cls='sp-kv'):
        out=[]
        for it in items:
            lab,e=it[0],it[1]; vis=it[2] if len(it)>2 else None
            val=s.badge(e[1:]) if e.startswith('@') else s.t('{1}',e,cls='sp-val',name=s.nm('val '+lab))
            out.append(s.c('sp-item',s.t(lab,cls='sp-lab',name=s.nm('lab '+lab)),val,vis=vis,name=s.nm('item '+lab)))
        return s.c(cls,*out)
    def grid(s,ent,cols,xpath='',sort=(),click=None,empty='Nothing here yet.',search=(),drops=(),size=20,name=None,buttons=(),ds=None):
        """returns a holder container; cols: (header, attr|path tuple|'=expr', opts)"""
        g=name or s.nm('grid '+ent.split('.')[-1]); h=g+'Holder'; m=ent.split('.')[0]
        q=lambda a:a if a.count('.')>1 else f'{ent}.{a}'
        s.grids.append((g,[c[0] for c in cols],bool(buttons)))
        S=''.join(f" '(sort {q(a.split()[0])}{' descending' if a.endswith(' desc') else ''})" for a in sort)
        o=[f"(define {g} (add-pluggable-widget! (widget '{s.qn} '{h}) \"{DG}\" '{g}))",
           f'(set-widget-value! {g} "datasource" {ds or f"(database-source {chr(39)}{ent} {chr(34)}{esc(xpath)}{chr(34)}{S})"})',f'(set-widget-value! {g} "pageSize" "{size}")']
        for i,col in enumerate(cols):
            hd,a=col[0],col[1]; op=col[2] if len(col)>2 else ''; c=f'{g}c{i}'
            if isinstance(a,str) and not a.startswith('='):
                fmt=" '(format \"dd MMM yyyy\")" if 'date' in op and 'datetime' not in op else " '(format \"dd MMM yyyy HH:mm:ss\")" if 'datetime' in op else ''
                o.append(f"(define {c} (add-grid-column! {g} '{q(a)} \"{hd}\"{fmt}))")
                m_=re.search(r'none=(.*)$',op)
                if m_: o.append(f'(set-widget-value! {c} "showContentAs" "dynamicText")\n(set-widget-value! {c} "dynamicText" "{{1}}" \'(expression "if $currentObject/{a} = empty then \'{m_[1]}\' else getCaption($currentObject/{a})"))')
                if 'badge' in op: o.append(f"(set-widget-value! {c} \"columnClass\" \"if $currentObject/{a} = empty then '' else 'ham-badge-cell ham-status-' + getKey($currentObject/{a})\")")
            else:
                o.append(f'(define {c} (add-widget-object! (widget-value {g} "columns")))\n(set-widget-value! {c} "header" "{hd}")')
                if isinstance(a,tuple):
                    pth=f"'(path {' '.join(a)})"
                    if 'text' not in op: o.append(pa(c,'attribute',a))
                    else: o.append(f'(set-widget-value! {c} "showContentAs" "dynamicText")\n(set-widget-value! {c} "sortable" "false")\n(set-widget-value! {c} "dynamicText" "{{1}}" {pth})')
                else: o.append(f'(set-widget-value! {c} "showContentAs" "dynamicText")\n(set-widget-value! {c} "sortable" "false")\n(set-widget-value! {c} "dynamicText" "{{1}}" \'(expression "{esc(a[1:])}"))')
            if 'right' in op: o.append(f'(set-widget-value! {c} "alignment" "right")')
            w=re.search(r'w(\d+)',op)
            if w: o.append(f'(set-widget-value! {c} "width" "manual")\n(set-widget-value! {c} "size" "{w[1]}")')
        if buttons:
            c=f'{g}cb'; o.append(f'(define {c} (add-widget-object! (widget-value {g} "columns")))\n(set-widget-value! {c} "header" " ")\n(set-widget-value! {c} "showContentAs" "customContent")\n(set-widget-value! {c} "sortable" "false")\n(set-widget-value! {c} "width" "autoFit")\n(set-widget-value! {c} "content" {" ".join(buttons)})')
        o.append(f'(set-widget-value! {g} "columnsFilterable" "false")\n(set-widget-value! {g} "columnsHidable" "false")\n(set-widget-value! {g} "columnsDraggable" "false")\n(set-widget-value! {g} "columnsResizable" "false")\n(set-widget-value! {g} "showPagingButtons" "auto")')
        if click: o.append(f'(set-widget-value! {g} "onClick" {click.replace("@ROW",f"(list-row {g})")})')
        o.append(f'(set-widget-value! {g} "showEmptyPlaceholder" "custom")\n(set-widget-value! {g} "emptyPlaceholder" (dynamic-text \'{g}Empty "{empty}" \'paragraph))')
        if search or drops:
            o.append(f'(define {g}fp (widget-value {g} "filtersPlaceholder"))')
        if search:
            ph,attrs=search; f=f'{g}Search'
            o.append(f'(define {f} (add-pluggable-widget! {g}fp "com.mendix.widget.web.datagridtextfilter.DatagridTextFilter" \'{f}))\n(set-widget-value! {f} "attrChoice" "linked")\n(set-widget-value! {f} "placeholder" "{ph}")')
            for a in attrs:
                w_=f'(add-widget-object! (widget-value {f} "attributes"))'
                o.append(pa(w_,'attribute',a) if isinstance(a,tuple) else f'(set-widget-value! {w_} "attribute" \'{q(a)})')
        for cap,a in drops:
            f=f'{g}{a}Filter'
            o.append(f'(define {f} (add-pluggable-widget! {g}fp "com.mendix.widget.web.datagriddropdownfilter.DatagridDropdownFilter" \'{f}))\n(set-widget-value! {f} "attrChoice" "linked")\n(set-widget-value! {f} "attr" \'{q(a)})\n(set-widget-value! {f} "emptyOptionCaption" "{cap}: any")\n(set-widget-value! {f} "emptySelectionCaption" "{cap}: any")')
        pf=s.qn.split('.')[1]+'-'; s.post.append(re.sub(r"(?<!['\w-])(?<!list-row )"+g+r'(c\d+|cb|fp|Search|\w*Filter)?\b(?!Holder)',lambda m:pf+m[0],'\n'.join(o))); return f'(container {h} (class "sp-grid"))'
    def out(s,*body):
        if os.environ.get('GRIDCSS'): gridcss(s)
        lay='Atlas_Core.PopupLayout' if s.popup else 'AppShell.App_Layout'
        r=f"(put-page! '{s.m} \"{s.folder}\" '{s.qn} '(page {s.qn} (layout {lay})"+''.join(f' (parameter {a} {b})' for a,b in s.params)+f' (title "{s.title}")\n (placeholder Main (container pageRoot (class "sp-page{" sp-popup" if s.popup else " sp-on-"+menu_of(s.qn)+" sp-p-"+s.qn.split(".")[1]}")\n'+'\n'.join(body)+'))))\n'
        r+='\n'.join(s.post)+f"\n(for-each (lambda (d) (transform! d (lambda (x) (with x 'labelWidth 0)))) (select '{s.qn} (selector Pages$Page (descendant Pages$DataView))))\n"
        r+=f'''(for-each (lambda (d) (transform! d (lambda (x) (with x 'formattingInfo (list 'Pages$FormattingInfo '(dateFormat Custom) (list 'customDateFormat (if (string-contains (symbol->string (string->symbol (property d 'name))) "Time") "yyyy-MM-dd HH:mm" "yyyy-MM-dd"))))))) (select '{s.qn} (selector Pages$Page (descendant Pages$DatePicker))))\n'''
        r+=f"(set-allowed-roles! (ref '{s.qn} 'Page) '({' '.join(s.m+'.'+x for x in s.roles)}))\n"
        if s.url: r+=f"(transform! (ref '{s.qn} 'Page) (lambda (p) (with p 'url \"{s.url}\")))\n"
        return r
MENU={'Establishment':'establishments','Conflict':'conflicts','Holiday':'holidays','Admin':'settings','Audit':'audit-trail','Inspection':'inspections','Sample':'inspections','LabLog':'laboratory','Action':'actions','Checklist':'checklists','MyEstablishments':'my-establishments','Penalty':'penalties','DailyProcessing':'daily-processing','Dashboard':'dashboard','Home':'start'}
def menu_of(q): return MENU.get(q.split('.')[1].split('_')[0],'none')
def gridcss(s):
    """the heading of each column stands before its value when a table is drawn as cards on a phone"""
    pf='.sp-p-'+s.qn.split('.')[1]
    with open(os.environ['GRIDCSS'],'a') as f:
        for g,hs,_ in s.grids:
            for i,h in enumerate(hs,1): f.write(f'  {pf} .mx-name-{g} .td:nth-child({i})::before {{ content: "{h}"; }}\n')
def pa(o,k,a): return f'(path-attr! {o} "{k}" \'('+' '.join(f'({a[i]} {a[i+1]})' for i in range(0,len(a)-1,2))+f') \'{a[-1]})'
def esc(x): 
    import flow
    return flow.ex(x).replace('\\','\\\\').replace('"','\\"')
def pp(n): return f'(parameter-source {n[0]} {n[1]})'
def mfs(f,**a): return f'(microflow-source {f}'+''.join(f' ({k} {v})' for k,v in a.items())+')'
def mf(f,**a): return f'(microflow-action {f}'+''.join(f' ({k} {v})' for k,v in a.items())+')'
def sp(p,**a): return f'(show-page-action {p}'+''.join(f' ({k} {v})' for k,v in a.items())+')'
def PP(n): return f'(page-parameter {n})'
CLOSE='(close-page-action)'
def D(x,o='$currentObject'): return f"if {o}/{x} = empty then '–' else formatDateTimeUTC({o}/{x}, 'dd MMM yyyy')"
def DT(x,o='$currentObject'): return f"if {o}/{x} = empty then '–' else formatDateTimeUTC({o}/{x}, 'dd MMM yyyy HH:mm')"
def TX(x,o='$currentObject'): return f"if {o}/{x} = empty or {o}/{x} = '' then '–' else {o}/{x}"
def EN(x,o='$currentObject'): return f"if {o}/{x} = empty then '–' else getCaption({o}/{x})"
def N(x,o='$currentObject'): return f"if {o}/{x} = empty then '–' else toString({o}/{x})"
def click(p,**a): # for set-widget-value!, quoted mappings
    return f"(show-page-action '{p}"+''.join(f" '({k} {v})" for k,v in a.items())+')'
