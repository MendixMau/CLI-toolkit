# docs/trace.md from the BRDs, the build plan, git and tests/results.jsonl: python3 tests/trace.py
import json,glob,re,subprocess
plan=open('architecture/build-plan.md').read(); tp=open('docs/progress/TEST-PLAN.md').read(); res={}
for l in open('tests/results.jsonl'):
    d=json.loads(l)
    if d.get('id') and d.get('status'): res.setdefault(d['id'],{}).setdefault(d['run'],[]).append(d['status'])
rows=[]
for f in sorted(glob.glob('analysis/knowledge-base/brd/F00*.json')):
    for u in json.load(open(f))['useCases']:
        n=u['id']; m=[r for r in re.findall(r'^\| \d+ \| BUILD \| `(scripts/[^`]+)` — ([^|]*)\| ([^|]*)\|',plan,re.M) if re.search(n+r'\b',r[1])]
        s=m[0]; c=subprocess.run(['git','log','-1','--format=%h','--',s[0]],capture_output=True,text=True).stdout.strip()
        t=[x for x in re.findall(r'^\| (T-\d+) \|[^\n]*',tp,re.M) if re.search(n+r'\b',re.search(r'^\| '+x+r' \|[^\n]*',tp,re.M)[0].split('|')[5].split(';')[0])]
        ok=[x for x in t if x in res and all(v=='PASS' for v in res[x][max(res[x])])]
        rows.append((int(n[3:]),f"| {n} {u['title']} | {s[2].strip()} | {', '.join(t)} | `{c}` | {'done' if ok==t and t else 'known limit: no green run of '+', '.join(set(t)-set(ok))} |"))
rows.sort(); done=sum('| done |' in r[1] for r in rows)
open('docs/trace.md','w').write('# Where each requirement lives\n\n| Requirement | Screens and microflows | Test ids | Commit | Status |\n|---|---|---|---|---|\n'+'\n'.join(r[1] for r in rows)+f'\n\n{len(rows)} of {len(rows)} requirements, {done} done.\n'); print(len(rows),done)
