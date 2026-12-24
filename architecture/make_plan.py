#!/usr/bin/env python3
"""BRDs + ROWS -> architecture/build-plan.md and the hand table of the per-BRD coverage ledgers. Then: bin/plan-render.sh <project>"""
import json, glob, os, re
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'
B = {}
for f in sorted(glob.glob(R + 'analysis/roller/knowledge-base/brd/F*.json')): b = json.load(open(f)); B[b['id']] = b
built = {}
def leaves(o, p=''):
    if isinstance(o, dict): it = o.items()
    elif isinstance(o, list): it = enumerate(o)
    else: return [p]
    return [l for k, v in it for l in leaves(v, f'{p}/{k}')]
# kind, step text, produces, ucs (F:i,i), skills
def b(step, prod, ucs, sk='mendixcli-idioms.md', acc=''): return ('BUILD', step, prod, ucs, sk, acc)
def brief(m): return ('BRIEF', f'Check `architecture/modules/{m}/module-brief.md` exists and covers this phase; create it if absent, extend it if thin', f'{m} brief, Ready-check ticked', '', 'module-brief.md', 'every Ready-check box ticked')
def close(m): return ('HARNESS', f'`bin/mendix-gate.sh build {m}` + `node bin/journeys-run.js --module {m}` + LOOK (`bin/fast-look.sh {m}`) + wiring sweep + `docs/progress/must-haves/{m}.md`', f'{m} closed', '', 'module-review.md', 'build PASS, all planned proofs ran, LOOK 0 P1 and 0 P2')
ROWS = [
 brief('Platform'),
 b('scripts/02-domain.scm: roles, all entities, enumerations, associations, indexes, access rules', 'domain model of six modules, user roles Guest, Editor, Administrator', 'DOMAIN', 'security-is-not-a-later-script.md', '`mendix app check` 0 errors; role-matrix shows no create, change or delete right on a persistent entity'),
 b('scripts/03-shared.scm + javasource: Java helpers, SUB_Weblog_Check, SUB_Mail, layouts, theme', 'shared logic, layouts App and Reader, theme from design/ds.css', '', 'mendixcli-app-rules.md', 'app starts; `docs/design-reaches-app.md` says N of N tokens'),
 ('HARNESS', 'Walking skeleton (`walking-skeleton.md`): entity, microflow, page, nav, sign-in, gate, journey; trial session limits measured', '`docs/skeleton-proof.md`', '', 'walking-skeleton.md', '7 of 7 skeleton steps proven'),
 b('scripts/05-demo.scm + run/start.sh, run/stop.sh', 'DemoData.ACT_Demo_Load, start scripts, RUN.md', 'F013:0', 'fixture-seeding.md', 'counts of README.md read back'),
 b('scripts/06-site-admin.scm', 'SiteSettings, WouldBeSent pages and flows', 'F002:0,2', 'design-spacing.md', 'T-06'),
 b('scripts/07-register.scm', 'Register, Activate, Welcome, sign-in page', 'F001:0,1', 'design-spacing.md', 'T-01, T-02'),
 b('scripts/08-users.scm', 'Profile, UserAdmin, UserEdit', 'F001:2,3', 'design-spacing.md', 'T-03, T-04'),
 close('Platform'), brief('Weblogs'),
 b('scripts/11-mainmenu.scm', 'MainMenu, WeblogCreate, weblog side menu', 'F003:0,1', 'design-spacing.md', 'T-11, T-12'),
 b('scripts/12-settings.scm', 'WeblogSettings, WeblogRemove', 'F003:2,3,8', 'data-integrity-pack.md', 'T-13, T-14, T-19'),
 b('scripts/13-members.scm', 'Members, MembersInvite, MemberResign, Maintenance', 'F003:4,5,6,7', 'data-integrity-pack.md', 'T-15 to T-18'),
 b('scripts/14-blogroll.scm', 'Bookmarks, BookmarkEdit, FolderEdit', 'F009:0,1', 'design-spacing.md', 'T-91, T-92'),
 b('scripts/15-opml.scm', 'BookmarksImport', 'F009:2', 'none', 'T-93'),
 b('scripts/16-themes.scm', 'ThemeEdit, StylesheetEdit', 'F010:0,1,3', 'none', 'T-101, T-102, T-104'),
 b('scripts/17-templates.scm', 'Templates, TemplateEdit', 'F010:2', 'none', 'T-103'),
 b('scripts/18-pings.scm', 'Pings, PingTargets, PingTargetEdit', 'F011:0,1', 'none', 'T-111, T-112'),
 close('Weblogs'), brief('Entries'),
 b('scripts/21-categories.scm', 'Categories, CategoryEdit, CategoryRemove', 'F005:0,1', 'design-spacing.md', 'T-51, T-52'),
 b('scripts/22-editor.scm', 'EntryEdit with side lists, save flows, review mail, ping queue', 'F004:0,1,2,3', 'design-spacing.md', 'T-41 to T-44'),
 b('scripts/23-entries.scm', 'Entries list, delete', 'F004:4,5', 'none', 'T-45, T-46'),
 b('scripts/24-comments.scm', 'Comments, CommentEdit, SiteComments, comment mails', 'F006:1,2,3', 'none', 'T-62 to T-64'),
 b('scripts/25-media-view.scm', 'MediaFiles with folders and search', 'F008:0,1', 'none', 'T-81, T-82'),
 b('scripts/26-media-edit.scm', 'MediaFileAdd, MediaFileEdit, move, delete', 'F008:2,3', 'none', 'T-83, T-84'),
 close('Entries'),
 ('HARNESS', 'Coherence pass (`process-coherence-pass.md`) over Platform, Weblogs, Entries', '`.claude/loop/coherence/last-cluster-pass.tsv`', '', 'process-coherence-pass.md', 'no open break'),
 brief('Reader'),
 b('scripts/30-home.scm', 'Home', 'F007:0', 'design-spacing.md', 'T-71'),
 b('scripts/31-weblog.scm', 'WeblogHome, NotFound, hit count', 'F007:1,4', 'design-spacing.md', 'T-72, T-75'),
 b('scripts/32-entry.scm', 'EntryView', 'F007:2,5', 'design-spacing.md', 'T-73, T-76'),
 b('scripts/33-comment-form.scm', 'Comment form, spam check', 'F006:0', 'none', 'T-61'),
 b('scripts/34-search.scm', 'SearchResults', 'F007:3', 'none', 'T-74'),
 b('scripts/35-tasks.scm', 'ScheduledTasks, two scheduled events', 'F002:1', 'none', 'T-07'),
 close('Reader'), brief('Planet'),
 b('scripts/38-planet-groups.scm', 'PlanetGroups, PlanetGroupEdit', 'F012:0', 'none', 'T-121'),
 b('scripts/39-planet-subs.scm', 'Subscriptions of a group', 'F012:1', 'none', 'T-122'),
 close('Planet'), close('DemoData'),
 ('HARNESS', 'Coherence pass (`process-coherence-pass.md`) over Reader, Planet, DemoData', '`.claude/loop/coherence/last-cluster-pass.tsv`', '', 'process-coherence-pass.md', 'no open break'),
 ('HARNESS', '`~/Mendix/ham-toolkit/bin/gate-check.sh . 5`', 'Stage 5 gate', '', 'module-review.md', 'no FAIL')]
