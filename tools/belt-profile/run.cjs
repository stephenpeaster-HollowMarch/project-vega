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
    const batches = {true:[],false:[]}
    let matched=false
    const session=await page.context().newCDPSession(page)
    await session.send('Emulation.setCPUThrottlingRate',{rate:4})
    page.on('pageerror',e=>errors.push(e.message))
    page.on('console',m=>{
      const s=m.text()
      if(/ERROR|CPU FAIL/.test(s)) errors.push(s)
      if(s.startsWith('CPU batch ')){
        const [, ,key,micros]=s.split(' ')
        batches[key].push(Number(micros))
      }
      if(s==='CPU matched 320 belt states') matched=true
      if(s.startsWith('CPU [')) frames.push(JSON.parse(s.slice(4)))
      if(/CPU |ERROR/.test(s)) console.log(s)
    })
    const done=page.waitForEvent('console',{predicate:m=>/CPU (DONE|FAIL)|SCRIPT ERROR/.test(m.text()),timeout:420000})
    await page.goto('http://127.0.0.1:'+server.address().port+'/')
    await done
    assert.deepEqual(errors,[])
    assert.ok(matched)
    assert.equal(frames.length,120)
    for(const [key,values] of Object.entries(batches)){
      assert.equal(values.length,20)
      assert.ok(values.every(Number.isFinite))
      values.sort((a,b)=>a-b)
      console.log(key==='true'?'baseline':'new','batch median us',(values[9]+values[10])/2)
    }
    for(const count of [64,300]){
      for(const baseline of [true,false]){
        const rows=frames.filter(r=>r[0]===count && r[1]===baseline)
        assert.equal(rows.length,30)
        for(const i of [2,3]){
          const samples=rows.map(r=>r[i]).sort((a,b)=>a-b)
          assert.ok(samples.every(Number.isFinite))
          console.log(count,baseline?'baseline':'new',i===2?'belt':'panels',
            'mean us',Math.round(samples.reduce((a,b)=>a+b,0)/30),'median us',(samples[14]+samples[15])/2)
        }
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
