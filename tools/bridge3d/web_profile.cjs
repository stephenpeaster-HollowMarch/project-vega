// Diagnostic draw overrides exist only in this loopback Chromium session.
const {chromium} = require('playwright')
const http = require('node:http')
const fs = require('node:fs')
const path = require('node:path')
const assert = require('node:assert/strict')
const server = http.createServer((req,res)=>{
  const file = req.url==='/' ? 'index.html' : req.url.slice(1)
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
    await page.addInitScript(()=>{
      const p=WebGL2RenderingContext.prototype
      const pixel=new Uint8Array(4)
      let context, calls=0, swarm=0, last=''
      for(const method of ['drawArrays','drawElements','drawArraysInstanced','drawElementsInstanced']){
        const draw=p[method]
        p[method]=function(...args){
          const mode=window.profileMode
          if(!mode) return draw.apply(this,args)
          context=this
          calls++
          const crowd=method.endsWith('Instanced') && args.at(-1)===1000
          if(crowd) swarm++
          if(mode==='skip'||(mode==='hide_swarm'&&crowd)) return
          if(mode!=='discard') return draw.apply(this,args)
          this.enable(this.RASTERIZER_DISCARD)
          draw.apply(this,args)
          this.disable(this.RASTERIZER_DISCARD)
        }
      }
      window.profileFence=()=>{
        const gl=context
        if(!gl) return
        const fb=gl.getParameter(gl.READ_FRAMEBUFFER_BINDING)
        gl.bindFramebuffer(gl.READ_FRAMEBUFFER,null)
        gl.readPixels(0,0,1,1,gl.RGBA,gl.UNSIGNED_BYTE,pixel)
        gl.bindFramebuffer(gl.READ_FRAMEBUFFER,fb)
        if(last!==window.profileMode && swarm){
          last=window.profileMode
          console.log('PROFILE draws',last,calls,'swarm',swarm,gl.drawingBufferWidth,gl.drawingBufferHeight)
        }
        calls=swarm=0
      }
    })
    const errors=[], modes=[]
    page.on('pageerror',e=>errors.push(e.message))
    page.on('console',m=>{
      const s=m.text()
      if(/PROFILE|ERROR/.test(s)) console.log(s)
      if(/ERROR|PROFILE FAIL|INVALID_OPERATION/.test(s)) errors.push(s)
      if(s.startsWith('PROFILE draws')) modes.push(s.split(' ')[2])
    })
    const done=page.waitForEvent('console',{predicate:m=>/PROFILE (DONE|FAIL)|SCRIPT ERROR/.test(m.text()),timeout:360000})
    await page.goto('http://127.0.0.1:'+server.address().port+'/')
    await done
    assert.deepEqual(errors,[])
    assert.deepEqual(modes,['skip','discard','full','tight','narrow','hide_swarm','msaa4','narrow','tight','full'])
  } catch(e) {
    console.error(e)
    process.exitCode=1
  } finally {
    if(browser) await browser.close()
    server.close()
  }
})
