#!/usr/bin/env python3
"""Writes the wiring marks of each module from the last run of tests/sweep.js: scripts/sweep-marks.py <sweep-out.json>"""
import json, os, subprocess, sys
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); out = json.load(open(sys.argv[1])); sha = subprocess.check_output(['git', '-C', root, 'rev-parse', '--short', 'HEAD'], text=True).strip(); mods = {}
for page, r in out.items(): mods.setdefault(r['module'], {})[page] = r
for m, pages in mods.items():
    n = lambda k: sum(len(r[k]) for r in pages.values()); total = n('pass') + n('fail') + n('journey') + n('unreached'); done = total - n('unreached')
    L = [f'wiring · {m} · {done} of {total} buttons pressed · {n("fail")} without effect', f'VALID AT {sha}', '', f'{n("pass")} pressed by the sweep, {n("journey")} by a journey in the state that shows them. Pages: {len(pages)}.', '']
    for p, r in pages.items():
        L.append(f'- {p}: ' + '; '.join(f'{t}: {", ".join(r[k])}' for k, t in (('pass', 'PASS'), ('journey', 'PASS by a journey'), ('fail', 'FAIL')) if r[k]))
        L += [f'NOT DONE: {p}/{b}, not shown in any state the sweep or a journey reached' for b in r['unreached']]
    d = f'{root}/.claude/loop/sweep/{m}'; os.makedirs(d, exist_ok=True); open(f'{d}/sweep.md', 'w').write('\n'.join(L) + '\n'); print(L[0])
d = f'{root}/.claude/loop/sweep/DemoData'; os.makedirs(d, exist_ok=True); open(f'{d}/sweep.md', 'w').write(f'wiring · DemoData · 0 of 0 buttons pressed · the module has no page\nVALID AT {sha}\n')
