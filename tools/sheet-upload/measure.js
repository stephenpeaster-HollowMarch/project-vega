// Capture only upload submissions during individual cold texture loads.
(()=>{
  let active=false, calls=[], ctx, start
  for(const name of ['texImage2D','texSubImage2D','compressedTexImage2D','texStorage2D']){
    const proto=WebGL2RenderingContext.prototype
    const original=proto[name]
    proto[name]=function(...args){
      if(!active) return original.apply(this,args)
      const i=name==='texSubImage2D'?4:3
      const begin=performance.now()
      const result=original.apply(this,args)
      calls.push([name,args[i],args[i+1],performance.now()-begin])
      ctx=this
      return result
    }
  }
  window.sheetBegin=()=>{
    calls=[]
    ctx=null
    active=true
    start=performance.now()
  }
  window.sheetEnd=()=>{
    active=false
    const before=performance.now()
    if(!ctx) throw Error('No WebGL upload')
    // Force completion after the draw. Includes synchronization and readback.
    ctx.readPixels(0,0,1,1,ctx.RGBA,ctx.UNSIGNED_BYTE,new Uint8Array(4))
    return JSON.stringify([calls,before-start,performance.now()-before,ctx.getError()])
  }
})()
