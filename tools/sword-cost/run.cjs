// Disposable sword-cost export only.
const {chromium} = require('playwright')
const http = require('node:http')
const fs = require('node:fs')
const path = require('node:path')
const assert = require('node:assert/strict')
assert(fs.existsSync(path.join(process.argv[2],"index.html")))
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
    const page=await browser.newPage({viewport:{width:360,height:640},deviceScaleFactor:Number(process.argv[3]||1)})
    const warm=process.env.WARM
    if(warm) {
      assert(['control','sword','route-control','route-sword'].includes(warm))
      await page.addInitScript(value=>{window.warmMode=value},warm)
    }
    const rise=!!warm || process.env.RISE==='1'
    if(rise) await page.addInitScript({path:path.join(__dirname,'trace.js')})
    const errors=[]
    const system=await browser.newBrowserCDPSession()
    const samples=[]
    async function memory(label){
      const {processInfo}=await system.send('SystemInfo.getProcessInfo')
      let rss=0
      for(const {id,type} of processInfo){
        if(type!=='renderer') continue
        const status=fs.readFileSync('/proc/'+id+'/status','utf8')
        rss+=Number(status.match(/^VmRSS:\s+(\d+)/m)[1])
      }
      assert(rss>0)
      console.log('RSS KiB',label,rss)
    }
    const session=await page.context().newCDPSession(page)
    await session.send('Emulation.setCPUThrottlingRate',{rate:Number(process.env.CPU_RATE||4)})
    page.on('pageerror',e=>errors.push(e.message))
    page.on('console',m=>{
      const s=m.text()
      if(s.startsWith('CPU MEM ')) samples.push(memory(s.split(' ')[2]).catch(e=>errors.push(e.message)))
      if(/ERROR|CPU FAIL/.test(s)) errors.push(s)
      if(/CPU |ERROR/.test(s)) console.log(s)
    })
    const done=page.waitForEvent('console',{predicate:m=>/CPU (DONE|FAIL)|SCRIPT ERROR/.test(m.text()),timeout:230000})
    await Promise.all([done,page.goto('http://127.0.0.1:'+server.address().port+'/')])
    await Promise.all(samples)
    assert.equal(samples.length,rise?0:5)
    assert.deepEqual(errors,[])
  } catch(e) {
    console.error(e)
    process.exitCode=1
  } finally {
    if(browser) await browser.close()
    server.close()
  }
})
