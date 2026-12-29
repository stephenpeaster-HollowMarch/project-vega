// Exercise the bench's fallback with a mocked WebGL API, no GPU required.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const vm = require('node:vm')
const code = fs.readFileSync(path.join(__dirname,'batch.js'),'utf8')
for (const size of [0,2,6]) {
  class Context {
    createShader(kind){return {kind, count:0}}
    shaderSource(shader,source){shader.source=source}
    compileShader(shader){shader.compiled=shader.source; shader.count++}
    deleteShader(shader){shader.deleted=true}
  }
  const window = {}
  vm.runInNewContext(code,{window,performance,WebGL2RenderingContext:Context})({
    list:[[1,'a'],[2,'b'],[1,'c'],[2,'d']],size
  })
  for(const gl of [new Context(),new Context()]){
    for(const [type,source] of [[1,'a'],[2,'changed'],[2,'c'],[2,'d'],[1,'extra']]){
      const shader=gl.createShader(type)
      gl.shaderSource(shader,source)
      gl.compileShader(shader)
      assert.equal(shader.kind,type)
      assert.equal(shader.compiled,source)
      assert(!shader.deleted)
      if(size && source==='changed') assert.equal(shader.count,2)
      else assert.equal(shader.count,1)
      gl.shaderSource(shader,'replacement')
      gl.compileShader(shader)
      assert.equal(shader.compiled,'replacement')
    }
  }
  assert.equal(window.batchStats.matched,size?4:0)
  assert.equal(window.batchStats.missed,size?4:0)
}
