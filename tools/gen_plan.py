import json,glob,os,sys; sys.path.insert(0,'tools'); from spec_data import *; from gen_design import S
# row: num, kind, step, produces, deps, skills, claims(list of UC / extra pointers)
R=[]
def r(n,k,step,prod,dep,skills='none',uc=()): R.append((n,k,step,prod,dep,skills,uc))
P=[]
def phase(t): R.append(t)
phase('Phase 1 — Scaffold and domain')
r('01','BRIEF','architecture/modules/Core/module-brief.md','the brief of Core covers rows 02 to 10','-')
r('02','BUILD','scripts/02-roles-core-domain.scm','modules, 6 module roles each, 6 user roles, Core entities with access rules','01','security-is-not-a-later-script.md',['ENT:F001'])
r('03','BUILD','scripts/03-inspections-domain.scm','Inspections and Enforcement entities, indexes, access rules','02','security-is-not-a-later-script.md',['ENT:F002','ENT:F003','ENT:F004','ENT:F005','ENT:F006'])
r('04','BUILD','scripts/04-theme.scm and theme/web/safeplate','theme from design/ds.css, layout AppShell.App_Layout (UI scaffold)','03','learned-stylegallery.md')
r('05','PROVE','docs/skeleton-proof.md','walking skeleton 7 of 7','04','walking-skeleton.md')
phase('Phase 2 — Core')
r('06','BUILD','scripts/06-core-foundation.scm','lock, audit, numbering, working days, access helpers, demo users','05','microflow-preflight.md')
r('07','BUILD','scripts/07-establishments.scm','establishment list, view, form; contact links','06','ui-preflight-pages.md',['F001:UC-00','F001:UC-02','F001:UC-03'])
r('08','BUILD','scripts/08-conflicts.scm','declare and end a conflict','07','ui-preflight-pages.md',['F001:UC-06','F001:UC-07'])
r('09','BUILD','scripts/09-administration.scm','holidays, settings','06','ui-preflight-pages.md',['F001:UC-22'])
r('10','BUILD','scripts/10-audit.scm','audit trail page','06','ui-preflight-pages.md',['F001:UC-24'])
r('11','HARNESS','`bin/mendix-gate.sh build Core`, then LOOK + CONFIRM (module-review.md)','no FAULT; N of N pages reviewed','07, 08, 09, 10','module-review.md')
phase('Phase 3 — Inspections')
r('12','BRIEF','architecture/modules/Inspections/module-brief.md','the brief covers rows 13 to 21','11')
r('13','BUILD','scripts/13-checklists.scm','checklist versions, questions, activation','12','ui-preflight-pages.md',['F002:UC-21'])
r('14','BUILD','scripts/14-planning.scm','plan, assign, reschedule, cancel; inspection list','12','microflow-preflight.md',['F002:UC-04','F002:UC-05'])
r('15','BUILD','scripts/15-inspecting.scm','start, answer, submit, score; the inspection page','14','ui-preflight-pages.md',['F002:UC-08','F002:UC-11'])
r('16','BUILD','scripts/16-approval.scm','approve, return, actions, follow-up, closing','15','microflow-preflight.md',['F002:UC-12'])
r('17','BUILD','scripts/17-laboratory.scm','Java laboratory call, hand in, sample pages','15','rest-integration-first-time-right.md',['F003:UC-09','INT:F003'])
r('18','BUILD','scripts/18-synchronise.scm','synchronisation, results, laboratory log','17','rest-integration-first-time-right.md',['F003:UC-10'])
r('19','BUILD','scripts/19-actions.scm','action list and page, report, verify, reject','16','ui-preflight-pages.md',['F004:UC-14','F004:UC-15'])
r('20','BUILD','scripts/20-extensions.scm','ask, grant, refuse','19','ui-preflight-pages.md',['F004:UC-16','F004:UC-17'])
r('21','BUILD','scripts/21-my-establishments.scm','the contact page','19','ui-preflight-pages.md',['F004:UC-13'])
r('22','HARNESS','`bin/mendix-gate.sh build Inspections`, then LOOK + CONFIRM (module-review.md)','no FAULT; N of N pages reviewed','13, 18, 20, 21','module-review.md')
phase('Phase 4 — Enforcement')
r('23','BRIEF','architecture/modules/Enforcement/module-brief.md','the brief covers rows 24 to 30','22')
r('24','BUILD','scripts/24-penalties.scm','create, calculate, change, propose, cancel, withdraw','23','microflow-preflight.md',['F005:UC-18'])
r('25','BUILD','scripts/25-penalty-approval.scm','first and second approval, return, settle','24','microflow-preflight.md',['F005:UC-19','F005:UC-20'])
r('26','BUILD','scripts/26-daily.scm','daily processing, scheduled events','25','ui-preflight-pages.md',['F006:UC-23'])
r('27','BUILD','scripts/27-dashboard.scm','dashboard','25','ui-preflight-pages.md',['F006:UC-01'])
r('28','BUILD','scripts/28-export.scm','CSV export','14','microflow-preflight.md',['F006:UC-25'])
r('29','BUILD','scripts/29-home-navigation.scm','start page, menus, home per role','25','ui-preflight-pages.md',['F006:UC-26'])
r('30','BUILD','scripts/30-demo-data.scm, run/start.sh, run/stop.sh, RUN.md','demo data and run contract','29','fixture-seeding.md',['F006:UC-27'])
r('31','HARNESS','`bin/mendix-gate.sh build Enforcement`, then LOOK + CONFIRM (module-review.md)','no FAULT; N of N pages reviewed','26, 27, 28, 30','module-review.md')
phase('Phase 5 — Prove the whole')
r('32','HARNESS','process-coherence-pass.md over Core, Inspections, Enforcement','the chains J1 to J3 hold','31','process-coherence-pass.md')
r('33','HARNESS','`node bin/journeys-run.js --module all`','every planned proof ran, 0 FAIL','32','journey-proof.md')
r('34','HARNESS','build-judge.md § "The pre-judge gate"','its line in STAGE6-CLOSE.md, N of N each','33','build-judge.md')
r('35','HARNESS','the build judge (`skills/build-judge.md`), a fresh agent','verdict DEMO-READY','34','build-judge.md')
r('36','RUN','`gate-check.sh . 5`','0 PENDING','35')
B={}
for f in glob.glob('analysis/knowledge-base/brd/F*.json'):
    d=json.load(open(f)); B[d['id']]=d
