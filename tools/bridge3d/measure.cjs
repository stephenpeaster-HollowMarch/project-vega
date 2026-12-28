// Inject observation hooks into the loopback test page only.
const {chromium}=require('playwright')
;(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROME||'/usr/bin/chromium',args:['--disable-webgl']})
 try{
  const p=await browser.newPage({viewport:{width:390,height:844},isMobile:true,hasTouch:true})
  p.on('pageerror',e=>console.error(e.message))
  await p.goto('http://127.0.0.1:19763/')
  await p.waitForFunction(()=>count>3,null,{timeout:15000})
  const sample=await p.evaluate(async seconds=>{
   if(document.createElement('canvas').getContext('webgl2'))throw Error('WebGL still enabled')
   const wait=ms=>new Promise(r=>setTimeout(r,ms))
   await wait(2000)
   let next=0,pending=null,matched=[],frames=[],misses=0,queued=0
   const start=performance.now(),initial=bytes
   const draw=context.drawImage.bind(context)
   context.drawImage=(...args)=>{
    draw(...args)
    const t=performance.now()
    frames.push(t-start)
    queued=Math.max(queued,decoder.decodeQueueSize)
    if(pending){
     // Sample the lit lane on the deck, away from agents, pickups and shots.
     function brightness(x){
      const pix=context.getImageData(x,503,4,4).data
      let green=0
      for(let i=1;i<pix.length;i+=4)green+=pix[i]
      return green/16
     }
     const diff=brightness(25)-brightness(515)
     if((pending.lane===0?diff:-diff)>10){matched.push(t-pending.t);pending=null}
    }
   }
   while(performance.now()-start<seconds*1000){
    if(!pending){
     pending={lane:next,t:performance.now()}
     const rect=canvas.getBoundingClientRect()
     move({type:'pointerdown',clientX:rect.left+rect.width*(next+.5)/3,clientY:rect.top+rect.height/2})
     next=2-next
    }else misses++
    await wait(750)
   }
   return {frames,matched,misses,pending:!!pending,queued,elapsed:performance.now()-start,bytes:bytes-initial}
  },Number(process.argv[2]))
  console.log(JSON.stringify(sample))
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
