// menu() on the running app: ARM=<lib file>. One line per case: result, sidebar width, toggle clicks, and the grid shown.
const L=require(process.env.P+'/tests/'+process.env.LIB);
(async()=>{await L.start();const s=await L.login('demo_anna');const p=s.page;p.setDefaultTimeout(4000);const T0=Date.now();
await p.context().addInitScript(()=>{window.__t=0;window.__log=[];document.addEventListener('click',e=>{const b=e.target.closest('.toggle-btn');if(b)window.__t++;const a=e.target.closest('a');if(a)window.__log.push(a.innerText.trim());},true);});
const run=async(name,w,cap,prep)=>{await L.atWidth(p,w);if(prep)await prep();await p.evaluate(()=>{window.__t=0;window.__log=[]});let r='ok';try{await L.menu(p,cap)}catch(e){r=e.message.split('\n')[0]}
 const o=await p.evaluate(()=>({open:!!document.querySelector('.mx-scrollcontainer-open'),px:Math.round(document.querySelector('.region-sidebar').getBoundingClientRect().width),toggles:window.__t,links:window.__log,title:(document.querySelector('.region-content h1,.region-content h2,.region-content .pageheader-title, .mx-name-pageTitle')||{}).innerText||document.title}));
 console.log(JSON.stringify({case:name,width:w,item:cap,result:r,...o}));};
await run('closed group',1440,'Supplier list');
await run('top-level item',1440,'All requests');
await run('collapsed rail, closed group',1440,'Archive',async()=>{await p.locator('.toggle-btn').first().click();await p.waitForTimeout(600)});
await run('no such item',1440,'Nope');
await run('phone, top-level item',390,'Approvals');
await run('phone, closed group',390,'Supplier list');
await run('top bar page, menu bar submenu',1440,'Cost centres',async()=>{await p.locator('.region-sidebar a[title="Suppliers"]').click();await p.waitForTimeout(1500)});
await L.logout(s);await L.stop();})().catch(async e=>{console.error(e);await L.stop();process.exit(1)});
