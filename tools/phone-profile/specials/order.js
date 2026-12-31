// Read-only draw order trace. Keep program and target identities local.
function traceOrder(){
  const programs=new WeakMap(),targets=new WeakMap()
  let nextProgram=1,nextTarget=1,program=0,target=0,depth=true
  track('linkProgram',p=>programs.set(p,nextProgram++))
  track('useProgram',p=>program=p?programs.get(p):0)
  track('depthMask',v=>depth=v)
  track('bindFramebuffer',(binding,fbo)=>{
    if(binding===0x8ca8)return
    if(fbo&&!targets.has(fbo))targets.set(fbo,nextTarget++)
    target=fbo?targets.get(fbo):0
  })
  for(const name of ['drawArrays','drawElements','drawArraysInstanced','drawElementsInstanced']){
    track(name,(...args)=>{
      if(!row)return
      const buffers=new Set()
      for(const a of layouts.get(vao)?.values()||[]){
        if(a.enabled&&a.divisor)buffers.add(a.buffer)
      }
      row.order??=[]
      row.order.push({program,target,depth,name,args,buffers:[...buffers]})
    })
  }
}
traceOrder()
