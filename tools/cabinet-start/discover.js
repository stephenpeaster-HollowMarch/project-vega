// Capture only shader inputs from the local test export, in first-use order.
const proto = WebGL2RenderingContext.prototype
const create = proto.createShader, source = proto.shaderSource
const types = new WeakMap()
window.shaderList = []
proto.createShader = function(type) {
  const shader = create.call(this, type)
  if (shader) types.set(shader, type)
  return shader
}
proto.shaderSource = function(shader, code) {
  window.shaderList.push([types.get(shader), code, performance.now()])
  return source.call(this, shader, code)
}
