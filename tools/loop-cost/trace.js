// Only for the isolated loop probe. Keep all audio in the browser.
(() => {
  const proto=AudioBufferSourceNode.prototype
  const start=proto.start
  let row, ctx, boundary, last, gaps, firstBuffer, requested
  proto.start=function(when=0,offset=0,...args) {
    if(!row || !this.buffer || this.buffer.duration<10)
      return start.call(this,when,offset,...args)
    ctx=this.context
    const t=ctx.currentTime
    if(!row.starts.length){
      const buffer=this.buffer
      row.requestToStartMs=performance.now()-requested
      firstBuffer=buffer
      const rate=buffer.sampleRate
      row.duration=buffer.duration
      row.rate=rate
      row.original=offset
      row.nativeLoop=this.loop
      row.originalLoopStart=this.loopStart
      if(window.nativeTrial==='zero' || window.nativeTrial==='offset'){
        this.loopStart=window.nativeTrial==='offset'?row.expected:0
        this.loopEnd=buffer.duration
        this.loop=true
      }
      row.edge=[]
      row.zeroEdge=[]
      for(let ch=0;ch<buffer.numberOfChannels;ch++){
        const data=buffer.getChannelData(ch)
        const i=Math.round(rate*row.expected)
        row.edge.push(Math.abs(data[i]-data[data.length-1]))
        row.zeroEdge.push(Math.abs(data[0]-data[data.length-1]))
      }
      // Only skip ahead on the first Web Audio source. Godot still requests
      // playback from zero, including its ordinary end-of-track logic.
      offset=buffer.duration-1.25
      boundary=Math.max(when,t)+1.25/this.playbackRate.value
      row.rateScale=this.playbackRate.value
      last=performance.now()
    }
    row.sameBuffer=this.buffer===firstBuffer
    row.starts.push([offset,1000*(t-boundary),this.loop,this.loopStart])
    return start.call(this,when,offset,...args)
  }
  window.loopTrace={
    phase(name,begin,end){
      if(row && !row.starts.length) (row.phases??=[]).push([name,begin-requested,end-begin])
    },
    begin(name,expected){
      row={name,expected,starts:[]}
      requested=performance.now()
      gaps=[]
      boundary=undefined
    },
    ready(){
      if(boundary===undefined) return false
      const now=performance.now()
      gaps.push([1000*(ctx.currentTime-boundary),now-last])
      last=now
      return ctx.currentTime>boundary+.55
    },
    finish(){
      row.gaps=gaps
      const result=JSON.stringify(row)
      row=null
      firstBuffer=null
      return result
    }
  }
})()
