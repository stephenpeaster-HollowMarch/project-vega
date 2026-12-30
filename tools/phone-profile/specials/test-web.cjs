const assert=require('node:assert/strict')
const fs=require('node:fs')
const vm=require('node:vm')
const gl={}
let calls=0
for(const name of ['bufferData','bufferSubData','drawElementsInstanced','drawArrays']){
  gl[name]=function(){assert.equal(this,gl);calls++}
}
const window={}
vm.runInNewContext(fs.readFileSync(__dirname+'/web.js','utf8'),{window,gl})
gl.bufferData(1,40,0)
window.startFrame()
gl.bufferData(1,128,0)
gl.bufferData(1,new Float32Array(16),0,4,3)
gl.bufferSubData(1,12,new Uint16Array(10),3,0)
gl.bufferSubData(2,0,new ArrayBuffer(64))
gl.drawElementsInstanced(4,6,1,0,420)
gl.drawArrays(4,0,3)
window.finishFrame([0])
gl.bufferData(1,80,0)
window.startFrame()
window.finishFrame([1])
const [a,b]=window.report().rows
assert.equal(calls,8)
assert.equal(a.alloc,128)
assert.equal(a.bytes[1],26)
assert.equal(a.writes[1],2)
assert.equal(a.bytes[2],64)
assert.equal(a.draws,2)
assert.equal(a.instanced,1)
assert.equal(a.instances,420)
assert.equal(b.alloc,0)
assert.equal(Object.keys(b.bytes).length,0)
