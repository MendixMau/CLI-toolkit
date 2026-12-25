process.chdir('/tmp/judge');const w=require('/tmp/judge/tests/w.js');const O='/tmp/judge/docs/judge/shots/';const only=process.argv[2];
let n=0;const shot=(p,r,s)=>p.screenshot({path:O+`works-${String(++n).padStart(2,'0')}-${r}-${s}.png`,fullPage:true});
const log=(...a)=>console.log(n,...a.map(x=>typeof x==='string'?x:JSON.stringify(x)));
const tick=async p=>{await w.idle(p);await w.wait(p,500)};
const T='Oat porridge loaf '+Date.now()%100000;
const msg=async p=>(await w.box(p).catch(()=>''))||'';
async function comment(p,o){const q=(await w.text(p,'questionText'));const m=q.match(/(\d+)\s*\+\s*(\d+)/);await w.fill(p,'commentNameInput',o.name);await w.fill(p,'commentEmailInput',o.email);await w.fill(p,'commentTextInput',o.text);await w.fill(p,'commentAnswerInput',o.answer!==undefined?o.answer:+m[1]+ +m[2]);await w.click(p,'commentButton');await tick(p);return 'msg='+await w.text(p,'commentMessage')+' err='+await w.text(p,'commentErrorText')}
(async()=>{await w.start();
 // 1 milo (Limited) from the public home
 let s=await w.login('milo'),p=s.page;await w.go(p,'menu');await shot(p,'limited','menu');
 await w.click(p,'newEntryButton',w.row(p,'menuList','Slow Bread'));await tick(p);log('post offered to Limited:',await w.has(p,'postButton'),'submit:',await w.has(p,'submitButton'));
 await w.click(p,'submitButton');await tick(p);log('blank refused:',await w.err(p));await shot(p,'limited','blank-refused');
 await w.fill(p,'titleInput',T);await w.fill(p,'textInput','<p>Oats keep it <b>moist</b>.</p><script>window.__x=1</script>');await w.fill(p,'tagsInput','oats bread');await w.click(p,'submitButton');log('submit:',await msg(p));await tick(p);await shot(p,'limited','submitted');await w.logout(s);
 // 2 bram (Admin) from his menu
 s=await w.login('bram');p=s.page;await w.go(p,'menu');await shot(p,'admin','menu');await w.click(p,'newEntryButton',w.row(p,'menuList','Slow Bread'));await tick(p);
 const pend=await w.rows(p,'listPending');log('pending list:',pend);await w.row(p,'listPending',T).locator('button,a').first().click();await tick(p);log('opened:',await w.val(p,'titleInput'));await shot(p,'admin','review');
 await w.click(p,'postButton');log('post:',await msg(p));await tick(p);const url=await p.locator('.mx-name-viewButton').count();await shot(p,'admin','published');
 // 3 visitor from the home
 const g=await w.guest();const q=g.page;await q.goto(process.env.BASE);await tick(q);log('home url',q.url());log('on home:',(await w.rows(q,'recentList')).slice(0,2));await shot(q,'visitor','home');
 await w.row(q,'recentList',T).locator('button,a').first().click();await tick(q);log('entry:',(await w.body(q)).slice(0,300),'script ran',await q.evaluate(()=>window.__x));
 log('wrong answer:',await comment(q,{name:'Una',email:'una@example.net',text:'How long in the oven?',answer:'999'}));await shot(q,'visitor','wrong-answer');log('kept text:',await w.val(q,'commentTextInput'));
 log('comment:',await comment(q,{name:'Una',email:'una@example.net',text:'How long in the oven?'}));await shot(q,'visitor','comment-posted');
 // 4 bram approves
 await w.go(p,'menu');await w.click(p,'commentsButton',w.row(p,'menuList','Slow Bread'));await tick(p);log('comments:',(await w.rows(p,'commentList')).slice(0,2));await shot(p,'admin','comments');
 await w.click(p,'approveButton',w.row(p,'commentList','How long'));log('approve:',await msg(p));await tick(p);await shot(p,'admin','approved');await w.logout(s);
 // 5 visitor reads back
 await q.reload();await tick(q);log('visible:',/How long in the oven/.test(await w.body(q)));await shot(q,'visitor','comment-visible');await g.close();
 // 6 administrator reads the mails
 s=await w.login('admin');p=s.page;await w.go(p,'menu');await w.click(p,'serverAdminButton');await tick(p);await shot(p,'siteadmin','administration');await p.getByText('Would be sent').locator('visible=true').first().click();await tick(p);log('mails:',(await w.rows(p,'sentList')).slice(0,4));await shot(p,'siteadmin','would-be-sent');await w.logout(s);
 await w.stop();process.exit(0)})().catch(async e=>{console.log('STOP',n,e.message.slice(0,500));await w.stop();process.exit(1)})
