// Compare the same immutable, preloaded gzip Blob in Chromium. No game changes.
const {chromium}=require('playwright')
const assert=require('node:assert/strict')
const fs=require('node:fs')
const path=require('node:path')
const {gunzipSync}=require('node:zlib')
const {createHash}=require('node:crypto')

async function setup(){
  async function decode({blob,raw,direct}){
    const stream=blob.stream().pipeThrough(new DecompressionStream('gzip'))
    if(!direct) return new Response(stream).arrayBuffer()
    const reader=stream.getReader()
    const out=new Uint8Array(raw)
    let offset=0
    for(;;){
      const {done,value}=await reader.read()
      if(done) break
      out.set(value,offset)
      offset+=value.length
    }
    if(offset!==raw) throw Error('Short pack')
    return out.buffer
  }
  function serve(decode){
    self.onmessage=async ({data})=>{
      try{
        const bytes=await decode(data)
        self.postMessage({bytes},[bytes])
      }catch(e){self.postMessage({error:e.message})}
    }
    self.postMessage({ready:true})
  }
  const url=URL.createObjectURL(new Blob(['('+serve+')('+decode+')'],{type:'text/javascript'}))
  const worker=new Worker(url)
  URL.revokeObjectURL(url)
  function reply(){
    return new Promise((resolve,reject)=>{
      worker.onerror=e=>reject(Error(e.message))
      worker.onmessage=({data})=>data.error?reject(Error(data.error)):resolve(data)
    })
  }
  if(!(await reply()).ready) throw Error('Worker failed')
  const frame=()=>new Promise(resolve=>requestAnimationFrame(()=>resolve(performance.now())))
  window.test=async mode=>{
    const input={blob:window.pack,raw:window.raw,direct:mode==='direct'}
    await frame()
    const start=await frame()
    let last=start,maxTimer=0,maxFrame=0,prev=start,done=false
    const pulse=()=>{
      const now=performance.now()
      maxTimer=Math.max(maxTimer,now-last)
      last=now
    }
    const timer=setInterval(pulse,4)
    const monitor=(async()=>{
      do{
        const now=await frame()
        maxFrame=Math.max(maxFrame,now-prev)
        prev=now
      }while(!done)
    })()
    let bytes
    if(mode==='main') bytes=await decode(input)
    else{
      const pending=reply()
      worker.postMessage(input)
      bytes=(await pending).bytes
    }
    const ms=performance.now()-start
    done=true
    pulse()
    clearInterval(timer)
    await monitor
    const hash=await crypto.subtle.digest('SHA-256',bytes)
    const digest=Array.from(new Uint8Array(hash),v=>v.toString(16).padStart(2,'0')).join('')
    return {mode,ms,maxTimer,maxFrame,digest,size:bytes.byteLength}
  }
}

async function run(root){
  const html=fs.readFileSync(path.join(root,'index.html'),'utf8')
  const manifest=JSON.parse(html.split('window.waveManifest=')[1].split(';')[0])
  const browser=await chromium.launch({executablePath:process.env.CHROMIUM})
  try{
    const page=await browser.newPage()
    let requests=0
    await page.route('**/*',route=>{
      const file=new URL(route.request().url()).pathname.slice(1)
      if(!file) return route.fulfill({contentType:'text/html',body:'<html></html>'})
      assert.match(file,/^index\.w[12]\.\d+\.dat$/)
      requests++
      return route.fulfill({path:path.join(root,file)})
    })
    await page.goto('http://127.0.0.1/')
    await page.evaluate(setup)
    const orders=['mwd','wdm','dmw','dwm','wmd','mdw']
    for(const i of [1,2]){
      const meta=manifest[i]
      const before=requests
      const size=await page.evaluate(async meta=>{
        const chunks=[]
        for(const name of meta.chunks) chunks.push(await (await fetch(name)).arrayBuffer())
        window.pack=new Blob(chunks)
        window.raw=meta.raw
        return window.pack.size
      },meta)
      assert.equal(size,meta.size)
      const wire=Buffer.concat(meta.chunks.map(n=>fs.readFileSync(path.join(root,n))))
      const expected=createHash('sha256').update(gunzipSync(wire)).digest('hex')
      for(const [index,order] of ['mwd',...orders,...orders].entries()){
        for(const key of order){
          const mode={m:'main',w:'worker',d:'direct'}[key]
          const row=await page.evaluate(mode=>window.test(mode),mode)
          assert.equal(row.digest,expected)
          assert.equal(row.size,meta.raw)
          assert.equal(requests-before,meta.chunks.length)
          delete row.digest
          if(index) console.log(JSON.stringify({wave:i+1,index,...row}))
        }
      }
    }
  }finally{await browser.close()}
}
run(process.argv[2]).catch(e=>{console.error(e);process.exitCode=1})
