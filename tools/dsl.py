"""Compact Python notation -> Mendix CLI Scheme row scripts (scripts/<row>.scm). The .scm files are what is applied."""
import re, json, os
M='Blog'
ENT={}      # entity -> {attr: type}
ASSOC={}    # assoc -> (parent, child)
RET={}      # microflow/java -> return type
PARAMS={}
def x(s):
    s=re.sub(r"substringBefore\((\$\w+), ' '\)",r"substring(\1, 0, find(\1, ' '))",s); s=re.sub(r"substringAfter\((\$\w+), ' '\)",r"substring(\1, find(\1, ' ') + 1)",s)
    s=re.sub(r"(?<![.\w'])("+'|'.join(sorted(ASSOC,key=len,reverse=True) or ['~'])+r")(?!\w)",r'Blog.\1',s)
    s=re.sub(r"/("+'|'.join(sorted(ENT,key=len,reverse=True) or ['~'])+r")(?=[/\[\]\s=)]|$)",r'/Blog.\1',s)
    return re.sub(r"(?<![.\w'/$@])("+'|'.join(ENUMS)+r")\.(?=[A-Z])",r'Blog.\1.',s)
ENUMS='WeblogLevel EntryStatus CommentStatus TemplateAction SentKind CommentDays EntryStateFilter EntrySort CommentStateFilter MediaSort MediaTypeFilter SizeOperator SizeUnit AccountFilter ThemeKind MemberChoice'.split()
def q(s): s=x(s); return '"'+s.replace('\\','\\\\').replace('"','\\"')+'"'
def ent(e): return e if '.' in e else f'{M}.{e}'
BASIC={'String','Integer','Long','Boolean','DateTime','Decimal'}
def typ(t):
    if t in BASIC: return 'Integer' if t=='Long' else t
    if t.startswith('['): return f'(list {ent(t[1:-1])})'
    if t.startswith('enum '): return f'(enum {ent(t[5:])})'
    return ent(t)
class S(tuple): pass
def st(*a): return S(a)
def V(n,t,init): return st('var',n,t,init)
def SET(n,e): return st('set',n,e)
def NEW(v,e,commit=False,**kw): return st('new',v,e,commit,kw)
def CH(v,commit=False,refresh=False,**kw): return st('ch',v,commit,refresh,kw)
def GET(v,e,xp='',first=True,sort=None,rng=None): return st('get',v,e,xp,first,sort,rng)
def ALL(v,e,xp='',sort=None,rng=None): return GET(v,e,xp,False,sort,rng)
def OVER(v,start,assoc,e): return st('over',v,start,assoc,e)
def CALL(m,res=None,**kw): return st('call',m,res,kw)
def JAVA(m,res=None,**kw): return st('java',m,res,kw)
def IF(c,then,els=()): return st('if',c,list(then),list(els))
def LOOP(it,l,body): return st('loop',it,l,list(body))
def RET_(e=None): return st('ret',e)
def COMMIT(v,refresh=False): return st('commit',v,refresh)
def DEL(v,refresh=False): return st('del',v,refresh)
def LIST(v,e): return st('list',v,e)
def ADD(l,e): return st('add',l,e)
def COUNT(v,l): return st('count',v,l)
def SHOW(p,**kw): return st('show',p,kw)
def CLOSE(): return st('close')
def LOG(t,*a): return st('log',t,a)
def RAW(s,**vars): return st('raw',re.sub(r'"((?:[^"\\]|\\.)*)"',lambda m:'"'+x(m[1])+'"',s),vars)
def BREAK(): return st('break')
def CONT(): return st('continue')
class C:
    def __init__(s,vars): s.v=dict(vars); s.n=0
    def lab(s): s.n+=1; return f's{s.n}'
    def member(s,v,k):
        e=s.v[v]
        if k in ASSOC: return f'{M}.{k}'
        x=e
        if '.' in e: return f'{e}.{k}'
        if k in ENT[e]['attrs']: return f'{M}.{e}.{k}'
        g=ENT[e].get('gen')
        if g: return f'{g[0]}.{k}' if k not in ('Name','Password','Active','UserRoles') else (f'{g[0]}.{k}')
        raise KeyError(f'{e}.{k}')
    def sets(s,v,kw):
        out=[]
        for k,x in kw.items():
            if k=='UserRoles': out.append(f'(set System.UserRoles {q(x)})'); continue
            out.append(f'(set {s.member(v,k)} {q(x)})')
        return ' '.join(out)
def closes(b): # does the block always end?
    if not b: return False
    l=b[-1]
    return l[0] in('ret','break','continue') or (l[0]=='if' and closes(l[2]) and closes(l[3]))
