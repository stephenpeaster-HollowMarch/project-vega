// Local comparison scene only. Time constructor and dependencies, not navigation.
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
    const costs={queen:[],queen_cached:[]}
    const groups={queen:[],queen_cached:[]}
    for(const cached of [false,true,true,false,false,true]){
      const page=await browser.newPage({viewport:{width:270,height:480}})
      try {
        const times=[],errors=[],parts=[]
        if(process.env.BREAKDOWN) await page.addInitScript(()=>{window.breakdown=true})
        page.on('pageerror',e=>errors.push(e.message))
        page.on('console',m=>{
          const msg=m.text()
          if(msg.startsWith('BBPART ')) parts.push(msg.split(' ').slice(1).map(n=>Number(n)/1000))
          if(msg.startsWith('BBTIME ')) times.push(msg.split(' ').slice(1))
          if(/ERROR|BBFAIL/.test(msg)) errors.push(msg)
        })
        const check=page.waitForEvent('console',{predicate:m=>/BBCHECK|SCRIPT ERROR/.test(m.text()),timeout:90000})
        const [msg]=await Promise.all([check,page.goto('http://127.0.0.1:'+server.address().port+'/index.html'+(cached?'?cache':''),{waitUntil:'commit'})])
        console.log(msg.text(),times,errors)
        assert.equal(msg.text(),'BBCHECK true 12969 59892')
        assert.deepEqual(errors,[])
        assert.equal(times.length,3)
        const [key,load,build]=times[0]
        assert.equal(key,cached?'queen_cached':'queen')
        if(process.env.BREAKDOWN){
          assert.equal(parts.length,1)
          assert.equal(parts[0].length,5)
          groups[key].push(parts[0])
        }
        costs[key].push((Number(load)+Number(build))/1000)
      } finally {await page.close()}
    }
    if(process.env.BREAKDOWN) console.log('BBGROUPS',JSON.stringify(groups))
    for(const [key,values] of Object.entries(costs)) console.log(key,values,'median ms',[...values].sort((a,b)=>a-b)[1])
  } catch(e){console.error(e);process.exitCode=1}
  finally{if(browser) await browser.close();server.close()}
})
