#!/usr/bin/env python3
"""meter.py: the engine behind bin/meter.sh (read its header). Stdlib only; reads, never writes."""
import argparse, glob, json, os, re, subprocess, sys
from collections import Counter, defaultdict
from datetime import datetime, timezone

# Phase boundaries from commit subjects, captured from 12 field builds (lean-research A-time). Each
# boundary prints the commit it picked, so a wrong pick is visible and fixable with --mark.
ROW_RE = re.compile(r'(?i)^(stage 5\b|rows?\s+\d)')       # first model row; a dry run is not one
DRY_RE = re.compile(r'(?i)\bdry')
S5_RE = re.compile(r'(?i)\bstage 5\b|\bmodule close\b')   # the last one before Stage 6 ends Stage 5
S6_RE = re.compile(r'(?i)^stage 6:')
REL_RE = re.compile(r'(?i)\bstage 6\b|\brelease')
POST_RE = re.compile(r'(?i)^(cr-\d|change request|qa\b|judge|visual round|validate toolkit|'
                     r'toolkit [0-9a-f]{7}|independent look)')  # the first one follows the first release
PHASES = ['P-4', 'S5', 'S6 first release', 'after release']

def git(proj, *a):
    r = subprocess.run(['git', '-C', proj] + list(a), capture_output=True, text=True, errors='replace')
    return r.stdout if r.returncode == 0 else None

def resolve(proj, rev):
    out = git(proj, 'rev-parse', '--verify', '-q', rev + '^{commit}')
    if not out:
        sys.exit('meter: not a commit in %s: %s' % (proj, rev))
    return out.strip()

def gate_log_first(proj):
    """Fallback for a build whose subjects name no row: the first line of docs/progress/GATE-LOG.tsv."""
    try:
        with open(os.path.join(proj, 'docs', 'progress', 'GATE-LOG.tsv'), encoding='utf-8', errors='replace') as fh:
            for line in fh:
                m = re.match(r'(\d{4}-\d\d-\d\d)[ T](\d\d:\d\d(:\d\d)?)\t', line)
                if m:
                    return datetime.fromisoformat(m.group(1) + 'T' + m.group(2) + '+00:00').timestamp()
    except OSError:
        pass
    return None

def wall_clock(proj, until, marks, brk):
    log = git(proj, 'log', '--reverse', '--format=%H%x09%ct%x09%s')
    if log is None:
        return dict(available=False, reason='not a git repository: %s' % proj)
    cs = [(h, int(t), s) for h, t, s in (l.split('\t', 2) for l in log.splitlines() if l.count('\t') >= 2)]
    if until:
        u = resolve(proj, until)
        if u not in [c[0] for c in cs]:
            sys.exit('meter: --until %s is not on the history' % until)
        cs = cs[:[c[0] for c in cs].index(u) + 1]
    if not cs:
        return dict(available=False, reason='no commits')
    pos = {c[0]: i for i, c in enumerate(cs)}
    def mark(k):
        if k not in marks:
            return None
        if resolve(proj, marks[k]) not in pos:
            sys.exit('meter: --mark %s=%s is not in the counted history%s' % (k, marks[k], ' (after --until?)' if until else ''))
        return pos[resolve(proj, marks[k])]
    first = lambda rx, lo: next((i for i in range(lo, len(cs)) if rx.search(cs[i][2])), None)
    how = {k: '--mark' for k in marks}
    b1 = mark('row')
    if b1 is None:
        b1, how['row'] = next((i for i, c in enumerate(cs) if ROW_RE.search(c[2]) and not DRY_RE.search(c[2])), None), 'subject'
        g = gate_log_first(proj) if b1 is None else None
        if g:
            b1, how['row'] = next((i for i, c in enumerate(cs) if c[1] >= g), None), 'GATE-LOG first line'
    start = mark('start')
    if start is None:  # P-4 starts at the first commit of the session the first row lands in
        start, how['start'] = (b1 if b1 is not None else len(cs) - 1), 'session of first row'
        while start > 0 and cs[start][1] - cs[start - 1][1] <= brk:
            start -= 1
    b2 = b3 = None
    if b1 is not None:
        b3 = mark('release')
        if b3 is None:
            post, how['release'] = first(POST_RE, b1 + 1), 'commit before first post-release subject'
            b3 = post - 1 if post is not None else None
        b2 = mark('s5')
        if b2 is None:
            lim, how['s5'] = first(S6_RE, b1 + 1), 'last Stage 5 subject before Stage 6'
            if lim is None or (b3 is not None and b3 < lim):
                lim = b3 + 1 if b3 is not None else len(cs)
            b2 = ([i for i in range(b1, lim) if S5_RE.search(cs[i][2])] or [None])[-1]
        if b2 is not None and b3 is None and any(REL_RE.search(c[2]) for c in cs[b2 + 1:]):
            b3, how['release'] = len(cs) - 1, 'open: no post-release subject yet, runs to the last commit'
        if None not in (b2, b3) and b3 < b2:
            b3 = b2
    end = len(cs) - 1 if b3 is not None and b3 < len(cs) - 1 else None
    phases = []
    for name, (a, b) in zip(PHASES, [(start, b1), (b1, b2), (b2, b3), (b3, end)]):
        if a is None or b is None or b < a:
            phases.append(dict(phase=name, status='PENDING', minutes=None))
            continue
        gaps = [(cs[i][1] - cs[i - 1][1]) / 60.0 for i in range(a + 1, b + 1)]
        brks = [g for g in gaps if g * 60 > brk]
        phases.append(dict(phase=name, status='MEASURED', minutes=round(sum(gaps) - sum(brks), 1), commits=b - a,
                           breaks=len(brks), break_minutes=round(sum(brks)), t_start=cs[a][1], t_end=cs[b][1],
                           end_commit=cs[b][0][:8], end_subject=cs[b][2][:72]))
    return dict(available=True, commits=len(cs), start_commit=cs[start][0][:8], start_subject=cs[start][2][:72], how=how,
                phases=phases, total_minutes=round(sum(p['minutes'] or 0 for p in phases), 1), until=bool(until))

