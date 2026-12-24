#!/usr/bin/env python3
"""BRDs + the tables below -> blueprint.md, fit-gap.md, erd.md, nfr.md, module definitions, blueprint.html, module-design.html"""
import json, glob, os, re, html
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'; A = R + 'architecture/'
B = [json.load(open(f)) for f in sorted(glob.glob(R + 'analysis/roller/knowledge-base/brd/F*.json'))]
MOD = {
 'Platform': ('Accounts, server settings, would-be-sent rows, shared Java helpers, the app layouts', ''),
 'Weblogs': ('A weblog and what an Admin sets up: members, settings, categories, blogroll, themes, pings, hit count', 'Platform'),
 'Entries': ('Writing: entries, tags, comments, media files', 'Weblogs, Platform'),
 'Reader': ('What everyone sees without an account, search, and the scheduled tasks page', 'Entries, Weblogs, Platform'),
 'Planet': ('Planet groups and subscriptions', 'Platform'),
 'DemoData': ('Loads the demo data once into an empty database', 'Reader, Entries, Weblogs, Planet, Platform')}
ROLES = {'Platform': 'Guest, User, Administrator', 'Weblogs': 'User, Administrator', 'Entries': 'User, Administrator', 'Reader': 'Guest, User, Administrator', 'Planet': 'Administrator', 'DemoData': 'none (after-startup only)'}
ents = {m: [] for m in MOD}; flows = {m: [] for m in MOD}; pages = {m: [] for m in MOD}
for b in B:
    for e in b['domainEntities']: ents[e['module']].append(e)
    for f in b['microflows']: flows[f['module']].append(f)
    for p in b['pages']: pages[p['module']].append(p)
FIT = [
 ('Accounts, password hash, sign-in, roles', 'System.User specialised as Platform.Account; security with user roles Guest, Editor, Administrator', 'Native', ''),
 ('User administration', 'own pages; `Administration` ships with the app but knows no locale, time zone or activation', 'Build', 'Marketplace: Administration not used because the source has its own rules per field'),
 ('Permission per weblog', 'Membership entity, one check microflow, XPath on every entity', 'Build', 'rule of the source; no component has it'),
 ('Lists with paging and filters', 'list views fed by microflows; dates are shown in the time zone of the weblog', 'Native', ''),
 ('Rich text editor', 'text area for HTML with buttons for bold, italic, link, list, paragraph and a preview (`com.mendix.widget.web.HTMLElement`)', 'Build', 'Marketplace: Rich Text widget not used because it is not in the app template and a download needs an account, which an unattended build has not; the source edits HTML text'),
 ('Show entry HTML without scripts', 'Java action with an allow-list, shown by the HTML Element widget', 'Build', 'Marketplace: Community Commons (XSS sanitiser) not used because it needs a Marketplace account to download'),
 ('Sending e-mail', 'WouldBeSent rows', 'Build', 'Marketplace: Email Connector not used because scope 5.3 forbids that mail leaves the app'),
 ('Pings to other sites', 'WouldBeSent rows', 'Build', 'scope 5.3: nothing is transmitted'),
 ('Full text search', 'database query plus whole-word check in Java', 'Build', 'scope 5.5 asks for a database search; XPath knows no whole words'),
 ('Files and thumbnails', 'System.Image specialisation, platform thumbnails', 'Native', ''),
 ('OPML import', 'Java action over the XML parser', 'Build', 'an import mapping cannot flatten outlines of any depth'),
 ('Every-minute publishing, midnight reset', 'two scheduled events', 'Native', ''),
 ('Public addresses with handle and anchor', 'page URLs with parameters', 'Native', ''),
 ('Spam word rules as regular expressions', 'Java action', 'Build', 'expressions cannot search with word boundaries over a list'),
 ('Time zones per weblog', 'Java actions to format and parse a time in a zone', 'Build', 'the platform formats only in the zone of the session'),
 ('Community utilities', 'own small Java actions', 'Build', 'Marketplace: Community Commons not used because the app needs eight specific rules of the source, not general utilities')]
