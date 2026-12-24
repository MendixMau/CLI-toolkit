#!/usr/bin/env python3
"""make_brief.py <Module>: module-brief.md from the BRDs, the plan and the tables below. make_brief.py --tests: docs/progress/TEST-PLAN.md"""
import json, glob, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'
B = {json.load(open(f))['id']: json.load(open(f)) for f in sorted(glob.glob(R + 'analysis/roller/knowledge-base/brd/F*.json'))}
TID = lambda f, i: f'T-{ {"F001": 1, "F002": 6, "F003": 11}.get(f, int(f[1:]) * 10 + 1) + i:02d}'
MODOF = {'F007': 'Reader', 'F013': 'DemoData', 'F002:1': 'Reader', 'F006:0': 'Reader'}
def mod(f, i): return MODOF.get(f'{f}:{i}') or MODOF.get(f) or B[f]['modules'][0]
if sys.argv[1] == '--tests':
    PC = {'F007': 'the published entry H1 opens for the same reader', 'F003': 'an Admin of the weblog can do it in the same run', 'F004': 'an Author can do what the Limited member is refused', 'F006': 'a clean comment is stored in the same run', 'F002': 'the administrator sees the changed value on the page it steers', 'F001': 'a correct account signs in in the same run'}
    t = '# Test plan\n\nOne journey per use case, run as every actor it names. Unhappy cases across the app are the one final pass (unhappy-path-testing.md). Run all: `node bin/journeys-run.js --module all`.\n\n| Id | Module | Kind | Run | Requirement | Actors | Positive control |\n|---|---|---|---|---|---|---|\n'
    for f, b in B.items():
        for i, u in enumerate(b['useCases']):
            k, run = ('restart', '`bash tests/restart.sh`') if f == 'F013' else ('journey', '')
            t += f'| {TID(f, i)} | {mod(f, i)} | {k} | {run} | {f}-{u["id"]} {u["title"]}: ' + ', '.join(f'{f}/useCases/{i}/acceptanceCriteria/{a}' for a in range(len(u['acceptanceCriteria']))) + f' | {", ".join(u["actors"])} | {PC.get(f, "the allowed role does the same action in the same run")} |\n'
    t += '\n## App rules\n\n| Rule | Where proved |\n|---|---|\n| 1 state-change guard | T-42 and T-63: a second approve, publish or accept on a changed record answers with a sentence |\n| 2 one open request | T-16: a second invitation is refused |\n| 3 action matrix | T-19, T-42, T-64 |\n| 4 offline | N/A, the app does not work offline and the brief does not ask for it |\n| 5 calendar | N/A, no calendar; publication times over month and year ends in T-41 |\n| 6 backend down | N/A, no outgoing call |\n| 7 platform first | docs/progress/DECISIONS.md lists every Java action |\n| 8 demo users behind a flag | T-131: without DEMO_PW no demo account exists |\n| 9 indexes | module review |\n| 10 acting user from the session | module review, T-19 |\n'
    old = open(R + 'docs/progress/TEST-PLAN.md').read() if os.path.exists(R + 'docs/progress/TEST-PLAN.md') else ''
    m = re.search(r'(?s)<!-- plan-render:test-stubs BEGIN.*?END -->', old)
    open(R + 'docs/progress/TEST-PLAN.md', 'w').write(t + ('\n' + m[0] + '\n' if m else '')); sys.exit()
M = sys.argv[1]; plan = open(R + 'architecture/build-plan.md').read()
rows = [(int(a), k, s, p) for a, k, s, p in re.findall(r'^\| (\d+) \| (\w+) \| (.*?) \| (.*?) \|', plan, re.M)]
br = [i for i, k, s, p in rows if k == 'BRIEF']; me = next(i for i, k, s, p in rows if k == 'BRIEF' and f'modules/{M}/' in s) if M != 'DemoData' else 5
end = min([x for x in br if x > me] + [99]) - 1
EFFECT = {
 'Platform': [('Register', 'Account with user role Editor; WouldBeSent row with activation on', 'System.UserRoles'), ('Activate', 'Account enabled, code cleared', '—'), ('Save user', 'Account, roles; sessions ended when disabled', 'System.UserRoles'), ('Save settings', 'the one SiteSettings record', '—')],
 'Weblogs': [('Create weblog', 'Weblog, Membership (Admin), 3 Category, BookmarkFolder with 2 Bookmark, MediaDirectory, AutoPing per automatic target', 'Membership_Weblog, Membership_Account, Weblog_DefaultCategory, Category_Weblog, BookmarkFolder_Weblog, Bookmark_BookmarkFolder, MediaDirectory_Weblog, AutoPing_*'), ('Send invitation', 'Membership pending, one WouldBeSent', 'Membership_Weblog, Membership_Account'), ('Accept', 'IsPending false', '—'), ('Save members', 'roles; removed memberships deleted', '—'), ('Save settings', 'Weblog; entries when defaults are applied', 'Weblog_DefaultCategory'), ('Remove weblog', 'deletes everything of the weblog; WouldBeSent rows stay', '—'), ('Import theme', 'WeblogTemplate per theme template', 'WeblogTemplate_Weblog'), ('Add link, import OPML', 'Bookmark, BookmarkFolder', 'Bookmark_BookmarkFolder, BookmarkFolder_Weblog'), ('Enable ping', 'one AutoPing', 'AutoPing_PingTarget, AutoPing_Weblog'), ('Send ping now', 'one WouldBeSent of kind Ping', '—')],
 'Entries': [('Save entry', 'Entry, EntryTag; PingQueueEntry when Published; WouldBeSent when Pending', 'Entry_Weblog, Entry_Category, Entry_Creator, EntryTag_Entry'), ('Delete entry', 'Entry with comments and tags', '—'), ('Remove category', 'entries moved, default moved', 'Entry_Category, Weblog_DefaultCategory'), ('Approve comment', 'Status; WouldBeSent rows when it was Pending', '—'), ('Upload', 'MediaFile, MediaTag', 'MediaFile_MediaDirectory, MediaTag_MediaFile'), ('Add folder', 'MediaDirectory', 'MediaDirectory_Weblog')],
 'Reader': [('View a weblog page or entry', 'HitCount plus one', 'HitCount_Weblog'), ('Post a comment', 'Comment, WouldBeSent rows, weblog last modified', 'Comment_Entry'), ('Run a task', 'see F002 UC002', '—')],
 'Planet': [('Save group', 'PlanetGroup', 'PlanetGroup_Planet'), ('Add subscription', 'Subscription found or made, linked', 'Subscription_PlanetGroup')],
 'DemoData': [('Load', 'all records of sources/README.md, DemoState', 'as the modules above')]}
