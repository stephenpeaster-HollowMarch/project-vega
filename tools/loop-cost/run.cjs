// Only run against the disposable export from stage.sh.
const {chromium} = require('playwright')
const http = require('node:http')
const fs = require('node:fs')
const path = require('node:path')
const assert = require('node:assert/strict')
const server = http.createServer((req,res)=>{
  const file = req.url.split('?')[0]==='/' ? 'index.html' : req.url.slice(1)
  const src = file==="index.js" && process.env.TEST_LOADER || path.join(process.argv[2],file)
  if (!/^index\.[\w.]+$/.test(file) || !fs.existsSync(src)) return res.writeHead(404).end()
  const types={'.js':'text/javascript','.wasm':'application/wasm','.html':'text/html'}
  res.setHeader('Content-Type',types[path.extname(file)] || 'application/octet-stream')
  fs.createReadStream(src).pipe(res)
})
server.listen(0,'127.0.0.1',async()=>{
  let browser
  try {
    browser=await chromium.launch({executablePath:process.env.CHROMIUM,args:['--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required','--mute-audio']})
    const page=await browser.newPage({viewport:{width:270,height:480},deviceScaleFactor:Number(process.argv[3]||1)})
    await page.addInitScript(flag=>{window.nativeTrial=flag},process.env.MODE || "stock")
    await page.addInitScript({path:path.join(__dirname,'trace.js')})
    if(process.env.CHECK_PCM) await page.addInitScript({path:path.join(__dirname,"verify.js")})
    const errors=[]
    const session=await page.context().newCDPSession(page)
    await session.send('Emulation.setCPUThrottlingRate',{rate:Number(process.env.CPU_RATE||4)})
    page.on('pageerror',e=>errors.push(e.message))
    page.on('console',m=>{
      const s=m.text()
      if(/ERROR|CPU FAIL/.test(s)) errors.push(s)
      if(/CPU |ERROR/.test(s)) console.log(s)
    })
    const done=page.waitForEvent('console',{predicate:m=>/CPU (DONE|FAIL)|SCRIPT ERROR/.test(m.text()),timeout:100000})
    await page.goto('http://127.0.0.1:'+server.address().port+'/')
    await done
    if(process.env.CHECK_PCM){
      const hashes=await page.evaluate(()=>window.bufferChecks())
      assert.equal(hashes.length,12)
      for(let i=0;i<12;i+=4) assert.deepEqual(hashes.slice(i,i+2),hashes.slice(i+2,i+4))
      console.log("CPU PCM",JSON.stringify(hashes))
    }
    assert.deepEqual(errors,[])
  } catch(e) {
    console.error(e)
    process.exitCode=1
  } finally {
    if(browser) await browser.close()
    server.close()
  }
})
