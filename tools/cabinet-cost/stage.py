"""Export an isolated cabinet benchmark from this checkout."""
from pathlib import Path
import argparse
import shutil
import subprocess
import tempfile

parser = argparse.ArgumentParser()
parser.add_argument('--lighting', type=Path, help='baseline cabinet shader for paired tests')
parser.add_argument('--reverse', action='store_true', help='test the candidate first in lighting mode')
args = parser.parse_args()
if args.reverse and not args.lighting:
    parser.error('--reverse requires --lighting')

root = Path(__file__).resolve().parents[2]
(root/'build').mkdir(exist_ok=True)
d = Path(tempfile.mkdtemp(prefix='cabinet.', dir=root/'build'))
print(d, flush=True)
(d/'build/web').mkdir(parents=True)
(d/'build/.gdignore').touch()
for directory in ['assets', 'src']:
    shutil.copytree(root/directory, d/directory)
shutil.copy(root/'export_presets.cfg', d)
if args.lighting:
    shutil.copy(args.lighting, d/'baseline.gdshader')
    probe = Path(__file__).with_name('lighting.gd').read_text()
    if args.reverse:
        probe = probe.replace('ORDER=[0,1,1,0]', 'ORDER=[1,0,0,1]')
    (d/'check.gd').write_text(probe)
else:
    shutil.copy(Path(__file__).with_name('check.gd'), d)
(d/'project.godot').write_text((root/'project.godot').read_text().replace('res://src/main.tscn','res://check.tscn'))
(d/'check.tscn').write_text('[gd_scene format=3]\n[ext_resource path="res://check.gd" type="Script" id="1"]\n[node name="Check" type="Node"]\nscript = ExtResource("1")\n')
arcade = d/'src/arcade.gd'
s = arcade.read_text()+'\nvar costs:=[0,0,0,0,0]\n'
for i, name in enumerate(['redraw','paint_glass','paint_labels','paint_front','draw_cabinet']):
    line = 'func '+name+'():'
    if name == 'paint_labels' and line not in s:
        continue
    assert s.count(line) == 1
    s = s.replace(line, f"""{line}
 var start:=Time.get_ticks_usec()
 measured_{name}()
 costs[{i}]+=Time.get_ticks_usec()-start

func measured_{name}():""")
arcade.write_text(s)
for command in [['--import'],['--check-only','-s','check.gd'],['--export-release','Web']]:
    with (d/(command[0]+'.log')).open('w') as log:
        subprocess.run(['godot','--headless','--path',str(d),*command],stdout=log,stderr=subprocess.STDOUT,check=True)
