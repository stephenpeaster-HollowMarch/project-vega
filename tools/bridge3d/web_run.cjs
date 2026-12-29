// Serve only a local split test export. Corrupt the first delivery of each boss.
const {chromium} = require('playwright')
const http = require('node:http')
const fs = require('node:fs')
const path = require('node:path')
const assert = require('node:assert/strict')
const dir = process.argv[2]
const control = JSON.parse(fs.readFileSync(path.join(dir,'../control.json'),'utf8'))
assert.equal(control.state.result,'Bridge secured')
const counts = [0,0]
const server = http.createServer((req,res)=>{
  const file = req.url === '/' ? 'index.html' : req.url.slice(1).split('?')[0]
  const wave = /^wave([23])-[a-f0-9]{64}\.pck$/.exec(file)
  if ((!wave && !/^index\.[\w.]+$/.test(file)) || !fs.existsSync(path.join(dir,file))) {
    res.writeHead(404).end()
    return
  }
  const bytes = fs.readFileSync(path.join(dir,file))
  if (wave) {
    counts[wave[1]-2]++
    if (!req.url.includes('?retry=')) bytes[0] ^= 1
  }
  const types = {'.js':'text/javascript','.wasm':'application/wasm','.html':'text/html'}
  res.setHeader('Content-Type',types[path.extname(file)] || 'application/octet-stream')
  res.setHeader('Cache-Control','no-store')
  res.end(bytes)
})
server.listen(0,'127.0.0.1',async()=>{
  let browser
  try {
    browser = await chromium.launch({executablePath:process.env.CHROMIUM, args:['--enable-unsafe-swiftshader']})
    const page = await browser.newPage({viewport:{width:360,height:640},hasTouch:true})
    const stages = []
    let cold = false
    const errors = []
    page.on('pageerror', e=>errors.push(e.message))
    page.on('console',m=>{
      const s = m.text()
      if (s === "WEB_MENU core only") cold = counts.every(n=>n===0)
      if (/WEB_|Wave |ERROR/.test(s)) console.log(s)
      if (/SCRIPT ERROR|^ERROR/.test(s)) errors.push(s)
      if (/^WEB_STAGE/.test(s)) stages.push(Number(s.split(' ')[1]))
    })
    await page.goto('http://127.0.0.1:'+server.address().port+'/')
    const result = await page.waitForEvent('console',{predicate:m=>/^WEB_(WIN|FAIL)/.test(m.text()),timeout:300000})
    assert.ok(cold)
    assert.deepEqual(errors,[])
    assert.deepEqual(stages,[2,3])
    assert.deepEqual(counts,[2,2])
    assert.equal(result.text(),`WEB_WIN ${control.tick} recruits ${control.state.squad} retries 2`)
  } catch(e) {
    console.error(e)
    process.exitCode=1
  } finally {
    if(browser) await browser.close()
    server.close()
  }
})
