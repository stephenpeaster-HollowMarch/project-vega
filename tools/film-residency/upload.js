// Browser diagnostic only. Leave the GL queue asynchronous.
(() => {
  const proto = WebGL2RenderingContext.prototype
  let calls = []
  for (const name of ['compressedTexImage2D', 'compressedTexSubImage2D', 'texImage2D', 'texSubImage2D', 'texStorage2D']) {
    const original = proto[name]
    proto[name] = function (...args) {
      const begin = performance.now()
      const result = original.apply(this, args)
      const end = performance.now()
      const sub = name.includes('Sub')
      const format = sub ? args[6] : args[2]
      const size = sub ? 4 : 3
      calls.push([name, format, args[size], args[size+1], begin, end])
      return result
    }
  }
  const log = console.log.bind(console)
  console.log = (...args) => {
    if (String(args[0]).includes('CPU film ')) {
      log('CPU uploads ' + JSON.stringify(calls))
      calls = []
    }
    log(...args)
  }
})()
