#!/usr/bin/env python3
"""model-impact.py — read a Mendix MPR v2 model straight from disk (no Mendix CLI) for bin/fast-look.sh
and bin/warm-app.sh test.

  model-impact.py inventory <app-dir> [--module M[,M2]]      pages to look at, as JSON (stdout)
  model-impact.py testflows <app-dir>                         the testflows on disk, one qualified name per line
                                                              (excluded and Marketplace ones left out)
  model-impact.py diff <base-app-dir> <head-app-dir> [--files changed.txt] [--scss-diff scss.diff --scss-root <dir>]
  model-impact.py git <project-root> <base-ref>               diff the working tree against <base-ref>
                                                              (git archive of the base model; changed files and
                                                              the SCSS diff come from git itself)

<app-dir> is the folder that holds the .mpr and mprcontents/ (project root, or app/ in the two-tree layout).

WHY. `mendix diff` refuses a model newer than the CLI (11.17.1 vs 11.17.0, field 2026-12-20), and a LOOK that re-shoots
every page after a 6-page fix costs 8x the shots it needs. This reads the .mpr Unit table (ContentsHash, ContainerID)
and the BSON of each .mxunit (stdlib only), builds page -> snippet/layout/flow references, and names the pages a
change can show on. Field run (EssentialsBank P18, 57e9bf8 -> 2db486e): 17 changed units, 6 of 52 pages to look at,
2.4 s; every finding the model moved was on those 6.

Rules (skills/fast-look.md "What --changed may skip"):
  FULL PASS (every page) when any of these changed: a layout, navigation, a menu, project or module security, system
  texts, project settings, a snippet used by more than FULL_SNIPPET pages, a JavaScript action, a widget .mpk, a theme
  file that is not SCSS (index.html, *.js, images, fonts), or an SCSS line that names no widget, no known widget
  class and no class carried by page widgets.
  Otherwise per page, tier render > interaction > action:
    render       the page unit changed; a snippet or layout it uses changed; a flow it calls from a data source (or a
                 calculated attribute of an entity it shows) reaches a changed flow; an SCSS line maps to it
    interaction  an on-change / on-enter / on-leave flow reaches a changed flow
    action       only a button flow reaches a changed flow — that is journeys, not LOOK
  must_review = render + interaction. login.html alone adds the signed-out sign-in page only (unit theme.login).
Pre-existing defects on unchanged pages are never re-found by this: the module close and the final LOOK stay full.

Exit: 0 ok · 2 usage / unreadable model.
"""
import glob, json, os, re, sqlite3, struct, subprocess, sys, tarfile, tempfile, time, uuid

FULL_SNIPPET = 5
POPUP_TYPES = ('ModalPopup', 'Popup')
DOCTYPES = {'Forms$Page': 'page', 'Forms$Snippet': 'snippet', 'Forms$Layout': 'layout', 'Microflows$Microflow': 'microflow',
            'Microflows$Nanoflow': 'nanoflow', 'DomainModels$DomainModel': 'domain', 'Enumerations$Enumeration': 'enum',
            'Menus$MenuDocument': 'menu', 'Navigation$NavigationDocument': 'navigation', 'Texts$SystemTextCollection': 'texts',
            'Settings$ProjectSettings': 'settings', 'Security$ModuleSecurity': 'security', 'Security$ProjectSecurity': 'security',
            'Forms$PageTemplate': 'template', 'Forms$BuildingBlock': 'buildingblock', 'Constants$Constant': 'constant',
            'JavaScriptActions$JavaScriptAction': 'jsaction', 'Images$ImageCollection': 'images'}
FULL_KINDS = ('layout', 'navigation', 'menu', 'security', 'texts', 'settings', 'jsaction')


# ---------- BSON (.mxunit) ----------
def _cstr(b, i):
    j = b.index(b'\x00', i)
    return b[i:j].decode('utf-8', 'replace'), j + 1


