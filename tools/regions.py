#!/usr/bin/env python3
"""Compares every wireframe with the page that was built: headings, field labels, check boxes and buttons. Prints what a page lacks."""
import re,glob,html,os
R=os.path.join(os.path.dirname(__file__),'..'); built={}
for f in glob.glob(R+'/scripts/2[2-5]-*.scm')+[R+'/scripts/20-shell.scm']:
    t=open(f).read()
    for p in re.split(r'(?=\(define \(put-)',t)[1:]: built[re.match(r'\(define \(put-(\w+)',p)[1]]=p
allt=''.join(built.values()); rows=[l.split('\t') for l in open(R+'/design/wireframes/PAGE-MAP.tsv').read().splitlines()[1:]]; tot=ok=0
norm=lambda s: re.sub(r'\W+',' ',html.unescape(re.sub('<[^>]+>','',s))).strip().lower()
for pg,wf in rows:
    if pg.startswith('login'): continue
    pg={'Welcome':'Activate'}.get(pg,pg); w=open(R+'/design/wireframes/'+wf).read(); w=re.sub(r'<div class="fw-(top|side)">.*?</div>','',w,flags=re.S)
    want={norm(x) for x in re.findall(r'<h[123]>(.*?)</h[123]>',w)+re.findall(r'<label class="f">([^<]+)',w)+re.findall(r'<label class="c">.*?>([^<]+)</label>',w)+re.findall(r'class="btn[^"]*"[^>]*>([^<]+)<',w)}-{''}
    have=norm(re.sub(r'"([^"]*)"',r' \1 ',built[pg]))+' '+' '.join(norm(re.sub(r'"([^"]*)"',r' \1 ',built[x])) for x in ('Category_Edit','Category_Remove','CommentText_Edit','Bookmark_Edit','Folder_Edit','Template_Remove','PingTarget_Edit','PingTarget_Remove') if x.split('_')[0][:5] in pg or pg in('Comments','Blogroll','AdminPingTargets','AdminComments'))
    miss=[x for x in want if x not in have]; tot+=len(want); ok+=len(want)-len(miss)
    print(f'{pg}\t{len(want)-len(miss)} of {len(want)}'+('\tnot found: '+'; '.join(sorted(miss)) if miss else ''))
print(f'TOTAL {ok} of {tot}')