def leaves(x,p=''):
    if isinstance(x,dict): return [l for k,v in x.items() for l in leaves(v,p+'/'+k)]
    if isinstance(x,list): return [l for i,v in enumerate(x) for l in leaves(v,p+'/'+str(i))]
    return [p]
TESTOF={}
for b in BRDS:
    for u in b['uc']:
        for i,c in enumerate(u[4]): TESTOF[(b['id'],u[0],i)]=c[1]
def claims(c):
    out=[]
    if c[:4]=='ENT:':
        d=B[c[4:]]; return [f'{c[4:]}/domainEntities/{i}/* ({len(leaves(e))})' for i,e in enumerate(d['domainEntities'])]
    if c[:4]=='INT:': return [f'{c[4:]}/integrations/{i}/* ({len(leaves(e))})' for i,e in enumerate(B[c[4:]]['integrations'])]
    b,u=c.split(':'); i=[x['id'] for x in B[b]['useCases']].index(u); x=B[b]['useCases'][i]
    for k in('title',): out.append(f'{b}/useCases/{i}/{k}')
    out.append(f'{b}/useCases/{i}/mainFlow/* ({len(x["mainFlow"])})')
    if x['screens']: out.append(f'{b}/useCases/{i}/screens/* ({len(x["screens"])})')
    out.append(f'{b}/useCases/{i}/actors/* ({len(x["actors"])})')
    out+= [f'{b}/useCases/{i}/acceptanceCriteria/{j}' for j in range(len(x['acceptanceCriteria']))]
    return out
st={}
if os.path.exists('architecture/build-plan.md'):
    for l in open('architecture/build-plan.md'):
        c=[x.strip() for x in l.split('|')]
        if len(c)>8 and c[1].isdigit(): st[c[1]]=c[7]
o='''# SafePlate build plan

Scope: everything in `sources/SPEC.md`, real; nothing stubbed. Out: what SPEC §1 leaves out. 23 BUILD rows for 28 use cases (0.8 per use case). Scripts split per row.
Module order: Core → Inspections → Enforcement. Test shape: Core UI + Data + Unit (working days); Inspections UI + Data + Unit (score, due date) + Trace (laboratory calls); Enforcement UI + Data + Unit (penalty amount).

## Pending decisions

None open. Answered: row size is one or two use cases; cross-module associations live in the module that holds the many side; no stub; six user roles map one to one to module roles; done = the acceptance criteria of the row pass in the running app; one environment, `run/start.sh` on Linux, built-in database. UI module: the kit's AppShell plus one theme partial, `design/design-system.html` is the gallery (no StyleGallery module: one app, three modules, one look).

## Steps

'''
for x in R:
    if isinstance(x,str): o+=f'\n### {x}\n'; continue
    n,k,step,prod,dep,sk,uc=x
    if step.startswith('scripts') or k!='BUILD': pass
    o+=f'\n| # | Kind | Step | Produces / Proves | Depends on | Skills | State |\n|---|---|---|---|---|---|---|\n| {n} | {k} | {step} | {prod}{(" ("+", ".join(c for c in uc if ":UC" in c)+")") if any(":UC" in c for c in uc) else ""} | {dep} | {sk} | {st.get(n,"not built")} |\n'
    if uc:
        o+='\nclaims:\n'+''.join('  '+p+'\n' for c in uc for p in claims(c))
