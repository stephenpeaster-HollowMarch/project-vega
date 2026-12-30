// Disposable army-load export. Pass the Web directory and mode (batch or split).
const {chromium} = require('playwright')
const http = require('node:http')
const fs = require('node:fs')
const path = require('node:path')
const assert = require('node:assert/strict')
const server = http.createServer((req,res)=>{
  const file = req.url.split('?')[0]==='/' ? 'index.html' : req.url.slice(1)
  const src = path.join(process.argv[2],file)
  if (!/^index\.[\w.]+$/.test(file) || !fs.existsSync(src)) return res.writeHead(404).end()
  const types={'.js':'text/javascript','.wasm':'application/wasm','.html':'text/html'}
  res.setHeader('Content-Type',types[path.extname(file)] || 'application/octet-stream')
  fs.createReadStream(src).pipe(res)
})
server.listen(0,'127.0.0.1',async()=>{
  let browser, timer, monitor
  try {
    browser=await chromium.launch({executablePath:process.env.CHROMIUM,args:['--enable-unsafe-swiftshader']})
    const page=await browser.newPage({viewport:{width:270,height:480},deviceScaleFactor:1})
    assert(['split','batch'].includes(process.argv[3]))
    await page.addInitScript(([split,rss])=>{
      window.measureRSS=rss
      window.splitLoads=split
      window.sheetCalls=[]
      const proto=WebGL2RenderingContext.prototype
      for(const method of ['texStorage2D','texImage2D','compressedTexImage2D']){
        const call=proto[method]
        proto[method]=function(){
          const [,level,format,w,h]=arguments
          if((w===1536 && h===256) || (w===2048 && h===1024))
            window.sheetCalls.push([method,level,format,w,h])
          return call.apply(this,arguments)
        }
      }
    },[process.argv[3]==='split',!!process.env.RSS])
    const system=await browser.newBrowserCDPSession()
    const samples=[]
    async function monitorMemory(){
      const {processInfo}=await system.send('SystemInfo.getProcessInfo')
      const ids=processInfo.filter(p=>p.type==='renderer').map(p=>p.id)
      assert(ids.length)
      function sample(){
        const total=ids.reduce((sum,id)=>{
          const status=fs.readFileSync('/proc/'+id+'/status','utf8')
          return sum+Number(status.match(/^VmRSS:\s+(\d+)/m)[1])
        },0)
        samples.push(total)
      }
      sample()
      timer=setInterval(sample,5)
    }
    const errors=[]
    const session=await page.context().newCDPSession(page)
    await session.send('Emulation.setCPUThrottlingRate',{rate:Number(process.env.CPU_RATE||4)})
    page.on('pageerror',e=>errors.push(e.message))
    page.on('console',m=>{
      const s=m.text()
      if(s==='CPU monitor') monitor=monitorMemory()
      if(/ERROR|CPU FAIL/.test(s)) errors.push(s)
      if(/CPU |ERROR/.test(s)) console.log(s)
    })
    const done=page.waitForEvent('console',{predicate:m=>/CPU (DONE|FAIL)|SCRIPT ERROR/.test(m.text()),timeout:420000})
    await page.goto('http://127.0.0.1:'+server.address().port+'/')
    await done
    if(process.env.RSS){
      await monitor
      clearInterval(timer)
      assert(samples.length>=100)
      console.log('CPU rss', JSON.stringify([samples.length,samples[0],Math.max(...samples),samples.at(-1)]))
    }
    console.log("CPU storage", JSON.stringify(await page.evaluate(()=>window.sheetCalls)))
    assert.deepEqual(errors,[])
  } catch(e) {
    console.error(e)
    process.exitCode=1
  } finally {
    clearInterval(timer)
    if(browser) await browser.close()
    server.close()
  }
})
