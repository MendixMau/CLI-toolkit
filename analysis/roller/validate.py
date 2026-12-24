#!/usr/bin/env python3
"""Scores the extraction against the counts that MIGRATION-SCOPE.md states (independent ground truth)."""
import json, os, re
R = os.path.dirname(os.path.abspath(__file__)); KB = R + '/knowledge-base/'
scope = open(R + '/../../sources/MIGRATION-SCOPE.md').read()
j = lambda n: json.load(open(KB + n))
ents = {e['name'] for e in j('entities.json')}
want_e = [m for m in re.findall(r'^\| \d+ \| (\w+) \|', scope.split('## 3. Entities')[1].split('Not migrated')[0], re.M)]
new = {'SharedTheme', 'SharedThemeTemplate', 'WouldBeSent'}
screens = {s['name'] for s in j('screens.json')}
want_s = set(re.findall(r'(\w+)\.jsp', scope.split('### 4.1')[1].split('### 4.2')[0]))
acts = {a['name'].split('!')[0] for a in j('actions.json')}
want_a = {x.strip() for row in re.findall(r'^\| \d+ \|[^|]*\|([^|]*)\|', scope.split('### 4.1')[1].split('### 4.2')[0], re.M) for x in re.findall(r'\b([a-z]+[A-Z]\w*|login|register|profile|menu|entries|comments|categories|bookmarks|templates|members|invite|pings|maintenance)\b', row)}
sets = {p['name'] for p in j('staticEntities.json')}
want_p = set(re.findall(r'`([\w.]+)`', scope.split('## 6. Server settings')[1].split('A changed setting')[0])) - {'globalConfig', 'runtimeConfigDefs.xml', 'README.md'}
dims = {}
for n, want, have in (('entities', set(want_e) - new, ents), ('screens', want_s, screens), ('actions', want_a, acts), ('settings', want_p, sets)):
    miss = sorted(want - have); dims[n] = {'expected': len(want), 'found': len(want) - len(miss), 'missing': miss, 'score': round(100 * (len(want) - len(miss)) / len(want), 1)}
score = min(d['score'] for d in dims.values())
o = {'overallScore': score, 'threshold': 95, 'passed': score >= 95, 'dimensions': dims, 'method': 'names in MIGRATION-SCOPE.md against extracted names'}
json.dump(o, open(R + '/extraction-quality.json', 'w'), indent=1); print(json.dumps(o, indent=1))