def bson(b, i=0):
    n = struct.unpack_from('<i', b, i)[0]; end = i + n; i += 4; out = {}
    while i < end - 1:
        t = b[i]; i += 1; k, i = _cstr(b, i)
        if t == 1: v = struct.unpack_from('<d', b, i)[0]; i += 8
        elif t == 2: l = struct.unpack_from('<i', b, i)[0]; v = b[i + 4:i + 4 + l - 1].decode('utf-8', 'replace'); i += 4 + l
        elif t in (3, 4):
            v, _ = bson(b, i); i += struct.unpack_from('<i', b, i)[0]
            if t == 4: v = [v[x] for x in sorted(v, key=lambda s: int(s) if s.isdigit() else 0)]
        elif t == 5:
            l = struct.unpack_from('<i', b, i)[0]; raw = b[i + 5:i + 5 + l]; i += 5 + l
            v = str(uuid.UUID(bytes_le=raw)) if l == 16 else raw.hex()
        elif t == 8: v = bool(b[i]); i += 1
        elif t in (9, 18): v = struct.unpack_from('<q', b, i)[0]; i += 8
        elif t == 10: v = None
        elif t == 16: v = struct.unpack_from('<i', b, i)[0]; i += 4
        elif t == 7: v = b[i:i + 12].hex(); i += 12
        else: raise ValueError('bson type %d' % t)
        out[k] = v
    return out, end


def strings(o):
    if isinstance(o, dict):
        for v in o.values(): yield from strings(v)
    elif isinstance(o, list):
        for v in o: yield from strings(v)
    elif isinstance(o, str): yield o


def paths(o, p=()):
    if isinstance(o, dict):
        for k, v in o.items(): yield from paths(v, p + (k,))
    elif isinstance(o, list):
        for v in o: yield from paths(v, p)
    elif isinstance(o, str): yield p, o


def items(lst):
    """Mendix BSON lists carry a leading type marker (an int): drop it."""
    return [x for x in (lst or []) if isinstance(x, dict)]


# ---------- model tree ----------
def find_mpr(app):
    m = sorted(glob.glob(os.path.join(app, '*.mpr')))
    if not m or not os.path.isdir(os.path.join(app, 'mprcontents')):
        sys.stderr.write('model-impact: no *.mpr with mprcontents/ (MPR v2) in %s\n' % app); sys.exit(2)
    return m[0]


def tree(app):
    mpr = find_mpr(app)
    con = sqlite3.connect('file:%s?mode=ro' % mpr, uri=True)
    rows = {}
    for uid, cid, cname, h in con.execute('select UnitID, ContainerID, ContainmentName, ContentsHash from Unit'):
        rows[str(uuid.UUID(bytes_le=uid))] = (str(uuid.UUID(bytes_le=cid)) if cid else None, cname, h)
    con.close()
    units = {}
    for p in glob.glob(os.path.join(app, 'mprcontents', '**', '*.mxunit'), recursive=True):
        uid = os.path.basename(p)[:-7]
        with open(p, 'rb') as f: d = bson(f.read())[0]
        c = rows.get(uid, (None, None, None))
        units[uid] = dict(type=d.get('$Type'), name=d.get('Name'), doc=d, path=p, container=c[0], hash=c[2])
    for k, u in units.items():
        m, x, n = None, u, 0
        while x and n < 40:
            if x['type'] == 'Projects$ModuleImpl': m = x; break
            x = units.get(x['container']); n += 1
        u['module'] = m['name'] if m else None
        u['appstore'] = bool(m and m['doc'].get('FromAppStore'))
        u['qname'] = (u['module'] + '.' + u['name']) if (u['module'] and u.get('name') and u['type'] != 'Projects$ModuleImpl') else (u.get('name') or u['type'])
    return units


def by_qname(units, kinds=None):
    return {u['qname']: u for u in units.values() if u['type'] in DOCTYPES and (kinds is None or DOCTYPES[u['type']] in kinds)}


