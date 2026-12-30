// Diagnostic only. No game UI. Use the existing stage boundary as the deadline.
window.wavePacks = (() => {
  const status = {wave:0, received:0, total:0, waiting:false, error:null}
  const delay = ms => new Promise(resolve=>setTimeout(resolve,ms))
  let active=false, current=0, prepared=null, busy=false
  async function download(i){
    if(i>2 || busy) return
    busy=true
    current=i
    const meta=window.waveManifest[i]
    Object.assign(status,{wave:i+1,received:0,total:meta.size,error:null})
    try {
      const chunks=[]
      async function read(name){
        const response=await fetch(name,{signal:AbortSignal.timeout(30000)})
        if(!response.ok) throw Error('HTTP '+response.status)
        const data=await response.arrayBuffer()
        status.received+=data.byteLength
        return data
      }
      // Avoid a full render-frame round trip per chunk on the main thread.
      while(chunks.length<meta.chunks.length){
        const width=active ? 1 : 12
        const batch=meta.chunks.slice(chunks.length,chunks.length+width)
        chunks.push(...await Promise.all(batch.map(read)))
        if(active && !status.waiting && status.received<meta.size) await delay(200)
      }
      if(status.received!==meta.size) throw Error('Short transfer')
      const bytes=await new Response(new Blob(chunks).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer()
      if(bytes.byteLength!==meta.raw) throw Error('Short pack')
      prepared=bytes
      console.log('BBFETCH',i,status.received)
    } catch(error) {
      status.error=String(error)
      console.error('ERROR wave transfer',status.error)
    } finally { busy=false }
  }
  return {
    status,
    prefetch(){ if(!current && !window.forceLate) download(1) },
    start(){
      active=true
      if(!current && !window.forceLate) download(1)
    },
    boundary(i){
      active=false
      status.waiting=true
      console.log('BBGATE',i,Boolean(prepared))
      if(!prepared && !busy) download(i)
    },
    stage(i){
      if(!prepared || current!==i || !status.waiting) return false
      const start=performance.now()
      engine.copyToFS('/tmp/wave'+i+'.pck',prepared)
      console.log('BBCOPY',i,performance.now()-start)
      prepared=null
      return true
    },
    done(i){
      status.waiting=false
      console.log('BBDONE',i)
      if(i===1 && !window.forceLate) download(2)
    },
    fight(){ active=true }
  }
})()
