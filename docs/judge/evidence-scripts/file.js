process.chdir('/tmp/judge');const w=require('/tmp/judge/tests/w.js');
(async()=>{await w.start();let s=await w.login('nora'),p=s.page;await w.go(p,'manage/harbourlight/media');const src=await p.evaluate(()=>[...document.querySelectorAll('img')].map(i=>i.src));console.log('addresses',src.map(x=>x.replace(/\d{6,}/g,'N')));
const f=async(p,u)=>p.evaluate(async u=>{const r=await fetch(u);const b=await r.arrayBuffer();const h=await crypto.subtle.digest('SHA-1',b);return r.status+' '+r.headers.get('content-type')+' '+b.byteLength+' '+[...new Uint8Array(h)].slice(0,4).map(x=>x.toString(16)).join('')},u);
const urls=src.filter(x=>/guid/.test(x)).flatMap(u=>[u,u.replace('&thumb=true','')]);
const ids=urls.map(u=>(u.match(/guid=(\d+)/)||[])[1]);
const byId=(p,ids)=>p.evaluate(async ids=>{const t=mx.session.getConfig('csrftoken');const o=[];for(const a of ['retrieve_by_ids'] ){const r=await fetch('/xas/',{method:'POST',headers:{'Content-Type':'application/json','X-Csrf-Token':t},body:JSON.stringify({action:a,params:{ids,schema:{}}})});o.push(a+' '+r.status+' '+(await r.text()).slice(0,300))}return o},ids);
console.log('nora',await Promise.all(urls.map(u=>f(p,u))),await byId(p,[ids[0]]));await w.logout(s);
for(const who of ['timo','lena','bram','greta','adminada']){s=await w.login(who);p=s.page;await w.go(p,'menu');console.log(who,await Promise.all(urls.map(u=>f(p,u))),await byId(p,[ids[0]]));if(who==='lena'){await w.go(p,'manage/harbourlight/media');console.log('lena media screen:',(await w.body(p)).slice(0,250))}await w.logout(s)}
const g=await w.guest();await w.go(g.page,'home');console.log('visitor',await Promise.all(urls.map(u=>f(g.page,u))));await g.close();await w.stop();process.exit(0)})().catch(async e=>{console.log(e.message);await w.stop();process.exit(1)})
