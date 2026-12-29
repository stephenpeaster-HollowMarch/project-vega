// Only run against the disposable export from web_cpu.sh.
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
    const page=await browser.newPage({viewport:{width:540,height:960},deviceScaleFactor:Number(process.argv[3]||1)})
    const frames=[], errors=[], samples=[]
    const slow=process.argv[4]==='--frames'
    if(slow){
      const session=await page.context().newCDPSession(page)
      await session.send('Emulation.setCPUThrottlingRate',{rate:4})
    }
    page.on('pageerror',e=>errors.push(e.message))
    page.on('console',m=>{
      const s=m.text()
      if(/CPU |ERROR/.test(s)) console.log(s)
      if(/ERROR|CPU FAIL/.test(s)) errors.push(s)
      if(s.startsWith('CPU frame ')) frames.push([...s.split(' ').slice(2).map(Number), samples.at(-1)])
      if(s.startsWith('CPU draw us ')) samples.push(Number(s.split(' ').at(-1)))
    })
    const done=page.waitForEvent('console',{predicate:m=>/CPU (DONE|FAIL)|SCRIPT ERROR/.test(m.text()),timeout:360000})
    await page.goto('http://127.0.0.1:'+server.address().port+(slow?'/?frames':'/'))
    await done
    assert.deepEqual(errors,[])
    assert.ok(samples.length>=10)
    if(slow){
      assert.equal(frames.length,60)
      for(const [i,name] of ['interval','bridge','beltDraw','hud','beltAdvance','draw'].entries()){
        const values=frames.slice(10).map(row=>row[i]).sort((a,b)=>a-b)
        assert.ok(values.every(Number.isFinite))
        console.log(name,'us median',values[24],'p95',values[47])
      }
      return
    }
    console.log('CPU draw median us',samples.slice(-9).sort((a,b)=>a-b)[4])
  } catch(e) {
    console.error(e)
    process.exitCode=1
  } finally {
    if(browser) await browser.close()
    server.close()
  }
})
