#!/usr/bin/env python3
"""mf.py src.mf out.scm : compiles the short microflow notation to the numbered create-microflow! forms.
See scripts/gen/README.md for the notation."""
import sys,re
from meta import *
class L: # label
    def __init__(s): s.n=None; s.used=False
def ty(t):
    t=t.strip()
    if t.startswith('['): return '(list %s)'%ent(t[1:-1])
    if t.startswith('#'): return '(enum %s)'%ENU[t[1:]][0]
    if t in ('Boolean','Integer','Long','Decimal','String','DateTime'): return t
    return ent(t)
class C:
    def __init__(s,mod,ret): s.mod=mod;s.ret=ret;s.types={};s.k=0
    def ex(s,e): return macros(e.strip())
    def sets(s,var,body):
        e=s.types[var]; e=e.replace('(list ','').rstrip(')')
        r=[]
        for a in split(body):
            m=re.match(r'([+-]?)([\w.]+)\s*=\s*(.*)$',a,re.S)
            op={'':'set','+':'add','-':'remove'}[m.group(1)]
            r.append('(%s %s %s)'%(op,member(e,m.group(2)),q(s.ex(m.group(3)))))
        return ' '.join(r)
    def callf(s,rest):
        m=re.match(r'([\w.]+)\((.*)\)\s*(!)?$',rest,re.S)
        if not m: raise SystemExit('bad call '+rest)
        n=m.group(1); n=n if '.' in n else s.mod+'.'+n
        args=' '.join('(%s %s)'%(p.split('=',1)[0].strip(),q(s.ex(p.split('=',1)[1]))) for p in split(m.group(2)))
        return n,args
    def block(s,lines,i,ind):
        """list of (indent,text) -> tree"""
        out=[]
        while i<len(lines) and lines[i][0]>=ind:
            d,t=lines[i]
            if d>ind: raise SystemExit('indent: '+t)
            if t.endswith(':') and re.match(r'(if|for|while) ',t):
                j=i+1; body,j=s.block(lines,j,lines[j][0]) if j<len(lines) and lines[j][0]>ind else ([],j)
                if t.startswith('if '):
                    els=[]
                    if j<len(lines) and lines[j][0]==ind and lines[j][1]=='else:':
                        els,j=s.block(lines,j+1,lines[j+1][0])
                    elif j<len(lines) and lines[j][0]==ind and lines[j][1].startswith('elif '):
                        lines[j]=(ind,lines[j][1][2:]); 
                        # treat the elif chain as the single statement of the else branch
                        sub,j2=s.one(lines,j,ind); els=[sub]; j=j2
                    out.append(('if',t[3:-1],body,els))
                else: out.append((t.split()[0],t,body))
                i=j
            else: out.append(('s',t)); i+=1
        return out,i
    def one(s,lines,j,ind):
        # parse exactly one if statement at j
        k=j+1; body,k=s.block(lines,k,lines[k][0])
        t=lines[j][1]; els=[]
        if k<len(lines) and lines[k][0]==ind and lines[k][1]=='else:': els,k=s.block(lines,k+1,lines[k+1][0])
        elif k<len(lines) and lines[k][0]==ind and lines[k][1].startswith('elif '):
            lines[k]=(ind,lines[k][1][2:]); sub,k=s.one(lines,k,ind); els=[sub]
        return ('if',t[3:-1],body,els),k
    # step: [labels, text(with callable parts), kind]  kind: n(ormal) t(erminal) d(ecision) m(erge)
    def emit(s,stmts,join,loop):
        """returns steps; tail falls to join (a label) if join given, else falls out of list"""
        out=[];pend=[]
        def add(txt,kind='n',goto=None):
            out.append({'l':list(pend),'t':txt,'k':kind,'g':goto}); pend.clear()
        n=len(stmts)
        for idx,st in enumerate(stmts):
            last=idx==n-1
            if st[0]=='if':
                _,cond,a,b=st
                own=not(last and join is not None)
                J=L() if own else join
                T=L();F=L()
                sa=s.emit(a,J,loop); sb=s.emit(b,J,loop)
                add(('dec',s.ex(cond),T if sa else J,F if sb else J),'d')
                for lab,ss in((T,sa),(F,sb)):
                    if ss: ss[0]['l'].append(lab)
                    out.extend(ss)
                if own and J.used_by(out): 
                    out.append({'l':[J],'t':'merge','k':'m','g':None})
                elif own: 
                    if not last: raise SystemExit('unreachable after if: '+cond)
            elif st[0] in('for','while'):
                if st[0]=='for':
                    m=re.match(r'for (\w+) in (\w+):$',st[1]); s.types[m.group(1)]=s.types[m.group(2)].replace('(list ','').rstrip(')')
                    head='loop %s (in %s)'%m.groups()
                else: head='while '+q(s.ex(st[1][6:-1]))
                body=s.emit(st[2],None,True)
                if body and body[-1]['k']=='m': body.append({'l':[],'t':'continue','k':'t','g':None})
                add(('loop',head,body))
            else:
                for txt,kind in s.simple(st[1]): add(txt,kind)
        if join is not None and out and out[-1]['k'] not in 'td' and not (stmts[-1][0]=='if'):
            out[-1]['g']=join
        return out
    def simple(s,t):
        opt=''
        m=re.match(r'(\w+) = (.*)$',t,re.S)
        if m and not t.startswith('('):
            v,r=m.groups(); h=r.split()[0]
            mm=re.match(r'(first|all) ([\w.]+)\s*(\[.*\])?\s*(?:sort (.*?))?\s*(?:limit (\S+))?$',r,re.S)
            if mm and h in('first','all'):
                e=ent(mm.group(2)); s.types[v]=e if h=='first' else '(list %s)'%e
                o='retrieve %s (from %s)'%(v,e)
                if mm.group(3): o+=' (where %s)'%q(s.ex(mm.group(3)))
                if mm.group(4):
                    o+=' (sort %s)'%' '.join('(%s %s)'%(member(e,x.split()[0]),'Descending' if x.endswith(' desc') else 'Ascending') for x in split(mm.group(4),','))
                if h=='first': o+=' (first)'
                if mm.group(5): o+=' (range "0" "%s")'%mm.group(5)
                return [(o,'n')]
            if h=='over':
                _,x,a=r.split(); qn,p,c=ASS[a]; 
                xe=s.types[x]
                s.types[v]=c if xe==p else '(list %s)'%p
                return [('retrieve %s (over %s %s)'%(v,x,qn),'n')]
            if h=='new':
                mm=re.match(r'new ([\w.]+)\s*(?:\{(.*)\})?\s*(commit(?: refresh)?)?$',r,re.S); e=ent(mm.group(1)); s.types[v]=e
                return [('create %s %s %s%s'%(v,e,s.sets(v,mm.group(2)) if mm.group(2) else '',(' (commit)' if mm.group(3) else '')+(' (refresh)' if mm.group(3) and 'refresh' in mm.group(3) else '')),'n')]
            if h=='list': e=ent(r.split()[1]); s.types[v]='(list %s)'%e; return [('create-list %s %s'%(v,e),'n')]
            if h in('count','sum','avg','max','min'):
                p=r.split(None,2); e=s.types[p[1]].replace('(list ','').rstrip(')')
                fn={'count':'Count','sum':'Sum','avg':'Average','max':'Maximum','min':'Minimum'}[h]
                return [('aggregate %s %s %s%s'%(v,fn,p[1],'' if len(p)<3 else ' '+(member(e,p[2]) if re.match(r'\w+$',p[2]) else q(s.ex(p[2])))),'n')]
            if h in('filter','find'):
                p=r.split(None,2); lt=s.types[p[1]]; s.types[v]=lt if h=='filter' else lt.replace('(list ','').rstrip(')')
                return [('%s %s %s %s'%(h,v,p[1],q(s.ex(p[2]))),'n')]
            if h=='sorted':
                p=r.split(None,2); lt=s.types[p[1]]; s.types[v]=lt; e=lt.replace('(list ','').rstrip(')')
                return [('sort %s %s %s'%(v,p[1],' '.join('(%s %s)'%(member(e,x.split()[0]),'Descending' if x.endswith(' desc') else 'Ascending') for x in split(p[2],','))),'n')]
            if h=='head': l=r.split()[1]; s.types[v]=s.types[l].replace('(list ','').rstrip(')'); return [('head %s %s'%(v,l),'n')]
            if h in('call','java'):
                n,a=s.callf(r.split(None,1)[1]); s.types[v]=RET.get(n,'?')
                return [('%s %s %s (result %s)'%('call' if h=='call' else 'java-action',n,a,v),'n')]
            raise SystemExit('cannot read: '+t)
        m=re.match(r'(\w+) := (.*)$',t,re.S)
        if m: return [('change-variable %s %s'%(m.group(1),q(s.ex(m.group(2)))),'n')]
        h=t.split()[0]; r=t[len(h):].strip()
        if h=='var':
            m=re.match(r'(\w+) (\S+) = (.*)$',r,re.S); s.types[m.group(1)]=ty(m.group(2))
            return [('create-variable %s %s %s'%(m.group(1),ty(m.group(2)),q(s.ex(m.group(3)))),'n')]
        if h=='set':
            m=re.match(r'(\w+)\s*\{(.*)\}\s*(commit)?\s*(refresh)?$',r,re.S)
            return [('change %s %s%s%s'%(m.group(1),s.sets(m.group(1),m.group(2)),' (commit)' if m.group(3) else '',' (refresh)' if m.group(4) else ''),'n')]
        if h=='push': a,b=r.split(None,1); return [('change-list %s add %s'%(a,q(s.ex(b))),'n')]
        if h in('call','java'): n,a=s.callf(r); return [('%s %s %s'%('call' if h=='call' else 'java-action',n,a),'n')]
        if h in('commit','delete','rollback'): 
            p=r.split(); return [('%s %s%s'%(h,p[0],' (refresh)' if len(p)>1 else ''),'n')]
        if h=='return': return [('end'+(' '+q(s.ex(r)) if r else ''),'t')]
        if h in('break','continue','error'): return [(h,'t')]
        if h=='msg':
            m=re.match(r'(info|warning|error)?\s*("(?:\\.|[^"])*")(.*)$',r,re.S); k={'info':'information',None:'warning'}.get(m.group(1),m.group(1))
            return [('show-message %s %s %s'%(k,m.group(2),' '.join(q(s.ex(x)) for x in split(m.group(3).lstrip(' |'),'|'))),'n')]
        if h=='feedback':
            m=re.match(r'(\w+)\.(\w+) ("[^"]*")\s*(?:\|(.*))?$',r); return [('feedback %s %s %s%s'%(m.group(1),member(s.types[m.group(1)],m.group(2)),m.group(3),''.join(' '+q(s.ex(x)) for x in split(m.group(4) or '','|'))),'n')]
        if h=='show': n,a=s.callf(r); return [('show-page %s %s'%(n,a),'n')]
        if h=='close': return [('close-page'+(' "%s"'%r if r else ''),'n')]
        if h=='log':
            m=re.match(r'(info|warning|error) ("[^"]*")(.*)$',r); return [("log %s \"'SafePlate'\" %s %s"%(m.group(1),m.group(2),' '.join(q(s.ex(x)) for x in split(m.group(3).lstrip(' |'),'|'))),'n')]
        if h=='assert': m=re.match(r'(.*) :: (".*")(.*)$',r,re.S); return [('assert %s %s %s'%(q(s.ex(m.group(1))),m.group(2),' '.join(q(s.ex(x)) for x in split(m.group(3).lstrip(' |'),'|'))),'n')]
        if t.startswith('('): return [(s.ex(t[1:-1]),'n')]
        raise SystemExit('cannot read: '+t)
