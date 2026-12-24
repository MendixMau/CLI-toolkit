# tools/gen_close.py : test-report.html and the counts of STAGE6-CLOSE.md, from tests/results.jsonl (newest run of each test id)
import json,re,html,collections
plan=[(m[1],m[2],m[3],m[4]) for m in re.finditer(r'^\| (T-\d+) \| ([^|]*?) \| (\w+) \| [^|]* \| ([^|]*?) \|',open('docs/progress/TEST-PLAN.md').read(),re.M)]
runs=collections.defaultdict(lambda:collections.defaultdict(list))
for l in open('tests/results.jsonl'):
    try: d=json.loads(l)
    except ValueError: continue
    if d.get('id') and d.get('status'): runs[d['id']][d.get('run')].append(d)
rows=[];bad=0;steps=0
for i,m,k,r in plan:
    if not runs[i]: rows.append((i,m,k,r,'NOT RUN','',0,0)); bad+=1; continue
    g=max(runs[i].values(),key=lambda g:max(x['t'] for x in g)); p=sum(x['status']=='PASS' for x in g); n=len(g); t=max(x['t'] for x in g); s='PASS' if p==n else 'FAIL'; bad+=s!='PASS'; steps+=p
    rows.append((i,m,k,r,s,t[:16].replace('T',' '),p,n))
ok=sum(r[4]=='PASS' for r in rows); kinds=collections.Counter(r[2] for r in rows); kok=collections.Counter(r[2] for r in rows if r[4]=='PASS')
line=', '.join(f'{k} {kok[k]}/{n}' for k,n in kinds.items())
h='<!doctype html><html lang="en"><head><meta charset="utf-8"><title>SafePlate test report</title><style>body{font:14px/1.5 system-ui,sans-serif;max-width:1000px;margin:24px auto;padding:0 16px;color:#17242b}table{border-collapse:collapse;width:100%}td,th{border-bottom:1px solid #d6dee2;padding:6px 8px;text-align:left;vertical-align:top}.PASS{color:#1c5e36;font-weight:600}.FAIL,.NOT{color:#8f1f17;font-weight:600}</style></head><body><h1>SafePlate test report</h1>'
h+=f'<p><b>{ok} of {len(rows)} planned proofs passed</b> in their newest run ({line}; {steps} steps).</p><p>Read with it: docs/progress/integrity.txt (requests sent again and races), docs/progress/unhappy-results.json (final unhappy pass), docs/progress/demo-coverage.txt, design/ui-reviews/final-look-2026-12-24.html. No database query tool exists on this route: data is read back on the screen as a second role.</p><table><tr><th>Test</th><th>Module</th><th>Kind</th><th>Requirement</th><th>Result</th><th>Steps</th><th>Run (UTC)</th></tr>'
h+=''.join(f'<tr><td>{i}</td><td>{html.escape(m)}</td><td>{k}</td><td>{html.escape(r)}</td><td class="{s}">{s}</td><td>{p} of {n}</td><td>{t}</td></tr>' for i,m,k,r,s,t,p,n in rows)+'</table></body></html>\n'
open('reports/test-report.html','w').write(h) if __import__('os').path.isdir('reports') else (__import__('os').mkdir('reports'),open('reports/test-report.html','w').write(h))
print(ok,'of',len(rows),line,[r[0] for r in rows if r[4]!='PASS'])