def layout_of(doc):
    """Qualified name of the layout a page/layout calls (FormCall / Content.LayoutCall argument Parameter)."""
    for call in (doc.get('FormCall'), (doc.get('Content') or {}).get('LayoutCall') if isinstance(doc.get('Content'), dict) else None):
        if isinstance(call, dict):
            for a in items(call.get('Arguments')):
                p = a.get('Parameter')
                if isinstance(p, str) and p.count('.') >= 2: return '.'.join(p.split('.')[:2])
            f = call.get('Form') or call.get('Layout')
            if isinstance(f, str) and '.' in f: return f
    return None


def is_popup(units_q, page_doc):
    seen, q = set(), layout_of(page_doc)
    while q and q not in seen:
        seen.add(q); u = units_q.get(q)
        if not u: return False
        c = u['doc'].get('Content')
        if isinstance(c, dict) and c.get('LayoutType') in POPUP_TYPES: return True
        q = layout_of(u['doc'])
    return False


def widget_names(doc):
    """Widget names and features on a page or snippet: N:<name>, T:<$Type>, W:<widget id>, C:<class>."""
    out = set()
    def walk(o):
        if isinstance(o, dict):
            t = o.get('$Type', '')
            if t: out.add('T:' + t)
            if t.startswith(('Forms$', 'CustomWidgets$', 'Pages$')) and isinstance(o.get('Name'), str): out.add('N:' + o['Name'])
            if t == 'CustomWidgets$CustomWidgetType' and isinstance(o.get('WidgetId'), str): out.add('W:' + o['WidgetId'])
            ap = o.get('Appearance')
            if isinstance(ap, dict) and isinstance(ap.get('Class'), str):
                for c in ap['Class'].split(): out.add('C:' + c)
            for v in o.values(): walk(v)
        elif isinstance(o, list):
            for v in o: walk(v)
    walk(doc)
    return out


# ---------- inventory ----------
def inventory(app, modules=None):
    t0 = time.time(); U = tree(app); Q = by_qname(U)
    proj = next((u['doc'] for u in U.values() if u['type'] == 'Security$ProjectSecurity'), {})
    user_roles = {r.get('Name'): [m for m in (r.get('ModuleRoles') or []) if isinstance(m, str)] for r in items(proj.get('UserRoles'))}
    demo = {d.get('UserName'): [r for r in (d.get('UserRoles') or []) if isinstance(r, str)] for d in items(proj.get('DemoUsers'))}
    url = None
    for u in U.values():
        if u['type'] == 'Settings$ProjectSettings':
            for part in items(u['doc'].get('Settings')):
                for c in items(part.get('Configurations')):
                    if c.get('Name') == 'Default' and c.get('HttpPortNumber'): url = 'http://localhost:%s' % c['HttpPortNumber']
    pages = []
    for u in sorted(U.values(), key=lambda x: x['qname']):
        if u['type'] != 'Forms$Page' or u['doc'].get('Excluded') or u['appstore']: continue
        if modules and u['module'] not in modules: continue
        d = u['doc']
        params = [dict(name=p.get('Name'), entity=(p.get('ParameterType') or {}).get('Entity'), required=bool(p.get('IsRequired', True)))
                  for p in items(d.get('Parameters'))]
        pages.append(dict(qname=u['qname'], module=u['module'], name=u['name'], url=d.get('Url') or '',
                          params=params, popup=is_popup(Q, d),
                          roles=[r for r in (d.get('AllowedModuleRoles') or []) if isinstance(r, str)]))
    mods = sorted({u['name'] for u in U.values() if u['type'] == 'Projects$ModuleImpl' and not u['doc'].get('FromAppStore')})
    return dict(seconds=round(time.time() - t0, 2), app=os.path.basename(find_mpr(app))[:-4], modules=mods, pages=pages,
                userRoles=user_roles, demoUsers=demo, defaultUrl=url)


def testflows(app):
    return sorted(u['qname'] for u in tree(app).values() if u['type'] == 'Microflows$Testflow' and u['hash'] is not None
                  and not u['doc'].get('Excluded') and not u['appstore'])


