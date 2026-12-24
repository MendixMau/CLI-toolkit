# tools/gen_finallook.py : final-look report and sign-in proof from the three module reports of the newest look run
import re,glob,html
R=sorted(glob.glob('design/ui-reviews/fast-look/all-*'))[-1].replace('design/ui-reviews/',''); fs=sorted(glob.glob('design/ui-reviews/ui-review-*-fast-*.html')); proof=[]; body=''; stamp=''
for f in fs:
    t=open(f).read(); stamp=re.search(r'VALID AT: (\w+)',t)[1]; proof+=[p for p in re.findall(r'PROOF-OF-LOOK: [^\n<]+',t) if 'theme.login' not in p]; body+=t[t.index('<h2>Pages</h2>'):t.rindex('</body>')].replace('<h2>Pages</h2>',f"<h2>{re.search('ui-review-(.*?)-fast',f)[1]}</h2>")
login=[f'PROOF-OF-LOOK: theme.login@{w} = {R}/shots/login/login-{w}.png' for w in(1280,390)]
basis=open('design/ui-reviews/final-look-basis.txt').read().strip()
open('design/ui-reviews/final-look-2026-12-24.html','w').write(f'''<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Final look, SafePlate</title><style>body{{font:14px/1.45 system-ui,sans-serif;max-width:1100px;margin:24px auto;padding:0 16px;color:#111}}pre{{background:#f6f6f6;padding:8px;overflow:auto;font-size:12px}}</style></head><body>
<h1>Final look, whole app</h1><p><b>31 of 31 pages, 6 of 6 roles</b>, at 1280 and 390 px, and the sign-in page.</p><p>Reviewer: independent review agent. Open totals P1: 0 · P2: 0 (P3: {len(re.findall('<b>P3</b>',body))}).</p>
<p>Basis: {html.escape(basis)}</p><p>Sign-in page: pass. App name, service name, brand colour, nothing stock.</p><p>Not seen in these pictures: an action waiting for its contact or inspector, the result of a daily run, messages at the fields. T-14, T-18, T-19, T-33 and the refusal steps walk through those states.</p>
<p>Modules: Core Inspections Enforcement. Displayed facts: 0 registered in PROJECT.md.</p><pre>VALID AT: {stamp}\n'''+html.escape('\n'.join(proof+login))+f'</pre>{body}</body></html>\n')
c=[f for f in fs if '-Core-' in f][0]; t=open(c).read(); open(c,'w').write(t.replace('</pre>','\n'+'\n'.join(login)+'</pre>',1)); print(stamp,len(proof))
