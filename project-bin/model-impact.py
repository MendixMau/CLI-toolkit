#!/usr/bin/env python3
"""model-impact.py — read a Mendix MPR v2 model straight from disk (no Mendix CLI) for bin/fast-look.sh,
bin/warm-app.sh test and bin/mendix-gate.sh layout --changed.

  model-impact.py inventory <app-dir> [--module M[,M2]]      pages to look at, as JSON (stdout)
  model-impact.py testflows <app-dir>                         the testflows on disk, one qualified name per line
                                                              (excluded and Marketplace ones left out)
  model-impact.py flows-changed <app-dir> <root> <Module>|.   the own microflows, nanoflows and rules that are new or have other steps or
                                                              lines than at the module's start (`.`, `all`: than at the last layout) and are
                                                              not laid out yet (LAYOUT-LOG.tsv): name, file, steps (exit 2: cannot tell)
  model-impact.py access <app-dir> [--all]                    entities each user role can read, and access rules that lack
                                                              a condition of the entity they lead to; a report, exit 0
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
access (2026-12-27, read by skills/unhappy-path-testing.md case 3 and security-is-not-a-later-script.md): for every user
role, each rule that lets it read an entity is compared with that role's rules on the entities the rule's XPath passes
through, and, when the rule has no limit of its own, on the entities it refers to. It asks, it does not judge: a limit can be
meant to differ. It does not see: a child whose rule has another limit and only refers to the parent (--all lists those), a
child with no condition that the parent refers to (master data looks the same), an equal condition on another path to the
same entity, System entities, access given in microflows. Field run: the trial app where a judge found a contact reading answers of
unapproved inspections, 3 rules listed, 1 the leak, 2 meant; 0.8 s.
Pre-existing defects on unchanged pages are never re-found by this: the module close and the final LOOK stay full.

Exit: 0 ok · 2 usage / unreadable model.
"""
import glob, hashlib, json, os, re, sqlite3, struct, subprocess, sys, tarfile, tempfile, time, urllib.request, uuid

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


# ---------- flows-changed: which flows bin/mendix-gate.sh layout --changed lays out ----------
FLOWS = ('Microflows$Microflow', 'Microflows$Nanoflow', 'Microflows$Rule')


def graph(doc):
    """The steps of a flow and the lines between them, without places or settings: what an auto layout depends on. A person who
    moved a step, a new log text or a renamed entity gives the same graph, so that flow keeps its places."""
    out = set()
    def walk(col):
        for o in items((col or {}).get('Objects')):
            out.add((o.get('$ID'), o.get('$Type'))); walk(o.get('ObjectCollection'))
    walk(doc.get('ObjectCollection'))
    for f in items(doc.get('Flows')): out.add((f.get('$Type'), f.get('OriginPointer'), f.get('DestinationPointer'), bool(f.get('IsErrorHandler'))))
    return hashlib.sha1('\n'.join(sorted(map(repr, out))).encode()).hexdigest()[:12]


