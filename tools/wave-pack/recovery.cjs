// Test the actual packed bytes in Chromium without starting the game.
const {chromium}=require('playwright')
const assert=require('node:assert/strict')
const fs=require('node:fs')
const path=require('node:path')
const {gunzipSync}=require('node:zlib')
const {createHash}=require('node:crypto')

async function run(){
  const root=process.argv[2]
  const html=fs.readFileSync(path.join(root,'index.html'),'utf8')
  const manifest=JSON.parse(html.split('window.waveManifest=')[1].split(';')[0])
  const calls=new Map()
  const browser=await chromium.launch({executablePath:process.env.CHROMIUM})
  try {
    const page=await browser.newPage()
    await page.route('**/*',route=>{
      const file=new URL(route.request().url()).pathname.slice(1)
      if(!file) return route.fulfill({contentType:'text/html',body:'<html></html>'})
      assert.match(file,/^index\.w[12]\.\d+\.dat$/)
      const count=(calls.get(file)||0)+1
      calls.set(file,count)
      if(file==='index.w1.1.dat' && count<=3) return route.abort()
      if(file==='index.w2.1.dat' && count===1) return route.fulfill({status:503,body:''})
      return route.fulfill({path:path.join(root,file)})
    })
    await page.goto('http://127.0.0.1/')
    await page.evaluate(meta=>{
      window.waveManifest=meta
      window.forceLate=true
      window.engine={copyToFS(path,bytes){window.copy={path,bytes}}}
    },manifest)
    await page.addScriptTag({path:path.join(__dirname,'loader.js')})
    for(const i of [1,2]){
      const {chunks,size}=manifest[i]
      const wire=Buffer.concat(chunks.map(name=>fs.readFileSync(path.join(root,name))))
      assert.equal(wire.length,size)
      const digest=createHash('sha256').update(gunzipSync(wire)).digest('hex')
      await page.evaluate(i=>wavePacks.boundary(i),i)
      if(i===1){
        await page.waitForFunction(()=>wavePacks.status.error)
        assert.equal(await page.evaluate(()=>wavePacks.stage(1)),false)
        await page.evaluate(()=>window.dispatchEvent(new Event('online')))
      }
      await page.waitForFunction(i=>wavePacks.stage(i),i)
      const result=await page.evaluate(async i=>{
        const hash=await crypto.subtle.digest('SHA-256',copy.bytes)
        const result=[copy.path,Array.from(new Uint8Array(hash),b=>b.toString(16).padStart(2,'0')).join(''),wavePacks.status.received]
        window.copy=null
        wavePacks.done(i)
        return result
      },i)
      assert.deepEqual(result,['/tmp/wave'+i+'.pck',digest,size])
      for(const name of chunks) assert.equal(calls.get(name),name===chunks[1] ? (i===1 ? 4 : 2) : 1)
      console.log('Wave',i+1,'verified',size,'compressed bytes,',chunks.length-1,'unaffected chunks fetched once')
    }
  } finally { await browser.close() }
}
run().catch(error=>{console.error(error);process.exitCode=1})