# ---------- diff ----------
def refgraph(H):
    Q = {u['qname']: u for u in H.values() if u['type'] in DOCTYPES}
    kind = {q: DOCTYPES[u['type']] for q, u in Q.items()}
    ents = set()
    calc = {}
    for u in H.values():
        if u['type'] != 'DomainModels$DomainModel': continue
        for e in items(u['doc'].get('Entities')):
            ents.add(u['module'] + '.' + e.get('Name', ''))
            for a in items(e.get('Attributes')):
                v = a.get('Value') or {}
                if isinstance(v, dict) and isinstance(v.get('Microflow'), str): calc[v['Microflow']] = u['module'] + '.' + e['Name']
    def role(p):
        if 'DataSource' in p: return 'render'
        if any(k in ('OnChangeAction', 'OnEnterAction', 'OnLeaveAction', 'OnEnterKeyPressAction') for k in p): return 'interaction'
        if any(k in ('Action', 'OnClickAction') for k in p): return 'action'
        return 'render'
    order = ['render', 'interaction', 'action']
    refs, refrole = {}, {}
    for q, u in Q.items():
        s = set()
        if u['type'] in ('Forms$Page', 'Forms$Snippet'):
            for p, st in paths(u['doc']):
                if st in kind and kind[st] in ('microflow', 'nanoflow'):
                    r = role(p); prev = refrole.get((q, st))
                    refrole[(q, st)] = min([x for x in (r, prev) if x], key=order.index)
        for st in strings(u['doc']):
            if st in kind and st != q: s.add(st)
            elif st in ents: s.add(st)
            elif '.' in st and len(st) < 200:
                parts = st.split('.')
                if len(parts) >= 3 and '.'.join(parts[:2]) in ents: s.add('.'.join(parts[:2]))
        refs[q] = s
    return Q, kind, refs, refrole, calc


def closure(refs, kind, q, seen, depth=0):
    if q in seen or depth > 8: return
    seen.add(q)
    for r in refs.get(q, ()):
        if kind.get(r) in ('snippet', 'layout', 'microflow', 'nanoflow'): closure(refs, kind, r, seen, depth + 1)
        else: seen.add(r)


def flows_from(refs, kind, f):
    seen, todo = set(), [f]
    while todo:
        x = todo.pop()
        if x in seen: continue
        seen.add(x)
        todo += [r for r in refs.get(x, ()) if kind.get(r) in ('microflow', 'nanoflow')]
    return seen


SCSS_GRID = {'widget-datagrid', 'th', 'td', 'pagination-bar', 'widget-datagrid-grid', 'table'}
SCSS_POPUP = {'modal-dialog', 'mx-window', 'modal', 'modal-content', 'modal-body'}


def _hunks(diff_text):
    """Unified -U0 diff -> {file: [head line numbers touched]} (a pure removal counts at its head position)."""
    out, cur = {}, None
    for l in diff_text.splitlines():
        if l.startswith('+++ '):
            cur = l[4:].strip(); cur = cur[2:] if cur.startswith('b/') else cur
            out.setdefault(cur, [])
        elif l.startswith('@@') and cur:
            m = re.search(r'\+(\d+)(?:,(\d+))?', l)
            if m:
                c, d = int(m.group(1)), int(m.group(2) if m.group(2) is not None else 1)
                out[cur] += list(range(c, c + d)) if d else [max(c, 1)]
    return out


def _selector_at(lines, n):
    """(selector chain open at line n of an SCSS file, the text of line n before any '{'). 1-based."""
    stack = []
    for i, raw in enumerate(lines[:n], 1):
        t = re.sub(r'//.*$', '', raw)
        if i == n:
            return stack, (t.split('{')[0].strip() if '{' in t else t.strip())
        pre = ''
        for tok in re.findall(r'[{}]|[^{}]+', t):
            if tok == '{': stack.append(pre.strip()); pre = ''
            elif tok == '}':
                if stack: stack.pop()
                pre = ''
            else: pre = tok if not pre else pre + tok
    return stack, ''


