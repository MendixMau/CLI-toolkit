"""Writes the section 'Acceptance criteria and their tests' of docs/progress/TEST-PLAN.md.
One line per acceptance criterion: pointer in the BRD, criterion, tests that prove it."""
import json, glob, re
MAP = '''
F001/0 p0 T-101,T-102 | a0 T-101 | a1 T-101 | a2 T-102 | a3 T-102 | a4 T-101,T-814
F001/1 p0 T-103 | a0 T-103 | a1 T-103 | a2 T-103,T-803 | a3 T-803,T-808
F002/0 p0 T-201 | a0 T-201 | a1 T-202 | a2 T-201 | a3 T-202 | a4 T-801,T-803 | a5 T-203,T-814
F002/1 p0 T-204 | a0 T-204 | a1 T-204 | a2 T-204
F002/2 p0 T-205 | a0 T-205,T-206 | a1 T-205 | a2 T-205 | a3 T-206 | a4 T-205,T-206,T-801,T-803
F002/3 p0 T-207 | a0 T-207 | a1 T-207 | a2 T-207
F003/0 p0 T-301 | a0 T-302 | a1 T-302 | a2 T-302 | a3 T-301 | a4 T-814 | a5 T-303 | a6 T-302,T-814 | a7 T-814
F004/0 p0 T-401 | a0 T-401,T-811 | a1 T-401 | a2 T-402 | a3 T-402 | a4 T-402 | a5 T-401,T-814 | a6 T-801,T-814
F004/1 p0 T-404 | a0 T-404,T-814 | a1 T-103,T-402,T-814 | a2 T-404 | a3 T-404,T-506
F005/0 p0 T-405 | a0 T-405 | a1 T-405,T-303 | a2 T-405 | a3 T-405,T-803
F005/1 p0 T-406,T-407 | a0 T-406,T-506 | a1 T-407 | a2 T-407 | a3 T-408,T-504 | a4 T-504
F005/2 p0 T-410 | a0 T-504 | a1 T-410,T-411,T-504 | a2 T-410,T-411 | a3 T-411,T-504 | a4 T-411 | a5 T-409 | a6 T-811
F006/0 p0 T-501,T-503 | a0 T-501 | a1 T-501 | a2 T-503,T-507 | a3 T-805,T-811 | a4 T-501,T-503 | a5 T-506
F006/1 p0 T-503,T-504 | a0 T-503 | a1 T-504 | a2 T-505 | a3 T-507 | a4 T-503,T-505 | a5 T-814 | a6 T-505,T-808
F007/0 p0 T-415 | a0 T-415 | a1 T-415 | a2 T-415
F007/1 p0 T-412 | a0 T-412,T-803 | a1 T-412
F007/2 p0 T-412,T-413 | a0 T-412,T-803 | a1 T-413 | a2 T-412
F007/3 p0 T-414 | a0 T-414 | a1 T-414
F007/4 p0 T-414 | a0 T-414 | a1 T-414 | a2 T-814
F008/0 p0 T-602 | a0 T-601,T-811 | a1 T-602 | a2 T-814 | a3 T-603,T-607 | a4 T-602 | a5 T-814
F008/1 p0 T-603 | a0 T-603,T-604 | a1 T-604 | a2 T-603 | a3 T-603,T-604
F008/2 p0 T-606 | a0 T-606 | a1 T-606,T-814 | a2 T-801,T-808
F009/0 p0 T-701 | a0 T-701 | a1 T-701 | a2 T-701 | a3 T-701 | a4 T-701 | a5 T-814
F009/1 p0 T-702 | a0 T-702,T-812,T-814 | a1 T-702 | a2 T-702
F009/2 p0 T-704 | a0 T-704 | a1 T-704 | a2 T-704 | a3 T-704,T-808
'''
P = 'docs/progress/TEST-PLAN.md'
HEAD = '## Acceptance criteria and their tests'
def main():
    want = {}
    for line in MAP.strip().splitlines():
        k, rest = line.split(' ', 1)
        for part in rest.split('|'):
            c, t = part.split(); want[(k, c)] = t.split(',')
    out = [HEAD, '', 'Every criterion of the nine BRDs, with the tests that prove it.', '', '| Criterion | Text | Tests |', '|---|---|---|']
    for f in sorted(glob.glob('analysis/knowledge-base/brd/F00*.brd.json')):
        k = f.split('/')[-1][:4]
        for i, u in enumerate(json.load(open(f))['useCases']):
            for kind, a in (('postconditions', 'p'), ('acceptanceCriteria', 'a')):
                for j, c in enumerate(u.get(kind, [])):
                    c = c if isinstance(c, str) else (c.get('text') or json.dumps(c))
                    t = want.pop((f'{k}/{i}', f'{a}{j}'))
                    out.append(f"| {k}/useCases/{i}/{kind}/{j} | {c.replace('|', '/')[:110]} | {', '.join(t)} |")
    assert not want, want
    s = open(P).read().split('\n' + HEAD)[0].rstrip() + '\n'
    open(P, 'w').write(s + '\n' + '\n'.join(out) + '\n')
    print(len(out) - 6, 'criteria')
main()
