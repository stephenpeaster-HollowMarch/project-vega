// Observe the engine-facing calls after the early shader wrapper is installed.
// Store request ordinals only. Resolve training indices after measurement.
function drawProbe(proto,requestCount){
  const programs=new WeakMap(),targets=new WeakMap()
  let program=null,viewport=null,target=0,nextTarget=1,active=null
  function watch(name,observe){
    const original=proto[name]
    proto[name]=function(...args){
      const result=original.apply(this,args)
      observe(...args)
      return result
    }
  }
  watch('linkProgram',p=>programs.set(p,requestCount()-1))
  watch('useProgram',p=>program=p)
  watch('viewport',(x,y,w,h)=>viewport=[x,y,w,h])
  watch('bindFramebuffer',(binding,fbo)=>{
    if(binding===0x8ca8)return // READ_FRAMEBUFFER
    if(fbo&&!targets.has(fbo))targets.set(fbo,nextTarget++)
    target=fbo?targets.get(fbo):0
  })
  for(const name of ['drawArrays','drawElements','drawArraysInstanced','drawElementsInstanced']){
    const arrays=name.startsWith('drawArrays'),instanced=name.endsWith('Instanced')
    watch(name,(...args)=>{
      if(!active)return
      active.push({name,request:programs.get(program),viewport,target,mode:args[0],
        count:args[arrays?2:1],instances:instanced?args[arrays?3:4]:1})
    })
  }
  return {
    begin(){active=[]},
    end(){const draws=active;active=null;return draws}
  }
}
