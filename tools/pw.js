// tiny driver for looks: node tools/pw.js <user> <width> <out.png> [js steps...]; steps: click:text, row:text, goto:path, wait:ms, fill:label=value, shot:file
const {chromium}=require('playwright');(async()=>{const [u,w,out,...st]=process.argv.slice(2);const b=await chromium.launch();const c=await b.newContext({viewport:{width:+w,height:+w<800?844:900}});const p=await c.newPage();
const errs=[];p.on('console',m=>{if(m.type()==='error')errs.push(m.text().slice(0,200))});
const idle=async()=>{await p.waitForLoadState('networkidle').catch(()=>{});await p.waitForTimeout(500)};
await p.goto('http://localhost:8080/login.html');await p.fill('#usernameInput',u);await p.fill('#passwordInput',process.env.DEMO_PW);await p.click('#loginButton');await p.waitForURL(x=>!/login/.test(x),{timeout:15000});await idle();
try{for(const s of st){const i=s.indexOf(':');const k=s.slice(0,i),v=s.slice(i+1);
if(k==='click')await p.locator(`button:has-text("${v}"),a:has-text("${v}")`).filter({visible:true}).first().click();
if(k==='row')await p.locator(`[role=row]:has-text("${v}") [role=gridcell], .sp-row:has-text("${v}")`).first().click();
if(k==='name')await p.locator(`.mx-name-${v}`).first().click();
if(k==='goto')await p.goto('http://localhost:8080/'+v);
if(k==='fill'){const [n,x]=v.split('=');await p.locator(`.mx-name-${n} input,.mx-name-${n} textarea`).first().fill(x)}
if(k==='shot')await p.screenshot({path:v,fullPage:true});if(k==='text')console.log((await p.innerText('body')).slice(0,+v||3000));
await idle()}}catch(e){console.log('ERR',e.message.slice(0,300))}
await p.screenshot({path:out,fullPage:true});console.log('url',p.url());if(errs.length)console.log('console',errs.slice(0,4));
await p.evaluate(()=>window.mx&&mx.logout&&mx.logout()).catch(()=>{});await p.waitForTimeout(500);await b.close()})()
