#!/usr/bin/env python3
"""fast-look-packet.py — the review packet a fast-look capture hands to the reviewer, and the LOOK report built from
the reviewer's verdicts (bin/fast-look.sh steps 5 and 6; skills/fast-look.md).

  fast-look-packet.py groups <results.jsonl>                    flags grouped by (check, page): JSON on stdout
  fast-look-packet.py packet <run-dir> --module M --inventory <inventory.json> [--impact <impact.json>]
        -> <run-dir>/<M>/PACKET.md   reviewer brief (with the severity scale), tiles to read, flag groups, NOT DONE pages
           <run-dir>/<M>/VERDICTS.md the form the reviewer fills (one section per page)
           <run-dir>/<M>/page-checks.txt the "Page checks" section on its own (fast-look.sh prints it)
  fast-look-packet.py report <run-dir> --module M --root <project-root> [--date YYYY-MM-DD]
        -> design/ui-reviews/ui-review-<M>-fast-<date>.html, the module's LOOK report in the shape the look obligation
           reads (bin/lib/obligation-check.sh): "N of M pages" headline, VALID AT, Reviewer, PROOF-OF-LOOK @1280 and
           @390 per page, WIREFRAME-MATCH per page, NOT DONE per page not shot, Open totals counted from the findings.

`report` refuses (exit 1, nothing written) when: a module page was not shot (no recipe, no role, refused) and the
register does not waive it (`Waived obligation look/<Module.Page>: <reason>`) — a fast report never covers fewer pages
than a hand LOOK; a shot page has no verdict section or no WIREFRAME-MATCH line; the
Reviewer line is missing or names the lead or a builder, whatever else it says (the visual round wants an independent reviewer); the capture was
taken on an uncommitted model or on another commit than HEAD (its shots could not prove the VALID AT stamp); the run
was a --changed run (a changed-only packet never discharges a module: pre-existing defects on unchanged pages are
never re-found, E5). The page checks (accessibility, title and H1, demo data) never refuse it. Exit: 0 ok · 1 refused · 2 usage.
"""
import collections, datetime, glob, html, json, os, re, subprocess, sys

SEVERITY = """Severity (use the LOWER level when unsure; a P1 names what the user cannot do):
  P1  blocks the task or shows wrong data: an error box, a control the task needs missing or unreachable, wrong or
      garbled values, text unreadable at a width, a page that does not open for a role that needs it.
  P2  the user can finish, but it looks broken or departs from the design: a clipped or cut column, badge or label,
      sideways page scroll, words broken mid-word, a region the wireframe shows missing (a structural divergence),
      two date formats, an empty list with no empty-state sentence.
  P3  polish: spacing, alignment, a pager on a one-page list, wording, colour or weight inconsistency.
  Page checks (accessibility, title and H1, demo data): a P-line only when it harms a user you can name; the script
  lists the page in the report either way. Demo data too thin to do the page's task: P1 on a role's main task page,
  P2 elsewhere. A page is graded once, at its highest severity.
  Not a finding: demo data that differs from the wireframe's, an intentional divergence already accepted in PROJECT.md."""


def read_jsonl(p):
    with open(p, encoding='utf-8') as f:
        return [json.loads(l) for l in f if l.strip()]


def axe_text(b):
    return '%s (%s) x%d: %s' % (b['id'], b['impact'], b['n'], ', '.join(b['where']))


