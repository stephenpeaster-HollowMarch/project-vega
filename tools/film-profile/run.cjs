// Loopback only, disposable film profiling exports.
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
    await page.addInitScript(video=>{
      const p=WebGL2RenderingContext.prototype, storage=p.texStorage2D
      window.atlases=[]
      window.clipUploads=0
      for(const method of ['texSubImage2D','texImage2D']){
        const upload=p[method]
        const width=method==='texSubImage2D'?4:3
        p[method]=function(){
          if(method==='texImage2D' && arguments[1]===0 &&
             ((arguments[3]===4096 && arguments[4]===3840) || (arguments[3]===2048 && arguments[4]===1768)))
            window.atlases.push([arguments[3],arguments[4],arguments[2],arguments[6],arguments[7]])
          if(video && arguments[width]===768 && arguments[width+1]===1152) window.clipUploads++
          return upload.apply(this,arguments)
        }
      }
      p.texStorage2D=function(target,levels,format,w,h){
        if(w===4096 || w===2048 || w===768) window.atlases.push([w,h,levels,format])
        return storage.apply(this,arguments)
      }
    },process.argv[4]==='video')
    await page.goto('http://127.0.0.1:'+server.address().port+'/')
    await done
    console.log("Storage",JSON.stringify(await page.evaluate(()=>window.atlases)))
    assert.deepEqual(errors,[])
  } catch(e) {
    console.error(e)
    process.exitCode=1
  } finally {
    if(browser) await browser.close()
    server.close()
  }
})
