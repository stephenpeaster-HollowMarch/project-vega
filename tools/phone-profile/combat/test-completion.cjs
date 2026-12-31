const assert=require('node:assert/strict')
const fs=require('node:fs')
const vm=require('node:vm')
const {completionProbe}=vm.runInNewContext(fs.readFileSync(__dirname+'/completion.js','utf8')+'\n;({completionProbe})')
let time=0,queries=0
const gl={
  getExtension(name){
    assert.equal(name,'KHR_parallel_shader_compile')
    return {COMPLETION_STATUS_KHR:0x91b1}
  },
  getProgramParameter(program,key){
    assert.equal(this,gl)
    assert.equal(key,0x91b1)
    queries++
    return program.ready
  }
}
const meter=completionProbe(gl,()=>time)
meter.submitted(gl,{})
meter.begin()
meter.submitted(gl,{bbReal:true})
const program={ready:false}
meter.submitted(gl,program)
time=20
meter.sample(0)
assert.equal(meter.report().checks[0].pending,1)
program.ready=true
time=30
meter.sample(1)
const check=meter.take(program)
assert.equal(check.sample,1)
assert.equal(check.age,30)
assert.equal(check.ready,true)
assert.equal(meter.take(program),undefined)
meter.sample(2)
assert.equal(queries,2)
const unavailable=completionProbe(gl,()=>time)
unavailable.begin()
unavailable.submitted({getExtension:()=>null},program)
unavailable.sample(0)
assert.equal(unavailable.take(program).ready,null)
assert.equal(unavailable.report().supported,false)
assert.equal(queries,2)
const blocking=completionProbe({getProgramParameter(p,key){
  assert.equal(key,0x8b82)
  time+=7
  return true
}},()=>time,true)
blocking.begin()
blocking.submitted(gl,program)
blocking.sample(0)
blocking.sample(1)
const result=blocking.take(program)
assert.equal(result.checkedAt,0)
assert.equal(result.wait,7)
assert.equal(result.linked,true)
assert.equal(result.ready,null)
assert.equal(blocking.report().checks[1].ms,0)
blocking.submitted(gl,program)
assert.equal(blocking.take(program).late,true)

let blocks=0
const reflection=completionProbe({
  getProgramParameter(p,key){
    assert.equal(key,0x8b82)
    time+=2
    return p.ready
  },
  getUniformBlockIndex(p,name){
    assert.equal(this,gl)
    assert.equal(p,program)
    assert.equal(name,'bbAbsentProbeBlock')
    blocks++
    time+=5
    return 0xffffffff
  }
},()=>time,true,true)
reflection.begin()
const failed={ready:false}
reflection.submitted(gl,program)
reflection.submitted(gl,failed)
reflection.sample(0)
reflection.sample(1)
assert.equal(blocks,1)
assert.equal(reflection.take(program).blockWait,5)
assert.equal(reflection.take(failed).blockWait,undefined)
assert.equal(reflection.report().checks[0].ms,9)
assert.equal(reflection.report().checks[1].ms,0)
