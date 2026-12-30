// Only serve the two disposable exports made by transfer.sh.
const {chromium}=require('playwright')
const http=require('node:http')
const fs=require('node:fs')
const path=require('node:path')
const assert=require('node:assert/strict')
const root=process.argv[2]
const server=http.createServer((req,res)=>{
  const file=req.url.slice(1)
  if (!/^(stock|blocks)\/index\.[\w.]+$/.test(file)) return res.writeHead(404).end()
  const [mode,name]=file.split('/')
  const ext=path.extname(name)
  const zipped=['.pck','.wasm','.js'].includes(ext)
  const src=path.join(root,mode,'build/web',name+(zipped?'.gz':''))
  if (!fs.existsSync(src)) return res.writeHead(404).end()
  const types={'.js':'text/javascript','.wasm':'application/wasm','.html':'text/html'}
  res.setHeader('Content-Type',types[ext] || 'application/octet-stream')
  if(zipped) res.setHeader('Content-Encoding','gzip')
  res.setHeader('Content-Length',fs.statSync(src).size)
  fs.createReadStream(src).pipe(res)
})

async function trial(forceFallback) {
  const browser=await chromium.launch({executablePath:process.env.CHROMIUM,args:['--enable-unsafe-swiftshader']})
  try {
    const page=await browser.newPage({viewport:{width:270,height:480}})
    const session=await page.context().newCDPSession(page)
    await session.send('Emulation.setCPUThrottlingRate',{rate:4})
    await session.send('Network.enable')
    await session.send('Network.emulateNetworkConditions',{offline:false,latency:40,
      downloadThroughput:5000000,uploadThroughput:1000000})
    const mode=await page.evaluate(force=>{
      const gl=document.createElement('canvas').getContext('webgl2')
      const supported=gl?.getExtension('EXT_texture_compression_bptc')
      gl?.getExtension('WEBGL_lose_context')?.loseContext()
      return !force && supported ? 'blocks' : 'stock'
    },forceFallback)
    assert.equal(mode,forceFallback?'stock':'blocks','BC7 trial requires BPTC')
    await page.addInitScript(m=>{
      window.filmMode=m
      const proto=WebAssembly.Memory.prototype
      const original=Object.getOwnPropertyDescriptor(proto,'buffer')
      let peak=0
      Object.defineProperty(proto,'buffer',{...original,get(){
        const buf=original.get.call(this)
        peak=Math.max(peak,buf.byteLength)
        return buf
      }})
      const log=console.log.bind(console)
      console.log=(...args)=>{
        if(String(args[0]).includes('CPU film ')) {
          const packs=performance.getEntriesByType('resource').filter(r=>r.name.endsWith('.pck'))
          log('METRIC '+JSON.stringify([performance.now(),peak,packs.map(r=>[r.encodedBodySize,r.decodedBodySize,r.responseEnd])]))
        }
        log(...args)
      }
    },mode)
    let metric
    page.on('console',msg=>{
      if(msg.text().startsWith('METRIC ') && !metric) metric=JSON.parse(msg.text().slice(7))
    })
    const done=page.waitForEvent('console',{predicate:m=>/CPU film |CPU FAIL|ERROR/.test(m.text()),timeout:120000})
    await page.goto('http://127.0.0.1:'+server.address().port+'/'+mode+'/index.html')
    const line=(await done).text()
    assert.match(line,/^CPU film /)
    const [name,who,action,submit,,texture,,hash]=JSON.parse(line.slice(9))
    const [ms,wasm,packs]=metric
    assert.equal(packs.length,1)
    const [[wire,decoded,end]]=packs
    const file=path.join(root,mode,'build/web/index.pck')
    assert.equal(wire,fs.statSync(file+'.gz').size)
    assert.equal(decoded,fs.statSync(file).size)
    assert.ok(wasm>0)
    assert.deepEqual([name,who,action],[mode,0,'idle'])
    console.log(JSON.stringify({mode,ms,wasm,wire,decoded,end,submit,texture,hash}))
    return [texture,hash]
  } finally {await browser.close()}
}

server.listen(0,'127.0.0.1',async()=>{
  try {
    const ref=await trial(true)
    for(const force of [false,false,true]) assert.deepEqual(await trial(force),ref)
  } catch(e) { console.error(e); process.exitCode=1 }
  finally {server.close()}
})
