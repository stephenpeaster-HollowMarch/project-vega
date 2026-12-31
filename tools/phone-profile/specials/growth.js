const pending=[]
window.growthPixels=[]
window.endGrowth=data=>{
  const ctx=document.getElementById('canvas').getContext('webgl2')
  const w=ctx.drawingBufferWidth,h=ctx.drawingBufferHeight
  const pixels=new Uint8Array(w*h*4)
  ctx.readPixels(0,0,w,h,ctx.RGBA,ctx.UNSIGNED_BYTE,pixels)
  let frame=''
  for(let i=0;i<pixels.length;i+=8192)frame+=String.fromCharCode(...pixels.subarray(i,i+8192))
  window.growthPixels.push(btoa(frame))
  const swarm=Uint8Array.from(atob(data[5]),c=>c.charCodeAt(0))
  const uploads=writes.filter(write=>write.size===swarm.length).length
  window.endBuffers(data)
  const sample=rows.at(-1)
  Object.assign(sample,{w,h,capacity:swarm.length/48,uploads})
  for(const [key,bytes] of [['pixels',pixels],['active',swarm.subarray(0,data[3]*48)]]){
    pending.push(crypto.subtle.digest('SHA-256',bytes).then(hash=>{
      sample[key]=Array.from(new Uint8Array(hash)).join('.')
    }))
  }
}
window.report=async()=>{await Promise.all(pending);return {rows,capacity:window.capacity}}
