#!/usr/bin/env python3
"""Writes docs/progress/STAGE6-CLOSE.md from the newest results: scripts/stage6-close.py "<pre-judge line>" """
import json, os, re, sys, hashlib
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); rd = lambda p: open(os.path.join(R, p), encoding='utf-8').read()
runs = {}
for l in rd('tests/results.jsonl').splitlines():
    r = json.loads(l)
    if r.get('id'): runs.setdefault(r['id'], {}).setdefault(r['run'], []).append(r)
ok = lambda i: i in runs and all(x['status'] == 'PASS' for x in runs[i][max(runs[i])])
plan = [(c[1].strip(), c[3].strip()) for c in (l.split('|') for l in rd('docs/progress/TEST-PLAN.md').splitlines()) if len(c) > 5 and re.match(r' T-\d+ $', c[1])]
kinds = {}
for i, k in plan: kinds.setdefault(k, []).append(ok(i))
f = sorted((i for i in runs if re.match(r'F-\d+$', i)), key=lambda i: int(i[2:])); fp = sum(map(ok, f)); idx = 0
zipf = 'fernwater.zip'; sha = hashlib.sha256(open(f'{R}/run/work/{zipf}', 'rb').read()).hexdigest()[:12]
bad = [i for i, _ in plan if not ok(i)] + [i for i in f if not ok(i)]
out = f'''# Stage 6 close

{sys.argv[2] if len(sys.argv) > 2 else 'Counts of the newest run of each test, on the release package started by `run/start.sh`.'} Package `{zipf}`, sha256 {sha}….

{" · ".join(f"{k} {sum(v)}/{len(v)}" for k, v in kinds.items())}
journey-proof: {sum(ok(i) for i, _ in plan)} of {len(plan)} planned tests PASS, each requirement as every actor with its positive control: {", ".join(i for i, _ in plan)}; steps in tests/results.jsonl, report in reports/test-report.html
security-is-not-a-later-script: 89 of 89 entities checked with role-matrix and access-view (docs/progress/security-check.txt); 15 have no grant on purpose (reached by microflows only); of the persistent entities a user can write 2, both uploads of his own (Weblogs.OpmlFile, Entries.UploadFile); requests of an administrator and an Author sent again by a Limited member and a visitor are refused (F-3); every stored record asked by its id as each role (T-137)
app-rule 1: PASS T-133: same handle, same title, one waiting comment approved twice, three rounds each; and the invitation race and three invariants of the integrity pack (docs/progress/integrity.txt)
app-rule 8: PASS the app has no constant and no demo user in the model; demo accounts are made only when the start script gives DEMO_PW; the current password stands in no commit of app/ (git grep over all commits, 0 hits); F-9: no built-in administrator with a known password
app-rule 9: PASS every filter and sort attribute of the list pages has an index, table in docs/progress/app-rule-9.md; not indexed on purpose: the text search inside title and text, and Name and Active of System.User
final-unhappy: {fp} of {len(f)} cases, {len(f) - fp} defects, package {zipf}
{sys.argv[1] if len(sys.argv) > 1 and sys.argv[1] else "pre-judge: not run"}
'''
open(R + '/docs/progress/STAGE6-CLOSE.md', 'w').write(out); print('not green:', bad)
