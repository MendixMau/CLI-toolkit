#!/usr/bin/env python3
"""Renders architecture/blueprint.html from blueprint.md, fit-gap.md and nfr.md."""
import datetime, html, os, re
A = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/architecture/"; rd = lambda n: open(A + n, encoding="utf-8").read()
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
def page(title, body, src): return f'<!doctype html><html lang="en"><head><meta charset="utf-8"><title>{title}</title><link rel="stylesheet" href="../design/ds.css"></head><body><main class="fw-main" style="margin:0 auto"><p class="meta">Generated from {src} on {datetime.date.today()} — do not edit; regenerate after changing the markdown.</p>{body}</main><script type="module">import m from "https://cdn.jsdelivr.net/npm/mermaid@11/dist/mermaid.esm.min.mjs";m.initialize({{startOnLoad:true}});</script></body></html>'
open(A + 'blueprint.html', 'w').write(page('Blueprint', md(rd('blueprint.md')) + md(rd('fit-gap.md')) + md(rd('nfr.md')), 'blueprint.md'))
