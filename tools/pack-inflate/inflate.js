// Diagnostic loader fragment. Keep the Blob for a single local fallback.
async function inflatePack(blob){
  async function decode(input){
    return new Response(input.stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer()
  }
  function serve(decode){
    self.onmessage=async ({data})=>{
      try{
        const bytes=await decode(data)
        self.postMessage(bytes,[bytes])
      }catch(e){ self.postMessage(null) }
    }
  }
  let worker,url,timer
  try{
    url=URL.createObjectURL(new Blob(['('+serve+')('+decode+')'],{type:'text/javascript'}))
    worker=new Worker(url)
    const result=await new Promise((resolve,reject)=>{
      timer=setTimeout(()=>reject(Error('Worker timeout')),30000)
      worker.onmessage=({data})=>data instanceof ArrayBuffer?resolve(data):reject(Error('Worker failed'))
      worker.onmessageerror=()=>reject(Error('Unreadable worker response'))
      worker.onerror=e=>{e.preventDefault();reject(Error('Worker unavailable'))}
      worker.postMessage(blob)
    })
    console.log('BBINFLATE worker',result.byteLength)
    return result
  }catch(e){
    console.log('BBINFLATE fallback')
  }finally{
    clearTimeout(timer)
    if(worker) worker.terminate()
    if(url) URL.revokeObjectURL(url)
  }
  return decode(blob)
}
