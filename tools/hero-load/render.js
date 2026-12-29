// Collect blocking time without introducing GPU fences or readbacks.
(() => {
  const proto = WebGL2RenderingContext.prototype
  let start = performance.now(), draw = 0, calls = {}, slow = [], last = start
  // Associate the two post-draw events with their own animation callbacks.
  // Other callbacks and browser work between them count as outside time.
  const request = window.requestAnimationFrame
  let current, prior, firstGL
  window.requestAnimationFrame = function(callback) {
    return request.call(this,function(timestamp) {
      current={entered:performance.now()}
      try { return callback.call(this,timestamp) }
      finally { current.left=performance.now(); current=null }
    })
  }
  let gap = 0, gapAt = '', previous = 'post'
  for (const key of [
    'drawArrays','drawArraysInstanced','drawElements','drawElementsInstanced',
    'compileShader','linkProgram','getProgramParameter','getShaderParameter',
    'getUniformLocation','getUniformBlockIndex','getAttribLocation','useProgram',
    'texImage2D','texSubImage2D','compressedTexImage2D','texStorage2D','generateMipmap',
    'readPixels','getBufferSubData','clientWaitSync','finish','flush','bufferData',
    'bufferSubData','clear','blitFramebuffer','getError','checkFramebufferStatus'
  ]) {
    const original = proto[key]
    proto[key] = function (...args) {
      const t = performance.now()
      firstGL ??= t
      if (t-last > gap) { gap=t-last; gapAt=previous+'>'+key }
      const result = original.apply(this,args)
      last = performance.now()
      const ms = last-t
      const label = (draw?'':'pre:')+key
      const stat = calls[label] ||= [0,0]
      stat[0]++
      stat[1]+=ms
      if (ms>=4) slow.push([label,Math.round(ms),Math.round(t-start),args.filter(Number.isInteger).slice(0,6)])
      previous=key
      return result
    }
  }
  window.renderTrace = {
    begin_draw() { draw=performance.now() },
    end_draw(phase,playing,time) {
      const now = performance.now()
      window.programFrame?.(phase,playing,time)
      if (phase==='start' || (playing && time<0.85) || phase==='select') {
        const timing = prior?.left && current && firstGL>=current.entered ? [
          prior.left-start, current.entered-prior.left,
          firstGL-current.entered, draw-firstGL, now-draw
        ] : null
        const stats=Object.entries(calls).filter(([k,v])=>v[1]>=1 || /draw|link|texImage/i.test(k))
        console.log('CPU GL '+JSON.stringify({phase,playing,time,ms:now-start,render:now-draw,
          timing,gap,gapAt,tail:now-last,stats,slow}))
      }
      prior=current
      firstGL=undefined
      start=last=performance.now()
      previous='post'
      draw=gap=0
      gapAt=''
      calls={}
      slow=[]
    }
  }
})()
