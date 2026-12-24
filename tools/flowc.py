#!/usr/bin/env python3
"""flowc.py <src.scm> : prints a row script for the Mendix CLI.

Row sources live in scripts/src/. They are plain Scheme for the CLI plus one form of our own, compiled here:
  (flow Food.Name "folder" (params (P Type) ...) Ret (roles R ...) statement ...)
Statements are the step notation of create-microflow! without numbers, plus
  (if "cond" (then ...) (else ...))   (refuse "bad condition" "message expression")   (return "expr")
  a step may end in (catch statement ...): its custom-without-roll-back error handler
Text macros: (deftext NAME "...") then #NAME# inside later strings."""
import sys,re
TOK=re.compile(r'\s*(?:(;[^\n]*)|("(?:\\.|[^"\\])*")|(#\\\S)|([()\'`,])|([^\s()\'`,"]+))')
def parse(s):
    out=[[]];i=0
    while True:
        m=TOK.match(s,i)
        if not m:
            if s[i:].strip(): raise SystemExit('flowc: cannot read near '+s[i:i+60])
            break
        i=m.end()
        if m.group(1): continue
        t=m.group(2) or m.group(3) or m.group(4) or m.group(5)
        if t=='(' : out.append([])
        elif t==')':
            if len(out)<2: raise SystemExit('flowc: extra ) near '+s[max(0,i-80):i])
            x=out.pop(); out[-1].append(x)
        else: out[-1].append(t)
    if len(out)!=1: raise SystemExit('flowc: %d missing ) ; open form: %s'%(len(out)-1,show(out[1])[:200]))
    return out[0]
def show(x):
    if isinstance(x,str): return x
    r='';
    for y in x:
        z=show(y); r+= z if (r=='' or r[-1] in "'`,(") else ' '+z
    return '('+r+')'
import os,glob
HERE=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AS={m[0]:(m[1],m[2]) for m in re.findall(r"\('(\w+)','(\w+)','([\w.]+)'\)",open(HERE+'/tools/gen_domain.py').read())}
RET={}
for g in glob.glob(HERE+'/scripts/src/*.scm'):
    for f in parse(open(g).read()):
        if isinstance(f,list) and f and f[0]=='flow': RET[f[1]]=f[4]
