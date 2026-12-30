"""Partition a fresh train test export. Retain all import remaps in the base."""
from pathlib import Path
import sys
from pack_io import read, write

root = Path(sys.argv[1])
pck = root/'index.pck'
data = pck.read_bytes()
header, entries = read(data)
late = {k:v for k,v in entries.items() if k.startswith('.godot/imported/')
        and Path(k).name.startswith(('train_loco', 'train_wagon', 'h_train.'))}
assert len(late) == 5, list(late)
base = {k:v for k,v in entries.items() if k not in late}
assert any('warning.ogg-' in k for k in base)
early, train = write(header, base), write(header, late)
assert read(early)[1] | read(train)[1] == entries
html = root/'index.html'
text = html.read_text()
key = '"index.pck":' + str(len(data))
assert text.count(key) == 1
html.write_text(text.replace(key, '"index.pck":' + str(len(early))))
(root/'index.train.dat').write_bytes(train)
pck.write_bytes(early)
print('whole, early, late',len(data),len(early),len(train))