def used_by(J,out):
    def scan(ss):
        for x in ss:
            if x['g'] is J: return True
            t=x['t']
            if isinstance(t,tuple) and t[0]=='dec' and (t[2] is J or t[3] is J): return True
        return False
    return scan(out)
L.used_by=used_by
def number(steps,base):
    n=base
    for x in steps:
        n+=1; x['n']=n
        for l in x['l']: l.n=n
    tg=set()
    for x in steps:
        t=x['t']
        if isinstance(t,tuple) and t[0]=='dec': tg.add(t[2].n); tg.add(t[3].n)
        if x['g']: tg.add(x['g'].n)
    res=[]
    for i,x in enumerate(steps):
        t=x['t']; g=''
        if x['k'] in 'nm':
            nxt=x['g'].n if x['g'] else (x['n']+1 if i+1<len(steps) else None)
            if nxt and (nxt!=x['n']+1 or nxt in tg): g=' (goto %d)'%nxt
        if isinstance(t,tuple) and t[0]=='dec': res.append('(%d decision %s (true %d) (false %d))'%(x['n'],q(t[1]),t[2].n,t[3].n))
        elif isinstance(t,tuple): res.append('(%d %s%s\n    %s)'%(x['n'],t[1],g,'\n    '.join(number(t[2],x['n']*100))))
        else: res.append('(%d %s%s)'%(x['n'],t,g))
    return res
