// Local disposable probe only. Keep the exported loader unchanged on disk.
const {chromium} = require('playwright')
const http = require('node:http')
const fs = require('node:fs')
const path = require('node:path')
const assert = require('node:assert/strict')
const mode=process.argv[3]
assert(['baseline','validate','worker','control'].includes(mode))
const frames=mode==='control' ? Number(process.argv[4]) : 0
assert(Number.isInteger(frames) && frames>=0 && frames<=300)
const dir=path.resolve(process.argv[2],'../../.godot/imported')
const texture=fs.readFileSync(path.join(dir,fs.readdirSync(dir).find(n=>/^turns\.png-.*\.ctex$/.test(n))))
assert.equal(texture.toString('ascii',0,4),'GST2')
assert.equal(texture.toString('ascii',64,72),'WEBPVP8L')
const size=texture.readUInt32LE(52)
assert.equal(size,texture.length-56)
const offset=fs.readFileSync(path.join(process.argv[2],'index.pck')).indexOf(texture)+56
assert(offset>=56)
const marker='me.preloadedFiles.push({'
const js=fs.readFileSync(path.join(process.argv[2],'index.js'),'utf8')
assert.equal(js.split(marker).length,2)
const server = http.createServer((req,res)=>{
  const file = req.url.split('?')[0]==='/' ? 'index.html' : req.url.slice(1)
  const src = path.join(process.argv[2],file)
  if (!/^index\.[\w.]+$/.test(file) || !fs.existsSync(src)) return res.writeHead(404).end()
  const types={'.js':'text/javascript','.wasm':'application/wasm','.html':'text/html'}
  res.setHeader('Content-Type',types[path.extname(file)] || 'application/octet-stream')
  if(file==='index.js') return res.end(js.replace(marker,'window.startTurns(buf); '+marker))
  fs.createReadStream(src).pipe(res)
})
server.listen(0,'127.0.0.1',async()=>{
  let browser
  try {
    browser=await chromium.launch({executablePath:process.env.CHROMIUM,args:['--enable-unsafe-swiftshader']})
    const page=await browser.newPage({viewport:{width:270,height:480},deviceScaleFactor:1})
    await page.addInitScript(opts=>{
      window.turnBench=opts
      window.belleScreen={full(){}}
      window.belleBuzz={play(){}}
    },{mode,frames,offset,size,ready:false})
    await page.addInitScript({path:path.join(__dirname,'worker.js')})
    const errors=[]
    const session=await page.context().newCDPSession(page)
    await session.send('Emulation.setCPUThrottlingRate',{rate:Number(process.env.CPU_RATE||1)})
    page.on('pageerror',e=>errors.push(e.message))
    page.on('console',m=>{
      const s=m.text()
      if(/ERROR|CPU FAIL/.test(s)) errors.push(s)
      if(/CPU |ERROR/.test(s)) console.log(s)
    })
    const done=page.waitForEvent('console',{predicate:m=>/CPU (DONE|FAIL)|SCRIPT ERROR/.test(m.text()),timeout:60000})
    await page.goto('http://127.0.0.1:'+server.address().port+'/')
    await done
    assert.deepEqual(errors,[])
  } catch(e) {
    console.error(e)
    process.exitCode=1
  } finally {
    if(browser) await browser.close()
    server.close()
  }
})
