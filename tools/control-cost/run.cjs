// Serve only the local instrumented Web export.
const {chromium}=require('playwright')
const http=require('node:http')
const fs=require('node:fs')
const path=require('node:path')
const assert=require('node:assert/strict')
const root=process.argv[2]
const music=process.env.MUSIC_RUN
const server=http.createServer((req,res)=>{
  const name=req.url.slice(1)
  if (!/^index[.][a-zA-Z0-9_.]+$/.test(name)) return res.writeHead(404).end()
  const ext=path.extname(name)
  const zipped=['index.pck','index.wasm','index.js'].includes(name)
  const src=path.join(root,(music==='ready' && name==='index.js'?'index.ready.js':name)+(zipped?'.gz':''))
  if (!fs.existsSync(src)) return res.writeHead(404).end()
  const types={'.js':'text/javascript','.wasm':'application/wasm','.html':'text/html'}
  res.setHeader('Content-Type',types[ext] || 'application/octet-stream')
  if(zipped) res.setHeader('Content-Encoding','gzip')
  res.setHeader('Content-Length',fs.statSync(src).size)
  fs.createReadStream(src).pipe(res)
})
server.listen(0,'127.0.0.1',async()=>{
  let browser
  try {
    browser=await chromium.launch({executablePath:process.env.CHROMIUM,args:['--enable-unsafe-swiftshader']})
    const page=await browser.newPage({viewport:{width:270,height:480}})
    const cdp=await page.context().newCDPSession(page)
    await cdp.send('Emulation.setCPUThrottlingRate',{rate:Number(process.env.CPU_RATE||4)})
    await cdp.send('Network.enable')
    if(!process.env.LOCAL_ONLY) await cdp.send('Network.emulateNetworkConditions',{offline:false,latency:40,
      downloadThroughput:5000000,uploadThroughput:1000000})
    if(process.env.AUDIO_PROBE) await page.addInitScript(suspend=>{
      window.probeMode=suspend?'suspend':'observe'
      const Native=window.AudioContext
      window.AudioContext=class extends Native {
        constructor(...args){
          super(...args)
          window.audioSample=()=>[this.state,this.currentTime]
          this.addEventListener('statechange',()=>console.log('BBSTATE',this.state))
          if(suspend) this.suspend()
        }
        resume(){return suspend ? Promise.resolve() : super.resume()}
      }
    },process.env.AUDIO_PROBE==='suspend')
    await page.addInitScript(()=>{
      const log=console.log.bind(console)
      window.marks={}
      console.log=(...args)=>{
        const s=args.join(' ')
        if(s.startsWith('BBMARK ')) window.marks[s.slice(7)]=performance.now()
        log(...args)
      }
      for(const key of ['instantiateStreaming','instantiate']){
        const fn=WebAssembly[key]
        if(fn) WebAssembly[key]=async function(...args){
          const result=await fn.apply(this,args)
          window.marks[key]=performance.now()
          return result
        }
      }
    })
    const trace=process.env.TRACE_RUN==='1'
    const peak=process.env.MUSIC_PSS ? await require('../music-ready/peak.cjs')(browser) : null
    const memory=process.env.MEMORY_RUN==="1" ? await require("./memory.cjs")(browser,page,cdp) : null
    if(process.env.CHECK_CHANNELS==='1') await page.addInitScript(()=>window.checkPCM=true)
    if(music) await page.addInitScript({path:path.join(__dirname,'../music-ready/check.js')})
    const errors=[]
    page.on('pageerror',e=>errors.push(e.message))
    page.on('console',msg=>{
      if(trace && msg.text().startsWith('BBFRAME ')) console.log(msg.text().slice(8))
      if(/ERROR/.test(msg.text())) errors.push(msg.text())
      if(/BBMARK|BBSLICE|BBSTATE|BBTRACK|BBRETRY|ERROR/.test(msg.text())) console.error(Date.now(),msg.text())
    })
    await page.goto('http://127.0.0.1:'+server.address().port+'/index.html',{waitUntil:'commit'})
    const wait=key=>page.waitForFunction(k=>window.marks?.[k],key,{timeout:150000})
    for(const key of ['coin-ready','coin-in','pick-ready']){
      await wait(key)
      if(trace && key==='pick-ready') await page.keyboard.press('1')
      await page.keyboard.press('Enter')
    }
    if(trace){
      const end=await page.waitForEvent('console',{predicate:m=>m.text().startsWith('BBEND ')||m.text().includes('SCRIPT ERROR'),timeout:7200000})
      console.error(end.text())
      if(music){
        if(peak) console.error('BBPSS',JSON.stringify(peak()))
        assert.equal(end.text(),'BBEND Retry')
        assert.deepEqual(errors,[])
        const result=await page.evaluate(()=>({marks:window.marks,starts:window.starts,audio:window.audioSample()}))
        assert.equal(result.audio[0],'running')
        assert.deepEqual(result.starts.map(x=>x.name),process.env.CHECK_CHANNELS==='1' ?
          Array(2).fill(['menu','battle','boss','overdrive','well']).flat() :
          ['menu','battle','overdrive','battle','boss','battle'])
        if(process.env.CHECK_CHANNELS==='1'){
          result.digests=await page.evaluate(()=>window.channelChecks())
          assert.equal(result.starts.length,10)
          assert.equal(result.digests.length,20)
          assert.deepEqual(result.digests.slice(0,10),result.digests.slice(10))
        } else assert.equal(result.starts.at(-1).name,'battle')
        console.error('BBRESULT',JSON.stringify(result))
        return
      }
      assert.equal(end.text(),memory?'BBEND memory':'BBEND Bridge secured')
      if(memory) await memory()
      assert.deepEqual(errors,[])
      return
    }
    await wait('playing')
    await page.keyboard.down('ArrowRight')
    await wait('moved')
    await page.keyboard.up('ArrowRight')
    const result=await page.evaluate(()=>({
      audioProbe:window.probeMode, marks:window.marks,
      resources:['navigation','resource'].flatMap(type=>performance.getEntriesByType(type).map(r=>[
        new URL(r.name).pathname,r.startTime,r.responseEnd,r.encodedBodySize,r.decodedBodySize]))
    }))
    assert.deepEqual(errors,[])
    for(const ext of ['pck','js','wasm']){
      const name='index.'+ext
      const row=result.resources.find(r=>r[0]==='/'+name)
      assert.equal(row[3],fs.statSync(path.join(root,name+'.gz')).size)
      assert.equal(row[4],fs.statSync(path.join(root,name)).size)
    }
    console.log(JSON.stringify(result))
  } catch(e){console.error(e);process.exitCode=1}
  finally {if(browser) await browser.close(); server.close()}
})
