const {chromium}=require('playwright')
const fs=require('node:fs')
const path=require('node:path')
const [root,earlyFile]=process.argv.slice(2)
const special=['nyx','vega','buffers','screen'].includes(earlyFile)
const early=special?'':fs.readFileSync(earlyFile,'utf8')
const http=require('node:http')
const server=http.createServer((req,res)=>{
  const name=req.url.slice(1).split('?')[0]
  if(!/^index[.][a-zA-Z0-9_.]+$/.test(name)) return res.writeHead(404).end()
  const src=path.join(root,name)
  if(!fs.existsSync(src)) return res.writeHead(404).end()
  const types={'.js':'text/javascript','.wasm':'application/wasm','.html':'text/html'}
  res.setHeader('Content-Type',types[path.extname(name)] || 'application/octet-stream')
  if(name==='index.html'){
    const html=fs.readFileSync(src,"utf8").replace('"args":[]','"args":["--fixed-fps","60"]').replace(/"index\.pck":\d+/,'"index.pck":'+fs.statSync(path.join(root,"index.pck")).size)
    return res.end(html.replace('<script src="index.js">','<script>window.beginBoot()</script><script src="index.js">'))
  }
  res.setHeader('Content-Length',fs.statSync(src).size)
  fs.createReadStream(src).pipe(res)
})
async function run(){
  await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve))
  const browser=await chromium.launch({executablePath:process.env.CHROMIUM,args:['--enable-unsafe-swiftshader']})
  const context=await browser.newContext({viewport:{width:270,height:480}})
  try{
    let kept=null
    for(const mode of special?[earlyFile]:['train','plain','early']){
      const page=await context.newPage()
      const errors=[]
      page.on('pageerror',e=>{errors.push(e.message);console.error(e.message)})
      page.on('console',m=>{if(/ERROR|Failed to load/.test(m.text())){errors.push(m.text());console.error(m.text())}})
      let capture=fs.readFileSync(path.join(__dirname,special?'../specials/web.js':'capture.js'),'utf8')
      if(mode==='screen')capture=fs.readFileSync(path.join(__dirname,'../specials/screen.js'),'utf8')
      if(mode==='buffers')capture+='\n'+fs.readFileSync(path.join(__dirname,'../specials/buffers.js'),'utf8')
      await page.addInitScript({content:`(()=>{const delay=${Number(process.env.POSE_DELAY||600)},kept=${JSON.stringify(kept)},enabled=${mode==='early'};\nlet issued=0
        const gl=WebGL2RenderingContext.prototype
        const rawLink=gl.linkProgram
        gl.linkProgram=function(p){issued++;return rawLink.call(this,p)}
        ${early}\n${capture}\n})()`})
      const trace=mode==='early' && process.env.POSE_TRACE
      const client=trace && await context.newCDPSession(page)
      if(trace){
        await client.send('Tracing.start',{categories:'devtools.timeline,blink.user_timing,v8',transferMode:'ReturnAsStream'})
      }
      const end=page.waitForEvent('console',{predicate:m=>/BBDONE|BBFAIL|ERROR/.test(m.text()),timeout:special?900000:150000})
      await page.goto(`http://127.0.0.1:${server.address().port}/index.html`,{waitUntil:'commit'})
      const message=(await end).text()
      if(message!=='BBDONE'||errors.length)throw Error(message+errors.join(','))
      const report=await page.evaluate(()=>window.report())
      if(trace){
        const complete=new Promise(resolve=>client.once('Tracing.tracingComplete',resolve))
        await client.send('Tracing.end')
        const {stream}=await complete
        const fd=fs.openSync(trace,'wx',0o600)
        try{
          for(;;){
            const {data,eof,base64Encoded}=await client.send('IO.read',{handle:stream})
            fs.writeFileSync(fd,data,base64Encoded?'base64':'utf8')
            if(eof)break
          }
        }finally{fs.closeSync(fd);await client.send('IO.close',{handle:stream})}
      }
      console.log(JSON.stringify({mode,...report}))
      if(mode==='train')kept=await page.evaluate(()=>window.saved())
      await page.close()
    }
  }finally{await browser.close()}
}
run().finally(()=>server.close()).catch(e=>{console.error(e);process.exitCode=1})