o+='''
## Role-to-access table

Entities: the matrix in `architecture/blueprint.md` "Roles and access" is applied as read rules with XPath; no role creates, changes or deletes a persistent object from the client, except Inspector: write `Answer.Remark` on own In progress inspections. Forms are non-persistent and writable by the roles of their page.

| Element | Type | Module role(s) | Access level |
|---|---|---|---|
'''
rolesof={}
for b in BRDS:
    for u in b['uc']:
        for p in u[3]: rolesof.setdefault(p,set()).update(u[2])
extra={'Establishment_Overview':{I,L,G,A,Z},'Establishment_View':set(ALL),'Conflict_Overview':{I,L,G,A,Z},'Inspection_Overview':{I,L,G,A},'Inspection_View':{I,L,G,C,A},'Checklist_Overview':{A,Z},'Checklist_View':{A,Z},'Sample_View':{I,L,G,A},'LabLog_Overview':{I,L,A,Z},'Action_Overview':{I,L,G,C,A},'Action_View':{I,L,G,C,A},'Penalty_Overview':{L,G,C,A},'Penalty_View':{L,G,C,A},'Admin_Settings':{A,Z},'Holiday_Overview':{A,Z},'Home':{I,L,G,Z},'Dashboard':{L,A}}
for k,v in S.items():
    ro=extra.get(k,rolesof.get(k,set())); o+=f'| `{v["module"]}.{k}` | page | {", ".join(v["module"]+"."+x for x in ALL if x in ro)} | view |\n'
o+='''| `*.ACT_*`, `*.DS_*` of a page | microflow | the roles that act on that page (state tables, SPEC §5) | execute |
| `*.SUB_*` | microflow | none | called by microflows only |

## Demo users

17 accounts of `sources/README.md`, made by the after-startup flow with the password in `DEMO_PW`; no password in the model.

## Navigation

Menu per role as drawn in `design/wireframes/`; home per role in `design/interaction-model.md`.

## CONFIRMED and ASSUMED decisions

| Decision | Row |
|---|---|
| Whole specification in one app, three modules | 02, 03 |
| Read-only entities, forms on non-persistent objects | 02 to 30 |
| One lock row for all state changes | 06 |
| Java for the laboratory call and the CSV file | 17, 28 |
| Demo users from the environment | 06, 30 |
'''
open('architecture/build-plan.md','w').write(o)
MODS={'Core':['F001'],'Inspections':['F002','F003','F004'],'Enforcement':['F005','F006']}
for m,bs in MODS.items():
    for b in bs:
        d=f'architecture/modules/{m}/coverage-ledger'; os.makedirs(d,exist_ok=True); fn=f'{d}/{b}.md'
        x=B[b]; rows=[('/id','provenance','identifier of the BRD'),('/title','provenance','name of the BRD'),('/provenance','provenance','where the BRD came from'),(f'/sourceKB/* ({len(x["sourceKB"])})','provenance','knowledge base file'),(f'/modules/* ({len(x["modules"])})','provenance','the module rows build it'),(f'/actors/* ({len(x["actors"])})','interpretation','roll-up of the actors of the use cases, claimed there'),(f'/pages/* ({len(leaves(x["pages"]))})','interpretation','roll-up of the screens of the use cases, claimed there'),(f'/businessRules/* ({len(leaves(x["businessRules"]))})','interpretation','index of rule numbers; each rule is an acceptance criterion of a use case'),(f'/openQuestions/* ({len(leaves(x["openQuestions"]))})','interpretation','answered with a recorded position, built with the rule it names')]
        if x.get('businessInvariants'): rows.append((f'/businessInvariants/* ({len(leaves(x["businessInvariants"]))})','interpretation','repeats rules that are claimed as acceptance criteria; proven by tests/integrity-run.js, nothing to build'))
        for i,u in enumerate(x['useCases']):
            for k in('id','sourceRef','status'): rows.append((f'/useCases/{i}/{k}','provenance','reference of the use case'))
        t='# Coverage ledger '+b+'\n\n<!-- plan-render:ledger BEGIN -->\n<!-- plan-render:ledger END -->\n\n## Not a row\n\n| pointer | category | reason |\n|---|---|---|\n'+''.join(f'| {a} | {c} | {q} |\n' for a,c,q in rows)
        open(fn,'w').write(t)
    open(f'architecture/modules/{m}/coverage-ledger.md','w').write(f'# Coverage ledger {m}\n\n'+''.join(f'- [{b}](coverage-ledger/{b}.md)\n' for b in bs))
