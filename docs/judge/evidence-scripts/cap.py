import json,os,sys,urllib.request,http.cookiejar
B=sys.argv[1];pw=os.environ['DEMO_PW'];ops=[];n=0
def call(op,b,h={}):
    try:
        x=op.open(urllib.request.Request(B+'/xas/',data=json.dumps(b).encode(),headers={'Content-Type':'application/json',**h}),timeout=20);return x.status,json.loads(x.read() or b'{}')
    except urllib.error.HTTPError as e:return e.code,{}
for u in ['nora','timo','lena','bram','sara','milo','ines']:
    op=urllib.request.build_opener(urllib.request.ProxyHandler({}),urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()));s,j=call(op,{'action':'login','params':{'username':u,'password':pw}});print(u,s,end='; ')
    if s==200:ops.append((op,j.get('csrftoken','')))
print('| sign-ins that fit:',len(ops),'of 6')
print('sign-out',[call(o,{'action':'logout','params':{}},{'X-Csrf-Token':t})[0] for o,t in ops])
