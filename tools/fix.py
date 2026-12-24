#!/usr/bin/env python3
"""fix.py <new row> <row>:<microflow> ... : take microflows from the regenerated row scripts and write a row that restates (or creates) them."""
import sys,re,os
S=os.path.join(os.path.dirname(__file__),'..','scripts'); out='(import (scheme base) (mendix))\n;; Restates: '+' '.join(sys.argv[2:])+'\n'
def form(t,i):
    d=0; q=False; j=i
    while True:
        c=t[j]
        if q:
            if c=='\\': j+=1
            elif c=='"': q=False
        elif c=='"': q=True
        elif c=='(': d+=1
        elif c==')':
            d-=1
            if d==0: return t[i:j+1]
        j+=1
import glob
for a in sys.argv[2:]:
    r,n=a.split(':'); t=open(glob.glob(f'{S}/{r}-*.scm')[0]).read(); m=re.search(r"\(create-microflow! .{1,60}?'\(microflow "+n+r'[ \n)]',t); assert m,n
    f=form(t,m.start()); body=f[f.index("'(microflow"):-1]
    al=re.search(r"\(allow! 'Blog\."+n+r" [^\n]*\)",t)
    out+=f"(if (pair? (find-name \"Blog.{n}\" 'Microflow)) (set-microflow! 'Blog.{n} {body}) {f})\n"+(al[0]+'\n' if al else '')
open(f'{S}/{sys.argv[1]}.scm','w').write(out+"(filter (lambda (d) (equal? (cadr d) 'error)) (diagnostics 'Blog))\n")
