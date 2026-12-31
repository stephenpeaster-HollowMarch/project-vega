// Keep the callback running across the entire menu load. Only retain the
// requestAnimationFrame interval bracketing synchronous stage construction.
const marks=[]
let previous,begin,result,ready=false
function mark(name){marks.push({name,ms:performance.now()})}
function tick(){
  const now=performance.now()
  if(result){
    result.interval=now-previous
    result.tail=now-result.end
    ready=true
    return
  }
  previous=now
  requestAnimationFrame(tick)
}
requestAnimationFrame(tick)
window.stageStart=()=>{begin=performance.now()}
window.stageEnd=([parts,forced,outer,inner])=>{
  result={parts,forced,outer,inner,begin,end:performance.now(),prior:begin-previous}
}
window.bootResult=()=>ready?{marks,...result}:null
// Plain export has no website shell. Keep optional services idle.
window.belleTrace={on:false,mark(name){mark(name);if(name==='drawn')early.drawn(true)}}
window.belleScreen={hole:()=>0}
window.belleFilm={ready:()=>false}
window.belleDuel={ready:()=>false}
