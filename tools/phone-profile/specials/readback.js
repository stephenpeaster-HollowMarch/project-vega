// Diagnostic only. Synchronous reads perturb timing. Restore read bindings.
function sampleCrowd(ctx,instances){
  const record=row.readback??=[]
  const entry={instances}
  record.push(entry)
  function digest(key,bytes){
    pending.push(crypto.subtle.digest('SHA-256',bytes).then(hash=>{
      entry[key]=Array.from(new Uint8Array(hash)).join('.')
    }))
  }
  const prior=ctx.getParameter(ctx.COPY_READ_BUFFER_BINDING)
  const read=ctx.getParameter(ctx.READ_FRAMEBUFFER_BINDING)
  const target=ctx.getParameter(ctx.DRAW_FRAMEBUFFER_BINDING)
  const render=ctx.getParameter(ctx.RENDERBUFFER_BINDING)
  const clipped=ctx.isEnabled(ctx.SCISSOR_TEST)
  let fbo,color
  try{
    const buffer=ctx.getVertexAttrib([...layouts.get(vao)].find(([,a])=>
      a.enabled&&a.divisor)[0],ctx.VERTEX_ATTRIB_ARRAY_BUFFER_BINDING)
    ctx.bindBuffer(ctx.COPY_READ_BUFFER,buffer)
    const bytes=new Uint8Array(instances*48)
    ctx.getBufferSubData(ctx.COPY_READ_BUFFER,0,bytes)
    digest('active',bytes)
    const multi=ctx.getParameter(ctx.SAMPLES)>0
    ctx.bindFramebuffer(ctx.READ_FRAMEBUFFER,target)
    const [x,y,w,h]=ctx.getParameter(ctx.VIEWPORT)
    if(multi){
      if(x||y)throw Error('expected full viewport')
      const source=ctx.getFramebufferAttachmentParameter(ctx.READ_FRAMEBUFFER,ctx.COLOR_ATTACHMENT0,
        ctx.FRAMEBUFFER_ATTACHMENT_OBJECT_NAME)
      if(!ctx.isRenderbuffer(source))throw Error('expected multisample renderbuffer')
      ctx.bindRenderbuffer(ctx.RENDERBUFFER,source)
      const format=ctx.getRenderbufferParameter(ctx.RENDERBUFFER,ctx.RENDERBUFFER_INTERNAL_FORMAT)
      ctx.bindRenderbuffer(ctx.RENDERBUFFER,render)
      fbo=ctx.createFramebuffer()
      color=ctx.createRenderbuffer()
      ctx.bindFramebuffer(ctx.DRAW_FRAMEBUFFER,fbo)
      ctx.bindRenderbuffer(ctx.RENDERBUFFER,color)
      ctx.renderbufferStorage(ctx.RENDERBUFFER,format,w,h)
      ctx.framebufferRenderbuffer(ctx.DRAW_FRAMEBUFFER,ctx.COLOR_ATTACHMENT0,ctx.RENDERBUFFER,color)
      if(clipped)ctx.disable(ctx.SCISSOR_TEST)
      ctx.blitFramebuffer(0,0,w,h,0,0,w,h,ctx.COLOR_BUFFER_BIT,ctx.NEAREST)
      ctx.bindFramebuffer(ctx.READ_FRAMEBUFFER,fbo)
    }
    const pixels=new Uint8Array(w*h*4)
    ctx.readPixels(x,y,w,h,ctx.RGBA,ctx.UNSIGNED_BYTE,pixels)
    digest('pixels',pixels)
  }finally{
    ctx.bindBuffer(ctx.COPY_READ_BUFFER,prior)
    ctx.bindFramebuffer(ctx.READ_FRAMEBUFFER,read)
    if(fbo){
      if(clipped)ctx.enable(ctx.SCISSOR_TEST)
      ctx.bindFramebuffer(ctx.DRAW_FRAMEBUFFER,target)
      ctx.bindRenderbuffer(ctx.RENDERBUFFER,render)
      ctx.deleteFramebuffer(fbo)
      ctx.deleteRenderbuffer(color)
    }
  }
  const error=ctx.getError()
  if(error)throw Error('readback failed '+error)
}
const drawCrowd=gl.drawElementsInstanced
gl.drawElementsInstanced=function(...args){
  const probe=row&&args[1]===12&&args[4]>=420
  if(probe)sampleCrowd(this,args[4])
  const result=drawCrowd.apply(this,args)
  if(probe)sampleCrowd(this,args[4])
  return result
}
