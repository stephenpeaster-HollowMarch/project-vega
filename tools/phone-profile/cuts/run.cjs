const {chromium}=require('playwright')
const fs=require('node:fs/promises')
const path=require('node:path')
const dir=process.argv[2]

async function memory(cdp){
  const {processInfo}=await cdp.send('SystemInfo.getProcessInfo')
  let kib=0
  for(const {id} of processInfo){
    const report=await fs.readFile('/proc/'+id+'/smaps_rollup','utf8')
    kib+=Number(report.match(/^Pss:\s+(\d+)/m)[1])
  }
  return kib
}

async function run(mode){
  const browser=await chromium.launch({executablePath:process.env.CHROMIUM,args:['--enable-unsafe-swiftshader']})
  try{
    const cdp=await browser.newBrowserCDPSession()
    const page=await browser.newPage({viewport:{width:360,height:640},deviceScaleFactor:2,isMobile:true,hasTouch:true})
    await page.route('**/*',route=>{
      const name=new URL(route.request().url()).pathname.slice(1)
      if(!name)return route.fulfill({contentType:'text/html',body:'<meta name="viewport" content="width=device-width"><style>video{position:absolute;inset:0;width:100%;height:100%;object-fit:contain}</style>'})
      if(!/^(all|[0-4])\.mp4$/.test(name))return route.abort()
      return route.fulfill({path:path.join(dir,name),contentType:'video/mp4'})
    })
    await page.goto('http://localhost/')
    const client=await page.context().newCDPSession(page)
    await client.send('Emulation.setCPUThrottlingRate',{rate:4})
    await page.waitForTimeout(400)
    const base=await memory(cdp)
    await page.evaluate(async mode=>{
      const names=mode==='joined'?['all']:[0,1,2,3,4]
      window.urls=await Promise.all(names.map(async n=>URL.createObjectURL(await (await fetch(n+'.mp4')).blob())))
    },mode)
    const loaded=await memory(cdp)
    for(const end of [3,4,4,3]){
      const samples=[]
      let done=false
      const sample=(async()=>{
        while(!done){
          samples.push(await memory(cdp))
          await page.waitForTimeout(250)
        }
      })()
      let result
      try{
        result=await page.evaluate(({mode,end})=>new Promise((resolve,reject)=>{
          const order=[0,1,2,end], pair=mode==='swap', joined=mode==='joined'
          const players=Array.from({length:pair?2:1},()=>{
            const v=document.createElement('video')
            v.muted=true
            v.playsInline=true
            v.preload='auto'
            v.onerror=()=>reject(Error(v.error?.message||'media error'))
            document.body.append(v)
            return v
          })
          const frames=[]
          const timeout=setTimeout(()=>reject(Error('stalled '+JSON.stringify(frames.slice(-3)))),15000)
          const load=(v,i)=>{v.src=urls[joined?0:order[i]];v.load()}
          function play(i){
            const v=players[i%players.length]
            if(!joined&&!pair||i===0)load(v,i)
            const next=pair?players[(i+1)%2]:null
            const offset=joined?order[i]*36:0
            function observe(now,m){
              const f=Math.round(m.mediaTime*24)-offset
              if(f<0||f>=36)return reject(Error('wrong shot '+i+' frame '+f))
              if(pair&&v.style.opacity==='0'){
                v.style.opacity='1'
                next.style.opacity='0'
                next.pause()
                if(i<3)load(next,i+1)
              }
              frames.push([i,f,m.expectedDisplayTime,m.presentationTime])
              if(f<35){v.requestVideoFrameCallback(observe);return}
              if(i===3){
                clearTimeout(timeout)
                for(const p of players){p.pause();p.removeAttribute('src');p.load();p.remove()}
                resolve(frames)
                return
              }
              if(joined&&order[i+1]!==order[i]+1)v.currentTime=order[i+1]*1.5
              play(i+1)
            }
            v.requestVideoFrameCallback(observe)
            if(v.paused)v.play().catch(reject)
          }
          if(pair){players[1].style.opacity='0';load(players[1],1)}
          play(0)
        }),{mode,end})
      }finally{done=true;await sample}
      console.log(JSON.stringify({mode,end,version:browser.version(),base,loaded,samples,frames:result}))
    }
  }finally{await browser.close()}
}
;(async()=>{for(const mode of ['replace','swap','joined'])await run(mode)})().catch(e=>{console.error(e);process.exitCode=1})
