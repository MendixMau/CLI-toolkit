import json,os,urllib.request,http.cookiejar,sys
def sess(base):
    cj=http.cookiejar.CookieJar();op=urllib.request.build_opener(urllib.request.ProxyHandler({}),urllib.request.HTTPCookieProcessor(cj));return op
def call(op,base,path,body=None,h={}):
    r=urllib.request.Request(base+path,data=json.dumps(body).encode() if body is not None else None,headers={'Content-Type':'application/json',**h})
    try:
        x=op.open(r,timeout=20);return x.status,x.read(3000).decode('utf8','replace')
    except urllib.error.HTTPError as e: return e.code,e.read(500).decode('utf8','replace')
def login(base,u,p):
    op=sess(base);s,b=call(op,base,'/xas/',{'action':'login','params':{'username':u,'password':p}});return s,op,b
pw=os.environ['DEMO_PW']
for name,base in (('noenv',sys.argv[1]),('seeded',sys.argv[2])):
    print('##',name)
    for u,p in (('nora',pw),('adminada',pw),('MxAdmin','1'),('MxAdmin',pw),('Administrator','1'),('demo_administrator',pw)):
        s,op,b=login(base,u,p);print('login',u,s)
        if s==200: call(op,base,'/xas/',{'action':'logout','params':{}},{'X-Csrf-Token':json.loads(b).get('csrftoken','')})
    op=sess(base)
    for path in ('/','/rest/','/odata/','/api/','/api-doc/','/rest-doc/','/ws-doc/','/ws/','/p/admin/users','/debugger/','/_mxdevtools/','/file?guid=1','/metamodel.json','/oauth/','/link/'):
        s,b=call(op,base,path);print(path,s,len(b),b[:70].replace('\n',' '))
    s,b=call(op,base,'/xas/',{'action':'get_session_data','params':{}});print('session_data',s,b[:900])
