// Optional real WebGL2 test. Run with Node, Playwright and Chromium.
// Set CHROMIUM to a local executable, or use Playwright's managed browser.
// This stresses the entire archive at once, outside normal game scheduling.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const { gunzipSync } = require('node:zlib')
const { chromium } = require('playwright')

async function test() {
  const data = JSON.parse(gunzipSync(fs.readFileSync(path.join(__dirname, 'programs.bin'))))
  const browser = await chromium.launch({
    executablePath: process.env.CHROMIUM || undefined,
    args: ['--enable-unsafe-swiftshader']
  })
  try {
    const page = await browser.newPage()
    await page.setContent('<canvas id="canvas"></canvas>')
    // Record native programs before the loader wraps WebGL.
    await page.evaluate(() => {
      window.linked = []
      const proto = WebGL2RenderingContext.prototype
      const link = proto.linkProgram
      proto.linkProgram = function(program) {
        window.linked.push(program)
        return link.call(this, program)
      }
    })
    await page.addScriptTag({ path: path.join(__dirname, 'early_shaders.js') })
    const result = await page.evaluate(archive => {
      const gl = document.getElementById('canvas').getContext('webgl2')
      if (!gl) throw Error('WebGL2 unavailable')
      for (const item of archive.list) item[4] = 1
      early.start(null, archive.engine, true)
      early.share(archive)
      let attached = 0
      for (const [index, program] of window.linked.entries()) {
        if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
          throw Error('Program ' + index + ' failed: ' + gl.getProgramInfoLog(program))
        }
        gl.useProgram(program)
        attached += gl.getAttachedShaders(program).length
      }
      return { programs: window.linked.length, attached, error: gl.getError() }
    }, data)
    assert.ok(data.list.length > 0)
    assert.deepEqual(result, { programs: data.list.length, attached: 0, error: 0 })
    console.log(result)
  } finally {
    await browser.close()
  }
}

test().catch(error => {
  console.error(error)
  process.exitCode = 1
})