def page_checks(allrows, pages, inv):
    """The report-only section, as lines: accessibility, page title and H1, demo data. `pages` is the denominator (every
    page asked for). One visit that failed, did not finish loading or landed elsewhere makes its page UNMEASURED, with the
    role: another role's good visit does not speak for it. allrows: every module, for a title two pages share."""
    ok = collections.OrderedDict((q, []) for q in pages)
    lost = collections.defaultdict(list)
    titles = collections.defaultdict(set)
    # a page with a required parameter shows one record: one contact or no extension on it says nothing about the data
    record = {p['qname'] for p in inv['pages'] if any(x.get('required') for x in p.get('params') or [])}
    for r in allrows:
        why = 'failed (%s)' % r['fail'][:80] if r.get('fail') else 'landed on %s' % r['wrongPage'] if r.get('wrongPage') else \
              'landed on the sign-in page' if 'landed on sign-in' in (r.get('refused') or '') else \
              'was not done loading' if r.get('readyTimeout') else None
        if why and r['page'] in ok:
            w = 'the visit as %s %s' % (r.get('role', '?'), why)
            if w not in lost[r['page']]: lost[r['page']].append(w)
        if not r.get('ok') or r.get('wrongPage'): continue
        c = r.get('check') or {}
        if c.get('title') and not c.get('dialog'): titles[c['title']].add(r['page'])
        if r['page'] in ok: ok[r['page']].append(r)

    def section(name, measured, why, hits, word='with a problem'):
        n = len(pages); m = len(measured); out = []
        one = len(set(why.values())) == 1   # one reason for every page: no list
        if not m: out.append('%s: UNMEASURED on all %d pages%s' % (name, n, ': ' + list(why.values())[0] if one else ''))
        else: out.append('%s: %d of %d pages measured, %d %s' % (name, m, n, len(hits), word))
        out += ['  - %s: %s' % (q, '; '.join(h)) for q, h in hits.items()]
        if m or not one:
            by = collections.OrderedDict()
            for q, w in why.items(): by.setdefault(w, []).append(q)
            out += ['  - UNMEASURED %s: %s' % (', '.join(qs), w) for w, qs in by.items()]
        return out

    def split(has, reason):
        why = collections.OrderedDict((q, '; '.join(lost[q]) if lost.get(q) else 'not shot' if not rs else reason(rs))
                                      for q, rs in ok.items() if lost.get(q) or not rs or not has(rs))
        return [q for q in ok if q not in why], why

    # accessibility: axe runs once per page and role, at the first width; each run it made has to have measured. A role that
    # was refused the page has no run and does not count against it
    ax = lambda rs: [r['axe'] for r in rs if r.get('axe')]
    m, why = split(lambda rs: ax(rs) and all(a.get('rules') for a in ax(rs)),
                   lambda rs: next((a['why'] for a in ax(rs) if a.get('why')), 'this capture has no accessibility run'))
    hits = collections.OrderedDict()
    for q, rs in ok.items():
        t = list(collections.OrderedDict.fromkeys(axe_text(b) for a in ax(rs) for b in a.get('bad') or []))
        # an empty label text still draws an empty <label for=...>, which axe passes: dom-check's own label test sees it
        lab = sorted({x for r in rs for x in ((r.get('check') or {}).get('flags') or {}).get('unlabeled', [])})
        if lab: t.append('field without a label: ' + ', '.join(lab[:4]))
        if t: hits[q] = t
    L = section('Accessibility (axe, WCAG 2.1 A and AA, serious or critical)', m, why, hits)
    own = [q for q, rs in ok.items() if any(a.get('widget') for a in ax(rs))]
    if own: L.append("  - left out, Mendix's own: the empty Data grid 2 breaks aria-required-children on %d page(s)" % len(own))

    old = lambda rs: 'this capture predates the check'
    m, why = split(lambda rs: all('title' in (r.get('check') or {}) for r in rs), old)
    hits = collections.OrderedDict()
    for q, rs in ok.items():
        t = []
        for k, label in (('pageTitle', 'title'), ('h1', 'H1')):
            s = list(collections.OrderedDict.fromkeys(x for r in rs for x in ((r.get('check') or {}).get('flags') or {}).get(k, [])))
            if s: t.append('%s: %s' % (label, ' / '.join(s[:3])))
        for title in sorted({r['check']['title'] for r in rs if (r.get('check') or {}).get('title') and not r['check'].get('dialog')}):
            others = sorted(titles[title] - {q})
            # the app's name comes first in every tab title ("App - Orders"): a page showing only that has no title set
            # so it has to be the start of most other titles, 3 at least: "Orders" beside "Orders - archive" is a real title
            pre = sum(1 for x in titles if re.match(re.escape(title) + r'\s+[-|\u2013\u2014]\s', x))
            if pre > 2 and pre * 2 > len(titles) - 1: t.append('title: only the app\'s name, "%s"' % title)
            elif others and not any(x.startswith('title') for x in t): t.append('title: "%s" is also the title of %s' % (title, ', '.join(others[:3])))
        if t: hits[q] = t
    L += section('Page title and H1', m, why, hits)

    m, why = split(lambda rs: all((r.get('check') or {}).get('lists') is not None for r in rs), old)
    hits = collections.OrderedDict()
    for q, rs in ok.items():
        t = list(collections.OrderedDict.fromkeys(x for r in rs for x in ((r.get('check') or {}).get('flags') or {}).get('fakeData', [])))[:4]
        t = ['reads as filler: ' + ' / '.join(t)] if t else []
        most = collections.OrderedDict()
        for r in rs:
            for l in (r.get('check') or {}).get('lists') or []: most[l['name']] = max(most.get(l['name'], 0), l['items'])
        if q not in record: t += ['%s: %s' % (label, ', '.join(k for k, v in most.items() if v == n)) for n, label in ((0, 'no rows'), (1, '1 row')) if n in most.values()]
        if t: hits[q] = t
    return L + section('Demo data (lists with 0 or 1 rows for every role shot, filler text)', m, why, hits, 'to check')


