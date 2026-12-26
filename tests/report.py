# reports/test-report.html from docs/progress/TEST-PLAN.md and tests/results.jsonl (newest run of each test): python3 tests/report.py
import json,re,html,subprocess
res={}
for l in open('tests/results.jsonl'):
    d=json.loads(l)
    if d.get('id') and d.get('status'): res.setdefault(d['id'],{}).setdefault(d['run'],[]).append(d)
rows=[]; tot={}; e=html.escape
for l in open('docs/progress/TEST-PLAN.md'):
    m=re.match(r'\| (T-\d+) \|',l)
    if not m: continue
    c=[x.strip() for x in l.strip().strip('|').split('|')]; i,kind,req=c[0],c[2],c[4]
    r=res.get(i); run=max(r) if r else ''; st=r[run] if r else []
    s='NOT RUN' if not st else 'PASS' if all(x['status']=='PASS' for x in st) else 'FAIL'
    a,b=tot.get(kind,(0,0)); tot[kind]=(a+(s=='PASS'),b+1)
    rows.append(f"<tr><td>{i}</td><td>{e(kind)}</td><td>{e(re.sub(r'; F00.*','',req))}<details><summary>{len(st)} steps</summary><ol>{''.join('<li>'+e(x['status']+': '+str(x.get('scenario'))+', '+str(x.get('step')))+'</li>' for x in st)}</ol></details></td><td class={s.split()[0]}>{s}</td><td>{run[:16].replace('T',' ')}</td></tr>")
sha=subprocess.run(['git','rev-parse','--short','HEAD'],capture_output=True,text=True).stdout.strip()
head=', '.join(f'{k} {a}/{b}' for k,(a,b) in tot.items()); n=sum(a for a,b in tot.values()); m=sum(b for a,b in tot.values())
open('reports/test-report.html','w').write(f"<!doctype html><html lang=en><meta charset=utf-8><meta name=viewport content='width=device-width'><title>SafePlate test report</title><style>body{{font:15px/1.5 system-ui;margin:24px auto;max-width:1000px;padding:0 16px;color:#17252a}}table{{border-collapse:collapse;width:100%}}td,th{{border-bottom:1px solid #d6dde0;padding:8px;text-align:left;vertical-align:top}}.PASS{{color:#1b6b3a;font-weight:600}}.FAIL,.NOT{{color:#a3231f;font-weight:600}}details{{color:#4b5b61}}</style><h1>SafePlate test report</h1><p>{n} of {m} planned proofs pass ({head}). Newest run of each proof, commit {sha}.</p><table><tr><th>Test<th>Kind<th>Requirement<th>Result<th>Run (UTC)</tr>{''.join(rows)}</table></html>")
print(f'{n} of {m}: {head}')
