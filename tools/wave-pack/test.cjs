// Exercise loader scheduling and handoff without WebGL or network access.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const vm = require('node:vm')
const { gzipSync } = require('node:zlib')
const { setTimeout: sleep } = require('node:timers/promises')
const source = fs.readFileSync(__dirname+'/loader.js','utf8')

async function check(fail) {
  const raw = Buffer.from('wave pack verification')
  const wire = gzipSync(raw)
  const meta = {size:wire.length, raw:raw.length, chunks:Array.from(wire.keys())}
  const window = { waveManifest:{1:meta,2:meta} }
  let pending=0, peak=0, copies=0, error
  const engine = {copyToFS(path, data) {
    assert.equal(path,'/tmp/wave1.pck')
    assert.deepEqual(Buffer.from(data),raw)
    copies++
  }}
  async function fetch(i) {
    peak=Math.max(peak,++pending)
    await sleep(2)
    pending--
    return new Response(wire.subarray(i,i+1),{status:fail && i===2 ? 503 : 200})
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
  assert.equal(copies,fail ? 0 : 1)
  assert.equal(api.stage(1),false)
  if(fail) {
    assert.match(api.status.error,/503/)
    assert.equal(api.status.waiting,true)
  } else {
    assert.equal(api.status.received,meta.size)
    window.forceLate=true
    api.done(1)
    assert.equal(api.status.waiting,false)
  }
}
check(false).then(()=>check(true)).then(()=>console.log('Loader checks passed'))
