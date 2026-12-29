// Loopback only. Serve flat export files from the disposable build.
const { chromium } = require('playwright')
const http = require('node:http')
const fs = require('node:fs')
const path = require('node:path')
const root = process.argv[2]
const mode=process.argv[3] || 'hits'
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
    const times=Array.from({length:mode==='nyx'?4:2},()=>[])
    const ticks=[[],[]]
    const samples=['msaa','trim'].includes(mode)?8:24
    let blocks=0
    const done=new Promise((resolve,reject)=>{
      page.on('pageerror',reject)
      page.on('console',msg=>{
        const text=msg.text()
        if (/BENCH_ERROR|SCRIPT ERROR|Shader compilation failed/.test(text)) return reject(Error(text))
        if (!text.startsWith('BENCH ')) return
        const row=JSON.parse(text.slice(6))
        if (mode==='nyx') {
          const variant=[0,1,3,2,2,3,1,0][blocks]
          if(row.block!==blocks || row.stage!==Math.floor(variant/2) || row.cloth!==(variant%2===0) ||
             row.us.length!==8 || !row.us.every(x=>x>0)) return reject(Error('Invalid Nyx trial '+text))
          times[variant].push(...row.us)
          console.log(text)
          if(++blocks===8) resolve()
          return
        }
        if (mode==='entrance' || mode==='queen') {
          if(row.queen!==(mode==='queen') || row.trial!==blocks || row.us.length!==36 || !row.us.every(x=>x>0))
            return reject(Error('Invalid entrance trace '+text))
          const baseline=row.us.slice(7,15).sort((a,b)=>a-b)
          const peak=Math.max(...row.us.slice(15))
          console.log(text)
          console.log({browser:browser.version(),trial:blocks,baseline_ms:baseline[3]/1000,
            first_ms:row.us[15]/1000,peak_ms:peak/1000,peak_offset:row.us.indexOf(peak,15)-15})
          if(++blocks===2) resolve()
          return
        }
        const enabled=[true,false,false,true][blocks]
        if (row.height!==((mode==='trim' && !enabled)?1:0.8125) || row.recruits!==256 || row.ally_instances!==24 || row.block!==blocks ||
            row.msaa!==((mode==='msaa' && !enabled)?0:2) ||
            row.hits!==(mode!=='hits'||enabled) || row.crowd!==(mode!=='crowd'||enabled) ||
            row.ticks.length!==samples || !row.ticks.every(Number.isInteger) ||
            row.peak!==(row.hits?18:0) || row.us.length!==samples || !row.us.every(x=>x>0))
          return reject(Error('Unexpected benchmark state '+text))
        ticks[Number(enabled)].push(...row.ticks)
        times[Number(enabled)].push(...row.us)
        console.log(text)
        if (++blocks===4) resolve()
      })
    })
    await Promise.all([page.goto('http://127.0.0.1:'+server.address().port+'/'),done])
    if(mode==='entrance' || mode==='queen') return
    for (const [enabled,t] of times.entries()){
      t.sort((a,b)=>a-b)
      const ms=p=>t[Math.ceil(t.length*p)-1]/1000
      if(mode==='nyx'){
        console.log(JSON.stringify({browser:browser.version(),wave:1+Math.floor(enabled/2),skirt:enabled%2===0,
          samples:t.length,median_ms:(ms(.5)+t[t.length/2]/1000)/2,p95_ms:ms(.95)}))
        continue
      }
      console.log({browser:browser.version(),[mode]:Boolean(enabled),ticks_per_frame:ticks[enabled].reduce((a,b)=>a+b,0)/t.length,samples:t.length,median_ms:ms(.5),p95_ms:ms(.95)})
    }
  } finally { await browser.close() }
}
run().catch(e=>{console.error(e);process.exitCode=1}).finally(()=>server.close())
