#!/usr/bin/env python3
"""Renders reports/test-report.html from the newest run of every test in tests/results.jsonl, the integrity pack, the sweep and the demo-data count."""
import glob, html, json, os, re, subprocess
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); e = lambda s: html.escape(str(s)); rd = lambda p: open(os.path.join(R, p), encoding='utf-8').read() if os.path.exists(os.path.join(R, p)) else ''
plan, head = {}, None
for l in rd('docs/progress/TEST-PLAN.md').splitlines():
    if not l.startswith('|'): head = None; continue
    c = [x.strip(' `') for x in re.split(r'(?<!\\)\|', l.strip().strip('|'))]
    if head is None: head = [x.lower() for x in c]; continue
    if re.match(r':?-+', c[0]): continue
    if re.match(r'T-\d+$', c[0]): plan[c[0]] = dict(zip(head, c))
runs = {}
for l in rd('tests/results.jsonl').splitlines():
    try: r = json.loads(l)
    except ValueError: continue
    if r.get('id'): runs.setdefault(r['id'], {}).setdefault(r['run'], []).append(r)
rows, ok, steps, good = [], 0, 0, 0
def newest(i): return runs[i][max(runs[i])] if i in runs else []
def add(i, kind, mod, req):
    global ok, steps, good
    n = newest(i); p = sum(x['status'] == 'PASS' for x in n); verdict = 'PASS' if n and p == len(n) else 'FAIL' if n else 'NOT RUN'; ok += verdict == 'PASS'; steps += len(n); good += p
    rows.append(f'<tr class="{verdict.split()[0].lower()}"><td>{e(i)}<td>{e(mod)}<td>{e(kind)}<td>{e(req)}<td>{p} of {len(n)}<td>{verdict}<td>{e(n[-1]["t"][:16].replace("T", " ") if n else "")}')
for i, c in plan.items(): add(i, c.get('kind', ''), c.get('module', ''), c.get('requirement', '').split(':')[0])
total = len(plan); fok = ok; un = {}
for l in rd('docs/progress/UNHAPPY.md').splitlines():
    m = re.match(r'\| (F-\d+) \| ([^|]+) \|', l)
    if m:
        ids = [i for i in runs if i == m[1] or i.startswith(m[1] + '-')] or [m[1]]
        for i in sorted(ids): un[i] = m[2].strip()
ok = 0
for i, t in un.items(): add(i, 'unhappy', 'whole app', t)
sweep = [open(f).read().splitlines()[0] for f in sorted(glob.glob(R + '/.claude/loop/sweep/*/sweep.md'))]
sha = subprocess.check_output(['git', '-C', R, 'rev-parse', '--short', 'HEAD'], text=True).strip()
body = f'''<!doctype html><html lang="en"><meta charset="utf-8"><title>Fernwater Blogs: test report</title><meta name="viewport" content="width=device-width,initial-scale=1">
<style>body{{font:15px/1.5 system-ui,sans-serif;color:#1f2a33;background:#f7f7f4;margin:0;padding:32px;max-width:1200px}}table{{border-collapse:collapse;width:100%;background:#fff}}td,th{{text-align:left;padding:6px 10px;border-bottom:1px solid #dfe3e2;vertical-align:top}}.fail td,.not td{{background:#f9e4e1}}h1{{font-size:26px}}h2{{font-size:18px;margin-top:28px}}</style>
<h1>Fernwater Blogs: test report</h1><p>Commit {sha}. The newest run of each test counts. Planned tests: <b>{fok} of {total} PASS</b>. Unhappy cases: <b>{ok} of {len(un)} PASS</b>. Steps: {good} of {steps} PASS.</p>
<h2>Data integrity</h2><p>{e(rd("docs/progress/integrity.txt").splitlines()[0] if rd("docs/progress/integrity.txt") else "NOT RUN")}</p>
<h2>Lists filled on a fresh start</h2><p>{e(" · ".join(rd("docs/progress/demo-coverage.txt").splitlines()[:2]) or "NOT RUN")}</p>
<h2>Every button pressed</h2><p>{"<br>".join(map(e, sweep)) or "NOT RUN"}</p>
<h2>Tests</h2><table><tr><th>Id<th>Module<th>Kind<th>Proves<th>Steps<th>Result<th>Run (UTC){"".join(rows)}</table>'''
os.makedirs(R + '/reports', exist_ok=True); open(R + '/reports/test-report.html', 'w').write(body); print(f'{fok} of {total} planned, {ok} of {len(un)} unhappy, {good} of {steps} steps')