def groups(rows):
    """(check, page) -> widths, roles, visits, samples. The unit of review: one defect echoes over widths and roles."""
    g = collections.OrderedDict()
    for r in rows:
        flags = dict((r.get('check') or {}).get('flags') or {})
        bad = (r.get('axe') or {}).get('bad')
        if bad: flags['axe'] = [axe_text(b) for b in bad]
        if r.get('wrongPage'): flags = dict(wrongPage=[r['wrongPage']])   # the other flags are about that page, not this one
        for k, v in sorted(flags.items()):
            x = g.setdefault((k, r['page']), dict(check=k, page=r['page'], widths=set(), roles=set(), visits=0, samples=[]))
            x['widths'].add(r['w']); x['roles'].add(r.get('role', '')); x['visits'] += 1
            for s in v:
                if len(x['samples']) < 3 and s not in x['samples']: x['samples'].append(s)
    out = []
    for (k, p), x in sorted(g.items()):
        out.append(dict(check=k, page=p, widths=sorted(x['widths']), roles=sorted(x['roles']), visits=x['visits'], samples=x['samples']))
    return out


def counts(rows):
    c = collections.Counter('ok' if r.get('ok') else 'refused' if r.get('refused') else 'fail' if r.get('fail') else
                            'norecipe' if r.get('norecipe') else 'other' for r in rows)
    return dict(c)


def git(root, *a):
    return subprocess.run(['git', '-C', root] + list(a), capture_output=True, text=True).stdout.strip()


