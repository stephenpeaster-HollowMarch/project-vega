"""Add the reference code only to a disposable test export."""
import subprocess
from pathlib import Path
import shutil

root = Path(__file__).resolve().parents[2]
stage = Path(subprocess.check_output(['bash','tools/bridge3d/prepare.sh'],cwd=root,text=True).strip())
print(stage,flush=True)

def reference(path, start, end):
    src = subprocess.check_output(['git','show','d501450:'+path],cwd=root,text=True)
    return src[src.index(start):src.index(end,src.index(start))]

bridge = stage/'stage/bridge.gd'
old = reference('tools/bridge3d/bridge.gd','func stock(','# Score pickups') + reference('tools/bridge3d/bridge.gd','func scroll_supplies(','# The foreground rails')
s = bridge.read_text().replace(' scroll_supplies(t,drain,b.belt)', ''' var started:=Time.get_ticks_usec()
 if baseline: old_scroll_supplies(t,drain,b.belt)
 else: scroll_supplies(t,drain,b.belt)
 belt_us=Time.get_ticks_usec()-started''')
bridge.write_text(s+'\nvar baseline:=false\nvar belt_us:=0\n'+old.replace('stock(','old_stock(').replace('scroll_supplies(','old_scroll_supplies('))
main = stage/'src/main.gd'
old = reference('src/main.gd','func draw_holograms(','func skull(') + reference('src/main.gd','func target_panel(','func draw_boss_goal(')
for name in ['draw_holograms','draw_pickups','target_panel']:
    old = old.replace(name+'(', 'old_'+name+'(')
s=main.read_text().replace('  target_panel(0)\n  target_panel(2)', '''  var start_panels:=Time.get_ticks_usec()
  if battlefield.baseline:
   old_target_panel(0)
   old_target_panel(2)
  else:
   target_panel(0)
   target_panel(2)
  panels_us=Time.get_ticks_usec()-start_panels''')
assert 'start_panels' in s and 'belt_us=' in bridge.read_text()
main.write_text(s+'\nvar panels_us:=-1\n'+old)
shutil.copy(Path(__file__).with_name('check.gd'),stage)
(stage/'check.tscn').write_text('[gd_scene format=3]\n[ext_resource path="res://check.gd" type="Script" id="1"]\n[node name="Check" type="Node"]\nscript = ExtResource("1")\n')
p=stage/'project.godot'
p.write_text(p.read_text().replace('res://src/main.tscn','res://check.tscn'))
for action in [['--import'],['--export-release','Web']]:
    with (stage/(action[0]+'.log')).open('w') as log:
        subprocess.run(['godot','--headless','--path',str(stage),*action],stdout=log,stderr=subprocess.STDOUT,check=True)
