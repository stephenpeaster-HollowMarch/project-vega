"""Create a disposable arcade measurement export without changing the player."""
from pathlib import Path
import argparse
import shutil
import subprocess
import tempfile

parser = argparse.ArgumentParser()
parser.add_argument("--prep", action="store_true")
parser.add_argument("--resize", action="store_true")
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
if options.resize:
    check = d/"check.gd"
    check.write_text(check.read_text().replace("RESIZE:=false","RESIZE:=true"))
if options.prep:
    check = d/"check.gd"
    check.write_text(check.read_text().replace("PREP:=false","PREP:=true"))
(d/'project.godot').write_text((root/'project.godot').read_text().replace('res://src/main.tscn','res://check.tscn'))
(d/'check.tscn').write_text('[gd_scene format=3]\n[ext_resource path="res://check.gd" type="Script" id="1"]\n[node name="Check" type="Node"]\nscript = ExtResource("1")\n')
arcade = d/'src/arcade.gd'
s = arcade.read_text()+'\nvar costs:=[0,0,0,0,0]\n'
for i, name in enumerate(['paint_back','paint_body','paint_front','digit','draw_coin']):
    line = next(v for v in s.splitlines() if v.startswith('func '+name+'('))
    # Claude's coin wrapper now has an inline body.
    signature, body = line.split('):', 1)
    if body.strip():
        s = s.replace(line, signature+'):\n '+body.strip())
        line = signature+'):'
    args = line.split('(')[1].split(')')[0]
    call = ','.join(arg.split(':')[0] for arg in args.split(','))
    s = s.replace(line, f"""{line}
 var start:=Time.get_ticks_usec()
 measured_{name}({call})
 costs[{i}]=Time.get_ticks_usec()-start

{line.replace('func ', 'func measured_')}""")
# Measure the actual digit calls without changing their order or arguments.
start = s.index("func measured_digit(")
end = s.index("\nfunc ", start+1)
digit = s[start:end]
digit = digit.replace(" var wide:=", " stamp=Time.get_ticks_usec()\n var wide:=", 1)
digit = digit.replace(" pen.draw_set_transform_matrix(", " parts[0]=Time.get_ticks_usec()-stamp\n pen.draw_set_transform_matrix(", 1)
draw = 'server.font_draw_glyph' if 'server.font_draw_glyph' in digit else 'pen.draw_string'
for prefix, index in [('  '+draw+'_outline(', 'ring_index'), (' '+draw+'(', '5')]:
    line, = [line for line in digit.splitlines() if line.startswith(prefix)]
    indent = line[:len(line)-len(line.lstrip())]
    timed = f"{indent}stamp=Time.get_ticks_usec()\n{line}\n{indent}parts[{index}]=Time.get_ticks_usec()-stamp"
    if index == 'ring_index':
        timed += "\n  ring_index+=1"
    digit = digit.replace(line, timed)
digit = digit.replace(" var size:=300", " var stamp:int\n var ring_index:=1\n var size:=300")
s = s[:start] + digit + s[end:] + "\nvar parts:=[0,0,0,0,0,0]\n"
arcade.write_text(s)
for command in [['--import'],['--check-only','-s','check.gd'],['--export-release','Web']]:
    with (d/(command[0]+'.log')).open('w') as log:
        subprocess.run(['godot','--headless','--path',str(d),*command],stdout=log,stderr=subprocess.STDOUT,check=True)
