import re,html,os
def md(t):
    out=[];tab=[];code=None
    def flush():
        if tab:
            rows=[[c.strip() for c in l.strip().strip('|').split('|')] for l in tab]; h=rows[0]; b=rows[2:]
            out.append('<table class="grid"><tr>'+''.join(f'<th>{c}</th>' for c in h)+'</tr>'+''.join('<tr>'+''.join(f'<td>{c}</td>' for c in r)+'</tr>' for r in b)+'</table>'); tab.clear()
    for l in t.splitlines():
        if code is not None:
            if l.startswith('```'): out.append('<pre class="mermaid">'+html.escape('\n'.join(code))+'</pre>'); code=None
            else: code.append(l)
            continue
        if l.startswith('```'): flush(); code=[]; continue
        if l.startswith('|'): tab.append(l); continue
        flush()
        m=re.match(r'(#+) (.*)',l)
        if m: out.append(f'<h{len(m[1])}>{m[2]}</h{len(m[1])}>')
        elif l.strip(): out.append(f'<p>{l}</p>')
    flush(); return re.sub(r'`([^`]+)`',r'<code>\1</code>','\n'.join(out))
def page(title,body,note): return f'<!doctype html><html lang="en"><head><meta charset="utf-8"><title>{title}</title><link rel="stylesheet" href="../design/ds.css"><script type="module">import m from "https://cdn.jsdelivr.net/npm/mermaid@11/dist/mermaid.esm.min.mjs";m.initialize({{startOnLoad:true}});</script></head><body><div class="main"><p class="sub">{note}</p>{body}</div></body></html>'
D={'Core':('Common','who belongs where, what is a working day, what happened when','District, UserProfile, Establishment, ContactLink, Conflict, Holiday, Settings, AuditLine, Counter, Mutex','SUB_Lock, SUB_Audit, SUB_NextNumber, SUB_AddWorkingDays, SUB_IsWorkingDay, SUB_MayAct, ACT_Establishment_Save, ACT_Conflict_Declare, ACT_Conflict_End, ACT_ContactLink_Save, ACT_Holiday_Add, ACT_Settings_Save','none'),
'Inspections':('Domain+Logic','the inspection from planning to closing, with its samples, actions and extensions','ChecklistVersion, Question, Inspection, Answer, Sample, LabLogLine, LabEvent, CorrectiveAction, ExtensionRequest, Penalty','ACT_Plan_Save, ACT_Inspection_Start, ACT_Answer_Set, ACT_Inspection_Submit, ACT_Inspection_Approve, SUB_CloseIfDone, ACT_Sample_HandIn, SUB_Sync, ACT_Action_Verify, ACT_Extension_Send, ACT_Reason_Confirm','Core'),
'Enforcement':('Domain+Logic, UI','penalties, daily processing, oversight, the start page and the demo data','PenaltyForm, DashboardView, DailyRun, ExportFile','ACT_Penalty_Create, SUB_Penalty_Calculate, ACT_Penalty_Approve, ACT_Penalty_Settle, SUB_Daily, DS_Dashboard, ACT_Export, ASU_Start','Core, Inspections')}
from gen_design import S
fit=md(open('architecture/fit-gap.md').read()); bp=md(open('architecture/blueprint.md').read())
reg=[l for l in open('PROJECT.md') if re.match(r'\| [0-9P] \|',l)]
regt=md('## Decisions\n\n| Stage | Decision | Status | Notes |\n|---|---|---|---|\n'+''.join(reg))
summ='<table class="grid"><tr><th>Module</th><th>Responsibility</th></tr>'+''.join(f'<tr><td><a href="modules/{m}/definition.md">{m}</a></td><td>{v[1]}</td></tr>' for m,v in D.items())+'</table>'
for m,v in D.items():
    os.makedirs(f'architecture/modules/{m}',exist_ok=True)
    pg=', '.join(k for k,x in S.items() if x['module']==m)
    open(f'architecture/modules/{m}/definition.md','w').write(f'# Module: {m}\n\n**Layer:** {v[0]}\n**Responsibility:** {v[1]}.\n\n## Entities\n\n{v[2]}\n\n## Key microflows\n\n{v[3]}\n\n## Pages / snippets\n\n{pg}\n\n## Security\n\nSix module roles: Inspector, Lead, Legal, Contact, Auditor, Admin. Rules per entity: `architecture/blueprint.md`, "Roles and access".\n\n## Dependencies\n\n{v[4]}\n')
open('architecture/blueprint.html','w').write(page('SafePlate blueprint',summ+bp+fit+regt,'Generated from blueprint.md — do not edit; regenerate after changing the markdown. 2026-12-24'))
open('architecture/module-design.html','w').write(page('SafePlate module design',''.join(f'<div class="card">{md(open(f"architecture/modules/{m}/definition.md").read())}</div>' for m in D),'Generated from modules/*/definition.md'))
open('architecture/workflow-count.md','w').write('4 of 4 state processes screened; none becomes a Mendix workflow.\n\nInspection, sample, corrective action, penalty: each is a state attribute moved by microflows. Reason: the specification fixes the states, the events and their audit names; a workflow would hold the same state twice, and nobody waits in a task list that the start page does not already show.\n')
