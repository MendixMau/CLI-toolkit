#!/usr/bin/env python3
"""flow.py <row> <file.flow> [extra.scm ...] : compiles indented flow text to scripts/<row>.scm (create or restate, folders, roles).
Syntax per line: if/elif/else, for X in L, while E, return [E], var N T = E, N := E, db V = M.E[xpath] first|all [sort A desc],
rel V = $O/Assoc, create V = M.E A=..; B=.. !commit, change O A=..; !commit !refresh, call [V =] M.F P=..; Q=.., msg info|warn|error "t" "arg",
field Form Attr "text", anything else is a raw step."""
import re,sys,os
sys.path.insert(0,os.path.dirname(__file__)); import gen_domain as G
ATTR={};ASSOC={};ENUM={}
def load():
    for fn in('scripts/02-roles-core-domain.scm','scripts/03-inspections-domain.scm'):
        for m,body in re.findall(r"\(add-domain! '\(domain (\w+)(.*?)\n\)\)|\Z",open(fn).read(),re.S) or []:
            pass
        t=open(fn).read()
        for blk in re.split(r"\(add-domain! '\(domain ",t)[1:]:
            m=blk.split(None,1)[0]; b=blk.split("\n(create-",1)[0]
            for n,at in re.findall(r"^  \((\w+) \(attributes(.*)$",b,re.M): ATTR[m+'.'+n]=set(re.findall(r'\((\w+) (?:DateTime|String|Integer|Long|Decimal|Boolean|Enumeration|AutoNumber)',at))
            for l in re.findall(r"\(associations (.*)\)\n",b):
                for a,p,c in re.findall(r"\((\w+) ([\w.]+) ([\w.]+)\)",l): ASSOC[a]=(m+'.'+a,p,c)
            for n in re.findall(r"\((ENUM_\w+)",b): ENUM.setdefault(n[5:],m+'.'+n)
    # attributes that a later row adds to several entities
    for a,es in re.findall(r"\(add-attributes! e '\(\((\w+) [^)]*\)\)\)\) '\(([^)]*)\)",open('scripts/34-one-form-one-record.scm').read()):
        for e in es.split(): ATTR[e].add(a)
load()
def ex(s): return re.sub(r'#(\w+)\.(\w+)',lambda m:ENUM[m[1]]+'.'+m[2],s.strip())
def q(s): return '"'+ex(s).replace('\\','\\\\').replace('"','\\"')+'"'
def typ(t):
    t=t.strip()
    if t.startswith('list '): return f'(list {t[5:]})'
    return f'(enum {ENUM[t[1:]]})' if t.startswith('#') else t
class F:
    def __init__(s,mod,folder,name,params,ret): s.mod,s.folder,s.name,s.params,s.ret=mod,folder,name,params,ret; s.roles=[]; s.lines=[]; s.v={p:t.strip().replace('list ','') for p,t in params}; s.n=0; s.opts=[]
def member(f,var,m,where):
    if '.' in m: return m
    if m in ASSOC: return ASSOC[m][0]
    t=f.v.get(var); 
    if t in ATTR and m not in ATTR[t] and t!='Core.CsvFile': raise SystemExit(f'{f.name}: {t} has no {m} ({where})')
    return f'{t}.{m}' if t else m
def assigns(f,var,s,line):
    out='';flags=''
    for fl in re.findall(r'\s!(\w+)',' '+s): flags+={'commit':' (commit)','refresh':' (refresh)'}[fl]
    s=re.sub(r'(^|\s)!(commit|refresh)\b','',s).strip()
    if s:
        for p in re.split(r';\s+(?=[A-Za-z_.]+=)',s):
            if p.strip():
                k,v=p.split('=',1); out+=f' (set {member(f,var,k.strip(),line)} {q(v)})'
    return out+flags