def packet(run, mod, inv_path, impact_path=None):
    inv = json.load(open(inv_path, encoding='utf-8'))
    allrows = read_jsonl(os.path.join(run, 'results.jsonl'))
    rows = [r for r in allrows if r.get('module') == mod]
    meta = json.load(open(os.path.join(run, 'meta.json'), encoding='utf-8')) if os.path.exists(os.path.join(run, 'meta.json')) else {}
    tiles = []
    ti = os.path.join(run, 'tiles', 'INDEX.json')
    if os.path.exists(ti):
        tiles = [t for t in json.load(open(ti, encoding='utf-8'))['tiles'] if t['page'].split('.')[0] == mod]
    want = meta.get('pages') or []
    module_pages = [p['qname'] for p in inv['pages'] if p['module'] == mod]
    asked = [q for q in want if q.split('.')[0] == mod] or module_pages
    shot = sorted({r['page'] for r in rows if r.get('ok')})
    notdone = []
    for q in asked:
        if q in shot: continue
        why = next((r.get('norecipe') or r.get('refused') or r.get('fail') for r in rows if r['page'] == q and not r.get('ok')), 'not reached')
        notdone.append((q, why))
    fl = groups(rows)
    impact = json.load(open(impact_path, encoding='utf-8')) if impact_path and os.path.exists(impact_path) else None
    d = os.path.join(run, mod); os.makedirs(d, exist_ok=True)
    wf = any(t.get('wireframe') for t in tiles)
    L = ['# Fast-look review packet — %s' % mod, '',
         '%d of %d pages shot (%s) at %s, roles %s; capture %s on commit %s%s.' % (
             len(shot), len(asked), 'changed pages only' if meta.get('changed') else 'every page of the module',
             ','.join(str(w) for w in meta.get('widths', [])), ','.join(meta.get('roles', [])), meta.get('at', '?'),
             meta.get('commit', '?'), ' (MODEL UNCOMMITTED)' if meta.get('dirty') else ''), '',
         '## Your job (reviewer: you did not build these pages)', '',
         'Read every tile below (one image per page and role: wireframe 1280 | built 1280 on top, wireframe 390 | built 390 |',
         'built 900 below). For each page ask: is it logical, does it look right, does it match the wireframe? Then check',
         'each flag group: confirm it on the tile (a finding) or dismiss it in one line. Write your verdicts into',
         '`design/ui-reviews/fast-look/%s/%s/VERDICTS.md` (the form is already there), then the lead runs `bin/fast-look.sh report %s`.' % (os.path.basename(os.path.normpath(run)), mod, mod),
         'Full-size shots are under `shots/<role>/%s/` when a tile is too small to judge.' % mod, '',
         SEVERITY, '',
         'Budget: about 1 minute for the module. The flags are a mechanical first pass; wording, style',
         'consistency, wireframe divergence, links and data logic are yours alone.', '',
         '## Tiles (%d)' % len(tiles), '']
    L += ['- `%s`%s' % (os.path.join('tiles', t['file']), '' if t.get('wireframe') else ' (no wireframe)') for t in tiles]
    checks = page_checks(allrows, asked, inv)
    with open(os.path.join(d, 'page-checks.txt'), 'w', encoding='utf-8') as f: f.write('\n'.join(checks) + '\n')
    L += ['', '## Page checks (report only: they never hold the module)', ''] + [l if l.startswith('  ') else '- ' + l for l in checks]
    L += ['', '## dom-check flags, grouped by check and page (%d groups)' % len(fl), '']
    if fl:
        L += ['| check | page | widths | roles | visits | e.g. |', '|---|---|---|---|---|---|']
        L += ['| %s | %s | %s | %s | %d | %s |' % (g['check'], g['page'], ','.join(map(str, g['widths'])), ','.join(g['roles']), g['visits'],
                                                 '; '.join(s.replace('|', '/') for s in g['samples'])[:160]) for g in fl]
    else:
        L += ['none']
    if notdone:
        L += ['', '## NOT DONE (%d) — not shot; the report lists each' % len(notdone), '']
        L += ['- %s — %s' % (q, w) for q, w in notdone]
    if impact:
        L += ['', '## Why these pages (model impact against %s)' % impact.get('base', '?'), '']
        if impact.get('full_pass'): L += ['Full pass: ' + '; '.join(impact['full_pass'][:6])]
        L += ['- %s: %s' % (q, '; '.join(impact.get('why', {}).get(q, ['full pass']))) for q in asked]
    with open(os.path.join(d, 'PACKET.md'), 'w', encoding='utf-8') as f: f.write('\n'.join(L) + '\n')
    V = ['# Verdicts — %s' % mod, '',
         'Reviewer: <your agent name, e.g. review-agent; not the lead and not a build agent>', '',
         '<!-- One section per page. Keep the WIREFRAME-MATCH line: "match (sections 7 of 7)", the sections of the wireframe found on',
         '     the page of the sections it has, "diverges: <what is structurally different>" or',
         '     "no wireframe". One line per finding: "- P1|P2|P3 <width or role>: <what is wrong>". Close a flag group with',
         '     "- flag <check>: false — <why>" when the tile shows it is not a defect. No findings = no "- P" lines. -->', '']
    for q in shot:
        has_wf = any(t.get('wireframe') for t in tiles if t['page'] == q)
        V += ['## %s' % q, 'WIREFRAME-MATCH: %s = %s' % (q, '' if has_wf else 'no wireframe'), '']
    with open(os.path.join(d, 'VERDICTS.md'), 'w', encoding='utf-8') as f: f.write('\n'.join(V) + '\n')
    print(json.dumps(dict(module=mod, shot=len(shot), asked=len(asked), notdone=len(notdone), flagGroups=len(fl), tiles=len(tiles), wireframes=wf)))
    return 0


FIND = re.compile(r'^\s*-\s*(P[123])\b\s*([^:]*):\s*(.+)$')


def parse_verdicts(text):
    reviewer, cur, pages = None, None, collections.OrderedDict()
    for l in text.splitlines():
        m = re.match(r'^\s*Reviewer:\s*(.+)$', l)
        if m and not reviewer: reviewer = m.group(1).strip(); continue
        m = re.match(r'^##\s+([A-Za-z0-9_]+\.[A-Za-z0-9_]+)\s*$', l)
        if m: cur = pages.setdefault(m.group(1), dict(wfm=None, findings=[], dismissed=[])); continue
        if cur is None: continue
        m = re.match(r'^\s*WIREFRAME-MATCH:\s*[A-Za-z0-9_.]+\s*=\s*(.*)$', l)
        if m: cur['wfm'] = m.group(1).strip() or None; continue
        m = FIND.match(l)
        if m: cur['findings'].append((m.group(1), m.group(2).strip(), m.group(3).strip())); continue
        m = re.match(r'^\s*-\s*flag\s+(\w+)\s*:\s*false\b\s*(.*)$', l, re.I)
        if m: cur['dismissed'].append((m.group(1), m.group(2).strip(' —-')))
    return reviewer, pages


