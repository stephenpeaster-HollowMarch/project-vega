// Only run against the disposable export from the hero load check.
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
    await session.send('Emulation.setCPUThrottlingRate',{rate:Number(process.env.CPU_RATE||1)})
    page.on('pageerror',e=>errors.push(e.message))
    page.on('console',m=>{
      const s=m.text()
      if(/ERROR|CPU FAIL/.test(s)) errors.push(s)
      if(/CPU |ERROR/.test(s)) console.log(s)
    })
    const done=page.waitForEvent('console',{predicate:m=>/CPU (DONE|FAIL)|SCRIPT ERROR/.test(m.text()),timeout:420000})
    await page.addInitScript(()=>{window.belleScreen={full(){}};window.belleBuzz={play(){}}})
    if (process.env.CAPTURE || process.env.PRIME) {
      if (process.env.PRIME) await page.addInitScript(list=>{window.primeList=list},JSON.parse(fs.readFileSync(process.env.PRIME,'utf8')))
      await page.addInitScript({path:path.join(__dirname,'programs.js')})
    }
    if (process.argv[6] === "pixels") await page.addInitScript(()=>{window.pixelCheck=true})
    if (process.argv[5] === "render") await page.addInitScript({path:path.join(__dirname,"render.js")})
    if (process.argv[4] === "decode" || process.argv[5] === "warm") {
      // Resolve unique lossless WebP payload sizes for this exact disposable export.
      const pack = fs.readFileSync(path.join(process.argv[2],'index.pck'))
      const offsets = {}
      for (let i=pack.indexOf('WEBPVP8L'); i>=0; i=pack.indexOf('WEBPVP8L',i+8)) {
        if (pack.toString('ascii',i-8,i-4)!=='RIFF' || i<64) continue
        const size = pack.readUInt32LE(i-4)+8
        if (pack.readUInt32LE(i-12)!==size) continue
        offsets[size] = size in offsets ? null : i-8
      }
      await page.addInitScript(map=>{window.heroOffsets=map},offsets)
      await page.addInitScript({path:path.join(__dirname,'decode.js')})
    }
    await page.addInitScript(pilot=>{window.openingPilot=pilot},Number(process.argv[4]))
    await page.goto('http://127.0.0.1:'+server.address().port+'/')
    await done
    assert.deepEqual(errors,[])
    if (process.env.CAPTURE) fs.writeFileSync(process.env.CAPTURE,
      JSON.stringify(await page.evaluate(()=>window.openingPrograms)),{flag:'wx',mode:0o600})
  } catch(e) {
    console.error(e)
    process.exitCode=1
  } finally {
    if(browser) await browser.close()
    server.close()
  }
})