wiring = 'flowchart LR\n' + ''.join(f'  {m} --> {d.strip()}\n' for m, (_, ds) in MOD.items() for d in ds.split(',') if d.strip())
layer = 'flowchart TB\n  subgraph Pages\n    RD[Reader pages, no account]\n    WR[Writing pages, side menu per weblog]\n    AD[Server administration pages]\n  end\n  subgraph Logic\n    CK[SUB_Weblog_Check: one permission check]\n    ACT[ACT_ microflows: check, validate, store]\n    DS[DS_ microflows: check, load view objects]\n    TK[Scheduled events]\n  end\n  subgraph Data\n    PE[(Persistent entities, read-only for users)]\n    NP[Form and view objects, not stored]\n  end\n  WR --> DS --> CK\n  WR --> ACT --> CK\n  AD --> ACT\n  RD --> DS\n  ACT --> PE\n  TK --> PE\n  DS --> NP\n  DS --> PE\n'
state = 'stateDiagram-v2\n  [*] --> Draft: save as draft\n  [*] --> Pending: submit (Limited)\n  [*] --> Published: post, time empty or at most 60 s ahead\n  [*] --> Scheduled: post, time later\n  Draft --> Pending: submit (Limited)\n  Draft --> Published: post (Author, Admin)\n  Draft --> Scheduled: post with later time\n  Pending --> Published: post (Author, Admin)\n  Pending --> Draft: save as draft\n  Published --> Draft: save as draft\n  Scheduled --> Published: task every minute\n  Scheduled --> Draft: save as draft\n'
fit = '# Fit-gap\n\n| Source capability | Mendix approach | Verdict | Reason |\n|---|---|---|---|\n' + ''.join(f'| {a} | {b} | **{c}** | {d or "—"} |\n' for a, b, c, d in FIT)
open(A + 'fit-gap.md', 'w').write(fit)
summ = '| Module | Purpose | Depends on | Entities | Pages |\n|---|---|---|---|---|\n' + ''.join(f'| [{m}](modules/{m}/definition.md) | {p} | {d or "—"} | {len([e for e in ents[m] if e.get("mendixType") != "Enumeration"])} | {len(pages[m])} |\n' for m, (p, d) in MOD.items())
acc = '''| Entity group | Guest | Editor | Administrator |
|---|---|---|---|
| Persistent entities of a weblog (Weblog, Category, blogroll, templates, entries, comments, media, pings) | none | read, only through an own confirmed membership (XPath) | read |
| Account | none | read own record | read |
| SiteSettings, WouldBeSent, ping targets, planet | none | ping targets read | read |
| Form objects (one per form) | read and write on public forms | read and write own | read and write own |
| View objects (one per list or page) | read on public pages | read | read |
| Any create, change or delete of a persistent record | none | none, only through microflows | none, only through microflows |'''
open(A + 'blueprint.md', 'w').write(f'''# Architecture blueprint: Fernwater Blogs

One Mendix 11.18 app, built-in database, no integrations. Sources: the BRDs F001 to F013.

## Principles

1. **All writing goes through microflows.** No user role has create, change or delete rights on a persistent entity. A form edits an object that is not stored; the save microflow checks the right, validates everything, then stores. A refused action therefore leaves everything unchanged and the form keeps what was typed.
2. **One permission check.** `Weblogs.SUB_Weblog_Check(Weblog, NeededRole)` answers for the signed-in user: confirmed membership with a sufficient role, or site administrator. Every weblog page source and every weblog action calls it. Records are always looked up through the weblog of the screen.
3. **The reader gets view objects only.** Guests have no right on any persistent entity; the reader pages show texts made on the server (time zone, comment count, HTML without scripts).
4. **Times** are stored in UTC and shown in the time zone of the weblog where scope 5.8 says so, by two Java actions.
5. **Java only for what microflows cannot do**, listed with reasons in `docs/progress/DECISIONS.md`.

## Modules

{summ}
## Layers

```mermaid
{layer}```

## Wiring and build order

```mermaid
{wiring}```

Build order: Platform, Weblogs, Entries, Reader, Planet, DemoData.

## States of an entry

```mermaid
{state}```

No Mendix workflow: a review is one decision by any Author or Admin on the entry itself, with no task, deadline or path to model.

## Journeys over roles

See `design/process-map.html`: six processes with a lane per role (P2 write, review, publish; P3 read, comment, moderate; P4 invite, accept, resign).

## Roles and access

User roles: Guest (anonymous), Editor, Administrator (always together with Editor). Weblog roles Admin, Author, Limited live in `Weblogs.Membership`.

{acc}

## Fit-gap

See [fit-gap.md](fit-gap.md).

## Volumes and quality

See [nfr.md](nfr.md).
''')
erd = '# Target domain\n\n```mermaid\nerDiagram\n' + ''.join(f'  {a["target"]} ||--o{{ {e["name"]} : "{a["name"]}"\n' for m in MOD for e in ents[m] for a in e['associations']) + ''.join(f'  {e["name"]} {{\n' + ''.join(f'    {x["type"]} {x["name"]}\n' for x in e['attributes']) + '  }\n' for m in MOD for e in ents[m] if e.get('mendixType') != 'Enumeration') + '```\n'
open(A + 'erd.md', 'w').write(erd)
open(A + 'nfr.md', 'w').write('''# Non-functional requirements

| Requirement | Target | How measured | Where enforced |
|---|---|---|---|
| Volumes (assumed: the sources name none) | 100 weblogs, 1,000 entries and 5,000 comments per weblog, 20 people at once | list pages stay paged | page sizes 30, 15, 10; indexes on every filter and sort attribute |
| Server-side permission | every screen and action refused without the right | journeys as every role, also by address | SUB_Weblog_Check, XPath, page access |
| Phone | reader at 390 pixels without sideways scrolling | screenshots at 390 | reader layout |
| Desktop | writing and administration from 1280 pixels | screenshots at 1280 | app layout |
| Accessibility | labels on every field, visible focus, contrast 4.5 to 1 | LOOK checklist | ds.css, theme |
| Double click | never two records or messages | double-click journeys | buttons disabled while running; save flows check that the form was not used before |
| No technical errors | two savers: last one wins | journey with two sessions | no optimistic lock; missing records answered with a sentence |
''')
for m, (p, d) in MOD.items():
    os.makedirs(A + 'modules/' + m, exist_ok=True)
    t = f'# Module: {m}\n\n**Purpose:** {p}.\n\n## Entities\n\n| Entity | Attributes | Associations | Source |\n|---|---|---|---|\n' + ''.join(f'| {e["name"]}{"" if e["persistent"] else " (enumeration)" if e.get("mendixType") else " (not stored)"} | {", ".join(e.get("values") or [a["name"] for a in e["attributes"]])} | {", ".join(a["name"] for a in e["associations"]) or "—"} | {e.get("source", "—")} |\n' for e in ents[m]) + '\nForms and views that are not stored are listed in the module brief.\n\n## Key microflows\n\n| Microflow | Does |\n|---|---|\n' + ''.join(f'| {f["name"]} | {f["purpose"]} |\n' for f in flows[m]) + '\n## Pages / snippets\n\n| Page | Purpose |\n|---|---|\n' + ''.join(f'| {x["name"]} | {x["purpose"]} |\n' for x in pages[m]) + f'\n## Security\n\nModule roles: {ROLES[m]}. No create, change or delete right on a persistent entity for any role; microflows check the weblog role.\n\n## Dependencies\n\n{d or "none"}\n'
    open(A + f'modules/{m}/definition.md', 'w').write(t)
