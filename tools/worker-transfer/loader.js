// Disposable comparison only. The generator injects the pinned transfer code.
window.wavePacks=(()=>{
  const status={wave:0,received:0,total:0,waiting:false,error:null}
  function background(){
    const window=self
    /* PINNED_LOADER */
    self.onmessage=({data})=>{
      if(data.manifest){
        self.waveManifest=data.manifest
        self.forceLate=data.late
      }else{
        self.wavePacks[data.method](data.wave)
      }
    }
  }
  const url=URL.createObjectURL(new Blob(['('+background.toString()+')()'],{type:'text/javascript'}))
  const worker=new Worker(url)
  URL.revokeObjectURL(url)
  const manifest=structuredClone(window.waveManifest)
  for(const entry of Object.values(manifest)){
    entry.chunks=entry.chunks.map(file=>new URL(file,document.baseURI).href)
  }
  worker.postMessage({manifest,late:!!window.forceLate})
  let prepared=null,current=0
  worker.onmessage=({data})=>{
    const {wave,received,total,error}=data.status
    Object.assign(status,{wave,received,total,error})
    if(data.bytes){
      current=wave-1
      prepared=data.bytes
      console.log('BBFETCH',current,received)
    }
    if(error) console.error('ERROR wave transfer',error)
  }
  worker.onerror=()=>{status.error='Worker failed'; console.error('ERROR wave worker')}
  const send=(method,wave)=>worker.postMessage({method,wave})
  const retry=()=>send('retry')
  window.addEventListener('online',retry)
  return {
    status,retry,
    prefetch(){send('prefetch')},
    start(){send('start')},
    fight(){send('fight')},
    boundary(i){
      status.waiting=true
      console.log('BBGATE',i,!!prepared && current===i)
      send('boundary',i)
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
      send('done',i)
      if(i===2) worker.terminate()
    }
  }
})()
