const assert=require('node:assert/strict')
const fs=require('node:fs')
const vm=require('node:vm')
const {meter}=vm.runInNewContext(fs.readFileSync(__dirname+'/calls.js','utf8')+'\n;({meter})')
let clock=0
const proto={
  get property(){throw Error('unexpected access')},
  getShaderParameter(shader,what){clock+=2;return what},
  draw(n){clock+=n;return this},
  fail(){clock+=4;throw Error('test')}
}
const ctx=Object.create(proto)
const timer=meter(proto,()=>clock)
assert.equal(ctx.draw(10),ctx)
timer.begin(clock)
clock+=1
ctx.draw(3)
timer.change('render')
ctx.draw(2)
timer.change('arms')
ctx.draw(1)
timer.change('render')
assert.throws(()=>ctx.fail(),/test/)
ctx.draw(6)
const p=timer.end(clock)
ctx.draw(8)
assert.equal(p.sync.elapsed,4)
assert.equal(p.sync.calls.draw.total,3)
assert.equal(p.arms.elapsed,1)
assert.equal(p.render.elapsed,12)
assert.equal(p.render.calls.fail.count,1)
assert.equal(p.render.calls.draw.total,8)
assert.equal(p.render.calls.draw.max,6)
assert.equal(p.render.calls.draw.count,2)
timer.begin(clock)
assert.equal(ctx.getShaderParameter({},0x8b4f),0x8b4f)
ctx.getShaderParameter({},0x8b81)
const q=timer.end(clock).sync.calls
assert.equal(q['getShaderParameter(0x8b4f)'].total,2)
assert.equal(q['getShaderParameter(0x8b81)'].total,2)
let forwarded=0
const gl={
  createShader(type){return type?{}:null},
  getShaderParameter(shader,pname){forwarded++;return pname}
}
vm.runInNewContext(fs.readFileSync(__dirname+'/type-test.js','utf8'),{gl})
const shader=gl.createShader(0x8b31)
assert.equal(gl.getShaderParameter(shader,0x8b4f),0x8b31)
assert.equal(forwarded,0)
assert.equal(gl.getShaderParameter(shader,0x8b81),0x8b81)
assert.equal(gl.getShaderParameter({},0x8b4f),0x8b4f)
assert.equal(gl.createShader(0),null)
assert.equal(forwarded,2)

const traceGL={
  drawElementsInstanced(){clock+=3},
  drawBuffers(){clock++},
  getShaderParameter(s,p){clock+=5;return p}
}
const trace=meter(traceGL,()=>clock,true)
trace.begin(clock)
traceGL.drawBuffers()
traceGL.drawElementsInstanced()
trace.change('render')
traceGL.getShaderParameter({secret:'not logged'},0x8b4f)
const events=trace.end(clock)
assert.equal(JSON.stringify(events.sync.sequence),'[["drawElementsInstanced",3]]')
assert.equal(JSON.stringify(events.render.sequence),'[["getShaderParameter(0x8b4f)",5]]')
trace.begin(clock)
assert.equal(trace.end(clock).render.sequence.length,0)
assert.equal(p.sync.sequence,undefined)

const programs={
  getProgramParameter(p,key){clock+=p.cost;return key}
}
const linked=meter(programs,()=>clock,true,true)
const slow={cost:8},fast={cost:1}
assert.equal(linked.observe(slow),undefined)
linked.begin(clock)
const slowWaits=linked.observe(slow),fastWaits=linked.observe(fast)
programs.getProgramParameter(fast,0x8b82)
programs.getProgramParameter(slow,0x8b86)
programs.getProgramParameter(slow,0x8b82)
programs.getProgramParameter(fast,0x8b82)
linked.end(clock)
programs.getProgramParameter(slow,0x8b82)
assert.deepEqual([...slowWaits],[8])
assert.deepEqual([...fastWaits],[1,1])
