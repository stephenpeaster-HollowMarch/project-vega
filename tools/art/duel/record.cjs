// The filmed duel in the real page, with finger taps on the rings. film_web.cjs <web> <out> <miss: number of the ring left out, or -1> <seconds> [height]
const {chromium}=require('playwright');const http=require('http'),fs=require('fs'),path=require('path');const [,,dir,out,missS,secs,high]=process.argv;const miss=+missS;fs.mkdirSync(out,{recursive:true});
const srv=http.createServer((q,r)=>{const f=path.join(dir,q.url==='/'?'index.html':q.url.split('?')[0].slice(1));if(!fs.existsSync(f)){r.writeHead(404);return r.end();}
 const t={'.html':'text/html','.js':'text/javascript','.png':'image/png'}[path.extname(f)]||'application/octet-stream';r.writeHead(200,{'Content-Type':t});r.end(fs.readFileSync(f));}).listen(0,'127.0.0.1',async()=>{
 const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});const H=+(high||680);const c=await b.newContext({viewport:{width:384,height:H},hasTouch:true,isMobile:true,deviceScaleFactor:1});const p=await c.newPage();await p.addInitScript(()=>{const old=AudioNode.prototype.connect;AudioNode.prototype.connect=function(d,...a){if(d instanceof AudioDestinationNode){const x=this.context;if(!x.tapout){x.tapout=x.createMediaStreamDestination();window.X=x;}old.call(this,x.tapout);}return old.call(this,d,...a);};});const log=[];
 p.on('console',m=>{if(m.type()==='error')log.push(m.text().slice(0,260))});p.on('pageerror',e=>log.push('PAGEERR '+e.message));
 await p.goto('http://127.0.0.1:'+srv.address().port+'/');for(let i=0;i<80;i++){await p.waitForTimeout(500);if(await p.evaluate(()=>!document.getElementById('status')))break;}
 const k=384/540,up=(H/k-960)/2;let n=0;const tap=async(x,y,w)=>{await p.touchscreen.tap(x*k,(y+up)*k);await p.waitForTimeout(w);};const row=(n,i)=>{const h=Math.min(76,725/n);return 205+(725-n*h)*.3+(i+.5)*h;};
 const shot=async(n)=>p.screenshot({path:out+'/a'+n+'.jpg',type:'jpeg',quality:70});await p.waitForTimeout(4000);await tap(368,776,5000);await shot(0);await tap(270,805,3000);await shot(1);await tap(270,805,5000);await shot(2);await tap(478,24-Math.max(0,up-14),1500);await shot(3);await tap(270,row(11,4),1200);await tap(270,row(4,0),1200);await shot(4);await tap(270,row(10,2),1200);await shot(5);await tap(270,382,1200);await tap(270,382,600);
 await p.evaluate(()=>{const D=window.belleDuel,f=D.frame.bind(D);window.T=[];D.frame=(t,x)=>{const a=performance.now(),r=f(t,x);window.T.push([+t.toFixed(3),+r.toFixed(3),+(performance.now()-a).toFixed(1),Math.round(a)]);window.R=JSON.parse(x).filter(c=>c[0]===0&&c[1]===0&&c[7]>900).map(c=>[c[2]/10,c[3]/10]);return r;};});
 
 await p.evaluate(()=>{const D=window.belleDuel,f=D.frame;window.LOG=[];D.frame=(t,x)=>{window.LOG.push([performance.now(),t,x]);return f(t,x);};
  if(window.X&&X.tapout){window.CH=[];const m=new MediaRecorder(X.tapout.stream,{mimeType:'audio/webm;codecs=opus',audioBitsPerSecond:160000});m.ondataavailable=e=>CH.push(e.data);m.start(500);window.MR=m;window.AT=performance.now();}});
 const t0=Date.now();let seen=0,first=0,lastRing='';
 while(Date.now()-t0<secs*1000){const r=await p.evaluate(()=>{const l=(window.R||[]);return [l,LOG.length,LOG.length?performance.now()-LOG[LOG.length-1][0]:0];});
  if(r[0].length&&(miss<0||seen<miss)){await p.waitForTimeout(230);const live=await p.evaluate(()=>window.R);if(live.length){await tap(live[0][0],live[0][1],120);seen++;}}
  else await p.waitForTimeout(50);if(r[1]&&r[2]>2500)break;}
 await p.screenshot({path:out+'/after.jpg',type:'jpeg',quality:85});
 const info=await p.evaluate(async()=>{let a='';if(window.MR){await new Promise(k=>{MR.onstop=k;MR.stop();});const u=new Uint8Array(await new Blob(CH).arrayBuffer());for(let i=0;i<u.length;i+=8192)a+=String.fromCharCode(...u.subarray(i,i+8192));a=btoa(a);}return [a,window.AT,LOG.map(l=>[l[0],l[1],l[2]])];});
 fs.writeFileSync(out+'/sound.webm',Buffer.from(info[0],'base64'));fs.writeFileSync(out+'/log.json',JSON.stringify({at:info[1],log:info[2]}));
 console.log('rings tapped',seen,'steps',info[2].length,'seconds',(info[2].length?(info[2][info[2].length-1][0]-info[2][0][0])/1000:0).toFixed(2),'sound bytes',info[0].length);
 console.log(log.filter(x=>!x.includes('ReadPixels')).slice(0,6).join('\n'));await b.close();srv.close();});
