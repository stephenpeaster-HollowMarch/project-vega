"""Use pack-scheduling's delayed start with only the inflate step replaced."""
from pathlib import Path
import subprocess

fragment = Path(__file__).with_name('inflate.js').read_text()
original = "new Response(blob.stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer()"
def inject(source):
    assert source.count(original) == source.count('async function download(i){') == 1
    return source.replace(original, 'inflatePack(blob)').replace(
        'async function download(i){', fragment + '\nasync function download(i){')

dest = Path('build/inflate')
dest.mkdir(exist_ok=True)
Path('build/inflate.html').write_text(inject(Path('build/delay.html').read_text()))
runner = Path('build/schedule.cjs').read_text()
assert runner.count("['delay','slice']") == 1
Path('build/inflate.cjs').write_text(runner.replace("['delay','slice']", "['delay','inflate']"))
def pinned(name):
    return subprocess.check_output(['git','show','4dbc273:tools/wave-pack/'+name], text=True)
(dest/'loader.js').write_text(inject(pinned('loader.js')))
test = pinned('recovery.cjs')
assert test.count('await page.addScriptTag') == 1
test = test.replace('await page.addScriptTag', '''if(process.env.BLOCK_WORKER) await page.evaluate(()=>{window.Worker=undefined})
    await page.addScriptTag''')
test = test.replace('if(process.env.BLOCK_WORKER)', '''const modes=[]
    page.on('console',m=>{if(m.text().startsWith('BBINFLATE ')) modes.push(m.text().split(' ')[1])})
    if(process.env.BLOCK_WORKER)''').replace("console.log('Wave',", """assert.equal(modes[i-1],process.env.BLOCK_WORKER?'fallback':'worker')
      console.log('Wave',""")
assert 'assert.equal(modes[i-1]' in test
(dest/'recovery.cjs').write_text(test)
