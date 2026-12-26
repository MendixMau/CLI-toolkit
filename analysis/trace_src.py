#!/usr/bin/env python3
"""Writes docs/trace.md (requirement -> screens, microflows, tests, commit, status) and reports/test-report.html
from the BRDs, the TEST-PLAN criteria map, tests/results.jsonl and git. Run from the project root."""
import json, glob, re, subprocess, html, collections, datetime
D = {'1': 'Core', '3': 'Establishments', '4': 'Checklists', '5': 'Inspections', '6': 'Laboratory', '7': 'Penalties', '8': 'Oversight'}
M = {
 1: ('8', 'Dashboard, ACT_Dashboard_Refresh, SUB_Dashboard_Fill'), 2: ('3', 'Establishment_Overview, Establishment_Detail, Establishment_Edit, ACT_Establishment_Save'),
 3: ('3', 'Establishment_Detail, ACT_ContactLink_Save, ACT_ContactLink_Remove'),
 4: ('5', 'Inspection_Plan, Inspection_Assign, ACT_Inspection_Plan, ACT_Inspection_Assign'),
 5: ('5', 'Inspection_Reschedule, Inspection_Reason, ACT_Inspection_Reschedule, ACT_Inspection_Cancel'),
 6: ('3', 'Conflict_Overview, Conflict_New, ACT_Conflict_Save'), 7: ('3', 'Conflict_End, ACT_Conflict_End'),
 8: ('5', 'Inspection_Detail, ACT_Inspection_Start, ACT_Answer_Compliant, ACT_Answer_NonCompliant, ACT_Answer_NotApplicable, ACT_Answer_Remark'),
 9: ('6', 'Sample_Edit, Sample_Detail, ACT_Sample_Save, ACT_Sample_HandIn, SUB_Sample_Attempt'),
 10: ('6', 'LabLog_Overview, SUB_Lab_Synchronise, SUB_Event_Process, SE_Lab_Synchronise'),
 11: ('5', 'Inspection_Detail, ACT_Inspection_Submit, SUB_Submit_Problem'), 12: ('5', 'Inspection_Detail, ACT_Inspection_Approve, ACT_Inspection_Return, SUB_Inspection_Score'),
 13: ('5', 'MyEstablishments, MyInspection'), 14: ('5', 'Action_Report, ACT_Action_Report'), 15: ('5', 'Action_Detail, Action_Reason, ACT_Action_Verify, ACT_Action_Reject'),
 16: ('5', 'Action_Detail, ACT_Extension_Request'), 17: ('5', 'Action_Detail, ACT_Extension_Grant, ACT_Extension_Refuse'),
 18: ('7', 'Penalty_Edit, ACT_Penalty_Create, ACT_Penalty_Save, ACT_Penalty_Propose, SUB_Penalty_Calculate'),
 19: ('7', 'Penalty_Detail, ACT_Penalty_FirstApprove, ACT_Penalty_SecondApprove'), 20: ('7', 'Penalty_Settle, ACT_Penalty_Settle'),
 21: ('4', 'Checklist_Detail, Question_Edit, ACT_Draft_Start, ACT_Question_Save, ACT_Version_Activate'),
 22: ('1', 'Administration, Settings_Edit, ACT_Holiday_Save, ACT_Settings_Save'), 23: ('8', 'DailyProcessing, ACT_DailyRun, SUB_Daily_Process, SE_Daily_Process'),
 24: ('1', 'AuditTrail, SUB_Audit_Write'), 25: ('8', 'Export, ACT_Export')}
LIMIT = {}
plan = open('docs/progress/TEST-PLAN.md').read()
brds = [json.load(open(f)) for f in sorted(glob.glob('analysis/knowledge-base/brd/F0*.json'))]
runs = [json.loads(l) for l in open('tests/results.jsonl') if l.strip().startswith('{')]
last = {}
for r in runs:                       # newest run of each id
    if r.get('status') in ('PASS', 'FAIL') and r.get('id'):
        k = last.get(r['id'])
        if not k or k['run'] != r.get('run'): k = last[r['id']] = {'run': r.get('run'), 'steps': []}
        k['steps'].append(r)
