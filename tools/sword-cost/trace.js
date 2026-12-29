// Only installed for the optional rise diagnostic. Do not force GPU sync.
(() => {
  let stats = {}
  const gl = WebGL2RenderingContext.prototype
  const sources = new WeakMap()
  const programs = new WeakMap()
  const source = gl.shaderSource
  gl.shaderSource = function(shader, code) {
    if (recording) {
      if (code.includes('m_film') && code.includes('m_plain')) sources.set(shader,'sword')
      else if (code.includes('m_sheet')) sources.set(shader,'sheet')
    }
    return source.call(this,shader,code)
  }
  const attach = gl.attachShader
  let recording = false
  gl.attachShader = function(program,shader) {
    if (sources.has(shader)) programs.set(program,sources.get(shader))
    return attach.call(this,program,shader)
  }
  for (const key of ['compileShader','linkProgram','getProgramParameter',
    'getShaderParameter','getUniformLocation','texSubImage2D','texImage2D',
    'texStorage2D','clientWaitSync','getBufferSubData']) {
    const original = gl[key]
    gl[key] = function(...args) {
      const start = performance.now()
      const result = original.apply(this,args)
      const ms = performance.now()-start
      const label = key==='linkProgram' ? 'link:'+ (programs.get(args[0]) || 'other') : key
      const row = stats[label] ||= [0,0]
      row[0]++
      row[1]+=ms
      return result
    }
  }
  window.riseTrace = {
    take() {
      recording = true
      const snapshot = stats
      stats = {}
      return JSON.stringify(snapshot,(_,v)=>typeof v==='number'?Math.round(v*10)/10:v)
    }
  }
})()
