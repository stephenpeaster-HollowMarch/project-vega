// Disposable experiment only. Never bypass WebGL compile or link status checks.
({list, size}) => {
  const p = WebGL2RenderingContext.prototype
  const {createShader, shaderSource, compileShader, deleteShader} = p
  const pending = new WeakMap()
  const guesses = new WeakMap()
  const stats = window.batchStats = {size, submitted:0, matched:0, missed:0, requests:0, submitMs:0}
  p.createShader = function(type) {
    stats.requests++
    let queue = pending.get(this)
    if (!queue) {
      queue = {next:0, items:[]}
      pending.set(this, queue)
    }
    if (size && queue.items.length===0 && queue.next<list.length) {
      const start = performance.now()
      for (const [kind, code] of list.slice(queue.next, queue.next+size)) {
        const shader = createShader.call(this,kind)
        if (!shader) break
        shaderSource.call(this,shader,code)
        compileShader.call(this,shader)
        queue.items.push({kind,code,shader})
        stats.submitted++
        queue.next++
      }
      stats.submitMs += performance.now()-start
    }
    const next = queue.items.shift()
    if (!next) return createShader.call(this,type)
    if (next.kind!==type) {
      stats.missed++
      deleteShader.call(this,next.shader)
      return createShader.call(this,type)
    }
    guesses.set(next.shader, next)
    return next.shader
  }
  p.shaderSource = function(shader,code) {
    const guess = guesses.get(shader)
    if (guess && guess.code===code) {
      guess.hit = true
      return
    }
    if (guess) stats.missed++
    guesses.delete(shader)
    return shaderSource.call(this,shader,code)
  }
  p.compileShader = function(shader) {
    const guess = guesses.get(shader)
    guesses.delete(shader)
    if (guess && guess.hit) {
      stats.matched++
      return
    }
    return compileShader.call(this,shader)
  }
}
