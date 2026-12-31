let start,prior,origin
const rows=[]
window.beginBoot=()=>early.start(kept,'local',enabled)
window.beginCombat=()=>{
  completion?.begin()
  early.drawn(enabled)
  const count=kept?kept.list.filter(x=>!x.first).length:0
  setTimeout(()=>window.combatReady=true,delay+count*120)
}
window.posePhase=name=>timer?.change(name)
window.beforePose=()=>{
  completion?.sample(rows.length)
  prior={...early.sum,issued}
  if(!origin)origin=prior
  performance.mark('pose-start-'+rows.length)
  start=performance.now()
  timer?.begin(start)
  drawLog?.begin()
}
window.afterPose=(film,frames,position,effect)=>{
  const stop=performance.now()
  const phases=timer?.end(stop)
  const elapsed=stop-start
  performance.mark('pose-end-'+rows.length)
  const gl=document.getElementById('canvas').getContext('webgl2')
  const w=gl.drawingBufferWidth,h=gl.drawingBufferHeight
  const pixels=new Uint8Array(w*h*4)
  gl.readPixels(0,0,w,h,gl.RGBA,gl.UNSIGNED_BYTE,pixels)
  const delta=k=>early.sum[k]-prior[k]
  const row={draws:drawLog?.end(),phases,film,frames,position,effect,elapsed,hits:delta('hits'),misses:delta('misses'),wait:delta('miss_ms'),w,h}
  rows.push(crypto.subtle.digest('SHA-256',pixels).then(bytes=>({...row,hash:Array.from(new Uint8Array(bytes)).join('.')})))
}
window.report=async()=>({...diagnostics(),rows:await Promise.all(rows),misses,late:early.sum.late,delay,trainedLate:kept?.list.filter(x=>!x.first).length,issuedAtEntry:origin.issued,initial:origin.misses})
window.saved=()=>early.memory()
// Count calls to the engine's wrapper, not its internal ahead() submissions.
const events=[],misses=[]
function locate({sources,names,out}){
  return kept.list.findIndex(x=>sources.includes(x.v)&&sources.includes(x.f)&&
    JSON.stringify([x.b,x.t])===JSON.stringify([names,out]))
}
// Resolve saved positions after the last timed frame. An optional control
// also times the old scan inline and checks both paths agree.
function diagnostics(){
  if(!enabled)return {}
  const counts=new Map(),order=[]
  const start=performance.now()
  for(const event of events){
    const idx=locate(event)
    if(measureLookup&&idx!==event.idx)throw Error('changed shader lookup')
    const count=(counts.get(idx)||0)+1
    counts.set(idx,count)
    const {sample,ahead,miss,ms}=event
    if(miss)misses.push({idx,count})
    order.push({idx,sample,ahead,miss,ms,check:event.check,linkWaits:event.linkWaits})
  }
  return {order,completion:completion?.report(),analysisMs:performance.now()-start}
}
const proto=WebGL2RenderingContext.prototype
const link=proto.linkProgram
proto.linkProgram=function(p){
  const priorMisses=early.sum.misses
  const ahead=issued-priorMisses
  const value=link.call(this,p)
  if(enabled){
    const event={linkWaits:timer?.observe(p.bbStand),check:completion?.take(p.bbStand),sources:(p.bbParts||[]).map(s=>s.bbText),names:p.bbNames||[],out:p.bbOut||null,
      sample:origin?rows.length:-1,ahead,miss:priorMisses!==early.sum.misses}
    if(measureLookup){
      const t=performance.now()
      event.idx=locate(event)
      event.ms=performance.now()-t
    }
    events.push(event)
  }
  return value
}
const drawLog=enabled&&typeof drawProbe==='function'?drawProbe(proto,()=>events.length):null
