// Diagnostic setup only. Save Vega's first two BC7 uploads before WASM reuses its heap.
(() => {
  const proto = WebGL2RenderingContext.prototype
  const original = proto.compressedTexImage2D
  const pages = window.vegaBlocks = {}
  let page
  proto.compressedTexImage2D = function (...args) {
    const [, level, format, w, h, , data, offset = 0] = args
    if (level === 0) {
      const name = w === 2048 && ({2980:'play',3172:'scene'})[h]
      page = name && !pages[name] && format === 0x8e8c ? (pages[name] = []) : null
    }
    if (page) {
      const length = Math.ceil(w/4) * Math.ceil(h/4) * 16
      page[level] = new Uint8Array(data.buffer, data.byteOffset + offset * data.BYTES_PER_ELEMENT, length).slice()
      if (w === 1 && h === 1) page = null
    }
    return original.apply(this,args)
  }
})()