used = {k: set() for k in B}
def claim(fid, sect, i):
    base = f'/{sect}/{i}'; n = len(leaves(B[fid][sect][i])); used[fid].add((sect, i)); return f'  {fid}{base}/* ({n})'
def flow_uc(fid):  # microflows and pages go to the first row of the BRD that produces them
    return None
out = []; blocks = []; first_row = {}
rowtext = {i + 1: r for i, r in enumerate(ROWS)}
for i, (k, step, prod, ucs, sk, acc) in rowtext.items():
    cl = []
    if ucs == 'DOMAIN':
        for fid in B:
            for j in range(len(B[fid]['domainEntities'])): cl.append(claim(fid, 'domainEntities', j))
    elif ucs:
        fid, idx = ucs.split(':'); idx = [int(x) for x in idx.split(',')]
        for j in idx:
            cl.append(claim(fid, 'useCases', j))
            cl += [f'  {fid}/useCases/{j}/acceptanceCriteria/{a}' for a in range(len(B[fid]['useCases'][j]['acceptanceCriteria']))]
        scr = {s for j in idx for s in B[fid]['useCases'][j]['screens']}
        for j, p in enumerate(B[fid]['pages']):
            if p['name'] in scr and ('pages', j) not in used[fid]: cl.append(claim(fid, 'pages', j))
        first_row.setdefault(fid, i)
    dep = '—' if i == 1 else str(i - 1)
    out.append(f'| {i} | {k} | {step} | {prod} | {dep} | {sk} | not built |')
    blocks.append([i, k, step, prod, acc, cl])
