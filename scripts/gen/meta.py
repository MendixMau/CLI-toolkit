"""Reads the domain scripts and gives entity, association and enumeration names with their module."""
import glob,re,os
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def tok(s):
    s=re.sub(r'(?m)^\s*;.*$','',s)
    return re.findall(r'"(?:\\.|[^"\\])*"|[()]|\'|[^\s()\'"]+',s)
def parse(t):
    out=[];st=[out]
    for x in t:
        if x=='(': n=[];st[-1].append(n);st.append(n)
        elif x==')': st.pop()
        elif x=="'": pass
        else: st[-1].append(x)
    return out
ENT={};ASS={};ENU={};ATTR={}
def addassoc(a,mod):
    n,p,c=a[0],a[1],a[2]; m=mod
    if '.' in n: m,n=n.split('.')
    p=p if '.' in p else ENT.get(p,mod+'.'+p); c=c if '.' in c else ENT.get(c,mod+'.'+c)
    ASS[n]=(p.split('.')[0]+'.'+n,p,c)
def walk(x):
    if not isinstance(x,list) or not x: return
    if x[0]=='domain':
        mod=x[1]
        for sec in x[2:]:
            if sec[0]=='entities':
                for e in sec[1:]:
                    ENT[e[0]]=mod+'.'+e[0]; ATTR.setdefault(mod+'.'+e[0],{})
                    for p in e[1:]:
                        if isinstance(p,list) and p[0]=='attributes':
                            for a in p[1:]: ATTR[mod+'.'+e[0]][a[0]]=a[1:]
        for sec in x[2:]:
            if sec[0]=='associations':
                for a in sec[1:]: addassoc(a,mod)
            if sec[0]=='enumerations':
                for e in sec[1:]: ENU[e[0]]=(mod+'.'+e[0],[(v,v) if isinstance(v,str) else (v[0],v[1].strip('"')) for v in e[1:]])
        return
    if x[0]=='add-associations!':
        for a in x[1]: addassoc(a,'?')
        return
    if x[0]=='add-attributes!':
        ATTR.setdefault(x[1],{}); ENT.setdefault(x[1].split('.')[1],x[1])
        for a in x[2]: ATTR[x[1]][a[0]]=a[1:]
        return
    for y in x: walk(y)
for f in sorted(glob.glob(ROOT+'/1-core/10*.scm')+glob.glob(ROOT+'/2-domain/1[0-5]*.scm')+glob.glob(ROOT+'/*/*-attrs.scm')):
    for x in parse(tok(open(f).read())): walk(x)
def ent(n):
    if '.' in n: return n
    if n not in ENT: raise SystemExit('unknown entity '+n)
    return ENT[n]
def member(e,a):
    if '.' in a: return a
    if a in ASS: return ASS[a][0]
    if a not in ATTR.get(e,{}) and e not in ('Core.Profile','Oversight.CsvExport'): raise SystemExit(f'unknown attribute {e}.{a}')
    return e+'.'+a
def macros(s):
    def d(m):
        k,n=m.group(1),m.group(2)
        if n not in ASS: raise SystemExit('unknown association '+n)
        q,p,c=ASS[n]
        return q if k=='' else q+'/'+(c if k=='>' else p)
    s=re.sub(r'@([<>]?)(\w+_\w+)',d,s)
    def e(m):
        n,v=m.groups()
        if n not in ENU: raise SystemExit('unknown enum '+n)
        if v not in [x for x,_ in ENU[n][1]]: raise SystemExit(f'unknown value {n}.{v}')
        return ENU[n][0]+'.'+v
    return re.sub(r'#(\w+)\.(\w+)',e,s)
def q(s): return '"'+s.replace('\\','\\\\').replace('"','\\"')+'"'
def split(s,sep=';'):
    out=[];cur='';d=0;qt=None
    for c in s:
        if qt:
            if c==qt: qt=None
        elif c in '\'"': qt=c
        elif c in '([': d+=1
        elif c in ')]': d-=1
        if c==sep and d==0 and not qt: out.append(cur.strip());cur=''
        else: cur+=c
    if cur.strip(): out.append(cur.strip())
    return out
if __name__=='__main__': print(len(ENT),len(ASS),len(ENU)); print({k:v for k,v in list(ASS.items())[:4]})
