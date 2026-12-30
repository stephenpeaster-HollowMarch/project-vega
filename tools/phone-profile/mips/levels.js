(()=>{
  const proto=WebGL2RenderingContext.prototype
  const upload=proto.texImage2D
  let reference, phase=0, rows
  window.beginLevels=()=>{reference=[]; rows=[]; phase=1}
  window.nextLevels=()=>{phase=2}
  window.endLevels=()=>{
    phase=0
    return JSON.stringify([reference.length,rows])
  }
  proto.texImage2D=function(...args){
    if(phase && args[8]){
      const [,level,internal,w,h,,format,type,data,offset=0]=args
      if(format!==this.RGBA || type!==this.UNSIGNED_BYTE || data.BYTES_PER_ELEMENT!==1)
        throw Error('unexpected texture format '+[format,type])
      const pixels=new Uint8Array(data.buffer,data.byteOffset+offset,w*h*4)
      const key=[level,internal,w,h,format,type].join('/')
      if(phase===1) reference.push([key,pixels.slice()])
      else{
        const [base,expected]=reference[rows.length]||[]
        if(base!==key) throw Error('level mismatch '+base+' '+key)
        let changed=0, alpha=0, largest=0
        for(let i=0;i<pixels.length;i++){
          const diff=Math.abs(expected[i]-pixels[i])
          if(diff){ changed++; if(i%4===3) alpha++; largest=Math.max(largest,diff) }
        }
        rows.push([level,w,h,changed,alpha,largest])
      }
    }
    return upload.apply(this,args)
  }
})()
