// Passive WebGL2 trace. No readbacks or state changes.
const rows=[], names=new WeakMap(), colors=new Map(), samples=new Map()
const uniforms=new WeakMap(), sections=new Map(), textures=new Map()
let serial=0,read=0,draw=0,rb=0,unit=0,program=0,viewport=[],events
function id(x){
  if(!x)return 0
  if(!names.has(x))names.set(x,++serial)
  return names.get(x)
}
function tap(name,record){
  const original=gl[name]
  gl[name]=function(...args){
    const value=original.apply(this,args)
    record(value,...args)
    return value
  }
}
tap('bindFramebuffer',(_,target,f)=>{
  if(target!==36009)read=id(f)
  if(target!==36008)draw=id(f)
})
tap('bindRenderbuffer',(_,target,b)=>rb=id(b))
tap('renderbufferStorageMultisample',(_,target,n)=>samples.set(rb,n))
tap('framebufferRenderbuffer',(_,target,a,type,b)=>{
  if(a===36064)colors.set(target===36008?read:draw,id(b))
})
tap('framebufferTexture2D',(_,target,a,type,t)=>{
  if(a===36064)colors.set(target===36008?read:draw,id(t))
})
tap('activeTexture',(_,u)=>unit=u-33984)
tap('bindTexture',(_,target,t)=>{if(target===3553)textures.set(unit,id(t))})
tap('useProgram',(_,p)=>program=id(p))
tap('viewport',(_,...v)=>viewport=v)
tap('getUniformLocation',(loc,p,name)=>{
  if(loc&&/^(copy_section|source_section)$/.test(name))uniforms.set(loc,name)
})
tap('uniform4f',(_,loc,...v)=>{
  if(!uniforms.has(loc))return
  if(!sections.has(program))sections.set(program,{})
  sections.get(program)[uniforms.get(loc)]=v
})
tap('blitFramebuffer',(_,...v)=>{
  if(events)events.push({kind:'blit',read,draw,samples:samples.get(colors.get(read))||0,v})
})
for(const name of ['drawArrays','drawElements','drawArraysInstanced','drawElementsInstanced']){
  tap(name,()=>{
    if(!events)return
    const last=events.at(-1)
    if(last?.kind==='pass'&&last.draw===draw)return
    const inputs=[...textures.values()].filter(t=>t&&[...colors.values()].includes(t))
    events.push({kind:'pass',draw,color:colors.get(draw)||0,inputs,program,viewport,section:sections.get(program)})
  })
}
window.beginBoot=()=>{}
window.startFrame=()=>{events=[]}
window.endBuffers=([hero,frame])=>{
  rows.push({hero,frame,events})
  events=null
}
window.report=()=>({rows})