RET={'Core.SUB_Profile_Current':'Core.Profile','Laboratory.ReadResults':'(list Laboratory.LabItem)','Inspections.SUB_Inspection_Create':'Inspections.Inspection','Oversight.SUB_Scope_District':'Core.District'} # object-returning flows of other files
SUGAR_RET={}
def expand(lines,ret):
    """require COND :: "message"   -> if not(COND): msg; return
       check COND :: Form.Attr "text" -> field message, Ok := false"""
    out=[]
    dv={'':'return','Boolean':'return false'}.get(ret,'return empty')
    for d,t in lines:
        m=re.match(r'require (.*) :: (".*?")(.*)$',t,re.S)
        if m:
            out+=[(d,'if not(%s):'%m.group(1)),(d+1,'msg '+m.group(2)+m.group(3)),(d+1,dv)]; continue
        m=re.match(r'check (.*) :: (\w+\.\w+ ".*"(?: \| .*)?)$',t,re.S)
        if m:
            out+=[(d,'if not(%s):'%m.group(1)),(d+1,'feedback '+m.group(2)),(d+1,'Ok := false')]; continue
        if t=='ok?':
            out+=[(d,'if not($Ok):'),(d+1,dv)]; continue
        out.append((d,t))
    return out
def compile(src):
    src=re.sub(r'\\\n\s*',' ',src)
    flows=[];cur=None
    for ln in src.split('\n'):
        if not ln.strip() or ln.strip().startswith('//'): continue
        if re.match(r'(MF|TF|SCM) ',ln): cur=[ln,[]]; flows.append(cur)
        elif cur is None: raise SystemExit('text before MF: '+ln)
        else: cur[1].append((len(ln)-len(ln.lstrip()),ln.strip()))
    for h,_ in flows:
        m=re.match(r'MF ([\w.]+)\((.*?)\)\s*(?::\s*([^\s]+(?:\])?))?\s*(\[.*\])?\s*$',h)
        if m and m.group(3): RET[m.group(1)]=ty(m.group(3))
    out=[];perm=[]
    for h,lines in flows:
        if h.startswith('SCM '): out.append(h[4:]); continue
        if h.startswith('TF '):
            n=h[3:].strip(); mod,nm=n.split('.'); c=C(mod,''); params='';ret='';roles=None;kind='testflow'
        else:
            m=re.match(r'MF ([\w.]+)\((.*?)\)\s*(?::\s*(\S+))?\s*(?:\s\[(.*)\])?\s*$',h)
            if not m: raise SystemExit('bad head '+h)
            n=m.group(1); mod,nm=n.split('.'); c=C(mod,m.group(3) or ''); kind='microflow'
            ps=[p.split(':') for p in split(m.group(2))]
            for a,b in ps: c.types[a.strip()]=ty(b)
            params=' '.join('(parameter %s %s)'%(a.strip(),ty(b)) for a,b in ps)
            ret='(returns %s)'%ty(m.group(3)) if m.group(3) else ''; roles=m.group(4)
        try:
            lines=expand(lines,m.group(3) or '' if kind=='microflow' else '')
            tree,_=c.block(lines,0,lines[0][0]); steps=c.emit(tree,None,False)
            if steps[-1]['k'] not in 't' and not(steps[-1]['k']=='d'):
                # tail falls out: void end
                if not (tree[-1][0]=='if' and steps[-1]['k']!='m' and False): steps.append({'l':[],'t':'end','k':'t','g':None})
            body='\n  '.join(number(steps,0))
        except SystemExit as e: raise SystemExit(f'{n}: {e}')
        except Exception as e: raise SystemExit(f'{n}: {type(e).__name__} {e}')
        out.append("(mf! '%s '(%s %s %s %s\n  %s))"%(n,kind,nm,ret,params,body))
        if roles is not None:
            rs=' '.join(r if '.' in r else mod+'.'+r for r in roles.split())
            perm.append("(set-allowed-roles! '%s '(%s))"%(n,rs))
    return out+perm
HEAD='''(import (scheme base) (mendix))
; Generated from %s by scripts/gen/mf.py
(define (mf! name datum)
  (let* ((s (symbol->string name)) (m (let loop ((i 0)) (if (char=? (string-ref s i) #\\.) (string->symbol (substring s 0 i)) (loop (+ i 1))))))
    (if (exists? name) (set-microflow! name datum) (create-microflow! m datum))))
'''
if __name__=='__main__':
    src,dst=sys.argv[1:3]
    open(dst,'w').write((HEAD%src)+'\n'.join(compile(open(src).read()))+'\n')
    print('ok',dst)
