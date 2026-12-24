import json,os,sys; sys.path.insert(0,'tools'); from spec_data import *
D='analysis/knowledge-base/brd'; idx=[]
for b in BRDS:
    pages=sorted({p for u in b['uc'] for p in u[3]})
    j=dict(id=b['id'],title=b['title'],modules=[b['module']],actors=sorted({a for u in b['uc'] for a in u[2]}),provenance='documents',sourceKB=['KB.md'],
     useCases=[dict(id=u[0],title=u[1],actors=u[2],screens=u[3],mainFlow=[f'{i+1}. {x}' for i,x in enumerate(FLOW[u[0]])],sourceRef='sources/SPEC.md §7',status='doc-confirmed',acceptanceCriteria=[c[0] for c in u[4]]) for u in b['uc']],
     domainEntities=[dict(name=k,module=b['module'],persistent='non-persistent' not in v,members=v,sourceRef='sources/SPEC.md §3') for k,v in b['ent'].items()],
     pages=[dict(name=p,module=b['module']) for p in pages],integrations=b.get('integ',[]),openQuestions=[dict(id=a,question=q,status='ASSUMED',answer=p,rejected='the opposite reading',risk='one rule check in one microflow; reversible',consentBy='auto-mode',consentAt='2026-12-24T17:44:00Z') for a,q,p in QS[b['id']]],businessRules=[dict(id=f'BR-{n:02d}',sourceRef=f'sources/SPEC.md BR-{n:02d}') for n in BRN[b['id']]])
    f=f"{b['id']}-{b['slug']}.brd.json"; json.dump(j,open(f'{D}/{f}','w'),indent=1,ensure_ascii=False); idx.append(dict(id=b['id'],file=f,title=b['title'],modules=j['modules']))
json.dump(idx,open(D+'/index.json','w'),indent=1)
n=sum(len(u[4]) for b in BRDS for u in b['uc']); print(len(BRDS),'BRDs',n,'criteria')
