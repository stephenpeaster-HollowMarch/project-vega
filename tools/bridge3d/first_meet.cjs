// How many graphics programs does a fight meet for the first time? The same start
// and the same moves on a fresh device, first and second start, with and without
// the list we ship. first_meet.cjs <web folder> [with|without] [out]
const {chromium}=require('playwright');const http=require('http'),fs=require('fs'),path=require('path'),os=require('os');const [,,dir,mode='with',out]=process.argv;if(out)fs.mkdirSync(out,{recursive:true});
const srv=http.createServer((q,r)=>{const f=path.join(dir,q.url==='/'?'index.html':q.url.split('?')[0].slice(1));if(!fs.existsSync(f)||mode==='without'&&/programs\.bin/.test(f)){r.writeHead(404);return r.end();}
 const t={'.html':'text/html','.js':'text/javascript','.png':'image/png'}[path.extname(f)]||'application/octet-stream';r.writeHead(200,{'Content-Type':t});r.end(fs.readFileSync(f));}).listen(0,'127.0.0.1',async()=>{
 const prof=fs.mkdtempSync(path.join(os.tmpdir(),'belle')),W=+(process.env.WIDE||192),H=Math.round(W*16/9)-1,k=W/540,up=(H/k-960)/2;
 const c=await chromium.launchPersistentContext(prof,{args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'],viewport:{width:W,height:H},hasTouch:true,isMobile:true,deviceScaleFactor:1});
 for(const n of process.env.ONCE?[1]:[1,2]){const p=await c.newPage();const log=[];p.on('pageerror',e=>log.push(e.message));
  await p.addInitScript(()=>{window.MK=[];let bt;Object.defineProperty(window,'belleTrace',{configurable:true,get(){return bt},set(v){const m=v.mark.bind(v);v.mark=(n)=>{window.MK.push([n,Math.round(performance.now())]);m(n)};bt=v}});});
  await p.goto('http://127.0.0.1:'+srv.address().port+'/');for(let i=0;i<200;i++){await p.waitForTimeout(300);if(await p.evaluate(()=>MK.some(m=>m[0]==='drawn')))break;}
  const tap=async(x,y,w)=>{await p.touchscreen.tap(x*k,(y+up)*k);await p.waitForTimeout(w);};const row=(n,i)=>{const h=Math.min(76,725/n);return 205+(725-n*h)*.3+(i+.5)*h;};
  let was={hits:0,misses:0,miss_ms:0};const say=async(what)=>{const s=await p.evaluate(()=>({...belleTrace.early.sum,late:0}));console.log(mode,'start',n,what.padEnd(10),'ready',s.hits-was.hits,'new',s.misses-was.misses,'waited',Math.round(s.miss_ms-was.miss_ms)+' ms','| given',s.given,'shared',s.shared,'shared used',s.shared_hits);was=s;if(out)await p.screenshot({path:out+'/'+mode+n+what+'.jpg',type:'jpeg'});};
  await say('picture');await p.waitForTimeout(6000);await tap(368,776,5000);await tap(270,805,3000);await tap(270,805,9000);await say('bridge');
  const go=async(name,steps,secs)=>{await tap(478,24-Math.max(0,up-14),1200);for(const [all,i] of steps)await tap(270,row(all,i),1000);await tap(270,382,1200);await tap(270,382,400);await p.waitForTimeout(secs*1000);await say(name);};
  // TOUR=1: what is new, looked at in the real page: squadron, recruiting after the chest, sword phase with the shield.
  if(process.env.TOUR){await go('hearts',[[11,7]],1);await go('wave2',[[11,3],[5,1]],7);for(let i=0;i<7;i++){await p.waitForTimeout(2500);await say('later'+i);}
   await go('chest',[[11,5],[6,0]],4);await tap(270,486,9000);await say('coins');for(let i=0;i<4;i++){await p.waitForTimeout(3000);await say('recruit'+i);}await tap(140,470,1500);await say('bought');await p.waitForTimeout(12000);await say('after');
   await go('sword',[[11,4],[4,0],[10,1]],14);for(let i=0;i<7;i++){await p.waitForTimeout(3000);await say('sword'+i);}}
  else{await go('wave',[[11,3],[5,1]],8);await go('hearts',[[11,7]],1);await go('fill',[[11,6]],3);await tap(420,905,8000);await say('overdrive');await go('chest',[[11,5],[6,0]],4);await tap(270,486,6000);await say('coins');await go('boss',[[11,4],[4,0],[10,0]],16);}
  console.log(mode,'start',n,JSON.stringify(await p.evaluate(()=>MK)),log.slice(0,3).join(' ; '));await p.waitForTimeout(3000);await p.evaluate(()=>belleTrace.mark('stage'));await p.waitForTimeout(12000);await p.close();}
 await c.close();fs.rmSync(prof,{recursive:true});srv.close();});
