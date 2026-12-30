// Diagnostic only. No game UI. Use the existing stage boundary as the deadline.
window.wavePacks = (() => {
  const status = {wave:0, received:0, total:0, waiting:false, error:null}
  const delay = ms => new Promise(resolve=>setTimeout(resolve,ms))
  let active=false, current=0, prepared=null, busy=false
  let chunks=[]
  async function download(i){
    if(i>2 || busy) return
    busy=true
    const meta=window.waveManifest[i]
    if(i!==current){
      current=i
      chunks=[]
      Object.assign(status,{wave:i+1,received:0,total:meta.size})
    }
    const recovering=Boolean(status.error)
    status.error=null
    try {
      async function read(index){
        const size=meta.chunkSize ?? 262144
        const expected=Math.min(size,meta.size-index*size)
        for(let attempt=0; ; attempt++){
          try {
            const response=await fetch(meta.chunks[index],{
              signal:AbortSignal.timeout(30000),cache:attempt || recovering ? 'reload' : 'default'
            })
            if(!response.ok){
              const code=response.status
              const transient=code===408 || code===429 || code>=500
              throw Object.assign(Error('HTTP '+code),{permanent:!transient})
            }
            const data=await response.arrayBuffer()
            if(data.byteLength!==expected) throw Error('Wrong chunk size')
            chunks[index]=data
            status.received+=data.byteLength
            return
          } catch(error) {
            if(error.permanent || attempt>=2) throw error
            await delay(250 * 2**attempt)
          }
        }
      }
      // Drain siblings before publishing an error so a retry cannot race them.
      const missing=meta.chunks.map((_,index)=>index).filter(index=>!chunks[index])
      while(missing.length){
        const batch=missing.splice(0,active ? 1 : 12)
        const results=await Promise.allSettled(batch.map(read))
        const failure=results.find(result=>result.status==='rejected')
        if(failure) throw failure.reason
        if(active && !status.waiting && missing.length) await delay(200)
      }
      const blob=new Blob(chunks)
      chunks=[]
      if(blob.size!==meta.size) throw Error('Short transfer')
      const bytes=await new Response(blob.stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer()
      if(bytes.byteLength!==meta.raw) throw Error('Short pack')
      prepared=bytes
      console.log('BBFETCH',i,status.received)
    } catch(error) {
      if(!chunks.length) status.received=0
      status.error=String(error)
      console.error('ERROR wave transfer',status.error)
    } finally { busy=false }
  }
  function retry(){
    if(!busy && status.error && current) return download(current)
  }
  window.addEventListener('online',retry)
  return {
    status, retry,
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
