const {chromium}=require('playwright');const [,,url,out,w,h]=process.argv;
(async()=>{const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
 const c=await b.newContext({viewport:{width:+w,height:+h},deviceScaleFactor:1.5,isMobile:true,hasTouch:true});
 const p=await c.newPage();let ok;const r=new Promise(f=>ok=f);let bad=0;
 p.on('console',m=>{const t=m.text();if(/APEX ready/.test(t))ok();if(m.type()=='error'||/ERROR/.test(t)){bad++;console.log(t)}});p.on('pageerror',e=>{bad++;console.log('PAGEERROR',e.message)});
 await p.goto(url);await Promise.race([r,new Promise((_,j)=>setTimeout(()=>j(Error('no start')),35000))]);
 await p.waitForTimeout(800);await p.screenshot({path:out+'_title.png'});
 const k0=+w>+h?h/720:w/720,start=()=>p.touchscreen.tap(w/2,h*(+h>+w?.52:.46)+36*k0);await start();await p.waitForTimeout(1500);await p.screenshot({path:out+'_era.png'});await start();await p.waitForTimeout(400);
 const s=await c.newCDPSession(p);const t=(type,pts)=>s.send('Input.dispatchTouchEvent',{type,touchPoints:pts});
 const L={x:w*.2,y:h*.8,id:1},R={...L,x:L.x+45};
 // same button positions as pad.gd
 const k=+w>+h?h/720:w/720,tall=+h>+w,J={x:w-128*k,y:h-(tall?230:128)*k,id:2};
 await t('touchStart',[L]);await t('touchMove',[R]);await p.waitForTimeout(700);
 for(let i=0;i<2;i++){await t('touchStart',[R,J]);await p.waitForTimeout(350);if(i==0)await p.screenshot({path:out+'_play.png'});await t('touchEnd',[J]);await p.waitForTimeout(500);}
 await p.screenshot({path:out+'_play2.png'});await t('touchEnd',[]);
 // the hunt must survive a reload
 const save=await p.evaluate(()=>localStorage.getItem('apex_save'));if(!save){bad++;console.log('nothing saved')}
 const again=new Promise(f=>ok=f);await p.reload();await again;await p.waitForTimeout(900);await p.screenshot({path:out+'_again.png'});await start();await p.waitForTimeout(900);await p.screenshot({path:out+'_continue.png'});
 console.log(bad?'FAIL':'PASS',w+'x'+h);await b.close();})().catch(e=>{console.log('FAIL',e.message);process.exit(1)});