def ent(t): return t[1] if isinstance(t,list) and t[0]=='list' else t
class C:
    def __init__(s,ps=()): s.n=0; s.v={p[0]:ent(p[1]) for p in ps}
    def typ(s,x):
        """remember the entity of a variable, and write (set Attr ..) with its full name"""
        h=x[0]; g=lambda k: next((y for y in x if isinstance(y,list) and y and y[0]==k),None)
        if h=='retrieve':
            if g('from'): s.v[x[1]]=g('from')[1]
            elif g('over'):
                a=g('over'); e=AS[a[2].split('.')[1]]; me=s.v.get(a[1],'').split('.')[-1]
                o=e[1] if me==e[0] else e[0]; s.v[x[1]]=o if '.' in o else 'Food.'+o
        elif h in('create','create-list'): s.v[x[1]]=x[2]
        elif h in('head','find','filter','sort','tail','union','subtract','intersect'): s.v[x[1]]=s.v.get(x[2],'?')
        elif h=='import-with-mapping': pass
        elif h=='call':
            r=g('result')
            if r: s.v[r[1]]=ent(RET.get(x[1],'?'))
        t=s.v.get(x[1]) if len(x)>1 and isinstance(x[1],str) else None
        if h in('create','change'):
            return [([y[0],t+'.'+y[1]]+y[2:]) if isinstance(y,list) and y and y[0]=='set' and '.' not in y[1] else y for y in x]
        if h in('find','filter','sort','aggregate') : return x
        if h=='feedback' and '.' not in x[2]: return x[:2]+[t+'.'+x[2]]+x[3:]
        return x
    def lab(s): s.n+=1; return s.n
    TERM=('end','error','break','continue')
    def block(s,st):
        """returns (steps, terminated); steps are [label,...] lists"""
        o=[];term=False
        for x in st:
            if term: raise SystemExit('flowc: unreachable '+show(x)[:120])
            h=x[0]
            if h=='return': o.append([s.lab(),'end']+x[1:]); term=True
            elif h in s.TERM: o.append([s.lab()]+x); term=True
            elif h=='refuse':
                d=s.lab(); e=s.lab(); c=s.lab()
                o+=[[d,'decision',x[1],['true',e],['false',c]],[e,'end',x[2]],[c,'merge']]
            elif h=='if':
                th=next((y[1:] for y in x[2:] if y[0]=='then'),[]); el=next((y[1:] for y in x[2:] if y[0]=='else'),[])
                d=s.lab(); a,ta=s.block(th); b,tb=s.block(el)
                if ta and tb: o+= [[d,'decision',x[1],['true',a[0][0]],['false',b[0][0]]]]+a+b; term=True; continue
                m=s.lab()
                if a and not ta: a[-1].append(['goto',m])
                if b and not tb: b[-1].append(['goto',m])
                o+=[[d,'decision',x[1],['true',a[0][0] if a else m],['false',b[0][0] if b else m]]]+a+b+[[m,'merge']]
            elif h=='refresh':   # send the record as it is in the database now, not the copy the page sent
                s.r=getattr(s,'r',0)+1; v=f'{x[1]}Now{s.r}'
                b,_=s.block([['retrieve',v,['from',s.v[x[1]]],['where',f'"[id = ${x[1]}]"'],['first']],['if',f'"${v} != empty"',['then',['change',v,['refresh']]]]]); o+=b
            elif h=='loop':
                s.v[x[1]]=s.v.get(x[2][1],'?'); l=s.lab(); b,_=s.block(x[3:]); o.append([l,'loop',x[1],x[2]]+b)
            elif h=='while':
                l=s.lab(); b,_=s.block(x[2:]); o.append([l,'while',x[1]]+b)
            else:
                x=s.typ(x)
                k=[y for y in x if isinstance(y,list) and y and y[0]=='catch']
                l=s.lab()
                if k:
                    y=[z for z in x if z is not k[0]]; b,t=s.block(k[0][1:]); m=s.lab()
                    if b and not t: b[-1].append(['goto',m])
                    o+=[[l]+y+[['on-error','custom-without-roll-back',b[0][0]],['goto',m]]]+b+[[m,'merge']]
                else: o.append([l]+x)
        return o,term
def st(x): return [str(y) if not isinstance(y,list) else st(y) for y in x]
def main():
    src=open(sys.argv[1]).read(); T={}
    forms=parse(src); print(PRE); i=0
    def sub(x):
        if isinstance(x,list): return [sub(y) for y in x]
        if x.startswith('"'): 
            for _ in range(4): x=re.sub(r'#([A-Z_0-9]+)#',lambda m:T.get(m.group(1),m.group(0)),x)
        return x
    q=''
    for f in forms:
        if f in ("'",'`',','): q=f; continue
        if isinstance(f,list) and f and f[0]=='deftext': T[f[1]]=sub(f)[2][1:-1]; continue
        f=sub(f)
        if isinstance(f,list) and f and f[0]=='flow':
            _,name,folder,ps,ret,roles,*body=f; notes=[y for y in body if y[0]=='note']; body=[y for y in body if y[0]!='note']; c=C(ps[1:]); steps,t=c.block(body)
            if not t: steps.append([c.lab(),'end'])
            d=['microflow',name.split('.')[1]]+[['parameter']+p for p in ps[1:]]+([] if ret=='Void' else [['returns',ret]])+notes+steps
            print(f"(put-flow! '{name} {folder} '{show(st(d))} '{show(roles[1:])})")
        else: print(q+show(f)); q=''
PRE='''(import (scheme base) (mendix))
(define (has? kind name) (pair? (filter (lambda (d) (eq? (qualified-name d) name)) (documents kind 'Food))))
(define (fold name) (if (member name (folders 'Food)) (folder 'Food name) (create-folder! 'Food name)))
(define (put-flow! name fo datum roles)
  (if (has? 'Microflow name) (set-microflow! name datum) (create-microflow! (fold fo) datum))
  (if (pair? roles) (set-allowed-roles! name (map (lambda (r) (string->symbol (string-append "Food." (symbol->string r)))) roles))))
(define (put-page! name fo datum roles)
  (if (has? 'Page name) (set-page! name datum) (create-page! (fold fo) datum))
  (if (pair? roles) (set-allowed-roles! name (map (lambda (r) (string->symbol (string-append "Food." (symbol->string r)))) roles))))
'''
if __name__=='__main__': main()
