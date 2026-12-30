"""Build a local worker variant without modifying the control or the PCK."""
from pathlib import Path
import subprocess
import sys


def pinned(name):
    return subprocess.check_output(['git','show','4dbc273:tools/wave-pack/'+name],text=True)


original=pinned('loader.js')
code=original
for old,new in [
    ('status.received+=data.byteLength','status.received+=data.byteLength\n            self.postMessage({status})'),
    ("prepared=bytes\n      console.log('BBFETCH',i,status.received)",
     'prepared=true\n      self.postMessage({status,bytes},[bytes])'),
    ("console.error('ERROR wave transfer',status.error)",'self.postMessage({status})'),
    ("window.addEventListener('online',retry)",''),
    ("console.log('BBGATE',i,Boolean(prepared))",''),
    ("console.log('BBDONE',i)",'prepared=null')
]:
    assert code.count(old)==1
    code=code.replace(old,new)
# The worker only transfers the buffer. The engine stays on the main thread.
code=code[:code.index('    stage(i){')]+code[code.index('    done(i){'):]
loader=Path(__file__).with_name('loader.js').read_text().replace('/* PINNED_LOADER */',code)
root=Path(sys.argv[1])
html=(root/'index.html').read_text()
assert html.count(original)==1
dest=Path(sys.argv[2])
dest.mkdir()
(dest/'loader.js').write_text(loader)
(dest/'index.html').write_text(html.replace(original,loader))
test=pinned('recovery.cjs').replace("await page.route(", "await page.context().route(")
(dest/'recovery.cjs').write_text(test)
