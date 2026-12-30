"""Adjust the archived pack probe in a new trial directory only."""
from pathlib import Path
import sys

path=Path(sys.argv[1])
code=path.read_text()
anchor='header, entries = read(original)'
assert code.count(anchor)==1 and code.count('def classify(name):')==1
code=code.replace(anchor,anchor+'''
# The replacement constructor no longer references the GLB scene.
assert 'stage/queen_cache.res' in entries
scene,=[k for k in entries if k.startswith('.godot/imported/queen.glb-') and k.endswith('.scn')]
del entries[scene]
del entries['stage/queen.glb.import']''')
code=code.replace('def classify(name):', '''def classify(name):
    if name=='stage/queen_cache.res':
        return 1''')
path.write_text(code)