def register_page_waivers(root):
    """`Waived obligation look/<Module.Page>: <reason>` lines (bin/gate-check.sh --waive look/<Module.Page>)."""
    out = {}
    for reg in ('PROJECT.md', os.path.join('app', 'PROJECT.md')):
        try: text = open(os.path.join(root, reg), encoding='utf-8').read()
        except OSError: continue
        for m in re.finditer(r'Waived obligation look/([A-Za-z0-9_]+\.[A-Za-z0-9_]+)\s*:?\s*(.*)', text, re.I):
            out[m.group(1)] = m.group(2).strip().rstrip('|').strip() or 'waived'
    return out


def report(run, mod, root, date=None):
    meta = json.load(open(os.path.join(run, 'meta.json'), encoding='utf-8'))
    vf = os.path.join(run, mod, 'VERDICTS.md')
    if not os.path.exists(vf): sys.stderr.write('fast-look report: no %s — run the capture first\n' % vf); return 1
    reviewer, pages = parse_verdicts(open(vf, encoding='utf-8').read())
    allrows = read_jsonl(os.path.join(run, 'results.jsonl'))
    rows = [r for r in allrows if r.get('module') == mod]
    inv = json.load(open(os.path.join(run, 'inventory.json'), encoding='utf-8'))
    module_pages = [p['qname'] for p in inv['pages'] if p['module'] == mod]
    shot = sorted({r['page'] for r in rows if r.get('ok')})
    errs = []
    if meta.get('changed'): errs.append('this was a --changed run: a changed-only packet never discharges a module LOOK (run bin/fast-look.sh %s)' % mod)
    if not reviewer or '<' in reviewer: errs.append('no Reviewer: line (who reviewed; the visual round wants a reviewer that did not build %s)' % mod)
    elif re.search(r'\b(lead|builder|build[- ]?agent|mdl[- ]?agent|main session|same agent|myself|self)\b', reviewer, re.I):
        # No escape text: "the lead — did not build X" is still the lead (review of #93). The reviewer is a separate agent.
        errs.append('the Reviewer line names the lead or a builder: "%s" — dispatch a reviewer agent that did not build the pages' % reviewer)
    for q in shot:
        v = pages.get(q)
        if not v: errs.append('no verdict section for %s' % q)
        elif not v['wfm']: errs.append('no WIREFRAME-MATCH value for %s (match (sections N of N) | diverges: <what> | no wireframe)' % q)
    # Every module page a hand LOOK would open is owed here too: a page the capture did not reach (no recipe, no role,
    # refused, failed) holds the report unless the register waives that page (review of #93).
    shot_set = set(shot)
    waived = register_page_waivers(root)
    for q in module_pages:
        if q in shot_set or q in waived: continue
        why = next((r.get('norecipe') or r.get('refused') or r.get('fail') for r in rows if r['page'] == q and not r.get('ok')), None) or 'not reached by the capture'
        errs.append('%s not looked at (%s): add its recipe to tests/look-recipes.json (steps: go/row/first/click/tab/page, '
                    'bin/look-capture.js header) and capture again, or waive the page: '
                    'bin/gate-check.sh --waive look/%s --reason "..." <project>' % (q, why, q))
    head = git(root, 'rev-parse', '--short', 'HEAD')
    if meta.get('dirty'): errs.append('the capture ran on an uncommitted model: commit the model, capture again, review, report')
    elif head and meta.get('commit') and not head.startswith(meta['commit'][:7]) and not meta['commit'].startswith(head):
        changed = git(root, 'log', '--format=%h', '%s..HEAD' % meta['commit'], '--', '*.mpr', 'mprcontents', '*/mprcontents/*', 'theme', 'themesource', 'app/theme', 'app/themesource')
        if changed: errs.append('the model or theme changed after the capture (%s..HEAD: %s): capture again' % (meta['commit'], ' '.join(changed.split()[:5])))
    if errs:
        sys.stderr.write('fast-look report: refused for %s:\n  - %s\n' % (mod, '\n  - '.join(errs))); return 1
    stamp = meta['commit']
    date = date or datetime.date.today().isoformat()
    out = os.path.join(root, 'design', 'ui-reviews', 'ui-review-%s-fast-%s.html' % (mod, date))
    rel = os.path.relpath(run, os.path.dirname(out)).replace(os.sep, '/')
    p1 = sum(1 for q in shot for f in pages[q]['findings'] if f[0] == 'P1')
    p2 = sum(1 for q in shot for f in pages[q]['findings'] if f[0] == 'P2')
    p3 = sum(1 for q in shot for f in pages[q]['findings'] if f[0] == 'P3')
    notdone = [q for q in module_pages if q not in shot]
    primary = {}
    for r in rows:
        if r.get('ok') and r['page'] not in primary: primary[r['page']] = r['role']
    fl = groups(rows)
    e = html.escape
    H = ['<!doctype html><html lang="en"><head><meta charset="utf-8"><title>UI review (fast-look) — %s</title>' % e(mod),
         '<style>body{font:14px/1.45 system-ui,sans-serif;max-width:1100px;margin:24px auto;padding:0 16px;color:#111}'
         'pre{background:#f6f6f6;padding:8px;overflow:auto;font-size:12px}h2{margin-top:28px}td,th{padding:2px 8px;text-align:left;vertical-align:top}</style></head><body>',
         '<h1>UI review (LOOK, fast-look) — %s</h1>' % e(mod),
         '<p><b>%d of %d pages reviewed</b> at %s (roles %s).</p>' % (len(shot), len(module_pages), e(','.join(str(w) for w in meta['widths'])), e(','.join(meta['roles']))),
         '<p>Reviewer: %s · captured %s by bin/fast-look.sh (warm app, parallel capture, dom-check, one tile per page and role) · %s</p>' % (e(reviewer), e(meta['at']), e(date)),
         '<p>Open totals P1: %d · P2: %d (P3: %d), counted from the verdicts below.</p>' % (p1, p2, p3)]
    if notdone:
        H.append('<p>' + '<br>'.join('NOT DONE: %s — waived in the register: %s' % (e(q), e(waived[q])) for q in notdone) + '</p>')
    proof = ['VALID AT: %s' % stamp]
    for q in shot:
        role = primary[q]; name = q.split('.', 1)[1]
        for w in (1280, 390):
            if any(r.get('ok') and r['page'] == q and r['role'] == role and r['w'] == w for r in rows):
                proof.append('PROOF-OF-LOOK: %s@%d = %s/shots/%s/%s/%s-%d.png' % (q, w, rel, role, mod, name, w))
    H.append('<pre>' + e('\n'.join(proof)) + '</pre>')
    H.append('<h2>Pages</h2>')
    for q in shot:
        v = pages[q]
        H.append('<h3>%s</h3><pre>WIREFRAME-MATCH: %s = %s</pre>' % (e(q), e(q), e(v['wfm'])))
        if v['findings']:
            H.append('<ul>' + ''.join('<li><b>%s</b> %s: %s</li>' % (e(s), e(w), e(t)) for s, w, t in v['findings']) + '</ul>')
        else:
            H.append('<p>No findings.</p>')
        if v['dismissed']:
            H.append('<p>Flags dismissed: ' + '; '.join('%s (%s)' % (e(c), e(w)) for c, w in v['dismissed']) + '</p>')
    H.append('<h2>Page checks (report only)</h2><pre>%s</pre>' % e('\n'.join(page_checks(allrows, module_pages, inv))))
    H.append('<h2>dom-check flag groups (%d)</h2>' % len(fl))
    if fl:
        H.append('<table><tr><th>check</th><th>page</th><th>widths</th><th>e.g.</th></tr>' + ''.join(
            '<tr><td>%s</td><td>%s</td><td>%s</td><td>%s</td></tr>' % (e(g['check']), e(g['page']), e(','.join(map(str, g['widths']))), e('; '.join(g['samples'])[:160])) for g in fl) + '</table>')
    H.append('</body></html>')
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, 'w', encoding='utf-8') as f: f.write('\n'.join(H) + '\n')
    print(json.dumps(dict(report=os.path.relpath(out, root), pages=len(shot), of=len(module_pages), P1=p1, P2=p2, P3=p3, notDone=len(notdone))))
    return 0


def main(a):
    def o(k, d=None):
        return a[a.index('--' + k) + 1] if '--' + k in a else d
    if len(a) >= 2 and a[0] == 'groups':
        rows = read_jsonl(a[1]); json.dump(dict(counts=counts(rows), groups=groups(rows)), sys.stdout, indent=1); print(); return 0
    if len(a) >= 2 and a[0] == 'packet' and o('module') and o('inventory'):
        return packet(a[1], o('module'), o('inventory'), o('impact'))
    if len(a) >= 2 and a[0] == 'report' and o('module') and o('root'):
        return report(a[1], o('module'), o('root'), o('date'))
    sys.stderr.write(__doc__); return 2


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
