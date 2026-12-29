// Loopback only. Serve flat export files from the disposable build.
const { chromium } = require('playwright')
const http = require('node:http')
const fs = require('node:fs')
const path = require('node:path')
const root = process.argv[2]
const mode=process.argv[3] || 'hits'
const mime = {'.wasm':'application/wasm','.js':'text/javascript','.html':'text/html','.png':'image/png'}
const probe=mode==='opening' && process.argv[6]==='worklet'
let worklet
if (probe) {
  const source=fs.readFileSync(path.join(root,'index.audio.worklet.js'),'utf8')
  const marker='if (this.output.data_left() >= chunk) {'
  if (source.split(marker).length!==2) throw Error('Unexpected Godot worklet')
  worklet=source.replace(marker,`
    this.total=(this.total||0)+1
    if (this.output.data_left()<chunk) this.missing=(this.missing||0)+1
    if (this.total%128===0)
      this.port.postMessage({cmd:'probe',total:this.total,missing:this.missing||0})
    ${marker}`)
}
const server = http.createServer((req,res)=>{
  const name = req.url === '/' ? 'index.html' : req.url.slice(1)
  if (!/^index[.a-z0-9_-]+$/.test(name) || !fs.existsSync(path.join(root,name))) {
    res.writeHead(404).end()
    return
  }
  res.setHeader('Content-Type',mime[path.extname(name)] || 'application/octet-stream')
  if (probe && name==='index.audio.worklet.js') return res.end(worklet)
  fs.createReadStream(path.join(root,name)).pipe(res)
})
async function run(){
  await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve))
  const browser=await chromium.launch({executablePath:process.env.CHROME || '/usr/bin/chromium',
    args:[...(mode==='opening'?['--autoplay-policy=no-user-gesture-required']:[]),'--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']})
  try {
    const page=await browser.newPage({viewport:{width:405,height:720},hasTouch:true})
    if (mode==='opening') {
      const pilot=Number(process.argv[4]||0)
      if (![0,1].includes(pilot)) throw Error('Expected pilot 0 or 1')
      const policy=process.argv[5]||'default'
      if (!['default','register','stream'].includes(policy)) throw Error('Invalid audio policy')
      if (probe) await page.addInitScript(()=>{
        window.blocks=[]
        window.AudioWorkletNode=class extends AudioWorkletNode {
          constructor(...args) {
            super(...args)
            if (args[1]==='godot-processor') this.port.addEventListener('message',e=>{
              if (e.data.cmd!=='probe') return
              e.stopImmediatePropagation()
              if (window.openingBattle) window.blocks.push([e.data.total,e.data.missing])
            })
          }
        }
      })
      await page.addInitScript(({pilot,policy})=>{
        window.openingPilot=pilot
        window.openingAudio=policy
        window.belleScreen={full(){}}
        window.belleBuzz={play(){}}
      },{pilot,policy})
      const trace=new Promise((resolve,reject)=>{
        page.on('pageerror',reject)
        page.on('console',msg=>{
          const text=msg.text()
          if (/OPEN_FAIL|SCRIPT ERROR|Shader compilation failed|^ERROR:/.test(text)) reject(Error(text))
          if (text.startsWith('OPEN_TRACE ')) resolve(text.slice(11))
        })
      })
      const [,data]=await Promise.all([page.goto('http://127.0.0.1:'+server.address().port+'/'),trace])
      const [requested,hero,armed,prologue,taken,frames,sections,battleStartUs,audio]=JSON.parse(data)
      if (!(battleStartUs>=0) || sections.length!==10 || pilot!==requested || hero!==pilot || !(armed>0 && prologue>armed && taken>=1) ||
          !frames.some(r=>r[6]>0) || !frames.every(r=>r[1]>0 && r.length===10 && r[9]>=0 && r[9]<=r[1]))
        throw Error('Invalid opening state '+JSON.stringify({requested,hero,armed,prologue,taken}))
      if (audio[0]!==policy || audio[3]<=0 || !audio[4] || (policy==='register' && !audio[2][1]))
        throw Error('Invalid audio state '+JSON.stringify(audio))
      const blocks=probe ? await page.evaluate(()=>window.blocks) : undefined
      if (probe && blocks.length<3) throw Error('Missing output measurements')
      console.log(JSON.stringify({blocks,browser:browser.version(),pilot,armed,prologue,taken,frames,sections,battleStartUs,audio}))
      return
    }
    const times=[[],[]]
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
      console.log({browser:browser.version(),[mode]:Boolean(enabled),ticks_per_frame:ticks[enabled].reduce((a,b)=>a+b,0)/t.length,samples:t.length,median_ms:ms(.5),p95_ms:ms(.95)})
    }
  } finally { await browser.close() }
}
run().catch(e=>{console.error(e);process.exitCode=1}).finally(()=>server.close())
