// Opt-in standalone experiment. Run with node tools/bridge3d/web_effect_probe.cjs
// (Playwright, CHROMIUM optional). No game hooks, network or sound output.
const { chromium } = require('playwright')
const fs = require('node:fs')
const path = require('node:path')

async function probe(encoded) {
  const bytes = Uint8Array.from(atob(encoded), c => c.charCodeAt(0))
  const context = new AudioContext()
  const frame = () => new Promise(resolve => requestAnimationFrame(() => resolve(performance.now())))
  const check = (ok, message) => { if (!ok) throw Error(message) }
  // Only an already-ready buffer may replace a request. A late completion
  // never replays a cue that the regular player handled.
  function prepare(input) {
    let buffer, pending, disposed = false
    return {
      start() {
        if (disposed) return Promise.resolve(false)
        if (!pending) pending = context.decodeAudioData(input.slice().buffer).then(result => {
          if (disposed) return false
          buffer = result
          return true
        }).catch(() => false)
        return pending
      },
      request(fallback) { return buffer ?? fallback() },
      dispose() { disposed = true; buffer = null; pending = null }
    }
  }

  try {
    const rows = []
    for (let i = 0; i < 12; i++) {
      const cue = prepare(bytes)
      const controlFirst = i % 2 === 0
      let control, misses = 0
      const fallback = () => { misses++; return null }
      const idle = async () => {
        const t = await frame()
        return (await frame()) - t
      }
      if (controlFirst) control = await idle()
      const start = await frame()
      const next = frame()
      const pending = cue.start()
      const submit = performance.now() - start
      check(cue.start() === pending, 'duplicate decode')
      check(cue.request(fallback) === null, 'cold request')
      check(await pending, 'decode failed or unsupported Ogg')
      const ready = performance.now() - start
      const buffer = cue.request(fallback)
      check(misses === 1 && buffer?.length > 0, 'unexpected fallback count')
      const interval = (await next) - start
      if (!controlFirst) control = await idle()
      rows.push({submit, ready, interval, control, rate:buffer.sampleRate,
        pcmBytes:buffer.length * buffer.numberOfChannels * 4})
      cue.dispose()
      check(cue.request(fallback) === null && misses === 2, 'stale buffer')
    }
    const cancelled = prepare(bytes)
    const work = cancelled.start()
    cancelled.dispose()
    check(!await work && !cancelled.request(() => null), 'late completion')
    const broken = prepare(new Uint8Array([1, 2, 3]))
    let failures = 0
    check(!await broken.start(), 'bad data accepted')
    broken.request(() => failures++)
    check(failures === 1, 'failed decode fallback')
    return {encodedBytes:bytes.length, rows}
  } finally {
    await context.close()
  }
}

async function main() {
  const ogg = fs.readFileSync(path.resolve(__dirname, '../../assets/audio/od_start.ogg'))
  const browser = await chromium.launch({executablePath:process.env.CHROMIUM || undefined})
  try {
    const page = await browser.newPage()
    const data = await page.evaluate(probe, ogg.toString('base64'))
    console.log(JSON.stringify({browser:browser.version(), ...data}))
  } finally {
    await browser.close()
  }
}
main().catch(error => { console.error(error); process.exitCode = 1 })
