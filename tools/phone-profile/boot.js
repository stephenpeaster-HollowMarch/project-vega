// Installed before early_shaders.js so its raw entry points are counted once.
const totals = {}, uploads = [], marks = []
let recording = true
const reads = [], readbacks = []
window.bootPoint=(name,bytes)=>{
  mark(name)
  if(bytes) marks.at(-1).bytes=bytes
}
window.packRead=(stream,pos,len)=>{
  if(stream.node.name==='index.pck') reads.push([performance.now(),pos,len,uploads.length])
}
function mark(name) {
  marks.push({name,ms:performance.now(),calls:structuredClone(totals),uploads:uploads.length})
  if(name==='drawn'){
    window.packRead=null
    early.drawn(false)
    let n=0
    function follow(){
      mark('raf'+(++n))
      if(n<7) requestAnimationFrame(follow)
      else recording=false
    }
    requestAnimationFrame(follow)
  }
}
window.belleScreen={hole:()=>0,full:()=>{}}
window.belleFilm={ready:()=>false,load:()=>{}}
window.belleTrace={on:false,mark}
const P=WebGL2RenderingContext.prototype
for(const name of ['linkProgram','compileShader','getShaderParameter','getProgramParameter',
  'texImage2D','texSubImage2D','texStorage2D','compressedTexImage2D','generateMipmap',
  'readPixels','getBufferSubData','bufferData','bufferSubData','drawElements','drawElementsInstanced','drawArrays','drawArraysInstanced']){
  const fn=P[name]
  P[name]=function(...args){
    if(!recording) return fn.apply(this,args)
    const start=performance.now()
    const result=fn.apply(this,args)
    const dt=performance.now()-start
    if(name==="readPixels"||name==="getBufferSubData") readbacks.push([name,start,dt,args[2]?.byteLength??args[2],args[3],uploads.length])
    const x=totals[name]??=[0,0]
    x[0]++
    x[1]+=dt
    if(name==='texImage2D'||name==='texSubImage2D'){
      const i=name==='texImage2D'?3:4
      const src=args[8]
      uploads.push([name,args[i],args[i+1],Boolean(src),args[6],args[7],dt,args[1]])
    }
    return result
  }
}
window.bootResult=()=>recording?null:{marks,uploads,reads,readbacks,stats:early.sum}
