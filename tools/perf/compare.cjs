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
    const frames=[], errors=[]
    const session=await page.context().newCDPSession(page)
    await session.send('Emulation.setCPUThrottlingRate',{rate:4})
    page.on('pageerror',e=>errors.push(e.message))
    page.on('console',m=>{
      const s=m.text()
      if(/ERROR|CPU FAIL/.test(s)) errors.push(s)
      if(s.startsWith('CPU [')) frames.push(JSON.parse(s.slice(4)))
      if(/CPU |ERROR/.test(s)) console.log(s)
    })
    const done=page.waitForEvent('console',{predicate:m=>/CPU (DONE|FAIL)|SCRIPT ERROR/.test(m.text()),timeout:420000})
    await page.goto('http://127.0.0.1:'+server.address().port+'/')
    await done
    assert.deepEqual(errors,[])
    assert.equal(frames.length,180)
    for(const mode of ['march','overdrive','well']){
      const rows=frames.filter(r=>r[0]===mode)
      const costs=Object.keys(rows[0][2]).map(name=>{
        const means=[true,false].map(original=>{
          const samples=rows.filter(r=>r[1]===original).map(r=>r[2][name])
          assert.equal(samples.length,30)
          assert.ok(samples.every(Number.isFinite))
          return samples.reduce((a,b)=>a+b,0)/samples.length/1000
        })
        return [name,...means]
      })
      console.log(mode,'mean ms before and after')
      for(const [name,before,after] of costs.sort((a,b)=>b[1]-a[1])){
        console.log(name,before.toFixed(3),after.toFixed(3))
      }
    }
  } catch(e) {
    console.error(e)
    process.exitCode=1
  } finally {
    if(browser) await browser.close()
    server.close()
  }
})