def scss_scope(diff_text, feats, pages, popups, root):
    """Changed SCSS lines -> (pages, unmapped lines). A rule whose selector names no widget, no known widget class and no
    class carried by page widgets is unmapped (= full pass); so is a variable, mixin or function body (unknown users)."""
    hit, unmapped = set(), []
    def pages_with(f): return feats.get(f, set())
    for f, nums in _hunks(diff_text).items():
        try:
            with open(os.path.join(root, f), encoding='utf-8', errors='replace') as fh: lines = fh.read().split('\n')
        except OSError:
            unmapped.append('%s (deleted or unreadable)' % f); continue
        for n in sorted(set(nums)):
            stack, own = _selector_at(lines, n)
            if own in ('', '}', '{', '};') or own.startswith(('/*', '*')): continue   # blank, comment, a brace alone
            whole = re.sub(r'//.*$', '', lines[n - 1]).strip()
            ctx = ' '.join(stack + [whole])
            if re.search(r'@mixin|@function', ctx) or (not stack and re.match(r'^\$[\w-]+\s*:', own)) or own.startswith(('@use', '@import', '@forward')):
                unmapped.append('%s:%d %s' % (f, n, own[:80])); continue
            if re.match(r'^@media\b[^{]*$', own) and '{' in lines[n - 1] and not lines[n - 1].split('{', 1)[1].strip():
                continue                                 # a media wrapper alone: the lines inside it are judged
            names = re.findall(r'mx-name-([A-Za-z0-9_]+)', ctx)
            # a mixin call or @each list whose arguments are widget names (`@include grid-cols(orderGrid, ...)`)
            args = re.findall(r'@include\s+[\w-]+\(\s*([A-Za-z_]\w*)', whole)
            m = re.search(r'@each\s+\$\w+\s+in\s+\(([^)]*)\)', ctx)
            if m: args += [x.strip() for x in m.group(1).split(',') if x.strip()]
            if args and all(('N:' + x) in feats for x in args): names += args
            if names:
                for x in names: hit |= pages_with('N:' + x)
                continue
            cls = set(re.findall(r'\.([a-zA-Z][\w-]*)', ' '.join(stack + ([own] if '{' in lines[n - 1] or not re.match(r'^[\w-]+\s*:', own) else []))))
            if not cls or re.search(r'(^|[\s,])(body|html|:root)\b', ctx):
                unmapped.append('%s:%d %s' % (f, n, ctx[:80])); continue
            if cls & SCSS_POPUP: hit |= popups; continue
            if cls & SCSS_GRID: hit |= set().union(*[v for k, v in feats.items() if 'datagrid' in k.lower()] or [set()]); continue
            if cls & {'mx-tabcontainer', 'nav-tabs'}: hit |= pages_with('T:Forms$TabControl') | pages_with('T:Forms$TabContainer'); continue
            if cls & {'mx-listview', 'mx-listview-empty'}: hit |= pages_with('T:Forms$ListView'); continue
            own_cls = [c for c in cls if not c.startswith(('mx-', 'btn', 'form-', 'col-', 'glyphicon'))]
            known = [c for c in own_cls if ('C:' + c) in feats]
            if own_cls and len(known) == len(own_cls):
                for c in known: hit |= feats['C:' + c]
                continue
            unmapped.append('%s:%d %s' % (f, n, ctx[:80]))
    return hit & pages, unmapped