# ---- transcripts: write detection ported from lean-research C-writes (c-scripts/analyze.py) -----
HD_A = re.compile(r'''(?:cat|tee)\s+(?:-a\s+)?(>>?)?\s*("?[^\s<;|&()]+"?)\s*<<-?\s*['"]?(\w+)['"]?''')
HD_B = re.compile(r'''cat\s*<<-?\s*['"]?(\w+)['"]?\s*(>>?)\s*("?[^\s;|&()]+"?)''')
PYHD = re.compile(r'''(?:python3?|node)\s+(?:-I\s+)?-\s*<<-?\s*['"]?(\w+)['"]?''')
PYW = re.compile(r'''open\(\s*[^,\)]+?\s*,\s*['"](?:w|a)|\.write_text\(|writeFileSync''')
REDIR = re.compile(r'''(?:echo|printf)\b[^\n|;&]*?>>?\s*(?!/dev/|&)[^\s;|&]+''')
RUN_RE = re.compile(r'\b(node|npx|npm|bash|make|pytest|curl|mvn|gradle|docker|playwright)\b|(^|[\s;&|(])\.?\.?/?[\w./-]*bin/[\w.-]+')
WAIT_RE = re.compile(r"\bsleep\s+\d|\bpgrep\b|\b(while|until)\s(?!\s*(IFS=\S*\s+)?read\b)[^\n]*;\s*do\b")
GIT_RE = re.compile(r'^\s*(cd [^&;]+(&&|;)\s*)?git\s')
INSPECT_RE = re.compile(r'^\s*(cd [^&;]+(&&|;)\s*)?(cat|sed -n|grep|rg|head|tail|ls|wc|find|awk|diff|jq|tree|file|stat)\b')
READ_RE = re.compile(r'(cat|sed|head|tail|less|grep|rg|awk)\b')
SKILL_RE = re.compile(r'((?:skills/(?:checkpoints/)?[A-Za-z0-9_\-]+\.md)|ROUTING[A-Z-]*\.md)')
WRITE_TOOLS = {'Write', 'Edit', 'MultiEdit', 'NotebookEdit'}
WAIT_TOOLS = {'TaskOutput', 'BashOutput', 'Monitor', 'TaskStop'}

