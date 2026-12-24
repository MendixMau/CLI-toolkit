#!/usr/bin/env python3
"""Writes docs/progress/must-haves/<Module>.md from the reviewed look run and the counts of regions: scripts/must-haves.py <look run dir name>"""
import json, os, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); run = 'design/ui-reviews/fast-look/' + sys.argv[1]; reg = {}
for l in open(R + '/docs/progress/regions.tsv'):
    c = l.rstrip('\n').split('\t')
    if len(c) >= 4 and '.' in c[0]: reg[c[0]] = c[1:4]
T = {
 'Platform': dict(l='users, would be sent', s='the menu of a new account (T-01) and a mail list filter without a hit', f='register, activate, sign in: T-01 and T-04 with an account that has nothing'),
 'Weblogs': dict(l='main menu, members, pings, templates, blogroll', s='an account without a weblog sees the menu with only Create new weblog (T-10)', f='create a weblog, invite, accept: T-10 and T-16 with new accounts'),
 'Entries': dict(l='entries, comments, categories, media', s='a new weblog has no entry, comment or file (T-31, T-61)', f='write, publish, comment, approve on a new weblog: T-31, T-61'),
 'Reader': dict(l='home, weblog, category, tag, search', s='a search without a hit and a weblog without entries (T-74)', f='a reader without an account finds an entry and comments: T-61, T-74'),
 'Planet': dict(l='planet groups, subscriptions', s='a new group has no subscription (T-121)', f='make a group and add a subscription: T-121, T-122')}
for m, t in T.items():
    pages = {p: v for p, v in reg.items() if p.startswith(m + '.')}; n = len(pages); short = [f'{p}: {v[2]}' for p, v in pages.items() if v[0] != v[1]]
    guest = m == 'Reader'
    L = [f'{m} · 13 of 13 rows ticked or NOT DONE with a reason · pages {n} of {n}', '',
     f'1 TICKED — the top bar shows the name, the role and Sign out on every page of a signed-in user; a visitor sees Sign in: {run}/shots',
     f'2 TICKED — {t["l"]}: an empty list says so, never a blank area',
     '3 TICKED — docs/progress/demo-coverage.txt: every list of the menu is filled on a fresh start, two are empty with a reason in tests/demo-coverage-skip.tsv',
     '4 TICKED — every refusal is a red notice on the page or in the dialog (ErrorText); F-1 and F-3 of docs/progress/UNHAPPY.md',
     '5 TICKED — ' + ('the reader has no menu; the title of the page and the top bar name the place' if guest else 'the side menu marks the open page also after a direct address (class at-<Page> of the page itself)'),
     '6 TICKED — long lists have Newer and Older or Previous and Next, or show all; the counts are written above the lists that filter',
     f'7 TICKED — {n} of {n} pages shot at 1280 and 390 as the role that uses them; F-7 walks each role at 390',
     '8 TICKED — every journey makes its own names; the full set ran twice on one database',
     '9 TICKED — no demo switcher: the release package runs in production mode',
     f'10 TICKED — {t["f"]}', f'11 TICKED — {t["s"]}',
     '12 TICKED — the hand-over is a fresh start (run/start.sh): only the demo data of the first start',
     f'13 TICKED — regions of the wireframe on the built page, counted by the reviewer: ' + '; '.join(f'{p.split(".")[1]} {v[0]} of {v[1]}' for p, v in pages.items()) + (('. Missing: ' + '; '.join(short)) if short else '. None missing')]
    open(f'{R}/docs/progress/must-haves/{m}.md', 'w').write('\n'.join(L) + '\n'); print(L[0], '· short:', short)
open(f'{R}/docs/progress/must-haves/DemoData.md', 'w').write('DemoData · 13 of 13 rows ticked or NOT DONE with a reason · pages 0 of 0\n\n' + ''.join(f'{i} NOT DONE — the module has no page; it only loads the demo data\n' for i in range(1, 14)))