MF = {}  # microflow -> row
last = {fid: max(i for i, r in rowtext.items() if r[3].startswith(fid)) for fid in B}
HINT = {'ACT_Register': 7, 'ACT_Account': 7, 'ACT_Profile': 8, 'ACT_UserAdmin': 8, 'ACT_SiteSettings': 6, 'ACT_Task': 35, 'SUB_Weblog_Check': 3, 'ACT_Weblog_Create': 11, 'ACT_Invitation': 11, 'ACT_WeblogSettings': 12, 'ACT_Weblog_Remove': 12, 'ACT_Member': 13, 'ACT_Invite': 13, 'ACT_HitCount': 13, 'ACT_Entry': 22, 'SUB_Entry_': 22, 'SUB_Entries': 22, 'DS_Entries': 23, 'ACT_Comment_Post': 33, 'SUB_Comment': 24, 'ACT_Comment_Save': 24, 'DS_Home': 30, 'DS_WeblogHome': 31, 'DS_EntryView': 32, 'DS_Search': 34, 'ACT_MediaFile_': 26, 'ACT_MediaFiles': 26, 'ACT_MediaDirectory': 25, 'ACT_Opml': 15, 'ACT_Template': 17, 'ACT_Subscription': 39, 'ACT_PlanetGroup': 38}
for fid in B:
    for j, m in enumerate(B[fid]['microflows']):
        r = next((v for k, v in sorted(HINT.items(), key=lambda x: -len(x[0])) if m['name'].startswith(k)), None) or first_row[fid]
        blocks[r - 1][5].append(claim(fid, 'microflows', j))
    for j, m in enumerate(B[fid]['pages']):
        if ('pages', j) not in used[fid]: blocks[first_row[fid] - 1][5].append(claim(fid, 'pages', j))
    for j in range(len(B[fid]['businessRules'])): blocks[first_row[fid] - 1][5].append(claim(fid, 'businessRules', j))
    for j in range(len(B[fid]['businessInvariants'])): blocks[first_row[fid] - 1][5].append(claim(fid, 'businessInvariants', j))
nb = sum(1 for r in ROWS if r[0] == 'BUILD'); nu = sum(len(x['useCases']) for x in B.values())
ROLE = {'Reader without account': 'Guest, User, Administrator'}
D = {'re': re, 'W': 'Weblogs.Weblog'}; exec(re.search(r"(?s)^S = \[\]\ndef s.*?(?=^NAMES)", open(R + 'design/make_design.py').read(), re.M)[0], D)
acc_rows = ''
for x in D['S']:
    pub = 'no account' in x['roles']; ad = x['roles'] == 'Site administrator'
    r = 'Guest, User, Administrator' if pub else 'Administrator' if ad else 'User, Administrator'
    wr = {'Weblog admin': 'Admin', 'Author, Weblog admin': 'Author', 'Limited member, Author, Weblog admin': 'Limited', 'Weblog member': 'own membership'}.get(x['roles'], '—')
    acc_rows += f'| `{x["module"]}.{x["name"]}` with its DS_ and ACT_ flows | page, microflows | {", ".join(x["module"] + "." + q.strip() for q in r.split(","))} | view, execute | {wr} |\n'
ent_rows = ''
for fid in B:
    for e in B[fid]['domainEntities']:
        if e.get('mendixType') or not e['persistent']: continue
        q = e['module'] + '.' + e['name']
        g = {'Platform.Account': 'User: read own record; Administrator: read', 'Platform.SiteSettings': 'Administrator: read', 'Platform.WouldBeSent': 'Administrator: read', 'Weblogs.PingTarget': 'User, Administrator: read', 'Weblogs.SharedTheme': 'User, Administrator: read', 'Weblogs.SharedThemeTemplate': 'none', 'DemoData.DemoState': 'none'}.get(q, 'Administrator: read' if q.startswith('Planet.') else 'User: read where a confirmed membership of the signed-in user exists; Administrator: read')
        ent_rows += f'| `{q}` | entity | {g} | no create, delete or write for any role | — |\n'
plan = f'''# Build plan: Fernwater Blogs

Generated by `architecture/make_plan.py` from the BRDs; edit there. {nb} BUILD rows for {nu} use cases = {nb / nu:.2f} per use case (range 0.5 to 1.5).

## Pending decisions

None open. Build questions answered (PROJECT.md): granularity one row per use case group that shares pages; cross-module associations are owned by the dependent module; no stubs, mail and pings are rows; demo roles in the table below; done per module = its acceptance criteria tested, LOOK without P1 or P2; target = `run/start.sh` with the built-in database, no DTAP.

## Test shape per module

| Module | Order | Test shape | Calls out? |
|---|---|---|---|
| Platform | 1 | UI + Data + Unit (Java helpers) | no |
| Weblogs | 2 | UI + Data | no |
| Entries | 3 | UI + Data | no |
| Reader | 4 | UI + Data | no |
| Planet | 5 | UI + Data | no |
| DemoData | 6 | Data | no |

## Rows

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
''' + '\n'.join(out) + '\n\n## Row detail and claims\n\n'
for i, k, step, prod, acc, cl in blocks:
    if not cl: continue
    plan += f'### Row {i}\n\n{i} · {step} | {prod}\n\nacceptance: {acc}\n\nclaims:\n' + '\n'.join(cl) + '\n\n'
