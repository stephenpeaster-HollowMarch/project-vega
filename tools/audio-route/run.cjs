// Only run against the disposable export from stage.sh.
const {chromium} = require('playwright')
const http = require('node:http')
const fs = require('node:fs')
const path = require('node:path')
const assert = require('node:assert/strict')
const server = http.createServer((req,res)=>{
  const file = req.url.split('?')[0]==='/' ? 'index.html' : req.url.slice(1)
  const src = file==='index.js' && process.env.TEST_LOADER || path.join(process.argv[2],file)
  if (!/^index\.[\w.]+$/.test(file) || !fs.existsSync(src)) return res.writeHead(404).end()
  const types={'.js':'text/javascript','.wasm':'application/wasm','.html':'text/html'}
  res.setHeader('Content-Type',types[path.extname(file)] || 'application/octet-stream')
  fs.createReadStream(src).pipe(res)
})
server.listen(0,'127.0.0.1',async()=>{
  let browser
  try {
    browser=await chromium.launch({executablePath:process.env.CHROMIUM,args:['--enable-unsafe-swiftshader','--mute-audio','--autoplay-policy=no-user-gesture-required']})
    const page=await browser.newPage({viewport:{width:270,height:480},deviceScaleFactor:Number(process.argv[3]||1)})
    await page.addInitScript(()=>{
      window.belleFilm={ready:()=>false,load:()=>{}}
      window.belleScreen={hole:()=>0,full:()=>{}}
      window.belleBuzz={play:()=>{}}
      const sources=[], buffers=new WeakMap(), marks={}
      const proto=AudioBufferSourceNode.prototype
      const start=proto.start
      let id=0, current
      proto.start=function(...args){
        const b=this.buffer
        if(b && b.duration>10){
          if(!buffers.has(b)) buffers.set(b,++id)
          sources.push({node:this,id:buffers.get(b),frames:b.length,tag:current,at:performance.now()})
        }
        return start.apply(this,args)
      }
      window.audioRoute={
        mark(tag){
          current=tag
          marks[tag]=[performance.now(),sources.map(x=>x.node.playbackRate.value)]
        },
        result:()=>({marks,starts:sources.map(({node,...rest})=>rest)})
      }
    })
    const errors=[]
    const session=await page.context().newCDPSession(page)
    await session.send('Emulation.setCPUThrottlingRate',{rate:Number(process.env.CPU_RATE||1)})
    page.on('pageerror',e=>errors.push(e.message))
    page.on('console',m=>{
      const s=m.text()
      if(/ERROR|CPU FAIL/.test(s)) errors.push(s)
      if(/CPU |ERROR/.test(s)) console.log(s)
    })
    const done=page.waitForEvent('console',{predicate:m=>/CPU (DONE|FAIL)|SCRIPT ERROR/.test(m.text()),timeout:420000})
    await page.goto('http://127.0.0.1:'+server.address().port+'/')
    await done
    assert.deepEqual(errors,[])
    console.log('CPU route',JSON.stringify(await page.evaluate(()=>window.audioRoute.result())))
  } catch(e) {
    console.error(e)
    process.exitCode=1
  } finally {
    if(browser) await browser.close()
    server.close()
  }
})