def flows_changed(app, root, module):
    """([(qualified name, file, graph)], [modules left out]). ValueError with the reason when git cannot say what changed: then
    nothing may be laid out. The base is the commit before the module's brief came (skills/module-brief.md: written first); else of the last
    layout, else of small-app mode's plan. For `all` first the last layout,
    then the newest brief. For `.` only the last layout: without one, committed flows may be proven as they are."""
    mprs = glob.glob(os.path.join(glob.escape(app), '*.mpr'))
    if len(mprs) != 1 or not os.path.isdir(os.path.join(app, 'mprcontents')): raise ValueError('not one .mpr with an mprcontents folder')
    def g(at, *a, **k):
        r = subprocess.run(['git', '-C', at] + list(a), stdout=subprocess.PIPE, stderr=subprocess.PIPE, **k)
        return r.stdout if r.returncode == 0 else None
    def one(at, *a): return (g(at, *a) or b'').decode('utf-8', 'replace').split()
    if not g(app, 'ls-tree', 'HEAD', '--', 'mprcontents/'): raise ValueError('no commit holds this model yet, so what changed is unknown')
    if g(app, 'rev-parse', '-q', '--verify', 'MERGE_HEAD'): raise ValueError('a merge is under way: the other side\'s flows look changed too')
    def rd(f):
        try:
            with open(os.path.join(root, f), encoding='utf-8', errors='replace') as h: return h.read()
        except OSError: return ''
    log = [l.split('\t') for l in rd('docs/progress/LAYOUT-LOG.tsv').splitlines()[1:]]; log = [l for l in log if len(l) >= 5]
    came = lambda *a: one(root, 'log', '--format=%H', *a)
    def start():
        c = came('--diff-filter=A', '--', *[':(icase,glob)architecture/modules/' + ('*' if module == 'all' else module) + x for x in ('/module-brief.md', '-brief.md')])
        if not c: c = came('-E', '-i', '-G^##+ Module brief.*' + ('' if module == 'all' else re.escape(module)), '--', 'architecture/build-plan.md')
        if module == 'all': c = c[:1]
        return (one(root, 'rev-parse', '-q', '--verify', c[-1] + '^') or c[-1:])[0] if c else ''
    def last():
        return log[-1][2] if log and one(root, 'rev-parse', '-q', '--verify', log[-1][2] + '^{commit}') else ''
    base = last() if module == '.' else module == 'all' and last() or start() or last() or (came('--diff-filter=A', '--', 'docs/light-plan.md') or [''])[-1]
    if not base and module == '.': raise ValueError('no earlier layout is known (docs/progress/LAYOUT-LOG.tsv)')
    if not base: raise ValueError('no start of this work is known: no module brief in git (architecture/modules/<Module>/module-brief.md) and no earlier layout')
    if not g(app, 'ls-tree', base, '--', 'mprcontents/'):      # planned before the app was there: from the app's first commit on
        base = (one(app, 'log', '--diff-filter=A', '--format=%H', '--', 'mprcontents') or [''])[-1]
        if not base: raise ValueError('no commit is known that brought the model here')
    old = g(app, 'diff', '--name-only', '--relative', '-z', base, '--', 'mprcontents'); new = g(app, 'ls-files', '--others', '--exclude-standard', '-z', '--', 'mprcontents')
    if old is None or new is None: raise ValueError('git could not list the changed model files')
    con = sqlite3.connect('file:%s?mode=ro' % urllib.request.pathname2url(os.path.abspath(mprs[0])), uri=True)
    up = {str(uuid.UUID(bytes_le=u)): str(uuid.UUID(bytes_le=c)) if c else None for u, c in con.execute('select UnitID, ContainerID from Unit')}
    con.close()
    path = lambda uid: 'mprcontents/%s/%s/%s.mxunit' % (uid[:2], uid[2:4], uid)
    def unit(uid):
        with open(os.path.join(app, path(uid)), 'rb') as f: return bson(f.read())[0]
    todo = []
    for name in sorted({x.decode() for x in (old + new).split(b'\0') if x.endswith(b'.mxunit')}):
        uid = os.path.basename(name)[:-7]
        if uid not in up or not os.path.isfile(os.path.join(app, name)): continue      # deleted, or a file the model does not use
        doc = unit(uid)
        if doc.get('$Type') not in FLOWS: continue
        m, n = up[uid], 0
        while m and n < 40:
            d = unit(m)
            if d.get('$Type') == 'Projects$ModuleImpl': break
            m = up.get(m); n += 1
        else: continue
        if not d.get('FromAppStore'): todo.append((d['Name'], m, doc['Name'], name, graph(doc)))
    if not todo: return [], []
    # one git call for every old file: a process start is what costs time on Windows
    ask = [t[3] for t in todo] + sorted({path(t[1]) for t in todo}); was = {}
    raw = g(app, 'cat-file', '--batch', input=''.join('%s:./%s\n' % (base, f) for f in ask).encode())
    if raw is None: raise ValueError('git could not read the model of ' + base[:9])
    i = 0
    for f in ask:
        e = raw.index(b'\n', i); h = raw[i:e].split(); i = e + 1
        if h[-1] == b'missing': continue
        was[f] = raw[i:i + int(h[2])]; i += int(h[2]) + 1
    done = {(l[3], l[4]) for l in log}; plan = rd('docs/progress/TEST-PLAN.md') + rd('docs/light-plan.md'); out, left = [], []
    for mod, muid, flow, name, now in todo:
        q = '%s.%s' % (mod, flow)
        if (name in was and graph(bson(was[name])[0]) == now) or (q, now) in done: continue
        # A module that is new as a whole and that no brief, test or plan names came from elsewhere: a person arranged it there.
        if (path(muid) not in was and mod.lower() != module.lower() and not glob.glob(os.path.join(glob.escape(root), 'architecture', 'modules', glob.escape(mod) + '*'))
                and not re.search(r'(?<!\w)%s(?!\w)' % re.escape(mod), plan)):
            if mod not in left: left.append(mod)
            continue
        out.append((q, name, now))
    return out, left


