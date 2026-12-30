// Separate correctness run only. Reading entire buffers distorts timings.
(() => {
  const proto = AudioBufferSourceNode.prototype
  const start = proto.start
  const seen = new WeakSet()
  const results = []
  proto.start = function (...args) {
    const b = this.buffer
    if (b && b.duration >= 10) {
      if (seen.has(this)) throw new Error('Source node reused')
      seen.add(this)
      const bytes = new Float32Array(b.length)
      for (let ch = 0; ch < b.numberOfChannels; ch++) {
        b.copyFromChannel(bytes, ch)
        results.push(crypto.subtle.digest('SHA-256', bytes).then(data =>
          Array.from(new Uint8Array(data), x => x.toString(16).padStart(2, '0')).join('')))
      }
    }
    return start.apply(this, args)
  }
  window.bufferChecks = () => Promise.all(results)
})()
