// Only run against the disposable export from stage.sh.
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
    await page.addInitScript(mode=>{window.filmMode=mode},process.env.FILM_MODE||'stock')
    if(process.env.TRACE_UPLOAD==="1") await page.addInitScript({path:path.join(__dirname,"upload.js")})
    const capture=process.env.CAPTURE_DIR
    if(capture) await page.addInitScript({path:path.join(__dirname,'capture.js')})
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
    await page.goto('http://127.0.0.1:'+server.address().port+'/')
    await done
    assert.deepEqual(errors,[])
    if(capture) for(const name of ['play','scene']) {
      const encoded=await page.evaluate(key=>{
        const levels=window.vegaBlocks[key]
        if(levels?.length!==12) throw Error('Expected 12 BC7 levels for '+key)
        return levels.map(bytes=>{
          let s=''
          for(let i=0;i<bytes.length;i+=16384) s+=String.fromCharCode(...bytes.subarray(i,i+16384))
          return btoa(s)
        })
      },name)
      fs.writeFileSync(path.join(capture,name+'.bin'),Buffer.concat(encoded.map(x=>Buffer.from(x,'base64'))))
    }
  } catch(e) {
    console.error(e)
    process.exitCode=1
  } finally {
    if(browser) await browser.close()
    server.close()
  }
})
