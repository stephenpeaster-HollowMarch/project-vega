const {chromium}=require('playwright')
const fs=require('node:fs')
const path=require('node:path')
const [root,earlyFile]=process.argv.slice(2)
const probe=fs.readFileSync(path.join(__dirname,process.env.BOOT_STAGE?'stage/probe.js':'boot.js'),'utf8')
const early=fs.readFileSync(earlyFile,'utf8')
const http=require('node:http')
const server=http.createServer((req,res)=>{
  const name=req.url.slice(1).split('?')[0]
  if(!/^index[.][a-zA-Z0-9_.]+$/.test(name)) return res.writeHead(404).end()
  const src=path.join(root,name)
  if(!fs.existsSync(src)) return res.writeHead(404).end()
  const types={'.js':'text/javascript','.wasm':'application/wasm','.html':'text/html'}
  res.setHeader('Content-Type',types[path.extname(name)] || 'application/octet-stream')
  if(name==='index.js' && process.env.BOOT_PACK){
    return res.end(require('./loader.cjs')(fs.readFileSync(src,'utf8')))
  }
  if(name==='index.html'){
    const html=fs.readFileSync(src,'utf8')
    return res.end(html.replace('<script src="index.js">','<script>window.beginBoot()</script><script src="index.js">'))
  }
  res.setHeader('Content-Length',fs.statSync(src).size)
  fs.createReadStream(src).pipe(res)
})
async function run(){
  await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve))
  const browser=await chromium.launch({executablePath:process.env.CHROMIUM,args:['--enable-unsafe-swiftshader']})
  try{
    let kept=null
    for(const warm of [false,true]){
      const page=await browser.newPage({viewport:{width:384,height:680}})
      const errors=[]
      page.on('pageerror',e=>{errors.push(e.message);console.error(e.message)})
      page.on('console',m=>{if(/ERROR|Failed to load/.test(m.text())){errors.push(m.text());console.error(m.text())}})
      await page.addInitScript({content:`(()=>{\n${probe}\n${early}\n
        window.beginBoot=()=>{mark('start');early.start(${JSON.stringify(kept)},'local',true);mark('issued')}
        window.memory=()=>early.memory()
      })()`})
      await page.goto(`http://127.0.0.1:${server.address().port}/index.html`,{waitUntil:'commit'})
      await page.waitForFunction(()=>window.bootResult?.(),null,{timeout:120000})
      if(errors.length)throw Error(errors.join(','))
      const result=await page.evaluate(()=>window.bootResult())
      if(!result.marks.some(m=>m.name==='issued'))throw Error('missing start hook')
      console.log(JSON.stringify({warm,...result}))
      if(!warm)kept=await page.evaluate(()=>window.memory())
      await page.close()
    }
  }finally{await browser.close()}
}
run().finally(()=>server.close()).catch(e=>{console.error(e);process.exitCode=1})
