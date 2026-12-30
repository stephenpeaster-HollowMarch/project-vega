// Isolate browser trace forwarding overhead using a captured first wave.
const {chromium}=require('playwright')
const fs=require('node:fs')
const assert=require('node:assert/strict')

async function run(){
  const frames=fs.readFileSync(process.argv[2],'utf8').trim().split('\n').map(line=>'BBFRAME '+line)
  const browser=await chromium.launch({executablePath:process.env.CHROMIUM})
  try{
    const page=await browser.newPage()
    let count=0
    page.on('console',msg=>{
      const s=msg.text()
      if(s.startsWith('BBFRAME ')){
        assert.equal(s,frames[count++])
      }
    })
    await page.evaluate(lines=>{ window.lines=lines },frames)
    for(const forward of [false,true,true,false]){
      count=0
      const start=performance.now()
      const [ms,sum]=await page.evaluate(send=>{
        let ticks=0
        const start=performance.now()
        for(const s of window.lines){
          const f=JSON.parse(s.slice(8))
          ticks+=f[11]
          if(send) console.log(s)
        }
        return [performance.now()-start,ticks]
      },forward)
      const wall=performance.now()-start
      assert.equal(count,forward?frames.length:0)
      assert(sum>0)
      console.log(forward?'console':'parse',frames.length,'browser us/frame',
                  (ms*1000/frames.length).toFixed(2),'round trip us/frame',(wall*1000/frames.length).toFixed(2))
    }
  }finally{await browser.close()}
}
run().catch(e=>{console.error(e);process.exitCode=1})