def green(i): return i in last and all(s['status'] == 'PASS' for s in last[i]['steps'])
names = subprocess.run("cat scripts/*/*.scm", shell=True, capture_output=True, text=True).stdout
rows, missing = [], []
for d in brds:
    for i, u in enumerate(d['useCases']):
        n = int(u['id'][3:]); folder, docs = M[n]
        for x in docs.split(', '):
            if not re.search(r'\b' + x + r'\b', names): missing.append((u['id'], x))
        ids = sorted({t for l in plan.splitlines() if l.startswith(f"| {d['id']}/useCases/{i}/") for t in re.findall(r'T-\d+', l.split('|')[-2])})
        c = subprocess.run(f"git log -1 --format=%h -- scripts/{folder}-*", shell=True, capture_output=True, text=True).stdout.strip()
        red = [t for t in ids if not green(t)]
        st = 'done' if ids and not red else 'known limit: no green run of ' + ', '.join(red)
        if n in LIMIT: st = 'known limit: ' + LIMIT[n]
        rows.append((n, f"| {u['id']} {u['title']} | {', '.join('`%s`' % x for x in docs.split(', '))} | {', '.join(ids)} | `{c}` | {st} |"))
rows.sort()
open('docs/trace.md', 'w').write('# Trace table\n\nMade by `analysis/trace_src.py` from the BRDs, the test plan, the last test runs and git. Each acceptance criterion with its test: `docs/progress/TEST-PLAN.md`.\n\n| Requirement | Screens and microflows | Test step ids | Commit | Status |\n|---|---|---|---|---|\n' + '\n'.join(r for _, r in rows) + f'\n\n{len(rows)} of 25 requirements\n')
# test report
pr = [[c.strip() for c in l.split('|')[1:-1]] for l in plan.splitlines() if re.match(r'\| T-\d+ \|', l)]
esc = html.escape; body = []; kinds = collections.Counter(); ok = collections.Counter(); fails = 0
for p in pr:
    r = last.get(p[0]); kinds[p[2]] += 1
    if green(p[0]): ok[p[2]] += 1
    res = 'NOT RUN' if not r else 'PASS' if green(p[0]) else 'FAIL'
    n = len(r['steps']) if r else 0; g = sum(s['status'] == 'PASS' for s in r['steps']) if r else 0
    bad = '; '.join(s.get('step', '') for s in r['steps'] if s['status'] != 'PASS') if r else ''
    body.append(f"<tr class={res.split()[0].lower()}><td>{p[0]}<td>{esc(p[1])}<td>{esc(p[2])}<td>{esc(p[6][:260])}<td>{g} of {n}<td><b>{res}</b> {esc(bad)}<td>{esc((r or {}).get('run') or '')[:16]}")
head = ', '.join(f'{k} {ok[k]} of {kinds[k]}' for k in kinds)
open('reports/test-report.html', 'w').write(f"""<!doctype html><html lang=en><meta charset=utf-8><meta name=viewport content="width=device-width"><title>SafePlate test report</title>
<style>body{{font:15px/1.5 system-ui,sans-serif;margin:24px;color:#1b2430}}table{{border-collapse:collapse;width:100%}}td,th{{border-bottom:1px solid #d7dde4;padding:6px 8px;text-align:left;vertical-align:top}}.pass b{{color:#0b6b3a}}.fail b,.not b{{color:#a11}}</style>
<h1>SafePlate test report</h1><p>Newest run of each planned test: {sum(ok.values())} of {len(pr)} pass ({esc(head)}). Made {datetime.datetime.utcnow():%Y-%m-%d %H:%M} UTC by <code>analysis/trace_src.py</code> from <code>tests/results.jsonl</code>.</p>
<table><tr><th>Id<th>Module<th>Kind<th>What must be seen<th>Steps<th>Result<th>Run</tr>{chr(10).join(body)}</table></html>""")
print(len(rows), 'requirements;', head, '; names not in scripts:', missing)
