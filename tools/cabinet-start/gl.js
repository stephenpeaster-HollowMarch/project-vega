// Optional instrumentation for a fresh, local diagnostic page. Never log source.
const gl = WebGL2RenderingContext.prototype
window.bootGL = []
for (const name of [
  'compileShader', 'linkProgram', 'getShaderParameter', 'getProgramParameter',
  'getUniformLocation', 'useProgram', 'texImage2D', 'texSubImage2D',
  'compressedTexImage2D', 'generateMipmap', 'bufferData', 'bufferSubData',
  'readPixels', 'getBufferSubData', 'getError', 'checkFramebufferStatus',
  'drawElements', 'drawArrays', 'drawElementsInstanced', 'drawArraysInstanced',
  'finish', 'clientWaitSync', 'blitFramebuffer'
]) {
  const original = gl[name]
  gl[name] = function(...args) {
    const start = performance.now()
    const value = original.apply(this,args)
    const end = performance.now()
    if (end-start >= 1) window.bootGL.push([name,start,end])
    return value
  }
}
