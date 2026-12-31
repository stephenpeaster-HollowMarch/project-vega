// Appended to web.js only for the buffer identity pass.
const ids=new WeakMap()
let serial=0, bound=0, vao=null
const layouts=new Map()
const writes=[]
const draws=[]
function track(name,record){
  const original=gl[name]
  gl[name]=function(...args){
    record(...args)
    return original.apply(this,args)
  }
}
track('bindBuffer',(target,buffer)=>{
  if(target!==34962)return
  if(buffer&&!ids.has(buffer))ids.set(buffer,++serial)
  bound=buffer?ids.get(buffer):0
})
track('bindVertexArray',v=>{vao=v})
track('deleteVertexArray',v=>layouts.delete(v))
function attribute(index){
  if(!layouts.has(vao))layouts.set(vao,new Map())
  const layout=layouts.get(vao)
  if(!layout.has(index))layout.set(index,{})
  return layout.get(index)
}
for(const name of ['vertexAttribPointer','vertexAttribIPointer']){
  track(name,i=>{attribute(i).buffer=bound})
}
track('vertexAttribDivisor',(i,d)=>{attribute(i).divisor=d})
track('enableVertexAttribArray',i=>{attribute(i).enabled=true})
track('disableVertexAttribArray',i=>{attribute(i).enabled=false})
for(const name of ['drawElementsInstanced','drawArraysInstanced']){
  track(name,(...args)=>{
    if(!row)return
    const used=new Set()
    for(const a of layouts.get(vao)?.values()||[]){
      if(a.enabled&&a.divisor)used.add(a.buffer)
    }
    for(const id of used)draws.push([id,args.at(-1)])
  })
}
function save(target,data,offset=0,length=0){
  if(!row||target!==34962||!data||typeof data==='number')return
  const stride=data.BYTES_PER_ELEMENT||1
  const size=length?length*stride:data.byteLength-offset*stride
  const start=(data.byteOffset||0)+offset*stride
  const copy=size===49152||size===1536||size===24576||size===98304?new Uint8Array(data.buffer||data,start,size).slice():null
  writes.push({id:bound,size,copy})
}
track('bufferData',(target,data,usage,offset,length)=>save(target,data,offset,length))
track('bufferSubData',(target,dest,data,offset,length)=>save(target,data,offset,length))
window.endBuffers=([hero,frame,live,slots,allies,...encoded])=>{
  const matched=encoded.map((s,group)=>{
    const expected=atob(s)
    return writes.filter(w=>w.copy?.length===expected.length&&
      w.copy.every((v,i)=>(group===1&&i%64>=48)||v===expected.charCodeAt(i))).map(w=>w.id)
  })
  const squad=writes.find(w=>w.size===1536)
  if(squad){
    const expected=atob(encoded[1])
    row.differentFields=Array.from({length:16},(_,i)=>i).filter(field=>
      squad.copy.some((v,i)=>Math.floor(i%64/4)===field&&v!==expected.charCodeAt(i)))
  }
  const submitted=new Set(draws.map(d=>d[0]))
  const instanceBytes=writes.reduce((total,w)=>total+(submitted.has(w.id)?w.size:0),0)
  const arrayBytes=writes.reduce((total,w)=>total+w.size,0)
  const counts=matched.map(group=>draws.filter(d=>group.includes(d[0])).map(d=>d[1]))
  rows.push({...row,hero,frame,live,slots,allies,matched,counts,arrayBytes,instanceBytes})
  row=null
  draws.length=writes.length=0
}