plan += f'''## Role-to-access table

User roles: Guest = Guest roles; Editor = User roles; Administrator = User and Administrator roles. The last column is the weblog role that the microflows check on the server (a site administrator always passes).

| Element | Type | Module role(s) | Access level | Weblog role checked |
|---|---|---|---|---|
{acc_rows}{ent_rows}| form and view objects (not stored) | entity | the roles of their page | read, write on the fields of the form | — |

Roll-up: Guest reaches the five reader pages, Register, Welcome, Activate; Editor adds Profile, MainMenu, WeblogCreate, MemberResign and the weblog screens; Administrator adds the administration screens. 47 of 47 screens have a row.

## Demo users

| Demo user | User roles | Weblog role |
|---|---|---|
| adminada, adminolu | Administrator, Editor | none |
| nora, olaf | Editor | Admin of harbourlight |
| timo | Editor | Author of harbourlight, Limited in slowbread |
| lena | Editor | Limited in harbourlight |
| bram | Editor | Admin of slowbread |
| sara | Editor | Author of slowbread |
| milo | Editor | Limited in slowbread |
| ines | Editor | Admin of quietcorner |
| ravi | Editor | invited as Author of harbourlight |
| greta, hugo (disabled) | Editor | none |

## Navigation

Menu of the App layout: Main menu, Your profile, Server administration (Administrator only: Configuration, Users, Comments, Ping targets, Scheduled tasks, Would be sent, Planet groups), Public home, Sign out. Weblog screens: side menu snippet that takes the weblog and shows what the role allows. Reader: site name, Sign in or Main menu, Register. The prototype route of each page is its name in kebab case (`design/prototype.html`).

## Decision reconciliation

| Decision (PROJECT.md) | Row |
|---|---|
| Module boundaries; one app | 2 |
| Marketplace: nothing beyond the template | none to build, fit-gap.md |
| Role model, one permission check | 2, 3 |
| Volumes, paging, indexes | 2, 23, 24, 25, 31 |
| No integrations, would-be-sent rows | 6, 13, 18, 22, 24 |
| Design direction | 3 |
| Accessibility target | 3 and every LOOK |
| Banned words: blank lines, invalid regex, blank comment | 12, 33 |
| Title stored plain, anchor from escaped text | 22 |
| Entries list filter kept, once per entry | 23 |
| Category removal target | 21 |
| Search without tags | 34 |
| Time zone and locale of more than 20 characters | 8, 11 |
| Names compared without case | 7, 8, 11 |
| Media search paging, no file replace, long content types | 25, 26 |
| Blogroll URL rule, OPML link | 14, 15 |
| Template duplicates | 16, 17 |
| Planet group title update | 38 |
| Comment web address link | 32 |
| Accept and decline only pending; resign rule | 11, 13 |
'''
open(R + 'architecture/build-plan.md', 'w').write(plan)
for fid, x in B.items():
    d = R + f'architecture/modules/{x["modules"][0]}/coverage-ledger'; os.makedirs(d, exist_ok=True); f = d + f'/{fid}.md'
    rest = [l for l in leaves(x) if l.split('/')[1] not in ('useCases', 'domainEntities', 'microflows', 'pages', 'businessRules', 'businessInvariants')]
    tops = {}
    for l in rest: tops.setdefault(l.split('/')[1], []).append(l)
    t2 = '\n'.join(f'| {ls[0] if len(ls) == 1 and ls[0].count("/") == 1 else "/" + k + "/* (" + str(len(ls)) + ")"} | provenance | metadata of the BRD ({k}), nothing to build |' for k, ls in tops.items())
    old = open(f).read() if os.path.exists(f) else ''
    m = re.search(r'(?s)<!-- plan-render:ledger BEGIN.*?plan-render:ledger END -->', old)
    open(f, 'w').write(f'# Coverage ledger {fid}: {x["title"]}\n\n## Claimed leaves\n\n{m[0] if m else ""}\n\n## Leaves that are not built\n\n| pointer | category | reason |\n|---|---|---|\n{t2}\n')
print(nb, 'build rows', nu, 'ucs', sum(len(b[5]) for b in blocks), 'claims')