def heredoc_len(cmd, start, term):
    nl = cmd.find('\n', start)
    if nl < 0:
        return 0
    m = re.search(r'^\s*' + re.escape(term) + r'\s*$', cmd[nl + 1:], re.M)
    return m.start() if m else len(cmd) - nl - 1

def strip_heredocs(cmd):
    out, pos = [], 0
    for m in re.finditer(r'''<<-?\s*['"]?(\w+)['"]?''', cmd):
        nl = cmd.find('\n', m.end())
        if m.start() < pos or nl < 0:
            continue
        out.append(cmd[pos:nl + 1])
        pos = nl + 1 + heredoc_len(cmd, m.end(), m.group(1))
    return ''.join(out) + cmd[pos:]

def bash_class(cmd):
    n = ch = 0  # write targets and chars written: heredocs, python/node writers, sed -i, echo >
    for m in HD_A.finditer(cmd):
        if m.group(1) is not None or 'tee' in m.group(0):
            n += 1; ch += heredoc_len(cmd, m.end(), m.group(3))
    for m in HD_B.finditer(cmd):
        n += 1; ch += heredoc_len(cmd, m.end(), m.group(1))
    for m in PYHD.finditer(cmd):
        L = heredoc_len(cmd, m.end(), m.group(1))
        if PYW.search(cmd[m.end():m.end() + L + 200]):
            n += 1; ch += L
    if re.search(r'\}\s*>>?\s*\S', cmd):
        for m in re.finditer(r'''cat\s*<<-?\s*['"]?(\w+)['"]?\s*\n''', cmd):
            n += 1; ch += heredoc_len(cmd, m.end() - 1, m.group(1))
    n += len(re.findall(r'\bsed\s+-i', cmd))
    for m in REDIR.finditer(cmd):
        n += 1; ch += len(m.group(0))
    if n and (ch >= 200 or not RUN_RE.search(cmd)):  # main job is writing, not running something
        return 'write'
    for cls, rx in (('wait/poll', WAIT_RE), ('git', GIT_RE), ('inspect', INSPECT_RE)):
        if rx.search(cmd):
            return cls
    return 'run'

def skill_reads(name, inp):
    """Skills a call reads: Read's path, or a skills/*.md argument of cat/sed/head/tail/less/grep/awk.
    A path inside a heredoc (a helper brief) or an echo is not a read; a quoted path argument is."""
    if name == 'Read':
        tgt = inp.get('file_path') or ''
    elif name == 'Bash':
        bare = re.sub(r'\'[^\']*\'|"(?:[^"\\]|\\.)*"', lambda q: re.sub(r'[;&|\n()]', ' ', q.group(0)[1:-1]),
                      strip_heredocs(inp.get('command') or ''))  # unquote, keeping quoted | ; out of the split
        tgt = ' '.join(g for g in re.split(r'[;&|\n()]+', bare) if READ_RE.match(g.strip()))
    else:
        return set()
    return {('checkpoints/' if 'checkpoints/' in s else '') + os.path.basename(s) for s in SKILL_RE.findall(tgt)}

def ts(s):
    try:
        return datetime.fromisoformat(s.replace('Z', '+00:00')).timestamp()
    except Exception:
        return None

def transcript_files(paths):
    out, seen = [], set()
    for p in paths:
        if os.path.isdir(p):
            fs = sorted(glob.glob(os.path.join(p, '**', '*.jsonl'), recursive=True) + glob.glob(os.path.join(p, '*.output')))
        elif os.path.isfile(p):
            fs = [p]
        else:
            sys.exit('meter: no such transcript file or directory: %s' % p)
        for f in fs:
            if os.path.realpath(f) not in seen:
                seen.add(os.path.realpath(f)); out.append(f)
    return out

def new_acc():
    return dict(calls=0, by_tool=Counter(), bash=Counter(), writes=0, out=0, cache_read=0, msgs=0,
                gen=0.0, exec=0.0, wait=0.0, skills=Counter(), t0=None, t1=None, bad=0)

