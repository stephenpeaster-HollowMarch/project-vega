// Associate only the next source start with the instrumented music request.
(() => {
  const log=console.log.bind(console)
  const seconds={menu:116.162245,battle:114.855034,boss:120.710816,overdrive:13,well:8}
  let request
  window.starts=[]
  console.log=(...args)=>{
    const message=args.join(' ')
    if(message.startsWith('BBREQUEST ')) request={name:message.slice(10),at:performance.now()}
    log(...args)
  }
  const proto=AudioBufferSourceNode.prototype
  const start=proto.start
  const seen=new WeakSet()
  const checks=[]
  window.channelChecks=()=>Promise.all(checks)
  proto.start=function(...args){
    if(request && this.buffer && Math.abs(this.buffer.duration-seconds[request.name])<0.01){
      if(seen.has(this)) throw Error('Reused source')
      seen.add(this)
      const b=this.buffer
      window.starts.push({...request,ms:performance.now()-request.at,frames:b.length,rate:b.sampleRate,
        channels:b.numberOfChannels,loop:this.loop,loopStart:this.loopStart,loopEnd:this.loopEnd})
      if(window.checkPCM){
        for(let i=0;i<b.numberOfChannels;i++){
          const data=new Float32Array(b.length)
          b.copyFromChannel(data,i)
          checks.push(crypto.subtle.digest('SHA-256',data).then(hash=>
            Array.from(new Uint8Array(hash),v=>v.toString(16).padStart(2,'0')).join('')))
        }
      }
      request=null
    }
    return start.apply(this,args)
  }
})()