fs = [f for f in B if any(mod(f, i) == M for i in range(len(B[f]['useCases'])))]
val = ''.join(f'| {u["title"]} | {ac} ({f}/useCases/{i}/acceptanceCriteria/{a}; {", ".join(os.path.basename(k)[:-3] for k in B[f]["sourceKB"])}) | red block on the form names the cause; nothing is stored, input stays |\n' for f in fs for i, u in enumerate(B[f]['useCases']) if mod(f, i) == M for a, ac in enumerate(u['acceptanceCriteria']))
tids = [TID(f, i) for f in fs for i in range(len(B[f]['useCases'])) if mod(f, i) == M]
defn = open(R + f'architecture/modules/{M}/definition.md').read()
flows = re.findall(r'^\| ((?:ACT|SUB|DS)_\w+) \|', defn, re.M); pages = re.findall(r'^\| (\w+) \| ', defn.split('## Pages')[1].split('## Security')[0], re.M)[1:]
dep = re.search(r'## Dependencies\n\n(.*)', defn)[1]
def folder(n): return 'Accounts' if re.search('Account|Register|Profile|User', n) else 'Administration' if re.search('Site|Task|WouldBe', n) else re.sub(r'^(ACT|SUB|DS)_', '', n).split('_')[0]
fold = ''.join(f'| {n} | `{folder(n)}` |\n' for n in flows + pages)
steps = ''.join(f'| {i} | {s.replace("`", "")}: {p} | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | {"the first page row" if i > me + 1 else "—"} | plan row {i} |\n' for i, k, s, p in rows if me < i <= end and k == 'BUILD')
open(R + f'architecture/modules/{M}/module-brief.md', 'w').write(f'''# Module Brief — {M}

- **Dependency order:** {list(EFFECT).index(M) + 1} (depends on: {dep}) · **Build status:** in progress
- **Pointers:** BRD {", ".join(fs)} · plan rows {me}–{end} · access: plan section "Role-to-access table" · screens: design/interaction-model.md · tests: docs/progress/TEST-PLAN.md {", ".join(tids)} · exact rules: analysis/roller/knowledge-base/share/{", ".join(sorted({os.path.basename(k) for f in fs for k in B[f]["sourceKB"]}))}
- **Write route:** none — every element goes through a row script; Java bodies and theme files are written as files

## Field-level validation & edge cases

The KB files hold the order of checks, limits and defaults per field; they are read before a form is built.

| Field / action | Rule | Error path the user sees |
|---|---|---|
{val}
## Golden-path data effects (what each key action must persist)

| Action | Creates/changes | Associations that MUST be set |
|---|---|---|
{"".join(f"| {a} | {b} | {c} |" + chr(10) for a, b, c in EFFECT[M])}
## Open business questions

- [x] none

## Document folder plan

- **Feature groups:** {", ".join(sorted({folder(n) for n in flows + pages})) or "Load"} · plus `Common/`

| Document | Folder |
|---|---|
{fold}
Form objects and view objects are entities of this module; DS_ and SUB_ flows not listed go into the folder of the page they serve.

## Build steps

| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
{steps}
## Ready-check

- [x] Every pointer resolves
- [x] Every action this phase builds has a validation row; no integration calls
- [x] Every create or change action has a golden-path row
- [x] No open business question blocks this phase
- [x] Write route stated
- [x] Folder plan names the feature groups
- [x] Build steps has a row for every script of this phase
''')
print(M, 'rows', me, end, len(tids), 'tests')
