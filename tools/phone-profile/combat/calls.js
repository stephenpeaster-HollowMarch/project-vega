// Install before early_shaders.js saves native function references.
function meter(proto,now,sequence=false,perProgram=false){
  const links=perProgram?new WeakMap():null
  let active=null,phase,stamp
  for(const [name,desc] of Object.entries(Object.getOwnPropertyDescriptors(proto))){
    const fn=desc.value
    if(name==='constructor'||typeof fn!=='function'||!desc.writable)continue
    const track=sequence&&/^(draw(Arrays|Elements)(Instanced)?|getShaderParameter|getProgramParameter|compileShader|linkProgram|clear|blitFramebuffer|flush|finish)$/.test(name)
    proto[name]=function(...args){
      if(!active)return fn.apply(this,args)
      const calls=active[phase].calls
      // Preserve the GLenum only. Never log shader source or handles.
      const param=name==='getParameter'?args[0]:
        name==='getShaderParameter'||name==='getProgramParameter'?args[1]:undefined
      const key=typeof param==='number'?name+'(0x'+param.toString(16)+')':name
      const bucket=calls[key]??={count:0,total:0,max:0}
      const t=now()
      try{return fn.apply(this,args)}
      finally{
        const ms=now()-t
        if(track)active[phase].sequence.push([key,ms])
        if(links&&name==='getProgramParameter'&&param===0x8b82){
          const waits=links.get(args[0])
          if(waits)waits.push(ms)
        }
        bucket.count++
        bucket.total+=ms
        bucket.max=Math.max(bucket.max,ms)
      }
    }
  }
  function change(next,t){
    active[phase].elapsed+=t-stamp
    phase=next
    stamp=t
  }
  return {
    observe(program){
      if(!links||!active||!program)return
      const waits=[]
      links.set(program,waits)
      return waits
    },
    begin(t){
      active={}
      for(const name of ['sync','arms','render'])active[name]={elapsed:0,calls:Object.create(null)}
      if(sequence)for(const group of Object.values(active))group.sequence=[]
      phase='sync'
      stamp=t
    },
    change(next){change(next,now())},
    end(t){
      change(null,t)
      const result=active
      active=null
      return result
    }
  }
}