class C:
    def __init__(s,f): s.f=f; s.out=[]
    def lab(s): s.f.n+=1; return s.f.n
    def step(s,l,line):
        f=s.f
        m=re.match(r'var (\w+) (\S+) = (.*)',line)
        if m: f.v[m[1]]=m[2]; return f'create-variable {m[1]} {typ(m[2])} {q(m[3])}'
        m=re.match(r'(\w+) := (.*)',line)
        if m: return f'change-variable {m[1]} {q(m[2])}'
        m=re.match(r'db (\w+) = ([\w.]+)(\[.*\])? (first|all)(?: sort (.*))?$',line)
        if m:
            f.v[m[1]]=m[2]; so=''
            if m[5]:
                for p in m[5].split(','):
                    a=p.split(); so+=f' ({m[2]}.{a[0]}{" Descending" if len(a)>1 else ""})'
                so=f' (sort{so})'
            return f'retrieve {m[1]} (from {m[2]})'+(f' (where {q(m[3])})' if m[3] else '')+(' (first)' if m[4]=='first' else '')+so
        m=re.match(r'rel (\w+) = \$(\w+)/(\w+)$',line)
        if m: a,p,c=ASSOC[m[3]]; f.v[m[1]]= c if f.v.get(m[2])==p else p; return f'retrieve {m[1]} (over {m[2]} {a})'
        m=re.match(r'create (\w+) = ([\w.]+)\s*(.*)',line)
        if m: f.v[m[1]]=m[2]; return f'create {m[1]} {m[2]}{assigns(f,m[1],m[3],line)}'
        m=re.match(r'change (\w+)\b(.*)',line)
        if m: return f'change {m[1]}{assigns(f,m[1],m[2],line)}'
        m=re.match(r'call (?:(\w+)(?::([\w.]+))? = )?([\w.]+)\s*(.*)',line)
        if m:
            if m[1]: f.v[m[1]]=m[2] or ''
            a=''.join(f' ({p.split("=",1)[0].strip()} {q(p.split("=",1)[1])})' for p in re.split(r';\s+(?=[A-Za-z_.]+=)',m[4]) if p.strip())
            return f'{"java-action" if ".JA_" in m[3] else "call"} {m[3]}{a}'+(f' (result {m[1]})' if m[1] else '')
        m=re.match(r'msg (info|warn|error) (".*)',line)
        if m: return f'show-message {dict(info="information",warn="warning",error="error")[m[1]]} {ex(m[2])}'
        m=re.match(r'field (\w+) (\w+) (".*)',line)
        if m: return f'feedback {m[1]} {member(f,m[1],m[2],line)} {ex(m[3])}'
        m=re.match(r'(aggregate|filter|find|sort|head|create-list) (\w+) (.*)',line)
        if m:
            src=m[3].split()[0]; f.v[m[2]]=src if m[1]=='create-list' else ('' if m[1]=='aggregate' else f.v.get(src,''))
        return ex(line)
    def block(s,items,inloop=False):
        """emit items; returns True when control can fall out of the end. s.out entries are [label,text]"""
        for i,(line,kids) in enumerate(items):
            pass
        i=0; live=True
        while i<len(items):
            line,kids=items[i]
            if line.startswith('if '):
                chain=[(line[3:],kids)]; i+=1; els=None
                while i<len(items) and re.match(r'(elif |else$)',items[i][0]):
                    if items[i][0]=='else': els=items[i][1]; i+=1; break
                    chain.append((items[i][0][5:],items[i][1])); i+=1
                live=s.iff(chain,els,inloop)
                continue
            l=s.lab()
            if line.startswith('for '):
                m=re.match(r'for (\w+) in (\w+)(?::([\w.]+))?',line); s.f.v[m[1]]=m[3] or s.f.v.get(m[2],''); c=C(s.f); fall=c.block(kids,True)
                if fall and c.out and c.out[-1][1]=='merge': c.out.append([s.lab(),'continue'])
                s.out.append([l,f'loop {m[1]} (in {m[2]})',c.out])
            elif line.startswith('while '):
                c=C(s.f); fall=c.block(kids,True)
                if fall and c.out[-1][1]=='merge': c.out.append([s.lab(),'continue'])
                s.out.append([l,f'while {q(line[6:])}',c.out])
            elif re.match(r'return\b',line): s.out.append([l,'end'+(' '+q(line[7:]) if line[7:].strip() else '')]); return False
            elif line in('break','continue'): s.out.append([l,line]); return False
            else: s.out.append([l,s.step(l,line)])
            live=True; i+=1
        return live
    def iff(s,chain,els,inloop):
        end=s.lab(); used=False; prev=None
        for k,(cond,kids) in enumerate(chain):
            d=s.lab()
            if prev is not None: prev[1]=prev[1].replace('@F',str(d))
            t0=len(s.out); node=[d,f'decision {q(cond)} (true @T) (false @F)']; s.out.append(node)
            fall=s.block(kids,inloop); node[1]=node[1].replace('@T',str(s.out[t0+1][0]))
            if fall: s.goto(end); used=True
            prev=node
        if els:
            t0=len(s.out); fall=s.block(els,inloop); prev[1]=prev[1].replace('@F',str(s.out[t0][0]))
            if fall: s.goto(end); used=True
        else: prev[1]=prev[1].replace('@F',str(end)); used=True
        if used: s.out.append([end,'merge'])
        return used
    def goto(s,end): s.out[-1][1]+=f' (goto {end})'
