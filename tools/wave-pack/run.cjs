// Serve only the local instrumented Web export.
const {chromium}=require('playwright')
const http=require('node:http')
const fs=require('node:fs')
const path=require('node:path')
const assert=require('node:assert/strict')
const root=process.argv[2]
const mode=process.argv[3]
assert(['opening','normal','late'].includes(mode))
const server=http.createServer((req,res)=>{
  const name=req.url.slice(1)
  if (!/^index[.][a-zA-Z0-9_.]+$/.test(name)) return res.writeHead(404).end()
  const ext=path.extname(name)
  const zipped=['index.pck','index.wasm','index.js'].includes(name)
  const src=path.join(root,name+(zipped?'.gz':''))
  if (!fs.existsSync(src)) return res.writeHead(404).end()
  const types={'.js':'text/javascript','.wasm':'application/wasm','.html':'text/html'}
  res.setHeader('Content-Type',types[ext] || 'application/octet-stream')
  if(zipped) res.setHeader('Content-Encoding','gzip')
  res.setHeader('Content-Length',fs.statSync(src).size)
  fs.createReadStream(src).pipe(res)
})
server.listen(0,'127.0.0.1',async()=>{
  let browser
  try {
    browser=await chromium.launch({executablePath:process.env.CHROMIUM,args:['--enable-unsafe-swiftshader']})
    const page=await browser.newPage({viewport:{width:270,height:480}})
    const cdp=await page.context().newCDPSession(page)
    await cdp.send('Emulation.setCPUThrottlingRate',{rate:Number(process.env.CPU_RATE||4)})
    await cdp.send('Network.enable')
    if(!process.env.LOCAL_ONLY) await cdp.send('Network.emulateNetworkConditions',{offline:false,latency:40,
      downloadThroughput:5000000,uploadThroughput:1000000})
    await page.addInitScript(late=>{
      window.forceLate=late
      const log=console.log.bind(console)
      window.marks={}
      console.log=(...args)=>{
        const s=args.join(' ')
        if(s.startsWith('BBMARK ')) window.marks[s.slice(7)]=performance.now()
        log(...args)
      }
    }, mode==='late')
    const errors=[]
    const gates=[]
    page.on('pageerror',e=>{console.error(e.message);errors.push(e.message)})
    page.on('console',msg=>{
      const s=msg.text()
      if(s.startsWith('BBFRAME ')) console.log(s.slice(8))
      else if(s.startsWith('BB')||s.includes('ERROR')) console.error(Date.now(),s)
      if(s.includes('ERROR')) errors.push(s)
      if(s.startsWith('BBGATE ')) gates.push(s)
    })
    const wait=key=>page.waitForFunction(k=>window.marks[k],key,{timeout:150000})
    await page.goto('http://127.0.0.1:'+server.address().port+'/index.html',{waitUntil:'commit'})
    for(const key of ['coin-ready','coin-in','pick-ready']){
      await wait(key)
      if(key==='pick-ready') await page.keyboard.press('1')
      await page.keyboard.press('Enter')
    }
    await wait('playing')
    if(mode==='opening'){
      await page.keyboard.down('ArrowRight')
      await wait('moved')
      await page.keyboard.up('ArrowRight')
    }else{
      const end=await page.waitForEvent('console',{predicate:m=>/BBEND |ERROR/.test(m.text()),timeout:1800000})
      assert.equal(end.text(),'BBEND Bridge secured')
      const ready=mode==='normal'
      assert.deepEqual(gates,[1,2].map(i=>'BBGATE '+i+' '+ready))
    }
    const result=await page.evaluate(()=>({marks:window.marks,bytes:performance.getEntriesByType('resource')
      .filter(x=>x.name.endsWith('index.pck'))[0].encodedBodySize}))
    assert.deepEqual(errors,[])
    assert.equal(result.bytes,fs.statSync(path.join(root,'index.pck.gz')).size)
    console.error('BBRESULT',JSON.stringify(result))
  } catch(e){console.error(e);process.exitCode=1}
  finally {if(browser) await browser.close(); server.close()}
})
