// Sample only the browser processes reported by this trial's CDP session.
const fs=require('node:fs')
module.exports=async browser=>{
  const cdp=await browser.newBrowserCDPSession()
  const stats={samples:0,peakRssKiB:0,peakPssKiB:0}
  let timer, failure, stopped=false, pending
  async function sample(){
    const {processInfo}=await cdp.send('SystemInfo.getProcessInfo')
    let rss=0,pss=0
    for(const {id} of processInfo){
      let data
      try {data=fs.readFileSync('/proc/'+id+'/smaps_rollup','utf8')}
      catch(e){
        if(['ENOENT','ESRCH'].includes(e.code)) return // discard partial sample during churn
        throw e
      }
      rss+=Number(data.match(/^Rss:\s+(\d+)/m)[1])
      pss+=Number(data.match(/^Pss:\s+(\d+)/m)[1])
    }
    stats.samples++
    stats.peakRssKiB=Math.max(stats.peakRssKiB,rss)
    stats.peakPssKiB=Math.max(stats.peakPssKiB,pss)
  }
  function tick(){
    pending=sample().then(()=>{
      if(!stopped) timer=setTimeout(tick,200)
    }).catch(e=>{failure=e})
  }
  tick()
  return async()=>{
    stopped=true
    clearTimeout(timer)
    await pending
    if(failure) throw failure
    if(!stats.peakPssKiB) throw Error('No complete memory samples')
    return stats
  }
}
