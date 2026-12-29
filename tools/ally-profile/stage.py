"""Use a fresh disposable project for the native or browser comparison."""
from pathlib import Path
import shutil
import subprocess

root = Path(__file__).resolve().parents[2]
stage = Path(subprocess.check_output(['bash','tools/bridge3d/prepare.sh'],cwd=root,text=True).strip())
print(stage,flush=True)
old = subprocess.check_output(['git','show','e08570f:tools/bridge3d/bridge.gd'],cwd=root,text=True)
original = old[old.index('func ally_place('):old.index('# Where each soldier on show')]
original += old[old.index('func sync_allies('):old.index('# One camera-facing quad per soldier')]
bridge = stage/'stage/bridge.gd'
with bridge.open('a') as f:
    f.write('\n'+original.replace('ally_place(', 'ref_place(').replace('sync_allies(', 'ref_sync('))
shutil.copy(Path(__file__).with_name('check.gd'),stage)
(stage/'check.tscn').write_text('[gd_scene format=3]\n[ext_resource path="res://check.gd" type="Script" id="1"]\n[node name="Check" type="Node"]\nscript = ExtResource("1")\n')
p=stage/'project.godot'
p.write_text(p.read_text().replace('res://src/main.tscn','res://check.tscn'))
for command in [['--import'],['--export-release','Web']]:
    with (stage/(command[0]+'.log')).open('w') as log:
        subprocess.run(['godot','--headless','--path',str(stage),*command],stdout=log,stderr=subprocess.STDOUT,check=True)
