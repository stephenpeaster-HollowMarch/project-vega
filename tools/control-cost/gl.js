// Time potentially blocking WebGL calls without adding any GPU queries.
const totals = {}
for (const name of ['getParameter','getProgramParameter','getShaderParameter',
  'getUniformLocation','getActiveUniform','getBufferSubData','readPixels',
  'texImage2D','texSubImage2D','compressedTexImage2D','bufferData',
  'bufferSubData','clientWaitSync','finish','linkProgram','compileShader',
  'drawElements','drawElementsInstanced','drawArrays','getError','checkFramebufferStatus']){
  const proto = WebGL2RenderingContext.prototype
  const original = proto[name]
  if(!original) continue
  proto[name] = function(...args){
    const start = performance.now()
    const result = original.apply(this,args)
    const elapsed = performance.now()-start
    if(elapsed>=1) totals[name]=(totals[name]||0)+elapsed
    return result
  }
}
const log = console.log.bind(console)
console.log = (...args)=>{
  const line=args.join(' ')
  if(line.startsWith('BBPHASE ')){
    log('BBGL '+JSON.stringify(totals))
    for(const key in totals) delete totals[key]
  }
  log(...args)
}
