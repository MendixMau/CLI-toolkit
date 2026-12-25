#!/usr/bin/env python3
"""The sign-in report and the final look from the reviewed run: scripts/look-reports.py <run dir name> <commit>"""
import html, re, sys, os
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); D = R + '/design/ui-reviews/'; run, sha = sys.argv[1:3]; day = f'{run[4:8]}-{run[8:10]}-{run[10:12]}'; r = f'fast-look/{run}/shots/guest/theme.login-'
v = open(f'{D}fast-look/{run}/Platform/VERDICTS.md').read(); v = v[v.index('## theme.login'):]; count = lambda t, p: len(re.findall(r'^- ' + p + r'\b', t, re.M))
open(f'{D}ui-review-theme.login-{day}.html', 'w').write(f'''<!doctype html><html lang="en"><meta charset="utf-8"><title>Sign-in page: look</title><h1>theme.login · 1 of 1 pages reviewed</h1><pre>VALID AT: {sha}
PROOF-OF-LOOK: theme.login@1280 = {r}1280.png
PROOF-OF-LOOK: theme.login@390 = {r}390.png</pre><p>By a reviewer who did not build the app: {count(v, 'P1')} P1, {count(v, 'P2')} P2.</p><pre>{html.escape(v)}</pre><img src="{r}1280.png" width="800" alt="Sign-in page at 1280"><img src="{r}390.png" width="300" alt="Sign-in page at 390"></html>''')
P = []; b = ''; c = {'P1': 0, 'P2': 0, 'P3': 0}
for m in 'Platform Weblogs Entries Reader Planet'.split():
    P += re.findall(r'PROOF-OF-LOOK: .*', open(f'{D}ui-review-{m}-fast-{day}.html').read()); t = open(f'{D}fast-look/{run}/{m}/VERDICTS.md').read().split('-->')[-1]; b += f'<h2>{m}</h2><pre>{html.escape(t)}</pre>'
    for k in c: c[k] += count(t, k)
n = len({p.split('@')[0] for p in P})
open(f'{D}final-look-{day}.html', 'w').write(f'<!doctype html><html lang="en"><meta charset="utf-8"><title>Final look</title><h1>Final look · {n} of 49 pages reviewed · {c["P1"]} P1 · {c["P2"]} P2 · {c["P3"]} P3</h1><p>Whole app on the release commit, by a reviewer who did not build it. Modules: Platform, Weblogs, Entries, Reader, Planet. DemoData has no page.</p><pre>VALID AT: {sha}\n' + '\n'.join(P) + f'</pre>{b}</html>')
print(n, c)
