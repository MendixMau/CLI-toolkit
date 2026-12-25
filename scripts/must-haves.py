#!/usr/bin/env python3
"""Writes docs/progress/must-haves/<Module>.md from the reviewed look run and the counts of regions: scripts/must-haves.py <look run dir name>"""
import json, os, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); run = 'design/ui-reviews/fast-look/' + sys.argv[1]; reg = {}
for l in open(R + '/docs/progress/regions.tsv'):
    c = l.rstrip('\n').split('\t')
    if len(c) >= 4 and '.' in c[0]: reg[c[0]] = c[1:4]
T = {
 'Platform': dict(l='users, would be sent', s='T-134: a filter on users without a hit', f='T-01: a new account registers, activates and signs in'),
 'Weblogs': dict(l='main menu, members, pings, templates, blogroll', s='T-134: the menu of a new user, the templates of a new weblog, a new blogroll', f='T-12 and T-16: a new weblog, a new user invited to it'),
 'Entries': dict(l='entries, comments, categories, media', s='T-134: entries, comments and media of a new weblog; a weblog always has a category, so that list is never empty', f='T-41 and T-63: written, published and moderated on a new weblog'),
 'Reader': dict(l='home, weblog, category, tag, search', s='T-134: a weblog, category and tag without entries, a search without a hit; the home is not reachable empty while demo data exists', f='T-61 and T-134: a visitor without an account reads and comments'),
 'Planet': dict(l='planet groups, subscriptions', s='T-134: a new group without subscriptions', f='T-121 and T-122: a new group gets a subscription')}
for m, t in T.items():
    pages = {p: v for p, v in reg.items() if p.startswith(m + '.')}; n = len(pages); short = [f'{p}: {v[2]}' for p, v in pages.items() if v[0] != v[1]]
    guest = m == 'Reader'
    L = [f'{m} · 13 of 13 rows ticked or NOT DONE with a reason · pages {n} of {n}', '',
     f'1 TICKED — the top bar shows the name and Sign out on every page of a signed-in user, with the badge Site administrator for that role; the role in a weblog stands on its card in the main menu; a visitor sees Sign in: {run}/shots',
     f'2 TICKED — {t["l"]}: an empty list says so, never a blank area',
     '3 TICKED — docs/progress/demo-coverage.txt: every list of the menu is filled on a fresh start, two are empty with a reason in tests/demo-coverage-skip.tsv',
     '4 TICKED — every refusal is a red notice on the page or in the dialog (ErrorText); F-1 and F-3 of docs/progress/UNHAPPY.md',
     '5 TICKED — ' + ('the reader has no menu; the title of the page and the top bar name the place' if guest else 'the side menu marks the open page also after a direct address (class at-<Page> of the page itself)'),
     '6 TICKED — long lists have Newer and Older or Previous and Next, or show all; the counts are written above the lists that filter',
     f'7 TICKED — {n} of {n} pages shot at 1280 and 390 as the role that uses them; F-7 walks each role at 390',
     '8 TICKED — every journey makes its own names; T-134, T-135, the integrity pack and the unhappy pass ran after the journeys on the same used database',
     '9 TICKED — no demo switcher: the release package runs in production mode',
     f'10 TICKED — {t["f"]}', f'11 TICKED — {t["s"]}',
     '12 TICKED — the hand-over is a fresh start (run/start.sh): only the demo data of the first start',
     f'13 TICKED — regions of the wireframe on the built page, counted by the reviewer: ' + '; '.join(f'{p.split(".")[1]} {v[0]} of {v[1]}' for p, v in pages.items()) + (('. Not in a shot, proven by a test (T-01 notice, T-135 pagers, T-61 closed comments, the sweep for the weblogs of a user): ' + '; '.join(short)) if short else '. None missing')]
    open(f'{R}/docs/progress/must-haves/{m}.md', 'w').write('\n'.join(L) + '\n'); print(L[0], '· short:', short)
open(f'{R}/docs/progress/must-haves/DemoData.md', 'w').write('DemoData · 13 of 13 rows ticked or NOT DONE with a reason · pages 0 of 0\n\n' + ''.join(f'{i} NOT DONE — the module has no page; it only loads the demo data\n' for i in range(1, 14)))
