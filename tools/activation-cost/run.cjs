// Only run against the disposable export from stage.sh.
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
    await page.addInitScript(first=>{
      window.belleFilm={ready:()=>false,load:()=>{}}
      window.belleScreen={hole:()=>0,full:()=>{}}
      window.belleBuzz={play:()=>{}}
      const gl=WebGL2RenderingContext.prototype
      const src=gl.shaderSource, attach=gl.attachShader, link=gl.linkProgram
      const stages=new WeakMap(), programs=new WeakMap()
      let links=[]
      gl.shaderSource=function(shader,code){
        if(code.includes('m_marks_from')){
          if(code.includes('m_spread')) stages.set(shader,'well')
          if(code.includes('m_reach')) stages.set(shader,'dark')
        }
        return src.apply(this,arguments)
      }
      gl.attachShader=function(program,shader){
        if(stages.has(shader)) programs.set(program,stages.get(shader))
        return attach.apply(this,arguments)
      }
      gl.linkProgram=function(program){
        const start=performance.now()
        const value=link.apply(this,arguments)
        links.push([programs.get(program)||'other',performance.now()-start])
        return value
      }
      window.costTrace={first,take:()=>JSON.stringify(links.splice(0))}
    }, Number(process.env.FIRST||0))
    const errors=[]
    const session=await page.context().newCDPSession(page)
    await session.send('Emulation.setCPUThrottlingRate',{rate:Number(process.env.CPU_RATE||4)})
    page.on('pageerror',e=>errors.push(e.message))
    page.on('console',m=>{
      const s=m.text()
      if(/ERROR|CPU FAIL/.test(s)) errors.push(s)
      if(/CPU |ERROR/.test(s)) console.log(s)
    })
    const done=page.waitForEvent('console',{predicate:m=>/CPU (DONE|FAIL)|SCRIPT ERROR/.test(m.text()),timeout:420000})
    await page.goto('http://127.0.0.1:'+server.address().port+'/')
    await done
    assert.deepEqual(errors,[])
  } catch(e) {
    console.error(e)
    process.exitCode=1
  } finally {
    if(browser) await browser.close()
    server.close()
  }
})
