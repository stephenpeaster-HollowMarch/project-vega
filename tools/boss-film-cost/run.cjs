const {chromium}=require('playwright')
const http=require('node:http')
const fs=require('node:fs')
const path=require('node:path')
const assert=require('node:assert/strict')
const root=process.argv[2]
const server=http.createServer((req,res)=>{
  const name=req.url.slice(1).split('?')[0]
  if(!/^index[.][a-zA-Z0-9_.]+$/.test(name)) return res.writeHead(404).end()
  const src=path.join(root,name)
  if(!fs.existsSync(src)) return res.writeHead(404).end()
  const types={'.js':'text/javascript','.wasm':'application/wasm','.html':'text/html'}
  res.setHeader('Content-Type',types[path.extname(name)] || 'application/octet-stream')
  res.setHeader('Content-Length',fs.statSync(src).size)
  fs.createReadStream(src).pipe(res)
})
server.listen(0,'127.0.0.1',async()=>{
  let browser
  try{
    const shield=process.argv[3]==='shield'
    assert(shield||process.argv[3]==='plain')
    browser=await chromium.launch({executablePath:process.env.CHROMIUM,args:['--enable-unsafe-swiftshader']})
    const page=await browser.newPage({viewport:{width:270,height:480}})
    const cdp=await page.context().newCDPSession(page)
    await cdp.send('Emulation.setCPUThrottlingRate',{rate:Number(process.env.CPU_RATE||1)})
    await page.addInitScript(shield=>window.shield=shield,shield)
    const samples=await require('../music-ready/peak.cjs')(browser)
    const errors=[]
    page.on('pageerror',e=>errors.push(e.message))
    page.on('console',m=>{
      const msg=m.text()
      if(msg.startsWith('BBCOST ')) console.log(JSON.stringify([Date.now(),...JSON.parse(msg.slice(7))]))
      if(/ERROR|BBFAIL/.test(msg)){errors.push(msg);console.error(msg)}
    })
    const end=page.waitForEvent('console',{predicate:m=>/BBDONE|ERROR|BBFAIL/.test(m.text()),timeout:300000})
    await page.goto('http://127.0.0.1:'+server.address().port+'/index.html',{waitUntil:'commit'})
    assert.equal((await end).text(),'BBDONE')
    assert.deepEqual(errors,[])
    console.log(JSON.stringify([Date.now(),'pss',samples()]))
  }catch(e){console.error(e);process.exitCode=1}
  finally{if(browser) await browser.close();server.close()}
})
