"""python3 bodies.py <case> <requestId of the Sent sample> <its sample number> > body.json   cases: unit201 text text2 unit60"""
import json, sys
case, rid, num = sys.argv[1:4]
i, bad = {'unit201': (1010, {'unit': 'u' * 201}), 'text': (1020, {'measuredValue': 'n/a'}),
          'text2': (1030, {'measuredValue': 'n/a'}), 'unit60': (1040, {'unit': 'u' * 60})}[case]
base = lambda n, r, s, v, l: {'eventId': f'EV-{n}', 'sequence': n, 'requestId': r, 'labReference': 'L', 'sampleNumber': s,
    'result': 'PASS', 'measuredValue': v, 'limit': l, 'unit': 'cfu/g', 'completedAt': '2026-12-24T09:00:00Z'}
a = base(i, 'unknown', 'S-1', 1, 2); a.update(bad)
print(json.dumps({'results': [a, base(i + 1, rid, num, 1.5, 100)], 'lastSequence': i + 1}))
