const assert=require('node:assert/strict')
const fs=require('node:fs')
const vm=require('node:vm')
const gl=new Proxy({}, {get:(obj,key)=>obj[key]||(()=>{})})
const window={}
const source=['web.js','buffers.js','order.js'].map(name=>fs.readFileSync(__dirname+'/'+name,'utf8')).join('\n')
vm.runInNewContext(source,{gl,window,atob})
const expected=[new Uint8Array(49152),new Uint8Array(1536)]
const encoded=expected.map(x=>Buffer.from(x).toString('base64'))
const vao={}
const buffers=[{},{}]
function draw(i,data){
  gl.bindBuffer(34962,buffers[i])
  gl.bufferSubData(34962,0,data)
  gl.vertexAttribPointer(2)
  gl.enableVertexAttribArray(2)
  gl.vertexAttribDivisor(2,1)
  gl.drawElementsInstanced(4,6,1,0,i?24:420)
}
gl.bindVertexArray(vao)
const program={}
gl.linkProgram(program)
gl.useProgram(program)
gl.bindFramebuffer(0x8d40,{})
gl.bindFramebuffer(0x8ca8,{})
gl.depthMask(false)
window.startFrame()
draw(0,expected[0])
const squad=expected[1].slice()
squad[48]=1
draw(1,squad)
gl.disableVertexAttribArray(2)
gl.drawArraysInstanced(4,0,3,9)
window.endBuffers([0,0,420,420,24,...encoded])
const [a]=window.report().rows
assert.equal(a.instanceBytes,50688)
assert.equal(a.counts[0].join(), '420')
assert.equal(a.counts[1].join(), '24')
assert.equal(a.differentFields.join(), '12')
window.startFrame()
squad[0]=1
draw(1,squad)
window.endBuffers([0,1,420,420,24,...encoded])
assert.equal(window.report().rows[1].matched[1].length,0)
assert.equal(a.order.length,3)
assert.equal(a.order[0].program,1)
assert.equal(a.order[0].target,1)
assert.equal(a.order[0].depth,false)
assert.equal(a.order[0].buffers.join(),a.matched[0].join())
assert.equal(a.order[2].buffers.length,0)
assert.equal(window.report().rows[1].order.length,1)
