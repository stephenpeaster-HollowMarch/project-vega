// Inject inside the pinned sample registration function for access to GodotAudio.
window.bbSlices ??= (() => {
  let buffer, offset=0
  return {
    begin(length) {
      offset=0
      buffer=GodotAudio.ctx.createBuffer(2,length,GodotAudio.ctx.sampleRate)
    },
    append() {
      const bytes=FS.readFile('/tmp/bb-slice')
      FS.unlink('/tmp/bb-slice')
      const frames=new Float32Array(bytes.buffer,bytes.byteOffset,bytes.byteLength/4)
      const left=buffer.getChannelData(0), right=buffer.getChannelData(1)
      for(let i=0;i<frames.length;i+=2){
        left[offset]=frames[i]
        right[offset++]=frames[i+1]
      }
    },
    finish(id,loopBegin) {
      if(offset===buffer.length && !GodotAudio.Sample.getSampleOrNull(id)){
        GodotAudio.Sample.create({id,audioBuffer:buffer},{
          loopBegin,loopEnd:0,loopMode:'forward',numberOfChannels:2,sampleRate:buffer.sampleRate
        })
      }
      buffer=null
    },
    cancel(){ buffer=null },
    release(id){ GodotAudio.Sample.getSampleOrNull(id)?.clear() }
  }
})()
