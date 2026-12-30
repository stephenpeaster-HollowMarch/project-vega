(()=>{
  const gl=WebGL2RenderingContext.prototype
  let events=null
  for(const key of ['texImage2D','linkProgram','drawElementsInstanced','drawArraysInstanced']){
    const fn=gl[key]
    gl[key]=function(...args){
      if(events) events.push(key==='texImage2D' ? [key,args[3],args[4]] : [key,args.at(-1) instanceof WebGLProgram ? null : args.at(-1)])
      return fn.apply(this,args)
    }
  }
  window.trackStart=()=>{events=[]}
  window.trackEnd=()=>{
    const log=events
    events=null
    return JSON.stringify(log)
  }
})()