def render(out,ind=4):
    r=''
    for o in out:
        if len(o)==3: 
            g=re.search(r' \(goto \d+\)$',o[1]); h=o[1][:g.start()] if g else o[1]
            r+=f'\n{" "*ind}({o[0]} {h}{render(o[2],ind+3)}{g[0] if g else ""})'
        else: r+=f'\n{" "*ind}({o[0]} {o[1]})'
    return r
def parse(path):
    fl=[];cur=None;mod=folder=None
    for raw in open(path):
        l=raw.rstrip()
        if not l.strip() or l.strip().startswith('//'): continue
        ind=len(l)-len(l.lstrip()); t=l.strip()
        if ind==0:
            m=re.match(r'folder (\w+) (.+)',t)
            if m: mod,folder=m[1],m[2]; continue
            m=re.match(r'(flow|test) (\w+)\((.*?)\)(?:\s*:\s*(.*))?$',t); assert m,t
            ps=[tuple(p.strip().split(' ',1)) for p in m[3].split(',') if p.strip()]; cur=F(mod,folder,m[2],ps,m[4]); cur.kind=m[1]; fl.append(cur); continue
        if t.startswith('roles '): cur.roles=t[6:].split(); continue
        if t.startswith('opt '): cur.opts.append(t[4:]); continue
        cur.lines.append((ind,t))
    return fl
def tree(lines,i=0,ind=None):
    out=[]; ind=lines[i][0] if i<len(lines) else 0
    while i<len(lines) and lines[i][0]==ind:
        t=lines[i][1]; i+=1; kids=[]
        if i<len(lines) and lines[i][0]>ind: kids,i=tree(lines,i)
        out.append((t,kids))
    if i<len(lines) and lines[i][0]>ind: raise SystemExit('indent '+str(lines[i]))
    return out,i
def compile(f):
    tr,_=tree(f.lines); c=C(f); fall=c.block(tr)
    if fall: c.out.append([c.lab(),'end']) if not f.ret else (_ for _ in()).throw(SystemExit(f.name+' falls out without return'))
    qn=f'{f.mod}.{f.name}'
    if f.kind=='test': head=f'testflow {qn}'
    else: head=f'microflow {qn}'
    ps=''.join(f'\n    (parameter {p} {typ(t)})' for p,t in f.params)+(f'\n    (returns {typ(f.ret)})' if f.ret else '')
    n=f"'({head}{ps}{render(c.out)})"
    s=f"(put-flow! '{f.mod} \"{f.folder}\" '{qn}\n  {n})\n"
    if f.roles: s+=f"(set-allowed-roles! '{qn} '({' '.join(f.mod+'.'+r for r in f.roles)}))\n"
    for o in f.opts:
        if o.startswith('exclusive '): s+=f"(transform! '{qn} (lambda (x) (with (with x 'allowConcurrentExecution #f) 'concurrencyErrorMessage (list 'Texts$Text (list 'translations (list 'Texts$Translation (list 'languageCode \"en_US\") (list 'text {o[10:]})))))))\n"
    return s
PRE='''(import (scheme base) (mendix))
(define (fld m n) (if (member n (folders m)) (folder m n) (create-folder! m n)))
(define (put-flow! m f qn spec) (if (exists? qn) (set-microflow! qn spec) (create-microflow! (fld m f) spec)))
(define (put-page! m f qn spec) (if (exists? qn) (set-page! qn spec) (create-page! (fld m f) spec)))
(define (widget-named? p n) (pair? (filter (lambda (w) (eq? (string->symbol (property w 'name)) n)) (select p (selector Pages$Page (descendant Pages$ActionButton))))))
(define (path-attr! obj key steps attr)
  (set-widget-value! obj key attr)
  (for-each (lambda (r) (transform! r (lambda (d) (with d 'entityRef (list 'DomainModels$IndirectEntityRef (cons 'steps (map (lambda (s) (list 'DomainModels$EntityRefStep (list 'association (car s)) (list 'destinationEntity (cadr s)))) steps)))))))
    (select (widget-value obj key) (selector CustomWidgets$WidgetValue (part attributeRef)))))
'''
if __name__=='__main__':
    row=sys.argv[1]; body=PRE
    # callee before caller: order as written; forward refs inside one file are created as stubs first
    for p in sys.argv[2:]:
        if p.endswith('.flow'):
            fs=parse(p)
            for f in fs:
                ret=f.ret; 
            body+=''.join(compile(f) for f in fs)
        else: body+=open(p).read()+'\n'
    mods="(map (lambda (m) (length (diagnostics m 'error))) '(Core Inspections Enforcement))"
    open(f'scripts/{row}.scm','w').write(body+f"(list 'errors {mods})\n"); print('scripts/'+row+'.scm',len(body))