def read_transcript(path, phase_of, usage, seen_calls, fidx):
    """Streams one JSONL file. Usage goes into `usage`, shared by all files: once per message.id at the
    max of its records (measured-claims §7), so a copied or resumed transcript is not counted twice;
    a tool_use id already seen in an earlier file is skipped for the same reason. Model time is
    result-to-tool_use, tool time tool_use-to-result."""
    acc, per_phase, pending, last = new_acc(), defaultdict(new_acc), {}, None
    with open(path, encoding='utf-8', errors='replace') as fh:
        for line in fh:
            try:
                d = json.loads(line)
            except ValueError:
                acc['bad'] += 1
                continue
            if not isinstance(d, dict):
                continue
            t = ts(d.get('timestamp') or '')
            if t is not None:
                acc['t0'], acc['t1'] = min(acc['t0'] or t, t), max(acc['t1'] or t, t)
            m = d.get('message') if isinstance(d.get('message'), dict) else {}
            if d.get('type') == 'assistant' and m.get('model') != '<synthetic>':
                if m.get('id'):
                    u = m.get('usage') if isinstance(m.get('usage'), dict) else {}
                    o = usage.setdefault(m['id'], [0, 0, phase_of(t), fidx])
                    o[0], o[1] = max(o[0], u.get('output_tokens') or 0), max(o[1], u.get('cache_read_input_tokens') or 0)
                for b in m.get('content') or []:
                    if not isinstance(b, dict) or b.get('type') != 'tool_use':
                        continue
                    if b.get('id') and b['id'] in seen_calls:
                        continue
                    seen_calls.add(b.get('id'))
                    inp = b.get('input') if isinstance(b.get('input'), dict) else {}
                    name, ph = b.get('name') or '?', phase_of(t)
                    cls = bash_class(inp.get('command') or '') if name == 'Bash' else None
                    gen = t - last if None not in (t, last) and t >= last else 0.0
                    last = t if t is not None else last
                    for a in (acc, per_phase[ph]):
                        a['calls'] += 1; a['by_tool'][name] += 1; a['gen'] += gen
                        a['bash'].update([cls] if cls else [])
                        a['writes'] += name in WRITE_TOOLS or cls == 'write'
                        a['skills'].update(skill_reads(name, inp))
                    pending[b.get('id')] = (t, name in WAIT_TOOLS or cls == 'wait/poll', ph)
            elif d.get('type') == 'user':
                last = t if t is not None else last
                for b in m.get('content') if isinstance(m.get('content'), list) else []:
                    if isinstance(b, dict) and b.get('type') == 'tool_result' and b.get('tool_use_id') in pending:
                        t_use, is_wait, ph = pending.pop(b['tool_use_id'])
                        if None not in (t, t_use) and t >= t_use:
                            for a in (acc, per_phase[ph]):
                                a['exec'] += t - t_use; a['wait'] += (t - t_use) if is_wait else 0
    return acc, per_phase

def merge(dst, src):
    for k in ('calls', 'writes', 'out', 'cache_read', 'msgs', 'gen', 'exec', 'wait', 'bad'):
        dst[k] += src[k]
    for k in ('by_tool', 'bash', 'skills'):
        dst[k].update(src[k])
    if src['t0'] is not None:
        dst['t0'], dst['t1'] = min(dst['t0'] or src['t0'], src['t0']), max(dst['t1'] or src['t1'], src['t1'])