# ---------- access: what each role can read, and a rule that misses its parent's condition ----------
# Conditions are kept as clauses that must all hold; a clause is a set of alternatives (key, operator, value, lists). The key
# names the last entity of the path, not the way to it, so two different ways to one entity count as the same condition.
# lists = the to-many steps the path took, by position in the text: every path through a list is its own "there is one", so two
# conditions hold for the same record only when they share that step ([A[x]/y], not [A/x][A/y]).
_XP = re.compile(r"""\s*(?:('(?:[^'])*'|"(?:[^"])*")|(\[%.*?%\])|(!=|<=|>=|[=<>/\[\](),|+*])|(-?\d+(?:\.\d+)?(?![\w.]))|([A-Za-z_][\w.-]*))""")


MOST, TRIES = 256, 20000      # clauses kept per rule (also the depth of fits), and steps spent on one comparison


def xpath_clauses(text, entity, many=lambda *step: True):
    """(clauses, {entity a positive path passes through: the lists on the way}) of an access rule's XPath. ValueError when it cannot be read."""
    toks, i, text = [], 0, text.strip()
    while i < len(text):
        m = _XP.match(text, i)
        if not m: raise ValueError('cannot read "%s"' % text[i:i + 30])
        q, tok, op, num, name = m.groups(); i = m.end()
        if q is not None: toks.append(('v', q[1:-1]))
        elif tok or num: toks.append(('v', tok or num))
        else: toks.append(('o', op) if op else ('n', name))
    toks.append(('e', '')); pos = [0]; seen = {}

    def peek(k=0): return toks[min(pos[0] + k, len(toks) - 1)]
    def eat(v):
        if peek()[1] != v or peek()[0] == 'v': raise ValueError('expected "%s", got "%s"' % (v, peek()[1]))
        pos[0] += 1
    def word(v): return peek() == ('n', v)
    def anyof(a, b):                                                # (A and B) or C = (A or C) and (B or C)
        if len(a) * len(b) > MOST: raise ValueError('too many alternatives')
        return [x | y for x in a for y in b]

    def expr(ctx, pol):
        c = conj(ctx, pol)
        while word('or'): pos[0] += 1; c = anyof(c, conj(ctx, pol))
        return c

    def conj(ctx, pol):
        c = comp(ctx, pol)
        while word('and'): pos[0] += 1; c = c + comp(ctx, pol)
        return c

    def comp(ctx, pol):
        if peek() == ('o', '('):
            pos[0] += 1; c = expr(ctx, pol); eat(')'); return c
        if word('not') and peek(1) == ('o', '('):
            pos[0] += 2; c = expr(ctx, False); eat(')')
            flat = [next(iter(x)) for x in c if len(x) == 1]
            if len(c) == len(flat) == 1 and flat[0][1] in ('=', '!='):   # not(A = 'x') is A != 'x'; on a path through a list it is not
                k, o, v, _ = flat[0]
                if k.split('.')[:2] == ctx[0].split('.'): return [frozenset([(k, '!=' if o == '=' else '=', v, ctx[1])])]
            return [frozenset([('not(%s)' % ' and '.join(sorted(show(x) for x in c)), '', '', ctx[1])])]
        key, extra, way = operand(ctx, pol)
        if peek()[0] == 'o' and peek()[1] in ('=', '!=', '<', '>', '<=', '>='):
            o = peek()[1]; pos[0] += 1; val, more, way2 = operand(ctx, pol)
            return extra + more + [frozenset([(key, o, val, max(way, way2, key=len))])]
        if key.startswith('~'): return extra + [frozenset([(key[1:], 'exists', '', way)])]
        return extra + [frozenset([(key, '=', 'true', way)])]

    def operand(ctx, pol):
        kind, v = peek()
        if kind == 'v': pos[0] += 1; return v, [], ctx[1]
        if kind != 'n': raise ValueError('unexpected "%s"' % v)
        if peek(1) == ('o', '('):                                       # a function: true(), contains(Name, 'x')
            pos[0] += 2; args, extra, way = [], [], ctx[1]
            while peek() != ('o', ')'):
                a, e, w = operand(ctx, pol); args.append(a); extra += e; way = max(way, w, key=len)
                if peek() == ('o', ','): pos[0] += 1
            pos[0] += 1
            return (v if v in ('true', 'false') else '%s(%s)' % (v, ', '.join(args))), extra, way
        if v == 'empty': pos[0] += 1; return v, [], ctx[1]
        (cur, way), extra, last, key, back = ctx, [], None, None, False
        while True:
            kind, v = peek()
            if kind != 'n': raise ValueError('unexpected "%s" in a path' % v)
            pos[0] += 1
            if '.' not in v: key = last if v == 'id' and last else cur + '.' + v      # Assoc/Entity/id = X is Assoc = X
            elif last and key == last:                                                # association, then its entity
                if many(cur, last, back): way += (pos[0],)
                cur, key = v, '~' + v
                if pol: seen.setdefault(v, set()).add(way)
            else: last = key = v; back = False
            while peek() == ('o', '['):
                pos[0] += 1
                if word('reversed'): back = True; pos[0] += 1; eat('('); eat(')')
                else: extra += expr((cur, way), pol)
                eat(']')
            if peek() != ('o', '/'): return key, extra, way
            pos[0] += 1

    out = []
    while peek()[0] != 'e': eat('['); out += expr((entity, ()), True); eat(']')
    seen.pop(entity, None)
    return out, seen


