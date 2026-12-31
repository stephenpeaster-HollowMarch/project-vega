const assert=require('node:assert/strict')
const fs=require('node:fs')
const vm=require('node:vm')
const probe=vm.runInNewContext(fs.readFileSync(__dirname+'/draws.js','utf8')+'\n;drawProbe')
let requests=0
const gl={
  linkProgram(){requests++},useProgram(){},bindFramebuffer(){},viewport(){},
  drawArrays(){},drawElements(){},drawArraysInstanced(){},
  drawElementsInstanced(...args){assert.equal(this,gl);return args}
}
const log=probe(gl,()=>requests)
const p={},q={},target={}
gl.linkProgram(p)
gl.linkProgram(q)
gl.useProgram(p)
gl.viewport(1,2,270,480)
gl.bindFramebuffer(0x8d40,target)
gl.drawArrays(4,0,10)
log.begin()
gl.drawArrays(4,3,7)
gl.bindFramebuffer(0x8ca8,{})
gl.drawArraysInstanced(4,0,11,17)
gl.useProgram(q)
gl.viewport(0,0,12,34)
gl.bindFramebuffer(0x8ca9,null)
gl.drawElements(4,13,5123,0)
gl.bindFramebuffer(0x8d40,target)
assert.deepEqual(gl.drawElementsInstanced(4,14,5123,2,8),[4,14,5123,2,8])
const rows=JSON.parse(JSON.stringify(log.end()))
assert.deepEqual(rows.map(d=>[d.request,d.target,d.count,d.instances]),
  [[0,1,7,1],[0,1,11,17],[1,0,13,1],[1,1,14,8]])
assert.deepEqual(rows[0].viewport,[1,2,270,480])
assert.deepEqual(rows[3].viewport,[0,0,12,34])
log.begin()
assert.equal(log.end().length,0)
