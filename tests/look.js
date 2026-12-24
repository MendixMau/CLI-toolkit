// node look.js <user|-> <width> <outdir> <path>...   ; user '-' = anonymous
const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const [,,user,w,out,...paths]=process.argv;fs.mkdirSync(out,{recursive:true});const b=await chromium.launch();const c=await b.newContext({viewport:{width:+w,height:900}});const p=await c.newPage();const base=process.env.BASE||'http://localhost:8080';
p.on('console',m=>{if(m.type()==='error')console.log('CONSOLE',m.text().slice(0,300))});p.on('pageerror',e=>console.log('PAGEERR',String(e).slice(0,300)));
if(user!=='-'){await p.goto(base+'/login.html');await p.fill('#usernameInput',user);await p.fill('#passwordInput',process.env.DEMO_PW);await p.click('#loginButton');await p.waitForSelector('.fw-top',{timeout:30000});await p.waitForTimeout(800);}
for(const x of paths){await p.goto(base+x);try{await p.waitForSelector('.fw-shell .mx-text, .fw-login',{timeout:20000})}catch(e){console.log('NO SHELL',x)}await p.waitForLoadState('networkidle').catch(()=>{});await p.waitForTimeout(500);
 const f=out+'/'+(x.replace(/^\/p?\/?/,'').replace(/\W+/g,'_')||'root')+'-'+w+'.png';await p.screenshot({path:f,fullPage:true});
 const o=await p.evaluate(()=>document.documentElement.scrollWidth-innerWidth);console.log(x,p.url(),'overflow',o,'dialog',await p.locator('.modal-dialog').count());}
if(user!=='-'){await p.locator('text=Sign out').first().click().catch(()=>{});await p.waitForTimeout(500)}else{await p.evaluate(()=>window.mx&&mx.session&&mx.session.logout&&mx.session.logout()).catch(()=>{})}
await b.close()})().catch(e=>{console.error(e);process.exit(1)})
