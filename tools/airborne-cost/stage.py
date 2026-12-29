"""Build an isolated browser comparison. Never ship this export."""
from pathlib import Path
import shutil
import subprocess

root = Path(__file__).resolve().parents[2]
stage = Path(subprocess.check_output(['bash','tools/bridge3d/prepare.sh'],cwd=root,text=True).strip())
print(stage,flush=True)
old = subprocess.check_output(['git','show','cfffd97:src/knock.gd'],cwd=root,text=True)
draw = old[old.index('func draw_bodies('):old.index('func draw_blast(')]
ref = draw.replace('func draw_bodies(', 'func draw_control(')
lights = subprocess.check_output(['git','show','cfffd97:tools/bridge3d/siege.gd'],cwd=root,text=True)
control = lights[lights.index('func glow_at('):lights.index('# Light that falls on the road')]
with (stage/'stage/siege.gd').open('a') as f:
    f.write('\n'+control.replace('func glow_at(', 'func glow_control('))
with (stage/'src/knock.gd').open('a') as f:
    f.write('\n'+ref.replace('.glow_at(', '.glow_control('))
shutil.copy(Path(__file__).with_name('check.gd'),stage)
(stage/'check.tscn').write_text('[gd_scene format=3]\n[ext_resource path="res://check.gd" type="Script" id="1"]\n[node name="Bench" type="Node2D"]\nscript = ExtResource("1")\n')
p=stage/'project.godot'
p.write_text(p.read_text().replace('res://src/main.tscn','res://check.tscn'))
for command in [['--import'],['--check-only','-s','check.gd'],['--export-release','Web']]:
    with (stage/(command[0]+'.log')).open('w') as log:
        subprocess.run(['godot','--headless','--path',str(stage),*command],stdout=log,stderr=subprocess.STDOUT,check=True)
