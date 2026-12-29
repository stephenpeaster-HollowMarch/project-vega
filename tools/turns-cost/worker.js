window.startTurns = buf => {
  const bench = window.turnBench
  bench.start = Math.round(performance.now())
  if (bench.mode==="baseline" || bench.mode==="control") return
  const data = new Uint8Array(buf).slice(bench.offset, bench.offset+bench.size)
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
  worker.onmessage = ({data}) => {
    bench.callback = Math.round(performance.now())
    bench.failed = !(data instanceof Uint8Array) || data.length!==4096*3840*4
    bench.pixels = data
    bench.ready = true
    worker.terminate()
  }
  worker.postMessage(data,[data.buffer])
}
