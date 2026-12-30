const rows=[]
let row
window.beginBoot=()=>{}
window.startFrame=()=>{
  row={draws:0,instanced:0,instances:0,links:0,textures:0,blits:0,alloc:0,created:0,swarmSize:0,allySize:0,bytes:{},writes:{}}
}
window.finishFrame=([frame,before,after,squad,tick,sync,well,visible,blast,parts])=>{
  rows.push({...row,frame,before,after,squad,tick,sync,well,visible,blast,parts})
  row=null
}
window.report=()=>({rows})
function hook(name,record){
  const original=gl[name]
  gl[name]=function(...args){
    if(row)record(...args)
    return original.apply(this,args)
  }
}
for(const name of ['drawArrays','drawElements','drawArraysInstanced','drawElementsInstanced']){
  hook(name,(...args)=>{
    row.draws++
    if(name.endsWith('Instanced')){
      row.instanced++
      row.instances+=args.at(-1)
    }
  })
}
hook("createTexture",()=>row.created++)
hook('linkProgram',()=>row.links++)
hook('blitFramebuffer',()=>row.blits++)
for(const name of ['texImage2D','texSubImage2D','texImage3D','texSubImage3D'])hook(name,()=>row.textures++)
function upload(target,data,offset=0,length=0){
  if(typeof data==='number'){row.alloc+=data;return}
  if(!data)return
  const stride=data.BYTES_PER_ELEMENT||1
  const bytes=length?length*stride:data.byteLength-offset*stride
  if(target===34962&&bytes===1024*48)row.swarmSize++
  if(target===34962&&bytes===24*64)row.allySize++
  row.bytes[target]=(row.bytes[target]||0)+bytes
  row.writes[target]=(row.writes[target]||0)+1
}
hook('bufferData',(target,data,usage,offset,length)=>upload(target,data,offset,length))
hook('bufferSubData',(target,dest,data,offset,length)=>upload(target,data,offset,length))
