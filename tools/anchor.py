import json,subprocess,os
M={'F001:Q1':'P6-02','F002:Q1':'P1-04','F002:Q2':'P1-05','F003:Q1':'P2-04','F003:Q2':'P2-03','F004:Q1':'P3-03','F005:Q1':'P4-01','F005:Q2':'P4-01','F006:Q1':'P5-05'}
f='design/question-anchors.json'
o=json.loads(subprocess.run(['node','bin/process-map.js','anchor','--json'],capture_output=True,text=True).stdout or '[]')
d=json.load(open(f))
for x in o:
    i=x['id']; x.pop('text',None)
    if i in M: x['targets']=[dict(type='step',step=M[i])]; x['basis']='The answer changes what happens in this step'
    else: x['targets']=[dict(type='global',bucket={'0':'Scope','1':'Scope','3':'App structure','4':'Build plan'}.get(i[1],'Build plan'))]; x['basis']='Applies to the whole app'
    d['anchors'].append(x)
json.dump(d,open(f,'w'),indent=1)
print(subprocess.run(['node','bin/process-map.js','anchor'],capture_output=True,text=True).stdout.splitlines()[-1:])
