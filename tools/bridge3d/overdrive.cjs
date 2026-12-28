// Loopback only. Serve flat export files from the disposable build.
const { chromium } = require('playwright')
const http = require('node:http')
const fs = require('node:fs')
const path = require('node:path')
const root = process.argv[2]
const mime = {'.wasm':'application/wasm','.js':'text/javascript','.html':'text/html','.png':'image/png'}
const server = http.createServer((req,res)=>{
  const name = req.url === '/' ? 'index.html' : req.url.slice(1)
  if (!/^index[.a-z0-9_-]+$/.test(name) || !fs.existsSync(path.join(root,name))) {
    res.writeHead(404).end()
    return
  }
  res.setHeader('Content-Type',mime[path.extname(name)] || 'application/octet-stream')
  fs.createReadStream(path.join(root,name)).pipe(res)
})
async function run(){
  await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve))
  const browser=await chromium.launch({executablePath:process.env.CHROME || '/usr/bin/chromium',
    args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']})
  try {
    const page=await browser.newPage({viewport:{width:405,height:720},hasTouch:true})
    const times=[[],[]]
    let blocks=0
    const done=new Promise((resolve,reject)=>{
      page.on('pageerror',reject)
      page.on('console',msg=>{
        const text=msg.text()
        if (/BENCH_ERROR|SCRIPT ERROR|Shader compilation failed/.test(text)) return reject(Error(text))
        if (!text.startsWith('BENCH ')) return
        const row=JSON.parse(text.slice(6))
        if (row.block!==blocks || row.hits!==[true,false,false,true][blocks] ||
            row.peak!==(row.hits?18:0) || row.us.length!==24 || !row.us.every(x=>x>0))
          return reject(Error('Unexpected benchmark state '+text))
        times[Number(row.hits)].push(...row.us)
        console.log(text)
        if (++blocks===4) resolve()
      })
    })
    await Promise.all([page.goto('http://127.0.0.1:'+server.address().port+'/'),done])
    for (const [hits,t] of times.entries()){
      t.sort((a,b)=>a-b)
      const ms=p=>t[Math.ceil(t.length*p)-1]/1000
      console.log({browser:browser.version(),hits:Boolean(hits),samples:t.length,median_ms:ms(.5),p95_ms:ms(.95)})
    }
  } finally { await browser.close() }
}
run().catch(e=>{console.error(e);process.exitCode=1}).finally(()=>server.close())
