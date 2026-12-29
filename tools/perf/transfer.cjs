// Audit a clean Godot 4.7 Web export. Optional new directory for precompressed
// sidecars. The server must negotiate encoding and preserve original MIME types.
const fs=require('node:fs')
const path=require('node:path')
const z=require('node:zlib')
const assert=require('node:assert/strict')
const [source,output]=process.argv.slice(2)
if(!source) throw new Error('Usage: node transfer.cjs WEB_DIRECTORY [NEW_SIDECAR_DIRECTORY]')
if(output) fs.mkdirSync(output)
function topEntries(pack){
  const u32=i=>pack.readUInt32LE(i)
  const u64=i=>Number(pack.readBigUInt64LE(i))
  assert.equal(pack.toString('ascii',0,4),'GDPC')
  assert.deepEqual([u32(4),u32(8),u32(12),u32(20)],[4,4,7,2])
  const base=u64(24), directory=u64(32)
  const count=u32(directory), entries=[]
  let pos=directory+4
  for(let i=0;i<count;i++){
    const len=u32(pos)
    pos+=4
    const name=pack.toString('utf8',pos,pos+len).replace(/\0+$/,'')
    pos+=len
    const offset=base+u64(pos), bytes=u64(pos+8)
    assert.ok(offset+bytes<=directory)
    assert.equal(u32(pos+32),0)
    pos+=36
    entries.push({name,bytes})
  }
  assert.ok(!entries.some(e=>e.name==='compare.gdc'), 'Use the clean player export')
  return entries.sort((a,b)=>b.bytes-a.bytes).slice(0,15)
}
const totals={raw:0,gzip:0,br:0}
for(const name of ['index.pck','index.wasm','index.js','index.html']){
  const raw=fs.readFileSync(path.join(source,name))
  if(name==='index.pck') console.table(topEntries(raw))
  const gzip=z.gzipSync(raw,{level:6})
  const br=z.brotliCompressSync(raw,{params:{[z.constants.BROTLI_PARAM_QUALITY]:5}})
  assert.ok(raw.equals(z.gunzipSync(gzip)))
  assert.ok(raw.equals(z.brotliDecompressSync(br)))
  const sizes={raw:raw.length,gzip:gzip.length,br:br.length}
  for(const key of Object.keys(totals)) totals[key]+=sizes[key]
  console.log(name,sizes)
  if(output){
    for(const [suffix,data] of [['gz',gzip],['br',br]]){
      if(data.length<raw.length) fs.writeFileSync(path.join(output,name+'.'+suffix),data,{flag:'wx'})
    }
  }
}
console.log('total',totals)