def summarise(a):
    span = (a['t1'] - a['t0']) if a['t0'] is not None else 0.0
    pct = lambda x: round(100.0 * x / span, 1) if span else None
    return dict(tool_calls=a['calls'], by_tool=dict(a['by_tool'].most_common()), bash_class=dict(a['bash'].most_common()),
                file_write_calls=a['writes'], assistant_messages=a['msgs'], output_tokens=a['out'],
                cache_read_tokens=a['cache_read'], cache_read_per_message=(a['cache_read'] // a['msgs']) if a['msgs'] else None,
                span_minutes=round(span / 60, 1), model_minutes=round(a['gen'] / 60, 1), tool_minutes=round(a['exec'] / 60, 1),
                wait_minutes=round(a['wait'] / 60, 1), model_share_pct=pct(a['gen']), idle_share_pct=pct(a['exec']),
                wait_share_pct=pct(a['wait']), skill_reads=sum(a['skills'].values()), skill_files=len(a['skills']),
                top_skills=dict(a['skills'].most_common(10)), unparsed_lines=a['bad'])

def baseline(toolkit):
    rr = os.path.join(toolkit, 'bin', 'render-routing.sh')
    if not os.path.isfile(rr):
        return dict(available=False, reason='no bin/render-routing.sh in %s' % toolkit)
    r = subprocess.run(['bash', rr, '--check'], capture_output=True, text=True, errors='replace', cwd=toolkit)
    m = re.search(r'Baseline: (\d+) words \(budget (\d+)\)', r.stdout + r.stderr)
    if not m:
        return dict(available=False, reason='render-routing.sh --check printed no Baseline line (exit %d)' % r.returncode)
    stages = {s: dict(words=int(w), files=int(f), lead_words=int(lw), lead_files=int(lf)) for s, w, f, lw, lf in
              re.findall(r'stage (\S+): (\d+) words / (\d+) files.*?lead (\d+)/(\d+)', r.stdout)}
    return dict(available=True, words=int(m.group(1)), budget=int(m.group(2)), stages=stages, check_exit=r.returncode)

def fmt_min(x):
    return '-' if x is None else ('%dh%02d' % (int(x) // 60, round(x) % 60) if x >= 60 else '%d min' % round(x))

def report(res, brk, toolkit):
    wc, tr, bl, P = res['wall_clock'], res['transcripts'], res['baseline'], print
    P('meter: %s\n\n== Wall clock per phase (git; commit gaps over %d min are session breaks, not counted)' % (res['project'], brk))
    if not wc.get('available'):
        P('  NOT AVAILABLE: %s' % wc['reason'])
    else:
        P('  start %s %s  [%s]' % (wc['start_commit'], wc['start_subject'], wc['how'].get('start')))
        for p in wc['phases']:
            if p['status'] != 'MEASURED':
                P('  %-18s PENDING (boundary not found; --mark it if the build has one)' % p['phase'])
                continue
            P('  %-18s %8s  %4.1f%%  %3d commits, %d break(s) %s  ends %s %s %s' % (
                p['phase'], fmt_min(p['minutes']), 100.0 * p['minutes'] / (wc['total_minutes'] or 1), p['commits'], p['breaks'],
                ('(%d min)' % p['break_minutes']) if p['breaks'] else '',
                datetime.fromtimestamp(p['t_end'], timezone.utc).strftime('%m-%d %H:%M'), p['end_commit'], p['end_subject']))
        P('  %-18s %8s  of %d commits%s; boundaries: row=%s, s5=%s, release=%s' % (
            'total counted', fmt_min(wc['total_minutes']), wc['commits'], ' (cut at --until)' if wc['until'] else '',
            wc['how'].get('row'), wc['how'].get('s5'), wc['how'].get('release')))
    P('\n== Transcripts')
    if not tr.get('available'):
        P('  NOT AVAILABLE: %s' % tr['reason'])
    else:
        t, one, n = tr['total'], tr['files'] == 1, lambda x: format(x or 0, ',')
        P('  %d file(s), span %s; %d tool calls, %d of them file writes; %d assistant messages' % (
            tr['files'], fmt_min(t['span_minutes']), t['tool_calls'], t['file_write_calls'], t['assistant_messages']))
        P('  by tool: ' + ', '.join('%s %d' % kv for kv in list(t['by_tool'].items())[:8]))
        P('  Bash by class: ' + ', '.join('%s %d' % kv for kv in t['bash_class'].items()))
        P('  output tokens %s; cache read %s = %s per assistant message' % (
            n(t['output_tokens']), n(t['cache_read_tokens']), n(t['cache_read_per_message'])))
        P('  time, %% of %s span%s: model %s (%s%%); idle on tool results %s (%s%%), of which wait/poll %s (%s%%)'
          ' [wait/poll = Bash matching sleep N|pgrep|while/until ...; do (not while read), or %s]' % (
            fmt_min(sum(f['span_minutes'] for f in tr['per_file'])), '' if one else ' (summed over files)',
            fmt_min(t['model_minutes']), t['model_share_pct'] if one else '-', fmt_min(t['tool_minutes']),
            t['idle_share_pct'] if one else '-', fmt_min(t['wait_minutes']), t['wait_share_pct'] if one else '-',
            '/'.join(sorted(WAIT_TOOLS))))
        P('  skill files read: %d reads of %d files; top: %s' % (
            t['skill_reads'], t['skill_files'], ', '.join('%s %d' % kv for kv in list(t['top_skills'].items())[:6])))
        if not one:
            P('  per file (calls / writes / output tok / model% / idle% / wait%):')
            for f in tr['per_file']:
                P('    %-44s %5d %4d %10s %5s %5s %5s' % (f['file'][:44], f['tool_calls'], f['file_write_calls'],
                                                       n(f['output_tokens']), f['model_share_pct'], f['idle_share_pct'], f['wait_share_pct']))
        P('  per phase       calls  writes  output tok  cache-read/msg  skill reads')
        for k, s in tr['per_phase'].items():
            P('    %-18s %5d %6d %11s %15s %6d' % (k, s['tool_calls'], s['file_write_calls'], n(s['output_tokens']),
                                               n(s['cache_read_per_message']), s['skill_reads']))
    P('\n== Baseline words loaded (toolkit %s)' % toolkit)
    if not bl.get('available'):
        P('  NOT AVAILABLE: %s' % bl['reason'])
    else:
        P('  %d words of %d budget (render-routing.sh --check)' % (bl['words'], bl['budget']))
        P('  lead per stage: ' + ', '.join('%s %d/%df' % (s, v['lead_words'], v['lead_files']) for s, v in bl['stages'].items()))

def main():
    ap = argparse.ArgumentParser(prog='bin/meter.sh')
    ap.add_argument('project')
    ap.add_argument('--transcripts', nargs='+', default=[])
    ap.add_argument('--json', action='store_true')
    ap.add_argument('--until', help='last commit to count (later commits are not this build)')
    ap.add_argument('--mark', action='append', default=[], help='start|row|s5|release=<commit>')
    ap.add_argument('--break', dest='brk', type=float, default=120, help='minutes; longer commit gaps are breaks')
    ap.add_argument('--toolkit', default=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
    ap.add_argument('--no-baseline', action='store_true')
    a = ap.parse_args()
    if not os.path.isdir(a.project):
        sys.exit('meter: not a directory: %s' % a.project)
    marks = dict(mk.partition('=')[::2] for mk in a.mark)
    if any(k not in ('start', 'row', 's5', 'release') or not v for k, v in marks.items()):
        sys.exit('meter: --mark takes start|row|s5|release=<commit>, got: %s' % ' '.join(a.mark))
    wc = wall_clock(a.project, a.until, marks, a.brk * 60)
    bounds = [(p['phase'], p['t_end']) for p in wc.get('phases', []) if p['status'] == 'MEASURED']

    def phase_of(t):  # a call belongs to the first phase whose end commit is at or after it
        if t is None or not bounds:
            return 'unphased'
        return next((name for name, end in bounds if t <= end), 'after --until' if wc.get('until') else 'after last commit')

    tr = dict(available=False, reason='no --transcripts given')
    if a.transcripts:
        files = transcript_files(a.transcripts)
        total, phased, accs, usage, seen_calls = new_acc(), defaultdict(new_acc), [], {}, set()
        for i, f in enumerate(files):
            acc, pp = read_transcript(f, phase_of, usage, seen_calls, i)
            accs.append(acc)
            for k, v in pp.items():
                merge(phased[k], v)
        for o, cr, ph, i in usage.values():  # each message counts once, in the file it first appeared in
            for x in (accs[i], phased[ph]):
                x['out'] += o; x['cache_read'] += cr; x['msgs'] += 1
        for acc in accs:
            merge(total, acc)
        per_file = [dict(file=os.path.basename(f), **summarise(acc)) for f, acc in zip(files, accs)]
        order = PHASES + ['after last commit', 'after --until', 'unphased']
        tr = dict(available=bool(files), files=len(files), per_file=per_file, total=summarise(total),
                  per_phase={k: summarise(phased[k]) for k in order if k in phased},
                  reason='no *.jsonl / *.output files under the given paths')
    bl = dict(available=False, reason='--no-baseline') if a.no_baseline else baseline(a.toolkit)
    res = dict(project=os.path.basename(os.path.abspath(a.project)), wall_clock=wc, transcripts=tr, baseline=bl)
    if a.json:
        print(json.dumps(res, indent=1))
    else:
        report(res, a.brk, a.toolkit)

if __name__ == '__main__':
    main()
