"""Create a disposable arcade measurement export without changing the player."""
from pathlib import Path
import argparse
import shutil
import subprocess
import tempfile

parser = argparse.ArgumentParser()
parser.add_argument("--prep", action="store_true")
options = parser.parse_args()

root = Path(__file__).resolve().parents[2]
(root/'build').mkdir(exist_ok=True)
d = Path(tempfile.mkdtemp(prefix='continue.', dir=root/'build'))
print(d, flush=True)
(d/'build/web').mkdir(parents=True)
(d/'build/.gdignore').touch()
for directory in ['assets', 'src']:
    shutil.copytree(root/directory, d/directory)
shutil.copy(root/'export_presets.cfg', d)
shutil.copy(Path(__file__).with_name('check.gd'), d)
if options.prep:
    check = d/"check.gd"
    check.write_text(check.read_text().replace("PREP:=false","PREP:=true"))
(d/'project.godot').write_text((root/'project.godot').read_text().replace('res://src/main.tscn','res://check.tscn'))
(d/'check.tscn').write_text('[gd_scene format=3]\n[ext_resource path="res://check.gd" type="Script" id="1"]\n[node name="Check" type="Node"]\nscript = ExtResource("1")\n')
arcade = d/'src/arcade.gd'
s = arcade.read_text()+'\nvar costs:=[0,0,0,0,0]\n'
for i, name in enumerate(['paint_back','paint_body','paint_front','digit','draw_coin']):
    line = next(v for v in s.splitlines() if v.startswith('func '+name+'('))
    args = line.split('(')[1].split(')')[0]
    call = ','.join(arg.split(':')[0] for arg in args.split(','))
    s = s.replace(line, f"""{line}
 var start:=Time.get_ticks_usec()
 measured_{name}({call})
 costs[{i}]=Time.get_ticks_usec()-start

{line.replace('func ', 'func measured_')}""")
arcade.write_text(s)
for command in [['--import'],['--check-only','-s','check.gd'],['--export-release','Web']]:
    with (d/(command[0]+'.log')).open('w') as log:
        subprocess.run(['godot','--headless','--path',str(d),*command],stdout=log,stderr=subprocess.STDOUT,check=True)
