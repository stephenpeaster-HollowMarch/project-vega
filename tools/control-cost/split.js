window.packDeadline = window.lateTest ? 1 : 20
window.nextPack = async i => {
  const response = await fetch('index'+i+'.pck')
  if (!response.ok) throw Error('Missing pack '+i)
  const bytes = await response.arrayBuffer()
  const start = performance.now()
  engine.copyToFS('/tmp/part'+i+'.pck', bytes)
  console.log('BBCOPY',i,performance.now()-start)
  window.packReady = true
}