# TEST-PLAN
T={ 'T-01':('Core','journey','Every role signs in, sees its menu and its rows; a refused address'),'T-02':('Core','journey','Add, change, stale save, blank and spaces'),'T-03':('Core','journey','Link, duplicate, remove, contact sees it'),'T-04':('Core','journey','Declare, refused twice, hidden rows, end'),'T-05':('Core','journey','Holidays, settings limits, stale settings'),'T-06':('Core','journey','Filters, order, administrator view'),
'T-10':('Inspections','journey','Planning refusals and success'),'T-11':('Inspections','journey','Reschedule, reassign, cancel with samples'),'T-12':('Inspections','journey','Start, partial answers, refusals, submit, score'),'T-13':('Inspections','journey','Approve, actions, due date, follow-up, return'),'T-14':('Inspections, Enforcement','journey','Closing after the last verification and settlement'),'T-15':('Inspections','journey','Draft, edit, two administrators, activate'),'T-16':('Inspections','journey','Hand in: accepted, rejected, unavailable, slow, unreachable'),'T-17':('Inspections','journey','Retry to Failed, synchronise, duplicates, late result'),'T-18':('Inspections','journey','Report, reject, verify'),'T-19':('Inspections','journey','Ask, grant, refuse, limits'),'T-20':('Inspections','journey','What a contact sees and does not see'),
'T-30':('Enforcement','journey','Create, calculate, change, propose'),'T-31':('Enforcement','journey','Approvals, return, withdraw'),'T-32':('Enforcement','journey','Settle, limits of the date'),'T-33':('Enforcement','journey','Daily run on the demo day, again, and ahead'),'T-34':('Enforcement','journey','Figures against the demo data'),'T-35':('Enforcement','journey','CSV columns, range, quoting'),'T-36':('Enforcement','journey','Start page per role'),'T-37':('Enforcement','restart','Start, change, stop, keep data'),'T-38':('Inspections, Enforcement','journey','Two presses at once'),'T-39':('Enforcement','journey','Demo data exactly as listed')}
crit={}
for b in BRDS:
    for u in b['uc']:
        i=[x['id'] for x in B[b['id']]['useCases']].index(u[0])
        for j,c in enumerate(u[4]): crit.setdefault(c[1],[]).append((b['id'],u[0],i,j))
t='''# Test plan

One journey per group of requirements, run on the running app as every actor named. Each journey first proves its positive case (the right user can), then the refusals. Unhappy cases beyond the rules are one final pass at Stage 6.

| Id | Module | Kind | Run | Requirement | Claims |
|---|---|---|---|---|---|
'''
for k,(m,kind,txt) in T.items():
    cs=crit.get(k,[]); t+=f'| {k} | {m} | {kind} | {"bash tests/restart.sh" if kind=="restart" else ("bash tests/fresh.sh "+k if k in ("T-01","T-33","T-34","T-36","T-39") else "")} | {txt}: {", ".join(dict.fromkeys(c[0]+"-"+c[1] for c in cs))} | {"; ".join(f"{c[0]}/useCases/{c[2]}/acceptanceCriteria/{c[3]}" for c in cs)} |\n'
t+='''
The five journeys with a `Run` command need the demo data exactly as loaded: `tests/fresh.sh` restores it first.

Unit rung (testflows, `bin/warm-app.sh test <Module>`): U-01 working days, U-02 score and rating, U-03 next due date, U-04 penalty amount with the examples of BR-17, BR-18, BR-22, BR-36.
App rules: 4 (offline) N/A, the specification asks for none; 5 (calendar) N/A, no calendar page, dates across a year in U-01 and U-03.
'''
open('docs/progress/TEST-PLAN.md','w').write(t)
miss=set(crit)-set(T); print('rows',len([x for x in R if not isinstance(x,str)]),'missing tests',miss)
