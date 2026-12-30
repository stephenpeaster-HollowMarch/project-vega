// Snapshot only this Chromium process group, without forcing garbage collection.
const fs=require('node:fs')
module.exports=async function(browser,page,cdp){
  const proc=await browser.newBrowserCDPSession()
  await page.addInitScript(()=>{
    const proto=WebAssembly.Memory.prototype
    const desc=Object.getOwnPropertyDescriptor(proto,'buffer')
    Object.defineProperty(proto,'buffer',{...desc,get(){
      const b=desc.get.call(this)
      window.wasmCapacity=b.byteLength
      return b
    }})
  })
  let pending=Promise.resolve()
  const wins=[]
  page.on('console',m=>{
    if(m.text().startsWith('BBWIN ')) wins.push(m.text())
    if(!m.text().startsWith('BBMEM ')) return
    const sample=JSON.parse(m.text().slice(6))
    pending=pending.then(async()=>{
      const {processInfo}=await proc.send('SystemInfo.getProcessInfo')
      let pss=0
      const byType={}
      for(const {id,type} of processInfo){
        try {
          const info=fs.readFileSync('/proc/'+id+'/smaps_rollup','utf8')
          const kib=Number(info.match(/^Pss:\s+(\d+)/m)[1])
          pss+=kib
          byType[type]=(byType[type]||0)+kib
        } catch(e){
          if(!['ENOENT','ESRCH'].includes(e.code)) throw e
          pss=null
          break
        }
      }
      const heap=await cdp.send('Runtime.getHeapUsage')
      const [wasm,audio]=await page.evaluate(()=>[window.wasmCapacity,window.audioSample?.()])
      console.log(JSON.stringify({sample,pss,byType,wasm,audio,js:heap.usedSize,backing:heap.backingStorageSize}))
    })
  })
  return async()=>{
    await pending
    require('node:assert/strict').deepEqual(wins,Array(3).fill('BBWIN Bridge secured'))
  }
}
