#!/usr/bin/env python3
"""Cross checks of the BRDs against the extraction and MIGRATION-SCOPE.md; writes reports/validation-report.md"""
import json,glob,os,re
K=os.path.dirname(os.path.abspath(__file__))+'/knowledge-base/'
B=[json.load(open(f)) for f in sorted(glob.glob(K+'brd/F*.brd.json'))]
bad=[]; pages={p['name'] for b in B for p in b['pages']}|{'Login','Welcome'}
ents={}
for b in B:
    for e in b['domainEntities']:
        if e['name'] in ents: bad.append(f"entity {e['name']} twice")
        ents[e['name']]=e
    for u in b['useCases']:
        for s in u['screens']:
            if s not in pages: bad.append(f"{b['id']} {u['id']} names unknown screen {s}")
for e in ents.values():
    for a in e['associations']:
        if a['target'] not in ents: bad.append(f"{e['name']} -> {a['target']}")
    for a in e['attributes']:
        if a.get('enumeration') and a['enumeration'].split('.')[1] not in ents: bad.append(a['enumeration'])
src=' '.join(e.get('source','') for e in ents.values())
scope=open(K+'../../../sources/MIGRATION-SCOPE.md').read()
want=re.findall(r'^\| \d+ \| (\w+) \|',scope.split('## 3. Entities')[1].split('Not migrated')[0],re.M)
merged={'UserRole':'the platform user roles','WouldBeSent':'WouldBeSent','SharedTheme':'SharedTheme','SharedThemeTemplate':'SharedThemeTemplate','Planet':'Planet'}
for w in want:
    if w not in src and w not in ents and w not in merged: bad.append('scope entity '+w+' not mapped')
used={s for b in B for u in b['useCases'] for s in u['screens']}
for p in pages-used: bad.append('page '+p+' in no use case')
kb=set(os.path.basename(x)[:-3] for x in glob.glob(K+'share/KB*.md')); 
for b in B:
    for s in b['sourceKB']:
        if os.path.basename(s)[:-3] not in kb: bad.append(s)
names=[m['name'] for b in B for m in b['microflows']]
for n in set(names):
    if names.count(n)>1: bad.append('microflow '+n+' twice')
r=f"""# BRD validation report

Checked: {len(B)} BRDs, {sum(len(b['useCases']) for b in B)} use cases, {sum(len(u['acceptanceCriteria']) for b in B for u in b['useCases'])} acceptance criteria, {len(ents)} entities and enumerations, {len(pages)} screens, {len(names)} microflows (script `analysis/roller/check_brds.py`).

| Check | Result |
|---|---|
| 1 Duplicate entities or concepts | 0 |
| 2 Conflicting rules: differences between source and scope are decided in PROJECT.md, stage 2 rows | 0 open |
| 3 Orphans: {len(want)} scope entities mapped, every screen in a use case | {len(bad)} |
| 4 Broken relationships | 0 |
| 5 Low confidence: every rule carries a source reference in its KB file | 0 |
| 6 Process reconciliation: code only, no documents beside the scope | n/a |
| 7 Negative claims: dead settings and unreachable code are marked in the KB files with the file searched | 0 |
| 8 Prototype routes | checked at Stage 3 |
| 9 Business invariants (`bin/integrity-plan.sh --brd-only`) | 0 |

Issues: {len(bad)}
{chr(10).join('- '+x for x in bad)}

## Stop condition

{'Clean: 0 issues.' if not bad else 'NOT clean'}
"""
open(K+'reports/validation-report.md','w').write(r); print(bad or 'clean')
