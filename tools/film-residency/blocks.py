"""Prepare a disposable copy of a staged film probe for paired BC7 timings."""
import gzip
from pathlib import Path
import sys

root = Path(sys.argv[1]).resolve()
probe = root / 'src/check.gd'
cfg = root / 'export_presets.cfg'
source = probe.read_text()
marker = ' var start:=Time.get_ticks_usec()\n'
if source.count(marker) != 1 or 'func block_page' in source or 'stage/*.json' not in cfg.read_text():
    sys.exit('Expected a fresh film-residency probe')

for name, size in [('play', 8141344), ('scene', 8665504)]:
    basis, = (root / '.godot/imported').glob(f'vega_{name}.png-*.ctex')
    blocks = root / f'stage/{name}.bin'
    if blocks.stat().st_size != size:
        sys.exit(f'Unexpected mip chain for {name}')
    for path in (basis, blocks):
        data = path.read_bytes()
        print(path.name, len(data), len(gzip.compress(data, compresslevel=6)))

source = source.replace('["stock","retry_cache"', '["blocks","stock","retry_cache"')
source = source.replace(marker, marker + ''' if mode=="blocks" and who==0 and f.sheets.is_empty():
  f.sheets.append(block_page("play",2980))
  f.sheets.append(block_page("scene",3172))
''')
probe.write_text(source + '''
func block_page(name:String,h:int)->Texture2D:
 var data:=FileAccess.get_file_as_bytes("res://stage/%s.bin"%name)
 var image:=Image.create_from_data(2048,h,true,Image.FORMAT_BPTC_RGBA,data)
 return ImageTexture.create_from_image(image)
''')
cfg.write_text(cfg.read_text().replace('stage/*.json','stage/*.json,stage/*.bin'))
