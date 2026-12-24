// two users save at the same moment; reserve race on one report; receive race
const a=require('./app.js');const {n,settle,pick,BASE}=a;const f=(p,x)=>n(p,x).locator('input,textarea').first();
(async()=>{const b=await a.launch();const [m,j]=await Promise.all([a.login(b,'clerk.marit'),a.login(b,'clerk.joost')]);
for(let i=0;i<3;i++){const urls=await Promise.all([m,j].map(async p=>{await p.goto(BASE+'/p/start');await settle(p);await n(p,'registerItemButton').click();await settle(p);await f(p,'titleInput').fill('Race '+i);await pick(p,'categoryInput','Clothing');await f(p,'foundPlaceInput').fill('x')}));
await Promise.all([m,j].map(p=>n(p,'saveButton').click()));await Promise.all([m,j].map(async p=>{await n(p,'keepValue').waitFor()}));console.log(i,await n(m,'number').innerText(),await n(j,'number').innerText());}
const A=m.url(),B=j.url();await n(m,'registeredValue').waitFor();
// both items reserve R-0001 (Clothing, lost T-10): items found today
await Promise.all([m,j].map(async p=>{await n(p,'reserveButton').first().click();await settle(p)}));
await Promise.all([m,j].map(p=>p.locator('[role=row]').filter({hasText:'R-0001'}).locator('.mx-name-reserveButton').click()));await Promise.all([m,j].map(p=>p.waitForTimeout(1500)));
console.log('states',await n(m,'state').innerText(),await n(j,'state').innerText(),'|',(await Promise.all([m,j].map(p=>p.locator('.lf-alert').allInnerTexts()))).flat().join());
await a.logout(m);await a.logout(j);await b.close()})().catch(e=>{console.log(e.message.slice(0,400));process.exit(1)})
