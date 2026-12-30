// Local WebGL timing on fresh pages with balanced sheet order.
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
  try {
    browser=await chromium.launch({executablePath:process.env.CHROMIUM,args:['--enable-unsafe-swiftshader']})
    const quarters=['q0','q1','q2','q3']
    const orders=process.argv[3]==='mips' ? [[0],[0]]
      : process.argv[3]==='trim' ? [['vega_old','nyx_old','vega_new','nyx_new'],['nyx_new','vega_new','nyx_old','vega_old']]
      : process.argv[3]==='films' ? [[0],[1]]
      : process.argv[3]==='train-pack' ? [[1],[2]]
      : ['overdrive','train','stance','film-warm'].includes(process.argv[3]) ? [[0],[1],[1],[0]]
      : process.argv[3]==='soldiers' ? [[1,3,4,-3,-4],[-4,-3,4,3,1]]
      : process.argv[3]==='turns'
      ? [['turns',...quarters,'vega_start','nyx_start'],
         [...quarters,'turns','nyx_start','vega_start'],
         ['vega_start','nyx_start',...quarters,'turns'],
         ['nyx_start','vega_start','turns',...quarters]]
      : (process.env.BRIDGE_CHECK?["aft"]:["aft","fta","taf","atf","fat","tfa"])
          .map(order=>Array.from(order,k=>({a:"ash",f:"flame",t:"tongues"})[k]))
    for(const order of orders){
      const page=await browser.newPage({viewport:{width:270,height:480}})
      await page.addInitScript({path:path.join(__dirname,"measure.js")})
      if(process.argv[3]==='mips') await page.addInitScript({path:path.join(__dirname,'../phone-profile/mips/levels.js')})
      const trace=process.argv[3]==='film-warm' && process.env.FILM_TRACE
      if(['overdrive','stance','film-warm'].includes(process.argv[3])){
        const scripts=['../overdrive-cost/events.js']
        // The trace wraps trackStart/End, so install both in a single ordered script.
        if(trace) scripts.push('../film-warmup/trace.js')
        await page.addInitScript({content:scripts.map(p=>fs.readFileSync(path.join(__dirname,p),'utf8')).join('\n')})
      }
      await page.addInitScript(order=>window.sheetOrder=order,order)
      const cdp=await page.context().newCDPSession(page)
      await cdp.send('Emulation.setCPUThrottlingRate',{rate:['films','film-warm'].includes(process.argv[3])?1:4})
      const errors=[]
      page.on('pageerror',e=>errors.push(e.message))
      page.on('console',m=>{
        const s=m.text()
        if(s.startsWith('BBROW ')) console.log(s.slice(6))
        if(/ERROR|BBFAIL|Failed to load/.test(s)){console.error(s); errors.push(s)}
      })
      const end=page.waitForEvent('console',{predicate:m=>/BBDONE|ERROR|BBFAIL/.test(m.text()),timeout:600000})
      await page.goto('http://127.0.0.1:'+server.address().port+'/index.html',{waitUntil:'commit'})
      assert.equal((await end).text(),'BBDONE')
      assert.deepEqual(errors,[])
      if(trace) fs.appendFileSync(trace,JSON.stringify(await page.evaluate(()=>window.linkTrace))+"\n")
      await page.close()
    }
  } catch(e){console.error(e);process.exitCode=1}
  finally{if(browser) await browser.close();server.close()}
})
