// Experimental cache priming only. Never replace any Godot shaders or checks.
(() => {
  const proto = WebGL2RenderingContext.prototype
  const {createShader,shaderSource,attachShader,linkProgram,compileShader} = proto
  const shaders = new WeakMap(), programs = new WeakMap()
  const captured = window.openingPrograms = []
  let gl, linked=[], batch=[], primed=false, submit=0
  proto.createShader = function(type) {
    gl=this
    const shader = createShader.call(this,type)
    if (shader) shaders.set(shader,[type])
    return shader
  }
  proto.shaderSource = function(shader,code) {
    if (shaders.has(shader)) shaders.get(shader)[1]=code
    return shaderSource.call(this,shader,code)
  }
  proto.attachShader = function(program,shader) {
    if (!programs.has(program)) programs.set(program,[])
    programs.get(program).push(shaders.get(shader))
    return attachShader.call(this,program,shader)
  }
  proto.linkProgram = function(program) {
    linked.push(programs.get(program))
    return linkProgram.call(this,program)
  }
  window.programFrame = (phase,playing,time) => {
    if (playing && time<0.2) captured.push(...linked)
    linked=[]
    if (!primed && phase==='select') {
      primed=true
      const start=performance.now()
      for (const pair of window.primeList || []) {
        const program=gl.createProgram()
        for (const [type,code] of pair) {
          const shader=createShader.call(gl,type)
          shaderSource.call(gl,shader,code)
          compileShader.call(gl,shader)
          attachShader.call(gl,program,shader)
          gl.deleteShader(shader)
        }
        linkProgram.call(gl,program)
        batch.push(program)
      }
      submit=performance.now()-start
    }
    if (playing && time>=0.2 && batch.length) {
      console.log('CPU prime '+JSON.stringify([batch.length,submit]))
      for (const program of batch) gl.deleteProgram(program)
      batch=[]
    }
  }
})()
