// Local-only test server for the sidecars produced by transfer.cjs.
const {chromium}=require('playwright')
const fs=require('node:fs')
const http=require('node:http')
const path=require('node:path')
const assert=require('node:assert/strict')
const [source,sidecars]=process.argv.slice(2)
const types={'.js':'text/javascript','.wasm':'application/wasm','.html':'text/html','.png':'image/png'}
const server=http.createServer((req,res)=>{
  const match=/^\/(raw|br)\/(index\.[\w.]+)$/.exec(req.url)
  if(!match) return res.writeHead(404).end()
  const [,mode,name]=match
  const packed=path.join(sidecars,name+'.br')
  const encode=mode==='br' && fs.existsSync(packed) && /\bbr\b/.test(req.headers['accept-encoding']||'')
  const file=encode?packed:path.join(source,name)
  if(!fs.existsSync(file)) return res.writeHead(404).end()
  res.setHeader('Cache-Control','no-store')
  res.setHeader('Vary','Accept-Encoding')
  res.setHeader('Content-Type',types[path.extname(name)]||'application/octet-stream')
  res.setHeader('Content-Length',fs.statSync(file).size)
  if(encode) res.setHeader('Content-Encoding','br')
  fs.createReadStream(file).pipe(res)
})
server.listen(0,'127.0.0.1',async()=>{
  let browser
  try {
    browser=await chromium.launch({executablePath:process.env.CHROMIUM,args:['--enable-unsafe-swiftshader']})
    for(const mode of ['raw','br','br','raw']){
      const page=await browser.newPage({viewport:{width:540,height:960}})
      const session=await page.context().newCDPSession(page)
      await session.send('Network.enable')
      await session.send('Network.emulateNetworkConditions',{offline:false,latency:40,downloadThroughput:12500000,uploadThroughput:1250000})
      const errors=[]
      page.on('pageerror',e=>errors.push(e.message))
      await page.goto('http://127.0.0.1:'+server.address().port+'/'+mode+'/index.html',{waitUntil:'domcontentloaded',timeout:120000})
      await page.waitForFunction(()=>!document.getElementById('status'),null,{timeout:120000})
      const result=await page.evaluate(()=>({
        loaderMs:Math.round(performance.now()),
        assets:performance.getEntriesByType('resource').filter(r=>/index\.(pck|wasm)$/.test(r.name)).map(r=>[r.name.split('/').pop(),r.encodedBodySize,r.decodedBodySize,Math.round(r.responseEnd)])
      }))
      assert.deepEqual(errors,[])
      assert.equal(result.assets.length,2)
      for(const [,encoded,decoded] of result.assets){
        assert.ok(encoded>0)
        assert.equal(encoded<decoded,mode==='br')
      }
      console.log(mode,JSON.stringify(result))
      await page.close()
    }
  } catch(e){
    console.error(e)
    process.exitCode=1
  } finally {
    if(browser) await browser.close()
    server.close()
  }
})