def diff(base, head, files=(), scss_diff='', scss_root=None):
    t0 = time.time(); B = tree(base); H = tree(head)
    changed, demo_only = [], []
    for k in set(B) | set(H):
        b, h = B.get(k), H.get(k)
        if b and h and b['hash'] == h['hash'] and b['hash'] is not None: continue
        if b and h:
            with open(b['path'], 'rb') as f1, open(h['path'], 'rb') as f2:
                if f1.read() == f2.read(): continue
        u = h or b
        if u['type'] in ('Projects$Folder',): continue
        if b and h and u['type'] == 'Security$ProjectSecurity' and _strip_demo(b['doc']) == _strip_demo(h['doc']):
            demo_only.append(u['qname']); continue        # demo users on/off (the per-session password dance): no page changes
        changed.append(dict(type=u['type'], kind=DOCTYPES.get(u['type'], u['type']), qname=u['qname'],
                            status='added' if not b else 'removed' if not h else 'modified', appstore=u['appstore']))
    changed.sort(key=lambda c: (c['kind'], c['qname']))
    Q, kind, refs, refrole, calc = refgraph(H)
    pagesq = sorted(q for q, u in Q.items() if u['type'] == 'Forms$Page' and not u['doc'].get('Excluded') and not u['appstore'])
    changed_q = {c['qname'] for c in changed}
    deps = {}
    for p in pagesq:
        s = set(); closure(refs, kind, p, s); s.discard(p); deps[p] = s
    full = []
    for c in changed:
        if c['kind'] in FULL_KINDS: full.append('%s %s %s' % (c['status'], c['kind'], c['qname']))
        if c['kind'] == 'snippet':
            users = [p for p in pagesq if c['qname'] in deps[p]]
            if len(users) > FULL_SNIPPET: full.append('snippet %s is used by %d pages (> %d)' % (c['qname'], len(users), FULL_SNIPPET))
    theme = [f for f in files if re.search(r'(^|/)(theme|themesource)/|\.mpk$|(^|/)widgets/|(^|/)javascriptsource/', f) and 'theme-cache' not in f]
    login, scss = False, []
    for f in theme:
        if f.endswith('login.html'): login = True
        elif f.endswith('.scss'): scss.append(f)
        else: full.append('theme/shell file %s' % f)
    feats, popups = {}, set()
    for q, u in Q.items():
        if u['type'] in ('Forms$Page', 'Forms$Snippet'):
            for x in widget_names(u['doc']): feats.setdefault(x, set()).add(q)
    # a snippet's widgets show on every page that uses the snippet
    for x, qs in list(feats.items()):
        extra = {p for p in pagesq for s in qs if kind.get(s) == 'snippet' and s in deps[p]}
        if extra: feats[x] = qs | extra
    QQ = by_qname(H)
    for p in pagesq:
        if is_popup(QQ, Q[p]['doc']): popups.add(p)
    scss_pages, unmapped = set(), []
    if scss:
        scss_pages, unmapped = scss_scope(scss_diff, feats, set(pagesq), popups, scss_root or head)
        if not scss_diff.strip(): unmapped = ['(no SCSS diff given for %s)' % ', '.join(scss)]
        full += ['unmapped SCSS: %s' % u for u in unmapped[:10]]
    ents_changed = set()
    for c in changed:
        if c['kind'] == 'domain':
            m = c['qname']
            bdoc = next((u['doc'] for u in B.values() if u['qname'] == m and u['type'] == 'DomainModels$DomainModel'), {})
            hdoc = next((u['doc'] for u in H.values() if u['qname'] == m and u['type'] == 'DomainModels$DomainModel'), {})
            mod = m.split('.')[0] if '.' in m else m
            be = {e.get('Name'): json.dumps(e, sort_keys=True, default=str) for e in items(bdoc.get('Entities'))}
            he = {e.get('Name'): json.dumps(e, sort_keys=True, default=str) for e in items(hdoc.get('Entities'))}
            for n in set(be) | set(he):
                if be.get(n) != he.get(n): ents_changed.add(mod + '.' + n)
    tier, why = {}, {}
    for p in pagesq:
        t, w = set(), []
        if p in changed_q: t.add('render'); w.append('page unit changed')
        for d in sorted(deps[p]):
            if d in changed_q and kind.get(d) in ('snippet', 'layout'): t.add('render'); w.append(kind[d] + ' ' + d)
        for (pp, f), r in refrole.items():
            if pp == p:
                hitf = flows_from(refs, kind, f) & changed_q
                if hitf: t.add(r); w.append('%s flow %s -> %s' % (r, f, ', '.join(sorted(hitf))))
        for f, e in calc.items():
            if f in changed_q and e in deps[p]: t.add('render'); w.append('calculated attribute of %s (%s)' % (e, f))
        if p in scss_pages: t.add('render'); w.append('SCSS rule maps to a widget on this page')
        tier[p] = 'render' if 'render' in t else 'interaction' if 'interaction' in t else 'action' if 'action' in t else 'none'
        if w: why[p] = w
    must = [p for p in pagesq if tier[p] in ('render', 'interaction')]
    if full: must = list(pagesq)
    return dict(seconds=round(time.time() - t0, 2), changed_units=changed, demo_users_only=demo_only, entities_changed=sorted(ents_changed),
                theme_files=theme, full_pass=full, login=login, pages=pagesq, tier=tier, why=why,
                must_review=must, skipped=len(pagesq) - len(must))


