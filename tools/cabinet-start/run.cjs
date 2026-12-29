// Only run against the disposable export from stage.py.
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
  let browser
  try {
    browser=await chromium.launch({executablePath:process.env.CHROMIUM,args:['--enable-unsafe-swiftshader']})
    const page=await browser.newPage({viewport:{width:270,height:480},deviceScaleFactor:Number(process.argv[3]||1)})
    const errors=[]
    const session=await page.context().newCDPSession(page)
    await session.send('Emulation.setCPUThrottlingRate',{rate:Number(process.env.CPU_RATE||4)})
    page.on('pageerror',e=>errors.push(e.message))
    page.on('console',m=>{
      const s=m.text()
      if(/ERROR|CPU FAIL/.test(s)) errors.push(s)
      if(/CPU |ERROR/.test(s)) console.log(s)
    })
    const done=page.waitForEvent('console',{predicate:m=>/CPU (DONE|FAIL)|SCRIPT ERROR/.test(m.text()),timeout:420000})
    await page.addInitScript(()=>{window.belleScreen={full(){}};window.belleBuzz={play(){}}})
    await page.addInitScript(split=>{window.splitWorld=split},process.argv[4]==='split')
    if(process.env.PROFILE_GL) await page.addInitScript({path:path.join(__dirname,"gl.js")})
    if(process.env.DISCOVER) await page.addInitScript({path:path.join(__dirname,"discover.js")})
    if(process.env.BATCH_LIST) {
      const size=Number(process.env.BATCH_SIZE)
      assert(Number.isInteger(size) && size>=0 && size<=64)
      const list=JSON.parse(fs.readFileSync(process.env.BATCH_LIST,'utf8'))
      const init=fs.readFileSync(path.join(__dirname,'batch.js'),'utf8')
      await page.addInitScript({content:'('+init+')('+JSON.stringify({list,size})+')'})
    }
    await page.goto('http://127.0.0.1:'+server.address().port+'/')
    await done
    if(process.env.BATCH_LIST) console.log('BATCH',JSON.stringify(await page.evaluate(()=>window.batchStats)))
    if(process.env.DISCOVER) fs.writeFileSync(process.env.DISCOVER,JSON.stringify(await page.evaluate(()=>window.shaderList)),{mode:0o600})
    if(process.env.PROFILE_GL) console.log("GL",JSON.stringify(await page.evaluate(()=>window.bootGL)))
    assert.deepEqual(errors,[])
  } catch(e) {
    console.error(e)
    process.exitCode=1
  } finally {
    if(browser) await browser.close()
    server.close()
  }
})
