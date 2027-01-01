// node tools/bridge3d/test_presentation_probe.cjs
const assert = require('node:assert/strict')
const vm = require('node:vm')
const source = require('node:fs').readFileSync(__dirname + '/presentation_probe.js', 'utf8')

let now = 0, timeout, report
const canvas = new EventTarget()
const gl = Object.create({
  SCISSOR_TEST: 3089, DRAW_FRAMEBUFFER_BINDING: 36006,
  isContextLost: () => false,
  getParameter(key) {
    assert.equal(this, gl)
    now += key === 3089 ? 2 : 1
    return key === 3089 ? false : canvas
  }
})
const blit = () => { now++ }
Object.defineProperty(gl, 'blitFramebuffer', { configurable: true, value: blit })
canvas.getContext = () => gl
const window = new EventTarget(), document = new EventTarget()
document.getElementById = () => canvas
const start = () => vm.runInNewContext(source, {
  window, document, performance: { now: () => now },
  console: { info: (_, data) => { report = data } },
  setTimeout: fn => { timeout = fn }, clearTimeout: () => { timeout = null }
})
function frame() {
  now += 11
  gl.blitFramebuffer()
  assert.equal(gl.getParameter(3089), false)
  assert.equal(gl.getParameter(36006), canvas)
  gl.blitFramebuffer()
}
function restored(reason) {
  assert.equal(report.reason, reason)
  assert.equal(timeout, null)
  assert.equal('stopBelleProbe' in window, false)
  assert.equal(Object.hasOwn(gl, 'getParameter'), false)
  assert.equal(gl.blitFramebuffer, blit)
  assert.equal(Object.getOwnPropertyDescriptor(gl, 'blitFramebuffer').writable, false)
}

start()
assert.throws(start, /visible WebGL2/)
for (let i = 0; i <= 180; i++) frame()
restored('complete')
assert.equal(report.samples, 180)
assert.equal(report.otherBlits, 181)
assert.equal(report.intervalMs.p50, 16)
assert.equal(report.queryPairMs.p95, 3)
assert.equal(report.remainderMs.max, 13)

start()
gl.getParameter(3089)
gl.getParameter(999)
gl.getParameter(36006)
gl.blitFramebuffer()
timeout()
restored('timeout')
assert.equal(report.matches, 0)
assert.equal(report.intervalMs, null)

for (const [target, type] of [[window, 'pagehide'], [canvas, 'webglcontextlost'], [document, 'visibilitychange']]) {
  start()
  frame()
  target.dispatchEvent(new Event(type))
  restored(type)
  assert.equal(report.samples, 0)
}

start()
const later = () => true
gl.getParameter = later
window.stopBelleProbe()
assert.equal(gl.getParameter, later)
assert.equal(report.reason, 'manual')
console.log('Presentation probe tests passed')
