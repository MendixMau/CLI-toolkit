process.chdir('/tmp/judge');const w=require('/tmp/judge/tests/w.js');
const send=(p,d)=>p.evaluate(async d=>{const t=mx.session.getConfig('csrftoken');const r=await fetch('/xas/',{method:'POST',headers:{'Content-Type':'application/json','X-Csrf-Token':t},body:d});return r.status+' '+(await r.text()).slice(0,260)},d);
(async()=>{await w.start();let s=await w.login('bram'),p=s.page;const cap={};let key=null;p.on('request',r=>{if(key&&/xas/.test(r.url())&&r.postData()&&/runtimeOperation|executeaction/.test(r.postData()))(cap[key]=cap[key]||[]).push(r.postData())});let wid;p.on('response',async r=>{if(/xas/.test(r.url())){const t=await r.text().catch(()=>'');const m=t.match(/"objectType":"Weblogs\.Weblog","guid":"(\d+)"/);if(m)wid=m[1]}});
await w.go(p,'manage/slowbread/comments');const state=async()=>(await w.go(p,'manage/slowbread/comments'),(await w.rows(p,'commentList')).map(x=>x.slice(0,24)+'|'+(x.match(/Pending|Approved|Disapproved|Spam/)||[])[0]));
console.log('before',await state());key='disapprove';await w.click(p,'disapproveButton',w.row(p,'commentList','Great start'));await w.box(p);key=null;await w.go(p,'manage/slowbread/comments');await w.click(p,'approveButton',w.row(p,'commentList','Great start'));await w.box(p);
await w.go(p,'manage/slowbread/settings');key='settings';await w.fill(p,'taglineInput','One loaf a week.').catch(e=>console.log('tagline',e.message.slice(0,60)));await w.click(p,'saveButton');await w.box(p).catch(()=>{});key=null;
console.log('captured',Object.entries(cap).map(([k,v])=>k+':'+v.length));console.log('restored',await state());
const cur=async()=>{await w.go(p,'manage/slowbread/settings');return await w.val(p,'taglineInput').catch(()=>'?')};
for(const who of ['milo','greta','visitor']){const o=who==='visitor'?await w.guest():await w.login(who);await w.go(o.page,who==='visitor'?'home':'menu');for(const [k,v] of Object.entries(cap))for(const d of v)console.log(who,k,(await send(o.page,d)).slice(0,130));
 console.log(who,'commit weblog',await send(o.page,JSON.stringify({action:'commit',params:{guids:[wid]},changes:{[wid]:{Name:{value:'Hacked'}}},objects:[]})));
 console.log('after',who,await state(),await cur());if(o.close)await o.close();else await w.logout(o)}
console.log('control bram commit',await send(p,JSON.stringify({action:'commit',params:{guids:[wid]},changes:{[wid]:{Name:{value:'Hacked'}}},objects:[]})));
console.log('control bram replays disapprove',(await send(p,cap.disapprove[0])).slice(0,130),await state());await w.go(p,'menu');console.log((await w.rows(p,'menuList')));
await w.logout(s);await w.stop();process.exit(0)})().catch(async e=>{console.log('ERR',e.message.slice(0,300));await w.stop();process.exit(1)})
