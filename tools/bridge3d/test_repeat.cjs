// Run with node test_repeat.cjs. Mock WebGL so deferred work is deterministic.
const fs=require('fs'),assert=require('assert/strict'),vm=require('vm')
const path=require('node:path')
const src=fs.readFileSync(path.join(__dirname,'early_shaders.js'),'utf8')
const remember=fs.readFileSync(path.join(__dirname,'artifact_page.py'),'utf8').split('\n').find(x=>x.includes('const remember ='))
function start(kept=null, engine='A', enabled=true){
 const ctx={assert,released:[],kept:structuredClone(kept),engine,enabled,performance,structuredClone}
 vm.runInNewContext(`
 const queue=[],setTimeout=f=>queue.push(f)
 class WebGL2RenderingContext {
  createProgram(){return {}}
  createShader(type){return {type}}
  getShaderParameter(s){return s.type}
  getProgramParameter(p){return p.linked}
  shaderSource(){} compileShader(){} flush(){}
  attachShader(p,s){assert.ok(!s.deleted);s.owner=p}
  linkProgram(p){p.linked=true}
  detachShader(p,s){assert.ok(p.linked);assert.equal(s.owner,p);s.owner=null}
  deleteShader(s){
   assert.equal(s.owner,null);assert.ok(!s.deleted)
   s.deleted=true;released.push(s)
  }
  deleteProgram(p){p.deleted=true}
 }
 const gl=new WebGL2RenderingContext()
 class HTMLCanvasElement{getContext(){return gl}}
 const document={getElementById:()=>new HTMLCanvasElement()}
 `+src+`
 const ask=(_,fn)=>fn({put:rec=>writes.push(structuredClone(rec))})
 let written=0;const writes=[]
 `+remember+`
 early.start(kept,engine,enabled)
 early.opened({})
 const run=i=>{
  const p=gl.createProgram()
  for (const type of [0x8B31,0x8B30]){
   const s=gl.createShader(type);gl.shaderSource(s,type===0x8B31?'v'+i:'f');gl.compileShader(s);gl.attachShader(p,s)
  }
  gl.linkProgram(p)
  return p
 }
 Object.assign(this,{gl,early,run,remember,writes,flush:()=>{while(queue.length)queue.shift()()}})
 `,ctx)
 return ctx
}
// Repeated links alone must trigger a save without changing the unique count.
const a=start()
for(let i=0;i<12;i++)a.run(i)
a.remember();a.early.drawn();a.flush()
for(let i=0;i<12;i++){a.run(i);a.run(i)}
a.remember();a.remember()
assert.equal(a.writes.length,2)
assert.equal(a.writes[0].list.filter(x=>x.repeat).length,0)
const saved=a.writes[1]
assert.equal(saved.list.filter(x=>x.repeat===2).length,8)
assert.equal(a.early.count(),12)
// The first frame is unchanged. Exactly eight additional requests can hit.
const b=start(saved)
for(let i=0;i<12;i++)b.run(i)
assert.equal(b.early.sum.given,12)
b.early.drawn();b.early.drawn();b.flush()
assert.equal(b.early.sum.given,20)
for(let i=0;i<12;i++)b.run(i)
assert.equal(b.early.sum.hits,20)
assert.equal(b.early.sum.misses,4)
for(const t of [start(saved,'B'),start(saved,'A',false)]){
 t.early.drawn();t.flush();assert.equal(t.early.sum.given,0)
}
// A hit has no need for preloader shaders. A failed cached link must
// still rebuild from the two untouched engine shaders, even after cleanup.
assert.equal(a.released.length,0)
assert.equal(b.released.length,2*b.early.sum.given)
const retry=start(saved)
const failed=retry.run(0),cached=failed.bbStand
cached.linked=false
assert.equal(retry.gl.getProgramParameter(failed,0x8B82),true)
assert.ok(cached.deleted && failed.bbReal)
assert.equal(failed.bbParts.length,2)
for(const shader of failed.bbParts)assert.ok(shader.owner===failed && !shader.deleted)
assert.equal(retry.released.length,2*retry.early.sum.given)
// A second use before the deferred callback must not leave a third copy.
const race=start(saved);race.run(0);race.early.drawn();race.run(0);race.flush()
assert.equal(race.early.sum.given,19)
// Retain demand for one skipped fight, independent of save frequency.
let memory=saved
for(const expected of [8,0,0]){
 const c=start(memory)
 for(let i=0;i<12;i++)c.run(i)
 c.early.drawn();c.flush();c.early.memory();memory=c.early.memory()
 assert.equal(memory.list.filter(x=>x.repeat).length,expected)
}
console.log('save, cap, fallback, race, expiry, engine and disable checks passed')
