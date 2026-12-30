// Sample only the test browser and its children. Discard incomplete samples.
const fs=require('node:fs')
module.exports=async function(browser){
  const session=await browser.newBrowserCDPSession()
  const samples=[]
  let busy=false
  const timer=setInterval(async()=>{
    if(busy) return
    busy=true
    try {
      const {processInfo}=await session.send('SystemInfo.getProcessInfo')
      let total=0
      for(const {id} of processInfo){
        const info=fs.readFileSync('/proc/'+id+'/smaps_rollup','utf8')
        total+=Number(info.match(/^Pss:\s+(\d+)/m)[1])
      }
      samples.push([Date.now(),total])
    } catch(e){
      if(!['ENOENT','ESRCH'].includes(e.code) && browser.isConnected()) console.error('ERROR',e.message)
    } finally {busy=false}
  },500)
  timer.unref()
  return ()=>{clearInterval(timer);return samples}
}
