#!/usr/bin/env python3
"""Small extractor for Apache Roller 6.1.3: entities, actions, screens, settings, timers -> knowledge-base/*.json"""
import json, os, re, sys, glob
import xml.etree.ElementTree as ET
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, 'sources', 'roller')
KB = os.path.join(ROOT, 'analysis', 'roller', 'knowledge-base')
RES = os.path.join(SRC, 'app/src/main/resources')
JAVA = os.path.join(SRC, 'app/src/main/java/org/apache/roller')
def rel(p): return os.path.relpath(p, os.path.join(ROOT, 'sources'))
def read(p): return open(p, encoding='utf-8', errors='replace').read()
def tag(e): return e.tag.split('}')[-1]
def write(name, items): json.dump(items, open(os.path.join(KB, name), 'w'), indent=1); print(f'{name}: {len(items)}')

entities = []
for f in sorted(glob.glob(RES + '/**/*.orm.xml', recursive=True)):
    for e in ET.parse(f).getroot().iter():
        if tag(e) != 'entity': continue
        attrs, assoc, queries = [], [], []
        for a in e.iter():
            t = tag(a)
            if t in ('id', 'basic'):
                c = next((x for x in a if tag(x) == 'column'), None)
                attrs.append({'name': a.get('name'), 'column': c.get('name') if c is not None else None,
                              'nullable': c.get('nullable', 'true') if c is not None else None})
            elif t in ('many-to-one', 'one-to-many', 'one-to-one', 'many-to-many'):
                cas = next((x for x in a if tag(x) == 'cascade'), None)
                assoc.append({'name': a.get('name'), 'kind': t, 'target': a.get('target-entity'),
                              'cascade': [tag(x) for x in cas] if cas is not None else []})
            elif t == 'named-query': queries.append(a.get('name'))
        entities.append({'name': e.get('class', e.get('name', '?')).split('.')[-1], 'module': 'planet' if '/planet/' in f else 'weblogger',
                         'attributes': attrs, 'associations': assoc, 'namedQueries': queries, 'source': rel(f)})
# column lengths from the database script
sql = read(glob.glob(RES + '/sql/createdb.vm')[0]) if glob.glob(RES + '/sql/createdb.vm') else ''
for e in entities:
    for a in e['attributes']:
        if a['column']:
            m = re.search(r'\b%s\s+(varchar\(\d+\)|[a-zA-Z$_.!()]+)' % re.escape(a['column']), sql)
            a['sqlType'] = m.group(1) if m else None
write('entities.json', entities)

actions, screens = [], {}
sx = ET.parse(RES + '/struts.xml').getroot()
for pkg in sx.iter('package'):
    for a in pkg.iter('action'):
        cls = a.get('class') or ''
        allowed = [x.text for x in a.iter('allowed-methods')]
        src = os.path.join(SRC, 'app/src/main/java', cls.replace('.', '/') + '.java')
        body = read(src) if os.path.exists(src) else ''
        def perm(fn):
            m = re.search(fn + r'\(\)\s*\{(.*?)\n    \}', body, re.S); return re.sub(r'\s+', ' ', m.group(1)).strip() if m else 'default (UIAction)'
        res = {r.get('name', 'success'): (r.text or '').strip() for r in a.iter('result')}
        actions.append({'name': a.get('name'), 'module': pkg.get('name'), 'class': cls.split('.')[-1], 'allowedMethods': allowed,
                        'weblogPermission': perm('requiredWeblogPermissionActions'), 'globalPermission': perm('requiredGlobalPermissionActions'),
                        'results': res, 'source': rel(src) if body else 'roller/app/src/main/resources/struts.xml'})
write('actions.json', actions)

logics = []
SKIP = ('/ui/rendering/velocity/', '/planet/util/rome/', '/webservices/')
for f in sorted(glob.glob(JAVA + '/**/*.java', recursive=True)):
    if any(s in f for s in SKIP) or f.endswith('package-info.java'): continue
    t = read(f)
    cls = os.path.basename(f)[:-5]
    methods = re.findall(r'^\s+(?:public|protected|private)\s+(?:static\s+|final\s+|synchronized\s+)*[\w<>\[\], .?]+\s+(\w+)\s*\(', t, re.M)
    logics.append({'name': cls, 'module': rel(os.path.dirname(f)).split('/roller/', 2)[-1].split('roller/')[-1], 'methods': sorted(set(methods)),
                   'messageKeys': sorted(set(re.findall(r'add(?:Error|Message)\(\s*"([\w.]+)"', t))), 'mails': sorted(set(re.findall(r'MailUtil\.(send\w+)', t))),
                   'lines': t.count('\n'), 'source': rel(f)})
write('logics.json', logics)

sc = []
for f in sorted(glob.glob(SRC + '/app/src/main/webapp/WEB-INF/jsps/**/*.jsp', recursive=True)):
    t = read(f)
    sc.append({'name': os.path.basename(f)[:-4], 'module': os.path.basename(os.path.dirname(f)), 'fields': re.findall(r'<s:(textfield|password|textarea|checkbox|select|radio|file|hidden)\b[^>]*?name="([^"]+)"', t),
               'conditions': [re.sub(r'\s+', ' ', x) for x in re.findall(r'<s:if test="([^"]+)"', t)], 'submits': re.findall(r'<s:submit\b[^>]*?action="([^"]+)"', t), 'source': rel(f)})
write('screens.json', sc)

props = []
for p in ET.parse(RES + '/org/apache/roller/weblogger/config/runtimeConfigDefs.xml').getroot().iter('property-def'):
    props.append({'name': p.get('name'), 'module': 'settings', **{tag(c): (c.text or '').strip() for c in p}, 'source': 'roller/app/src/main/resources/org/apache/roller/weblogger/config/runtimeConfigDefs.xml'})
write('staticEntities.json', props)
val = []
for f in sorted(glob.glob(RES + '/**/*-validation.xml', recursive=True)):
    fields = []
    for fd in ET.parse(f).getroot().iter('field'):
        fields.append({'field': fd.get('name'), 'validators': [{'type': v.get('type'), 'params': {x.get('name'): x.text for x in v.iter('param')}, 'message': next((m.get('key') or m.text for m in v.iter('message')), None)} for v in fd.iter('field-validator')]})
    val.append({'name': os.path.basename(f), 'module': 'validation', 'fields': fields, 'source': rel(f)})
write('structures.json', val)
props2 = dict(re.findall(r'^([\w.]+)=(.*)$', read(RES + '/org/apache/roller/weblogger/config/roller.properties'), re.M))
write('timers.json', [{'name': k.split('.')[1], 'module': 'tasks', 'class': v, 'settings': {a: b for a, b in props2.items() if a.startswith('tasks.' + k.split('.')[1] + '.')}, 'source': 'roller/app/src/main/resources/org/apache/roller/weblogger/config/roller.properties'} for k, v in props2.items() if re.match(r'tasks\.\w+\.class$', k)])
write('roles.json', [{'name': k, 'module': 'security', 'actions': v, 'source': 'roller/app/src/main/resources/org/apache/roller/weblogger/config/roller.properties'} for k, v in props2.items() if k.startswith('role.action.')])
