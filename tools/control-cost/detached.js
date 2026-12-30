// Test-only keyboard driver. No debugger, canvas capture or heap inspection.
const log = console.log.bind(console)
let context, picked=false
window.AudioContext = class extends window.AudioContext {
  constructor(...args) {
    super(...args)
    context = this
  }
}
function key(key, code, keyCode) {
  log('BBKEY',key,innerWidth,innerHeight)
  const canvas = document.querySelector('canvas')
  canvas.focus()
  for (const type of ['keydown', 'keyup']) {
    canvas.dispatchEvent(new KeyboardEvent(type, {
      key, code, keyCode, which:keyCode, bubbles:true, cancelable:true
    }))
  }
}
console.log = (...args) => {
  const msg = args.join(' ')
  if(msg==='BBMARK pick-ready') picked=true
  if(msg==='BBMARK coin-in') setTimeout(()=>{ if(!picked) key('Enter','Enter',13) },2000)
  if (/^BBMARK (coin-ready|coin-in|pick-ready)$/.test(msg)) {
    setTimeout(() => {
      if (msg.endsWith('pick-ready')) key('1', 'Digit1', 49)
      key('Enter', 'Enter', 13)
    }, 30)
  }
  if (msg.startsWith('BBMEM ')) {
    log('BBCHECK ' + encodeURIComponent(JSON.stringify({
      sample:JSON.parse(msg.slice(6)), audio:[context.state,context.currentTime]
    })))
  } else log(...args)
}
