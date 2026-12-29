// Run only against the disposable artifact page on loopback.
const {chromium}=require('playwright')
const assert=require('node:assert/strict')
const http=require('node:http')
const fs=require('node:fs')
const path=require('node:path')
const read=file=>fs.readFileSync(path.join(process.argv[2],file))
const wasm=read('index.wasm')
const pack=read('index.pck')
const html=read('check.html').toString()
assert(html.includes('engine-gzip.bin'))
const files=new Map([['/',html],['/engine-gzip.bin',read('engine-gzip.bin')]])
for(const [prefix,bytes] of [['game',pack],['engine',wasm]]){
  const mid=Math.floor(bytes.length/2)
  files.set('/'+prefix+'0.bin',bytes.subarray(0,mid))
  files.set('/'+prefix+'1.bin',bytes.subarray(mid))
}
const requests=[]
let mode
const server=http.createServer((req,res)=>{
  requests.push(req.url)
  if(mode==='missing' && req.url==='/engine-gzip.bin') return res.writeHead(404).end()
  if(files.has(req.url)){
    if(req.url==='/') res.setHeader('Content-Type','text/html')
    return res.end(files.get(req.url))
  }
  if(/^\/index[.\w]+\.js$|^\/index\.js$/.test(req.url)){
    res.setHeader('Content-Type','text/javascript')
    return res.end(read(req.url.slice(1)))
  }
  res.writeHead(404).end()
})
server.listen(0,'127.0.0.1',async()=>{
  let browser
  try {
    browser=await chromium.launch({executablePath:process.env.CHROMIUM,args:['--enable-unsafe-swiftshader']})
    for(mode of ['gzip','legacy','missing']){
      requests.length=0
      const page=await browser.newPage({viewport:{width:360,height:640}})
      if(mode==='legacy') await page.addInitScript(()=>{window.DecompressionStream=undefined})
      const errors=[]
      page.on('pageerror',e=>errors.push(e.message))
      page.on('console',m=>{if(/ERROR|CPU FAIL/.test(m.text())) errors.push(m.text())})
      const ready=page.waitForEvent('console',{predicate:m=>/CPU DONE|ERROR|CPU FAIL/.test(m.text()),timeout:60000})
      await Promise.all([ready,page.goto('http://127.0.0.1:'+server.address().port+'/')])
      assert.deepEqual(errors,[])
      const expected=['/game0.bin','/game1.bin']
      if(mode!=='legacy') expected.push('/engine-gzip.bin')
      if(mode!=='gzip') expected.push('/engine0.bin','/engine1.bin')
      assert.deepEqual(requests.filter(x=>/\.(bin|wasm|pck)$/.test(x)).sort(),expected.sort())
      console.log(mode,'passed',expected)
      await page.close()
    }
  } catch(e) {
    console.error(e)
    process.exitCode=1
  } finally {
    if(browser) await browser.close()
    server.close()
  }
})
