"""Create a disposable browser probe alongside the existing profiling harness."""
from pathlib import Path
import subprocess
import sys

root = Path(sys.argv[1])
loader = subprocess.check_output(['git','show','4dbc273:tools/wave-pack/loader.js'], text=True)
html = (root/'index.html').read_text()
assert html.count(loader) == 1
for mode in ('delay','slice'):
    code = loader.replace('if(!current && !window.forceLate) download(1)', '')
    code = code.replace('    status, retry,', '''    status, retry,
    tick(t){
      if(active && !current && t>=LIMIT){
        console.log('BBBEGIN',t)
        download(1)
      }
    },'''.replace('LIMIT','10' if mode=='delay' else '0'))
    code = code.replace('await delay(200)', 'await new Promise(resolve=>requestAnimationFrame(()=>setTimeout(resolve,0)))')
    Path('build/'+mode+'.html').write_text(html.replace(loader,code))

runner = Path('build/profile.cjs').read_text()
def edit(a,b):
    global runner
    assert runner.count(a)==1, a
    runner=runner.replace(a,b)

edit("const mode=process.argv[3]", """const mode='combined'
const variant=process.argv[3]
assert(['delay','slice'].includes(variant))""")
edit('const src=path.join(root,', "const src=name==='index.html'?path.join(__dirname,variant+'.html'):path.join(root,")
edit('        log(...args)',"""        if(s.startsWith('BBFRAME ')){
          const f=JSON.parse(s.slice(8))
          if(f[1]===0) window.wavePacks.tick(f[2])
          if(f[1]===1 && ++second===12) log('BBSTOP')
        }
        log(...args)""")
edit('window.marks={}', 'let second=0; window.marks={}')
edit('/BBEND |ERROR/', '/BBSTOP|ERROR/')
edit("'BBEND Bridge secured'", "'BBSTOP'")
edit("assert.deepEqual(gates,mode==='stock'?[]:['BBGATE 1 true','BBGATE 2 true'])",
     "assert.equal(gates.length,1);assert.match(gates[0],/^BBGATE 1 (true|false)$/)")
edit('result.pss=samples()', 'result.variant=variant; result.pss=samples()')
Path('build/schedule.cjs').write_text(runner)
