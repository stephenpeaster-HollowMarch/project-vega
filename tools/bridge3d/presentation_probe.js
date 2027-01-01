// Paste this entire snippet in DevTools during a running WebGL2 fight.
// It prints local stats after 180 intervals or 60 seconds. To finish early,
// call window.stopBelleProbe(). Compare identical sections on the same device.
// Measures the observed Emscripten query pair before a presentation blit.
// Interval includes browser scheduling. Query time includes possible stalls,
// not GPU execution time. The remainder can include waits elsewhere too.
(() => {
  const canvas = document.getElementById('canvas') || document.querySelector('canvas')
  const gl = canvas?.getContext('webgl2')
  if (!gl || gl.isContextLost() || document.hidden || 'stopBelleProbe' in window)
    throw Error('Require a visible WebGL2 fight with no other Belle probe')

  const intervals = [], queries = [], remainder = []
  const saved = new Map()
  let previous, scissor, pair, timer, stopped = false
  let matches = 0, otherBlits = 0

  function wrap(name, observe) {
    const original = gl[name]
    const descriptor = Object.getOwnPropertyDescriptor(gl, name)
    function hook(...args) {
      if (stopped || this !== gl) return Reflect.apply(original, this, args)
      const start = performance.now()
      const result = Reflect.apply(original, this, args)
      observe(args[0], start, performance.now())
      return result
    }
    Object.defineProperty(gl, name, { value: hook, configurable: true, writable: true })
    saved.set(name, { descriptor, hook })
  }

  function stats(values) {
    if (!values.length) return null
    const sorted = values.slice().sort((a, b) => a - b)
    const percentile = p => sorted[Math.ceil(sorted.length * p) - 1]
    return { p50: percentile(.50), p95: percentile(.95), max: percentile(1) }
  }

  function stop(event) {
    if (stopped) return
    stopped = true
    clearTimeout(timer)
    document.removeEventListener('visibilitychange', stop)
    window.removeEventListener('pagehide', stop)
    canvas.removeEventListener('webglcontextlost', stop)
    if (window.stopBelleProbe === stop) delete window.stopBelleProbe
    for (const [name, { descriptor, hook }] of saved) {
      if (gl[name] !== hook) continue
      if (descriptor) Object.defineProperty(gl, name, descriptor)
      else delete gl[name]
    }
    const report = {
      reason: event?.type || 'manual', matches, otherBlits, samples: intervals.length,
      intervalMs: stats(intervals), queryPairMs: stats(queries), remainderMs: stats(remainder)
    }
    console.info('Belle presentation probe', report)
    return report
  }

  try {
    wrap('getParameter', (key, start, end) => {
      pair = key === gl.DRAW_FRAMEBUFFER_BINDING && scissor !== undefined
        ? scissor + (end - start) : undefined
      scissor = key === gl.SCISSOR_TEST ? end - start : undefined
    })
    wrap('blitFramebuffer', (_, start, end) => {
      const elapsed = pair
      scissor = pair = undefined
      if (elapsed === undefined) {
        otherBlits++
        return
      }
      matches++
      if (previous !== undefined) {
        intervals.push(end - previous)
        queries.push(elapsed)
        remainder.push(end - previous - elapsed)
      }
      previous = end
      if (intervals.length === 180) stop({ type: 'complete' })
    })
    Object.defineProperty(window, 'stopBelleProbe', { configurable: true, value: stop })
    document.addEventListener('visibilitychange', stop)
    window.addEventListener('pagehide', stop)
    canvas.addEventListener('webglcontextlost', stop)
    timer = setTimeout(() => stop({ type: 'timeout' }), 60000)
  } catch (error) {
    stop({ type: 'setup failure' })
    throw error
  }
})()
