#!/usr/bin/env bash
# The buttons of every page and snippet, from the model, for tests/sweep.js: scripts/sweep-inventory.sh > inventory.json
cd "$(dirname "$0")/.." || exit 1
python3 - <<'P'
import subprocess,re,json
def read(f): return subprocess.run(['python3','bin/mcp-call.py','read',f],capture_output=True,text=True).stdout
out=[]; snip={}
names=re.findall(r'#<ref ([A-Za-z]+\.[A-Za-z_0-9]+)>',read("(map (lambda (m) (documents 'Snippet m)) '(Platform Weblogs Entries Reader Planet))"))
def view(n,k):
    t=read(f"(page-view (ref '{n} '{k}))"); return sorted(set(re.findall(r'\(action-button ([A-Za-z_0-9]+)',t))), re.findall(r'\(snippet-call \w+ ([A-Za-z.]+_?\w*)',t)
for n in names: snip[n]=view(n,'Snippet')
for m in 'Platform Weblogs Entries Reader Planet'.split():
    for n in re.findall(r'#<ref ([A-Za-z]+\.[A-Za-z_0-9]+)>',read(f"(documents 'Page '{m})")):
        b,sn=view(n,'Page'); u=re.search(r"\(value \"?([^\")]*)",read(f"(property (ref '{n} 'Page) 'url)"))
        for s in sn:
            if not s.endswith('Nav'): b=sorted(set(b+snip.get(s,[[],[]])[0]))
        out.append(dict(page=n,module=m,url=(u[1] if u else ''),buttons=b))
for s in ('Weblogs.SNIP_WeblogNav','Platform.SNIP_AdminNav','Platform.SNIP_TopBar'): out.append(dict(page=s,module=s.split('.')[0],url={'Weblogs.SNIP_WeblogNav':'manage/harbourlight/settings','Platform.SNIP_AdminNav':'admin/configuration','Platform.SNIP_TopBar':'menu'}[s],buttons=snip[s][0]))
print(json.dumps(out,indent=1))
P