def md(t):
    out = []; code = None; tbl = []
    def inline(x): return re.sub(r'\*\*(.+?)\*\*', r'<b>\1</b>', re.sub(r'`(.+?)`', r'<code>\1</code>', re.sub(r'\[(.+?)\]\((.+?)\)', r'<a href="\2">\1</a>', html.escape(x, quote=False))))
    def flush():
        if tbl:
            rows = [[c.strip() for c in r.strip('|').split('|')] for r in tbl if not re.match(r'^\|[-| ]+\|$', r)]
            out.append('<table class="grid"><tr>' + ''.join(f'<th>{inline(c)}</th>' for c in rows[0]) + '</tr>' + ''.join('<tr>' + ''.join(f'<td>{inline(c)}</td>' for c in r) + '</tr>' for r in rows[1:]) + '</table>'); tbl.clear()
    for l in t.split('\n'):
        if code is not None:
            if l.startswith('```'): out.append('<pre class="mermaid">' + html.escape('\n'.join(code)) + '</pre>'); code = None
            else: code.append(l)
            continue
        if l.startswith('```'): flush(); code = []; continue
        if l.startswith('|'): tbl.append(l); continue
        flush()
        m = re.match(r'^(#+) (.*)', l)
        if m: out.append(f'<h{len(m[1])}>{inline(m[2])}</h{len(m[1])}>')
        elif re.match(r'^(\d+\.|-) ', l): out.append(f'<p>{inline(l)}</p>')
        elif l.strip(): out.append(f'<p>{inline(l)}</p>')
    flush(); return '\n'.join(out)
def page(title, body, src): return f'<!doctype html><html lang="en"><head><meta charset="utf-8"><title>{title}</title><link rel="stylesheet" href="../design/ds.css"></head><body><main class="fw-main" style="margin:0 auto"><p class="meta">Generated from {src} on 2026-12-24 — do not edit; regenerate after changing the markdown.</p>{body}</main><script type="module">import m from "https://cdn.jsdelivr.net/npm/mermaid@11/dist/mermaid.esm.min.mjs";m.initialize({{startOnLoad:true}});</script></body></html>'
open(A + 'blueprint.html', 'w').write(page('Blueprint', md(open(A + 'blueprint.md').read()) + md(fit) + md(open(A + 'nfr.md').read()), 'blueprint.md'))
open(A + 'module-design.html', 'w').write(page('Module design', '<h1>Module design</h1>' + md(summ) + md(erd) + ''.join(md(open(A + f'modules/{m}/definition.md').read()) for m in MOD), 'the module definitions'))
