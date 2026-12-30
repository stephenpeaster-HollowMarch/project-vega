let start,prior,origin
const rows=[]
window.beginBoot=()=>early.start(kept,'local',enabled)
window.beginCombat=()=>{
  early.drawn(enabled)
  const count=kept?kept.list.filter(x=>!x.first).length:0
  setTimeout(()=>window.combatReady=true,delay+count*120)
}
window.beforePose=()=>{
  prior={...early.sum,issued}
  if(!origin)origin=prior
  performance.mark('pose-start-'+rows.length)
  start=performance.now()
}
window.afterPose=(film,frames,position,effect)=>{
  const elapsed=performance.now()-start
  performance.mark('pose-end-'+rows.length)
  const gl=document.getElementById('canvas').getContext('webgl2')
  const w=gl.drawingBufferWidth,h=gl.drawingBufferHeight
  const pixels=new Uint8Array(w*h*4)
  gl.readPixels(0,0,w,h,gl.RGBA,gl.UNSIGNED_BYTE,pixels)
  const delta=k=>early.sum[k]-prior[k]
  const row={film,frames,position,effect,elapsed,hits:delta('hits'),misses:delta('misses'),wait:delta('miss_ms'),w,h}
  rows.push(crypto.subtle.digest('SHA-256',pixels).then(bytes=>({...row,hash:Array.from(new Uint8Array(bytes)).join('.')})))
}
window.report=async()=>({rows:await Promise.all(rows),misses,late:early.sum.late,delay,trainedLate:kept?.list.filter(x=>!x.first).length,issuedAtEntry:origin.issued,initial:origin.misses})
window.saved=()=>early.memory()
// Count calls to the engine's wrapper, not its internal ahead() submissions.
const requests=new Map(),misses=[]
const proto=WebGL2RenderingContext.prototype
const link=proto.linkProgram
proto.linkProgram=function(p){
  const prior=early.sum.misses
  const value=link.call(this,p)
  if(enabled){
    const sources=p.bbParts.map(s=>s.bbText)
    const idx=kept.list.findIndex(x=>sources.includes(x.v)&&sources.includes(x.f)&&
      JSON.stringify([x.b,x.t])===JSON.stringify([p.bbNames||[],p.bbOut||null]))
    const count=(requests.get(idx)||0)+1
    requests.set(idx,count)
    if(prior!==early.sum.misses)misses.push({idx,count})
  }
  return value
}
