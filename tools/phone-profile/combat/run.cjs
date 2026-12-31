const {chromium}=require('playwright')
const fs=require('node:fs')
const path=require('node:path')
const [root,earlyFile]=process.argv.slice(2)
const special=['nyx','vega','buffers','screen','growth'].includes(earlyFile)
const early=special?'':fs.readFileSync(earlyFile,'utf8')
const programs=require('./profile.cjs')
const repeat=!special&&process.env.POSE_REPEAT==='1'
const draws=!special&&process.env.POSE_DRAWS==='1'
const sequence=draws||repeat||!special&&process.env.POSE_SEQUENCE==='1'
const placement=!special&&process.env.POSE_PLACEMENT==='1'
const matrix=sequence||placement||(!special&&process.env.POSE_MATRIX==='1')
const persist=matrix||(!special&&process.env.POSE_PERSIST==='1')
const http=require('node:http')
const server=http.createServer((req,res)=>{
  const name=req.url.slice(1).split('?')[0]
  if(name==='profile')return res.writeHead(200,{'Content-Type':'text/html'}).end('<title>Profile</title>')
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
  const options={executablePath:process.env.CHROMIUM,args:['--enable-unsafe-swiftshader']}
  const viewport={width:270,height:480}
  const base='http://127.0.0.1:'+server.address().port
  const tmp=persist?fs.mkdtempSync(path.join(process.env.TMPDIR||require('node:os').tmpdir(),'bb-profile-')):null
  const browser=persist?null:await chromium.launch(options)
  let context=browser&&await browser.newContext({viewport})
  try{
    let kept=null,trained=null
    let referencePixels
    const trials=earlyFile==='growth'?[1024,512,1024]:repeat?['train','repeat1','repeat2','repeat3']:
      sequence?['train','baseline']:
      placement?['train','link1','block1','block2','link2']:
      matrix?['train','baseline','types','preflight','combined']:special?[earlyFile]:['train','plain','early']
    for(const trial of trials){
      const mode=earlyFile==='growth'?'growth':matrix&&trial!=='train'?'early':trial
      if(persist){
        const dir=path.join(tmp,trial)
        if(mode!=='train')fs.cpSync(path.join(tmp,'train'),dir,{recursive:true})
        context=await chromium.launchPersistentContext(dir,{...options,viewport})
      }
      const page=await context.newPage()
      if(persist){
        await page.goto(base+'/profile')
        kept=await page.evaluate(programs,null)
        require('node:assert/strict').deepStrictEqual(kept,trained)
      }
      const errors=[]
      page.on('pageerror',e=>{errors.push(e.message);console.error(e.message);if(mode==='growth')page.close().catch(()=>{})})
      page.on('console',m=>{if(/ERROR|Failed to load/.test(m.text())){errors.push(m.text());console.error(m.text())}})
      let capture=fs.readFileSync(path.join(__dirname,special?'../specials/web.js':'capture.js'),'utf8')
      if(mode==='screen')capture=fs.readFileSync(path.join(__dirname,'../specials/screen.js'),'utf8')
      if(mode==='growth')capture+='\nwindow.capacity='+trial+';\n'+fs.readFileSync(path.join(__dirname,'../specials/growth.js'),'utf8')
      if(mode==='buffers'||mode==='growth')capture+='\n'+fs.readFileSync(path.join(__dirname,'../specials/buffers.js'),'utf8')
      if(mode==='growth')capture+='\n'+fs.readFileSync(path.join(__dirname,'../specials/order.js'),'utf8')
      if(mode==='growth'&&process.env.GROWTH_READBACK==='1')capture+='\n'+fs.readFileSync(path.join(__dirname,'../specials/readback.js'),'utf8')
      const calls=matrix||(!special&&process.env.POSE_CALLS==='1')
      const typeTest=matrix?['types','combined'].includes(trial):calls&&mode==='early'&&process.env.POSE_TYPE_TEST==='1'
      const probe=placement&&!sequence?mode==='early':matrix?['preflight','combined'].includes(trial):!special&&mode==='early'&&process.env.POSE_COMPLETION==='1'
      const meterSource=calls?fs.readFileSync(path.join(__dirname,'calls.js'),'utf8'):''
      await page.addInitScript({content:`(()=>{const delay=${matrix?16000:Number(process.env.POSE_DELAY||600)},kept=${JSON.stringify(kept)},enabled=${mode==='early'};\nlet issued=0;const measureLookup=${process.env.POSE_LOOKUP==='1'}
        const gl=WebGL2RenderingContext.prototype
        ${meterSource}
        const timer=${calls}?meter(gl,()=>performance.now(),${sequence},${repeat}):null
        ${typeTest?fs.readFileSync(path.join(__dirname,'type-test.js'),'utf8'):''}
        ${probe?fs.readFileSync(path.join(__dirname,'completion.js'),'utf8'):''}
        const completion=${probe}?completionProbe(gl,()=>performance.now(),${matrix||process.env.POSE_PREFLIGHT==='1'},${placement&&trial.startsWith('block')}):null
        const rawLink=gl.linkProgram
        gl.linkProgram=function(p){issued++;const result=rawLink.call(this,p);completion?.submitted(this,p);return result}
        ${draws?fs.readFileSync(path.join(__dirname,'draws.js'),'utf8'):''}
        ${early}\n${capture}\n})()`})
      const trace=mode==='early' && process.env.POSE_TRACE && (matrix?process.env.POSE_TRACE+'.'+trial:process.env.POSE_TRACE)
      const client=trace && await context.newCDPSession(page)
      if(trace){
        await client.send('Tracing.start',{categories:'devtools.timeline,blink.user_timing,v8',transferMode:'ReturnAsStream'})
      }
      const end=page.waitForEvent('console',{predicate:m=>/BBDONE|BBFAIL|ERROR/.test(m.text()),timeout:special?900000:150000})
      await page.goto(`http://127.0.0.1:${server.address().port}/index.html`,{waitUntil:'commit'})
      const message=(await end).text()
      if(message!=='BBDONE'||errors.length)throw Error(message+errors.join(','))
      const report=await page.evaluate(()=>window.report())
      if(mode==='growth'){
        const images=await page.evaluate(()=>window.growthPixels)
        if(!referencePixels)referencePixels=images
        for(const [i,frame] of images.entries()){
          const ref=Buffer.from(referencePixels[i],'base64'),raw=Buffer.from(frame,'base64')
          let pixels=0,max=0
          if(ref.length!==raw.length)throw Error('mismatched image sizes')
          for(let j=0;j<raw.length;j+=4){
            let delta=0
            for(let k=j;k<j+4;k++)delta=Math.max(delta,Math.abs(raw[k]-ref[k]))
            if(delta)pixels++
            max=Math.max(delta,max)
          }
          report.rows[i].diff={pixels,max}
        }
      }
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
      if(mode==='train'){
        kept=await page.evaluate(()=>window.saved())
        if(persist){
          if(!kept?.list?.length)throw Error('empty training list')
          await page.evaluate(programs,kept)
          trained=kept
        }
      }
      console.log(JSON.stringify({mode,trial:matrix?trial:undefined,...report,typeTest:typeTest||undefined,restored:persist&&mode!=='train'?kept.list.length:undefined}))
      await page.close()
      if(persist){await context.close();context=null}
    }
  }finally{
    if(browser)await browser.close()
    if(tmp){
      if(context)await context.close()
      fs.rmSync(tmp,{recursive:true,force:true})
    }
  }
}
run().finally(()=>server.close()).catch(e=>{console.error(e);process.exitCode=1})
