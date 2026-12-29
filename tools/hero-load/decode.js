// Injected only into the local Web benchmark.
(() => {
  let us = 0
  for (const key of ['texImage2D','texSubImage2D']) {
    const proto = WebGL2RenderingContext.prototype
    const original = proto[key]
    proto[key] = function (...args) {
      const t = performance.now()
      const result = original.apply(this,args)
      if (args[key==='texImage2D'?3:4]===2048) us += (performance.now()-t)*1000
      return result
    }
  }
  async function unpack({data}) {
    let decoder, frame
    try {
      decoder = new ImageDecoder({data, type:'image/webp',colorSpaceConversion:'none'})
      frame = (await decoder.decode()).image
      if (!['BGRA','RGBA'].includes(frame.format)) throw Error('Unsupported pixel format')
      // Asking copyTo to convert colors changed the reference RGBA bytes.
      const bytes = new Uint8Array(frame.allocationSize())
      await frame.copyTo(bytes)
      if (frame.format==='BGRA') {
        const words = new Uint32Array(bytes.buffer)
        for (let i=0;i<words.length;i++) {
          const v = words[i]
          words[i] = (v & 0xff00ff00) | ((v & 255)<<16) | ((v>>>16) & 255)
        }
      }
      self.postMessage(bytes,[bytes.buffer])
    } catch (e) {
      self.postMessage(String(e))
    } finally {
      frame?.close()
      decoder?.close()
    }
  }
  const url = URL.createObjectURL(new Blob(['self.onmessage='+unpack.toString()],{type:'text/javascript'}))
  const worker = new Worker(url)
  URL.revokeObjectURL(url)
  worker.onerror = e => console.error('CPU FAIL',e.message)
  worker.onmessage = ({data}) => {
    const b = window.heroBench
    if (!(data instanceof Uint8Array)) return console.error('CPU FAIL',data)
    b.elapsed = (performance.now()-b.start)*1000
    b.pixels = data
    b.ready = true
  }
  window.heroBench = {
    take() { const value = us; us = 0; return value },
    decode(fs,size) {
      this.ready = false
      this.pixels = null
      const offset = window.heroOffsets[size]
      if (!offset) throw Error('Missing or ambiguous WebP payload')
      const stream = fs.open('index.pck','r')
      const data = new Uint8Array(size)
      try {
        if (fs.read(stream,data,0,size,offset)!==size) throw Error('Short read')
      } finally { fs.close(stream) }
      this.start = performance.now()
      worker.postMessage(data,[data.buffer])
    }
  }
})()