def _strip_demo(doc):
    return json.dumps({k: v for k, v in doc.items() if k not in ('DemoUsers', 'EnableDemoUsers')}, sort_keys=True, default=str)


def git_diff(root, base):
    """Base model from `git archive <base>`, head = the working tree (saved model). Changed files: git diff + untracked."""
    app = None
    for cand in ('.', 'app'):
        if glob.glob(os.path.join(root, cand, '*.mpr')) and os.path.isdir(os.path.join(root, cand, 'mprcontents')): app = cand; break
    if app is None:
        sys.stderr.write('model-impact: no MPR v2 model at %s or %s/app\n' % (root, root)); sys.exit(2)
    rel = '' if app == '.' else 'app/'
    mpr = os.path.basename(find_mpr(os.path.join(root, app)))
    def g(*a):
        return subprocess.run(['git', '-C', root] + list(a), capture_output=True, text=True).stdout
    files = sorted(set(g('diff', '--name-only', base).split() + g('ls-files', '--others', '--exclude-standard').split()))
    scss = g('diff', '-U0', base, '--', '*.scss')
    tmp = tempfile.mkdtemp(prefix='model-impact.')
    try:
        p = subprocess.run(['git', '-C', root, 'archive', '--format=tar', base, rel + mpr, rel + 'mprcontents'], capture_output=True)
        if p.returncode:
            sys.stderr.write('model-impact: git archive %s failed: %s\n' % (base, p.stderr.decode()[:200])); sys.exit(2)
        tf = tarfile.open(fileobj=__import__('io').BytesIO(p.stdout))
        for m in tf.getmembers():
            if m.name.startswith('/') or '..' in m.name.split('/'): continue
            if hasattr(tarfile, 'data_filter'): tf.extract(m, tmp, filter='data')
            else: tf.extract(m, tmp)
        r = diff(os.path.join(tmp, app), os.path.join(root, app), files, scss, root)
        r['base'] = base
        return r
    finally:
        import shutil; shutil.rmtree(tmp, ignore_errors=True)


def main(a):
    if len(a) >= 2 and a[0] == 'inventory':
        mods = None
        if '--module' in a: mods = set(a[a.index('--module') + 1].split(','))
        out = inventory(a[1], mods)
    elif len(a) >= 2 and a[0] == 'testflows':
        print('\n'.join(testflows(a[1]))); return 0
    elif len(a) >= 3 and a[0] == 'diff':
        files = []; sd = ''
        if '--files' in a:
            with open(a[a.index('--files') + 1]) as f: files = [l.strip() for l in f if l.strip()]
        if '--scss-diff' in a:
            with open(a[a.index('--scss-diff') + 1]) as f: sd = f.read()
        sr = a[a.index('--scss-root') + 1] if '--scss-root' in a else None
        out = diff(a[1], a[2], files, sd, sr)
    elif len(a) >= 3 and a[0] == 'git':
        out = git_diff(a[1], a[2])
    else:
        sys.stderr.write(__doc__); return 2
    json.dump(out, sys.stdout, indent=1, default=str); sys.stdout.write('\n')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
