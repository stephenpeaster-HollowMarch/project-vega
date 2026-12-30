;(()=>{
  const gl=WebGL2RenderingContext.prototype
  const shaders=new WeakMap(), programs=new WeakMap()
  const start=window.trackStart, end=window.trackEnd
  window.linkTrace=[]
  let phase=null
  window.trackStart=()=>{
    phase=[]
    window.linkTrace.push(phase)
    start()
  }
  window.trackEnd=()=>{
    phase=null
    return end()
  }
  for(const key of ['shaderSource','attachShader','linkProgram','texSubImage2D']){
    const fn=gl[key]
    gl[key]=function(...args){
      const [object,arg]=args
      if(key==='shaderSource') shaders.set(object,arg)
      if(key==='attachShader'){
        if(!programs.has(object)) programs.set(object,[])
        programs.get(object).push(arg)
      }
      if(phase && key==='linkProgram') phase.push(programs.get(object).map(s=>shaders.get(s)))
      if(phase && key==='texSubImage2D') phase.push([args[4],args[5]])
      return fn.apply(this,args)
    }
  }
})()
