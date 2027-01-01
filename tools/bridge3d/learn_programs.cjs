// Plays every scene of a build once, through the DEV menu, and writes down each
// program the graphics chip was asked for: programs.bin, shipped with the update.
// learn_programs.cjs <web folder> [out folder for pictures]
// With QUICK=1 only the quick start of both heroines, added to the programs.bin that lies there.
// With ONLY="boss|enemy3" only these scenes, added in the same way.
const {chromium}=require('playwright');const http=require('http'),fs=require('fs'),path=require('path'),zlib=require('zlib');const [,,dir,out]=process.argv;if(out)fs.mkdirSync(out,{recursive:true});
const srv=http.createServer((q,r)=>{const f=path.join(dir,q.url==='/'?'index.html':q.url.split('?')[0].slice(1));if(!fs.existsSync(f)){r.writeHead(404);return r.end();}
 const t={'.html':'text/html','.js':'text/javascript','.png':'image/png'}[path.extname(f)]||'application/octet-stream';r.writeHead(200,{'Content-Type':t});r.end(fs.readFileSync(f));}).listen(0,'127.0.0.1',async()=>{
 const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});const W=192,H=340,k=W/540,up=(H/k-960)/2;
 let whole=null;const merge=(p)=>{if(!p)return;if(p.lines){p.texts=p.texts.map((t)=>t.map((n)=>p.lines[n]).join('\n'));delete p.lines;}if(!whole){whole=p;return;}const at=new Map(whole.texts.map((x,i)=>[x,i])),no=(x)=>{if(!at.has(x)){at.set(x,whole.texts.length);whole.texts.push(x);}return at.get(x);},have=new Map(whole.list.map((l)=>[JSON.stringify(l.slice(0,4)),l]));for(const l of p.list){const n=[no(p.texts[l[0]]),no(p.texts[l[1]]),l[2],l[3],l[4]],j=JSON.stringify(n.slice(0,4)),o=have.get(j);if(o){if(n[4]&&(!o[4]||n[4]<o[4]))o[4]=n[4];}else{whole.list.push(n);have.set(j,n);}}};
 const row=(n,i)=>{const h=Math.min(76,725/n);return 205+(725-n*h)*.3+(i+.5)*h;};
 const only=process.env.ONLY&&new RegExp(process.env.ONLY);
 if(process.env.QUICK||only)merge(JSON.parse(zlib.gunzipSync(fs.readFileSync(path.join(dir,'programs.bin')))));
 // Somebody who presses through at once needs a few more programs with the first picture of the fight (Codex).
 for(const hero of [0,1]){const c=await b.newContext({viewport:{width:W,height:H},hasTouch:true,isMobile:true,deviceScaleFactor:1});const p=await c.newPage();await p.route('**/programs.bin',(r)=>r.fulfill({status:404,body:''}));
  await p.goto('http://127.0.0.1:'+srv.address().port+'/');for(let i=0;i<400;i++){await p.waitForTimeout(100);if(await p.evaluate(()=>!document.getElementById('status')))break;}
  const tap=async(x,y,w)=>{await p.touchscreen.tap(x*k,(y+up)*k);await p.waitForTimeout(w);};await tap(368,776,1500);if(hero)await tap(400,420,600);await tap(270,805,1200);await tap(270,805,1200);await p.waitForTimeout(15000);if(out)await p.screenshot({path:out+'/quick'+hero+'.jpg',type:'jpeg',quality:60});
  const q=await p.evaluate(()=>belleTrace.early.parcel());console.log('quick',hero,q.list.length,'bridge',q.list.filter((l)=>l[4]===2).length);merge(q);await c.close();}
 if(!process.env.QUICK)await Promise.all([0,1].map(async(hero)=>{const c=await b.newContext({viewport:{width:W,height:H},hasTouch:true,isMobile:true,deviceScaleFactor:1});const p=await c.newPage();const log=[];p.on('pageerror',e=>log.push(e.message));
  await p.goto('http://127.0.0.1:'+srv.address().port+'/');for(let i=0;i<160;i++){await p.waitForTimeout(500);if(await p.evaluate(()=>!document.getElementById('status')))break;}
  const tap=async(x,y,w)=>{await p.touchscreen.tap(x*k,(y+up)*k);await p.waitForTimeout(w);};let n=0;const shot=async(t)=>{if(out)await p.screenshot({path:out+'/h'+hero+'_'+String(n++).padStart(2,'0')+'_'+t+'.jpg',type:'jpeg',quality:60});};
  await p.waitForTimeout(6000);await tap(368,776,5000);await shot('select');if(hero)await tap(400,420,2500);await tap(270,805,3000);await shot('level');await tap(270,805,7000);await shot('play');
  // Every choice is confirmed with YES and then PLAY NOW, both in the same place.
  // page of the menu and row in it, rows on that page, seconds of play, overdrive afterwards
  // A boss is only hit once he was tapped.
  const wait=async(name,ms)=>{if(!/^(dread|boss)/.test(name))return p.waitForTimeout(ms);for(let i=0;i<ms/1500;i++)await tap(270,300,1500);};
  const HOME=11,go=async(name,steps,secs,power)=>{if(only&&!only.test(name)&&!/^(first|mortal.|invincible)$/.test(name))return;await tap(478,24-Math.max(0,up-14),1200);for(const [all,i] of steps)await tap(270,row(all,i),1000);await tap(270,382,1200);await tap(270,382,400);await wait(name,secs*500);if(/^chest/.test(name))await tap(270,486,2500);await shot(name);if(power){await tap(420,905,secs*500);await shot(name+'_power');}else await wait(name,secs*500);const c=await p.evaluate(()=>belleTrace.early.count());console.log(hero,name,c);};
  await go('first',[[HOME,3],[5,0]],3); // a jump ends the lessons, they would stop the road
  for(const i of [6,4])await go('mortal'+i,[[HOME,4],[4,0],[11,i]],11); // his laser while the troops can still fall: thrown soldiers need programs of their own (Codex, 930)
  await go('invincible',[[HOME,7]],1); // or she falls and every later tap goes astray
  await go('fill',[[HOME,6]],6,true);
  for(const i of [1,2,3,4,5,6,7])await go('enemy'+i,[[HOME,1],[9,i]],5);
  for(const i of [1,3,5,6,7,8])await go('pickup'+i,[[HOME,2],[10,i]],4);
  if(!hero)for(const i of [0,1,2,3])await go('chest'+i,[[HOME,5],[6,i]],9);
  await go('chest'+(hero?1:4),[[HOME,5],[6,hero?1:4]],10);
  await go('dread',[[HOME,4],[4,0],[11,hero?1:0]],22,true);
  if(!hero){for(const i of [2,3,4,5,6,7,9])await go('dread'+i,[[HOME,4],[4,0],[11,i]],i===9?30:14); /* 9: his shield is broken, the solid body */}
  for(const i of [1,2])await go('wave'+i,[[HOME,3],[5,i]],10,true);
  for(const [q,m] of [[1,5],[2,5]])for(const i of [0,1,2,3])await go('boss'+q+i,[[HOME,4],[4,q],[m,i]],44);
  await go('fall',[[HOME,3],[5,3]],14);
  merge(await p.evaluate(()=>belleTrace.early.parcel()));if(log.length)console.log('ERR',log.slice(0,3));await c.close();}));
 // Every line of text once, the texts as lists of lines: 9 MB become a small file.
 const lines=[],at=new Map();whole.texts=whole.texts.map((t)=>t.split('\n').map((x)=>{if(!at.has(x)){at.set(x,lines.length);lines.push(x);}return at.get(x);}));whole.lines=lines;
 const z=zlib.gzipSync(JSON.stringify(whole),{level:9});fs.writeFileSync(path.join(dir,'programs.bin'),z);console.log('programs',whole.list.length,'texts',whole.texts.length,'bytes',z.length,'first',whole.list.filter(l=>l[4]===1).length,'bridge',whole.list.filter(l=>l[4]===2).length);await b.close();srv.close();});