def show(clause):
    return ' or '.join(sorted({' '.join(x for x in a[:3] if x) for a in clause}))


def covers(child, parent):
    """True when a child clause is as strict as the parent's: each of its alternatives satisfies one of the parent's."""
    return all(any(a[:3] == b[:3] or (a[0] == b[0] and a[1] == '=' and b[1] == '!=' and a[2] != b[2]) for b in parent) for a in child)


def shared(x, y):
    n = 0
    while n < min(len(x), len(y)) and x[n] == y[n]: n += 1
    return n


def fits(case, limit, way, left, got=()):
    """True when the conditions of one case hold together for one record of the limited entity, reached over the lists in way."""
    if not limit: return True
    left[0] -= len(case) * len(limit[0]) * (len(got) + 1)
    if left[0] < 0: raise OverflowError
    return any(covers([a], [b]) and shared(a[3], way) == min(len(a[3]), len(way))
               and all(shared(a[3], a2[3]) >= min(len(a[3]), len(a2[3]), len(way) + shared(b[3], b2[3])) for a2, b2 in got if shared(b[3], b2[3]))
               and fits(case, limit[1:], way, left, got + ((a, b),)) for a in case for b in limit[0])


def together(clauses, limits, ways):
    """True when every case in which the child rule holds satisfies one whole rule of the limited entity.
    OverflowError when that takes more than TRIES steps: the caller names the rule, it never passes it."""
    cases, left = {frozenset()}, [TRIES]
    for c in clauses:
        cases = {d | n for d in cases for n in ([d] if d & c else [frozenset([a]) for a in c])}
        left[0] -= len(cases)
        if left[0] < 0: raise OverflowError
    return all(any(fits(case, l, w, left) for l in limits for w in ways) for case in cases)


SPLIT = 'conditions in separate brackets over a list: may hold for different records'


