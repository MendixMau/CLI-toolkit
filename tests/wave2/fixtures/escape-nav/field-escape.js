// arms: stock js vs guard js, served by route interception over the same running app
const fs=require('fs');process.chdir(process.env.P); const L=require(process.env.P+'/tests/lib.js');
const st=p=>p.evaluate(()=>({open:!!document.querySelector('.mx-scrollcontainer-open'),px:Math.round(document.querySelector('.region-sidebar').getBoundingClientRect().width),dlg:document.querySelectorAll('.modal-dialog').length,combo:[...document.querySelectorAll('[role=combobox],[aria-haspopup]')].filter(e=>!e.matches('.toggle-btn')&&e.getAttribute('aria-expanded')==='true').length,focus:(document.activeElement.className||'').match(/mx-name-\S+|widget-\S+/)?.[0]||document.activeElement.tagName,exp:document.querySelector('.toggle-btn').getAttribute('aria-expanded')}));
(async()=>{ await L.start(); const s=await L.login('demo_anna'); const p=s.page; const out={};
for(const arm of [process.env.ARM]){ const r=out[arm]={};
 await p.unroute('**/ham-phone-nav.js*').catch(()=>{});
 await p.route('**/ham-phone-nav.js*',x=>x.fulfill({contentType:'text/javascript',body:fs.readFileSync(process.env.S+'/'+arm+'.js','utf8')}));
 const note=async k=>{await p.waitForTimeout(500);r[k]=await st(p);};
 const esc=async k=>{await p.keyboard.press('Escape');await note(k);};
 const open=async w=>{await L.atWidth(p,w);await L.menu(p,'All requests');};
 await open(1440); await note('1440 load');
 // smallest width seen in any frame after the key: a flicker shows here
 await p.evaluate(()=>{window.__min=1e9;window.__n=0;const f=()=>{window.__n++;window.__min=Math.min(window.__min,document.querySelector('.region-sidebar').getBoundingClientRect().width);window.__r=requestAnimationFrame(f)};f();});
 await esc('1440 Escape'); r.minFrame=await p.evaluate(()=>[Math.round(window.__min),window.__n>5]); await esc('1440 second Escape');
 await open(1440); await p.evaluate(()=>{const i=document.createElement('input');i.id='probe';i.className='mx-name-probeInput';document.querySelector('.region-content').append(i);window.__blur=0;i.addEventListener('blur',()=>window.__blur++);i.focus();}); await esc('typing, Escape'); r.blurs=await p.evaluate(()=>window.__blur);
 await open(1440); await p.locator('.mx-name-newButton').click(); await p.waitForTimeout(900); await note('popup open');
 await p.locator('.mx-name-statusComboBox input:visible, .mx-name-statusComboBox [role=combobox]').first().click(); await note('popup dropdown open'); await esc('popup dropdown Escape'); 
 await esc('popup Escape 1'); await esc('popup Escape 2');
 await open(1440); await p.locator('.mx-name-newButton').click(); await p.waitForTimeout(900); await esc('plain popup Escape');
 await open(1440); await p.locator('.column-selector-button').first().click().catch(e=>r.colErr=e.message.slice(0,80)); await note('column menu open'); await esc('column menu Escape');
 await p.locator('.toggle-btn').first().click(); await note('user closed it'); await esc('Escape while closed'); await p.locator('.toggle-btn').first().click(); await note('user opened it');
 await open(768); await esc('768 Escape');
 await open(767); await note('767 load'); await p.locator('.toggle-btn').first().click(); await note('767 opened'); await esc('767 Escape');
 await open(390); await p.locator('.toggle-btn').first().click(); await note('390 opened'); await esc('390 Escape');
}
await L.logout(s);await L.stop(); fs.writeFileSync(process.env.S+'/field-'+process.env.ARM+'.json',JSON.stringify(out));
for(const k of Object.keys(out[process.env.ARM])) console.log(k.padEnd(24),JSON.stringify(out[process.env.ARM][k]));
})().catch(async e=>{console.error(e);await L.stop();process.exit(1)});
