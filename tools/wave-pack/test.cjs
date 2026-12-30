// Exercise loader scheduling and handoff without WebGL or network access.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const vm = require('node:vm')
const { gzipSync } = require('node:zlib')
const { setTimeout: sleep } = require('node:timers/promises')
const source = fs.readFileSync(__dirname+'/loader.js','utf8')

async function check(mode) {
  const raw = Buffer.from('wave pack verification')
  const wire = gzipSync(raw)
  const meta = {size:wire.length, raw:raw.length, chunkSize:1, chunks:Array.from(wire.keys())}
  const calls=Array(wire.length).fill(0)
  let reconnect
  const window = { addEventListener(type,fn){ assert.equal(type,'online'); reconnect=fn }, waveManifest:{1:meta,2:meta} }
  let pending=0, peak=0, copies=0, error
  const engine = {copyToFS(path, data) {
    assert.equal(path,'/tmp/wave1.pck')
    assert.deepEqual(Buffer.from(data),raw)
    copies++
  }}
  async function fetch(i,options) {
    peak=Math.max(peak,++pending)
    await sleep(2)
    pending--
    calls[i]++
    if(i===2) {
      if(calls[i]>1) assert.equal(options.cache,'reload')
      if(mode==='offline' && calls[i]<=3) throw TypeError('offline')
      if(mode==='missing' && calls[i]===1) return new Response(null,{status:404})
      if(mode==='busy' && calls[i]===1) return new Response(null,{status:503})
      if(mode==='short' && calls[i]===1) return new Response(null)
    }
    return new Response(wire.subarray(i,i+1))
  }
  vm.runInNewContext(source,{window,engine,fetch,AbortSignal,Blob,Response,DecompressionStream,
    performance,setTimeout,console:{log(){},error(...args){error=args.join(' ')}}})
  const api=window.wavePacks
  api.start()
  assert.equal(peak,1)
  assert.equal(api.stage(1),false)
  api.boundary(1)
  for(let n=0;n<500 && !error && !api.stage(1);n++) await sleep(5)
  assert.equal(peak,12)
  if(mode==='offline' || mode==='missing') {
    assert.equal(copies,0)
    assert.equal(pending,0)
    assert.equal(api.status.received,12)
    assert.equal(api.status.waiting,true)
    assert.match(api.status.error,mode==='offline' ? /offline/ : /404/)
    const handle=mode==='offline' ? reconnect() : api.retry()
    assert.equal(api.retry(),undefined)
    await handle
    assert.equal(api.stage(1),true)
  }
  assert.equal(api.status.error,null)
  assert.equal(copies,1)
  assert.equal(api.stage(1),false)
  assert.equal(api.status.received,meta.size)
  for(let i=0;i<calls.length;i++){
    assert.equal(calls[i],i!==2 || mode==='clean' ? 1 : mode==='offline' ? 4 : 2)
  }
  window.forceLate=true
  api.done(1)
  assert.equal(api.status.waiting,false)
}
Promise.all(['clean','busy','offline','missing','short'].map(check))
  .then(()=>console.log('Loader checks passed'))