def access(app):
    U = tree(app); ents, by_id, links, notes, up, assoc = {}, {}, [], [], {}, {}
    proj = next((u['doc'] for u in U.values() if u['type'] == 'Security$ProjectSecurity'), {})
    dms = [u for u in U.values() if u['type'] == 'DomainModels$DomainModel']
    for u in dms:
        for e in items(u['doc'].get('Entities')):
            q = by_id[e['$ID']] = '%s.%s' % (u['module'], e['Name']); up[q] = (e.get('MaybeGeneralization') or {}).get('Generalization')
    for u in dms:
        for a in items(u['doc'].get('Associations')) + items(u['doc'].get('CrossAssociations')):
            x, y = by_id.get(a.get('ParentPointer')), a.get('Child') or by_id.get(a.get('ChildPointer'))
            links.append((x, y)); assoc['%s.%s' % (u['module'], a['Name'])] = (x, a.get('Type') == 'Reference', a.get('Owner') == 'Both')

    def many(entity, name, back):
        """Can this step reach more than one record? Not from the owner of a reference, nor over a one-to-one."""
        if name not in assoc: return name not in ('System.owner', 'System.changedBy')
        owner, single, both = assoc[name]
        while entity and entity != owner: entity = up.get(entity)
        return not (single and (both or (entity and not back)))

    for u in dms:
        for e in items(u['doc'].get('Entities')):
            q = by_id[e['$ID']]; g = e.get('MaybeGeneralization') or {}
            ents[q] = dict(own=not u['appstore'], persistable=g.get('Persistable', True), rules=[])
            for n, r in enumerate(items(e.get('AccessRules'))):
                rights = [r.get('DefaultMemberAccessRights')] + [m.get('AccessRights') for m in items(r.get('MemberAccesses'))]
                if not any(x in ('ReadOnly', 'ReadWrite') for x in rights): continue
                x = r.get('XPathConstraint') or ''
                try: cl, via = xpath_clauses(x, q, many)
                except ValueError as err: cl, via = None, {}; notes.append('NOT READ, compare by hand: %s rule %d: %s' % (q, n + 1, err))
                ents[q]['rules'].append(dict(n=n + 1, roles={m for m in r.get('AllowedModuleRoles') or [] if isinstance(m, str)}, clauses=cl, via=via))

    def stored(q, n=0):
        e = ents.get(q)
        if e is None or n > 20: return True                             # System entities are stored
        return stored(up[q], n + 1) if up[q] else bool(e['persistable'])

    roles = {r['Name']: {m for m in r.get('ModuleRoles') or [] if isinstance(m, str)} for r in items(proj.get('UserRoles'))}
    reads, found, closed = {}, {}, {}
    for role, mods in sorted(roles.items()):
        mine = lambda q: [r for r in ents.get(q, {}).get('rules', []) if r['roles'] & mods]
        reads[role] = sorted(q for q, e in ents.items() if stored(q) and mine(q))
        for q in reads[role]:
            if not ents[q]['own']: continue
            for r in mine(q):
                if r['clauses'] is None: continue
                loose = not any(all(not a[0].startswith('not(') for a in k) for k in r['clauses'])   # no limit of its own
                for p in sorted(set(r['via']) | {b for a, b in links if a == q and b and b != q}):
                    limits = mine(p); near = p in r['via'] or loose
                    if not limits and near and p in ents: closed.setdefault(p, set()).add(role)
                    if not limits or any(not l['clauses'] for l in limits): continue   # not readable, not limited, or not read
                    try:
                        if together(r['clauses'], [l['clauses'] for l in limits], r['via'].get(p) or {()}): continue
                        known = True
                    except OverflowError:
                        known = False; x = 'Not compared, too many alternatives, do it by hand: %s rule %d with %s' % (q, r['n'], p)
                        if x not in notes: notes.append(x)
                    miss = min(([c for c in l['clauses'] if not any(covers(k, c) for k in r['clauses'])] for l in limits), key=len)
                    for c in [show(c) for c in miss] or [SPLIT] * known:
                        f = found.setdefault((q, r['n'], c), dict(roles=set(), parents=set(), shown=False))
                        f['roles'].add(role); f['parents'].add(p)
                        # a rule that only refers to the limited entity and has a limit of its own is mostly right: --all shows it
                        f['shown'] |= near
    if closed: notes.append('Not compared, the role cannot read the entity a rule leads to: ' + ', '.join('%s (%s)' % (p, ', '.join(sorted(x))) for p, x in sorted(closed.items())))
    reads = {role: [q + ('' if ents[q]['own'] else ' (Marketplace)') for q in qs] for role, qs in reads.items()}
    return reads, found, notes


def access_report(app, every=False):
    reads, found, notes = access(app)
    print('Stored entities each user role can read, for the read-by-id test (its M; System entities are not listed, add them by hand):')
    for role, qs in reads.items(): print('  %s: %d: %s' % (role, len(qs), ', '.join(qs) or 'none'))
    out = {k: f for k, f in found.items() if every or f['shown']}
    print('\nAccess rules that lack a condition of an entity they lead to: %d. Ask of each: is it meant?' % len(out))
    for (q, n, c), f in sorted(out.items()):
        print('  %s rule %d (%s)%s: %s' % (q, n, ', '.join(sorted(f['roles'])), '' if c == SPLIT else ' lacks', c))
        print('      set on ' + ', '.join(sorted(f['parents'])))
    if len(out) < len(found): print('  %d more where the rule has a limit of its own and only refers to the entity: --all' % (len(found) - len(out)))
    for x in notes: print('  ' + x)
    print('  Never listed, also with --all: an entity that a limited entity refers to, when its own rule has no condition, does not lead there,'
          ' or only inside not(); rules on Marketplace entities; what microflows hand out.')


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
    elif len(a) == 4 and a[0] == 'flows-changed':
        try: found, left = flows_changed(*a[1:])
        except (ValueError, KeyError, IndexError, struct.error, OSError, sqlite3.Error) as e:
            sys.stderr.write('%s\n' % e); return 2
        if left: sys.stderr.write('layout: left alone: %s: new as a whole and named by no module brief or test plan (imported?)\n' % ', '.join(left))
        for f in found: print('\t'.join(f))
        return 0
    elif len(a) >= 2 and a[0] == 'access':
        access_report(a[1], '--all' in a); return 0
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