def comp(c,body,out,ind='  '):
    """append steps; returns None. Each step (label ...)"""
    pend=None
    for i,s in enumerate(body):
        k=s[0]; L=c.lab()
        def o(t): out.append(f'{ind}({L} {t})')
        if k=='var': o(f'create-variable {s[1]} {typ(s[2])} {q(s[3])}')
        elif k=='set': o(f'change-variable {s[1]} {q(s[2])}')
        elif k=='new':
            c.v[s[1]]=s[2]; o(f'create {s[1]} {ent(s[2])} {c.sets(s[1],s[4])}'+(' (commit)' if s[3] else ''))
        elif k=='ch': o(f'change {s[1]} {c.sets(s[1],s[4])}'+(' (commit)' if s[2] else '')+(' (refresh)' if s[3] else ''))
        elif k=='get':
            _,v,e,xp,first,sort,rng=s; c.v[v]=e
            t=f'retrieve {v} (from {ent(e)})'+(f' (where {q(xp)})' if xp else '')+(' (first)' if first else '')
            if rng: t+=f' (range {q(rng[0])} {q(rng[1])})'
            for a in ([sort] if isinstance(sort,tuple) else (sort or [])):
                a2=a[0] if '.' in a[0] else (f'{ent(e)}.{a[0]}' if a[0] in ENT[e]['attrs'] else f"{ENT[e]['gen'][0]}.{a[0]}")
                t+=f' (sort ({a2} {a[1]}))'
            o(t)
        elif k=='over': c.v[s[1]]=s[4]; o(f'retrieve {s[1]} (over {s[2]} {ent(s[3])})')
        elif k in('call','java'):
            _,m,res,kw=s
            if res: c.v[res]=RET.get(m,'?').strip('[]')
            o(('call ' if k=='call' else 'java-action ')+ent(m)+' '+' '.join(f'({a} {q(b)})' for a,b in kw.items())+(f' (result {res})' if res else ''))
        elif k=='if':
            _,cond,a,b=s
            endl=c.lab(); A=[];B=[]
            a0=c.n+1; comp(c,a,A,ind); b0=c.n+1; comp(c,b,B,ind)
            la=f's{a0}' if A else endl; lb=f's{b0}' if B else endl
            o(f'decision {q(cond)} (true {la}) (false {lb})')
            out.extend(A)
            if A and not closes(a): out.append(('goto',endl))
            out.extend(B)
            if B and not closes(b): out.append(('goto',endl))
            if not(closes(a) and closes(b)): out.append(f'{ind}({endl} merge)')
        elif k=='loop':
            _,it,l,b=s; c.v[it]=c.v.get(l,'?'); I=[]; comp(c,b,I,ind+'  '); o(f'loop {it} (in {l})\n'+render(I))
        elif k=='ret': o('end'+('' if s[1] is None else ' '+q(s[1])))
        elif k=='commit': o(f'commit {s[1]}'+(' (refresh)' if s[2] else ''))
        elif k=='del': o(f'delete {s[1]}'+(' (refresh)' if s[2] else ''))
        elif k=='list': c.v[s[1]]=s[2]; o(f'create-list {s[1]} {ent(s[2])}')
        elif k=='add': o(f'change-list {s[1]} add {q(s[2])}')
        elif k=='count': o(f'aggregate {s[1]} Count {s[2]}')
        elif k=='show': o(f'show-page {ent(s[1])} '+' '.join(f'({a} {q(b)})' for a,b in s[2].items()))
        elif k=='close': o('close-page')
        elif k=='log': o(f'log info {q(chr(39)+M+chr(39))} {q(s[1])} '+' '.join(q(a) for a in s[2]))
        elif k=='raw': c.v.update(s[2]); o(s[1])
        elif k in('break','continue'): o(k)
        else: raise Exception(k)
def render(steps):
    r=[]
    for s in steps:
        if isinstance(s,tuple):   # goto: put inside previous step
            p=r.pop(); assert p.endswith(')'); r.append(p[:-1]+f' (goto {s[1]}))')
        else: r.append(s)
    return '\n'.join(r)
def mf(name,params,ret,body,roles=(),folder=None,replace=False):
    """microflow as Scheme text"""
    if ret: RET[name]=ret
    c=C({k:t.strip('[]') for k,t in params.items()}); out=[]
    body=list(body)
    if not closes(body): body.append(RET_(None))
    comp(c,body,out)
    p=' '.join(f'(parameter {k} {typ(t)})' for k,t in params.items())
    text=f"(microflow {name} {p}"+(f' (returns {typ(ret)})' if ret else '')+'\n'+render(out)+')'
    place=f"(folder '{M} \"{folder}\")" if folder else f"'{M}"
    t=f"(create-microflow! {place} '{text})\n" if not replace else f"(set-microflow! '{M}.{name} '{text})\n"
    if roles: t+=f"(allow! '{M}.{name} '({' '.join(M+'.'+r for r in roles)}))\n"
    return t
HEAD='(import (scheme base) (mendix))\n'
def write(row,text,comment=''):
    save_ret()
    open(os.path.join(os.path.dirname(__file__),'..','scripts',row+'.scm'),'w').write(HEAD+(f';; {comment}\n' if comment else '')+text)
def save_ret():
    p=os.path.join(os.path.dirname(__file__),'domain.json'); d=json.load(open(p)); d['ret'].update(RET); json.dump(d,open(p,'w'))
def load_domain():
    d=json.load(open(os.path.join(os.path.dirname(__file__),'domain.json'))); ENT.update(d['ent']); ASSOC.update({k:tuple(v) for k,v in d['assoc'].items()})
    RET.update(d.get('ret',{}))
    ENT['TagCount']={'attrs':dict(TagName='s',WeblogHandle='s',Total='i'),'gen':None}; ENT['SiteTagCount']={'attrs':dict(TagName='s',Total='i'),'gen':None}
