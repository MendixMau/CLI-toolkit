# subset.py <base-app> <head-app> <out-dir> <Page,...>: copy the real units the named pages reach (and their container
# chains) from both trees into <out>/base/app and <out>/head/app, with a .mpr whose Unit table holds only those rows.
import importlib.util, os, shutil, sqlite3, sys, uuid
spec = importlib.util.spec_from_file_location('mi', os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', '..', 'project-bin', 'model-impact.py'))
mi = importlib.util.module_from_spec(spec); spec.loader.exec_module(mi)
base, head, out, pages = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4].split(',')
H = mi.tree(head); B = mi.tree(base)
Q, kind, refs, refrole, calc = mi.refgraph(H)
keep_q = set()
for p in pages:
    s = set(); mi.closure(refs, kind, p, s); keep_q |= s
keep_q |= {q for q in keep_q}
ids = {k for k, u in H.items() if u['qname'] in keep_q and u['type'] in mi.DOCTYPES and (u['type'] != 'Forms$Page' or u['qname'] in pages)}
# domain models of the modules involved, project security/settings (inventory reads them), container chains
mods = {H[k]['module'] for k in ids}
ids |= {k for k, u in H.items() if u['type'] in ('DomainModels$DomainModel', 'Security$ProjectSecurity', 'Settings$ProjectSettings') and (u['module'] in mods or u['type'].startswith(('Security$Project', 'Settings$')))}
def chain(k):
    seen = set()
    while k and k in H and k not in seen:
        seen.add(k); yield k; k = H[k]['container']
allids = set()
for k in list(ids): allids |= set(chain(k))
for tree_dir, T, tag in ((base, B, 'base'), (head, H, 'head')):
    dst = os.path.join(out, tag, 'app'); os.makedirs(os.path.join(dst, 'mprcontents'), exist_ok=True)
    mpr = [f for f in os.listdir(tree_dir) if f.endswith('.mpr')][0]
    shutil.copy(os.path.join(tree_dir, mpr), os.path.join(dst, mpr))
    c = sqlite3.connect(os.path.join(dst, mpr))
    rows = [r[0] for r in c.execute('select UnitID from Unit')]
    for r in rows:
        if str(uuid.UUID(bytes_le=r)) not in allids: c.execute('delete from Unit where UnitID=?', (r,))
    c.execute('delete from _Transaction'); c.commit(); c.execute('vacuum'); c.close()
    n = 0
    for k in allids:
        if k in T:
            rel = os.path.relpath(T[k]['path'], os.path.join(tree_dir, 'mprcontents'))
            os.makedirs(os.path.dirname(os.path.join(dst, 'mprcontents', rel)), exist_ok=True)
            shutil.copy(T[k]['path'], os.path.join(dst, 'mprcontents', rel)); n += 1
    print(tag, 'units', n)
