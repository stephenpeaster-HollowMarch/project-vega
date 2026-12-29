"""Instrument a disposable copy only. Compare the shipped panel code with HEAD."""
from pathlib import Path
import subprocess, shutil
root=Path(__file__).resolve().parents[2]
d=Path(subprocess.check_output(['bash','tools/bridge3d/prepare.sh'],cwd=root,text=True).strip())
print(d,flush=True)
main=d/'src/main.gd'
old=subprocess.check_output(['git','show','d501450:src/main.gd'],cwd=root,text=True)
old=old[old.index('func draw_holograms('):old.index('func skull(')]+old[old.index('func target_panel('):old.index('func draw_boss_goal(')]
for name in ('draw_holograms','draw_pickups','target_panel'):
    old=old.replace(name+'(','ref_'+name+'(')
s=main.read_text().replace('func _draw():','func disabled_draw():')
main.write_text(s+'\n'+old+'''
var original:=true
var cost:=0
func _draw():
 if not playing: return
 var start:=Time.get_ticks_usec()
 if original:
  ref_target_panel(0)
  ref_target_panel(2)
 else:
  target_panel(0)
  target_panel(2)
 cost=Time.get_ticks_usec()-start
''')
shutil.copy(Path(__file__).with_name('panel.gd'),d)
(d/'panel.tscn').write_text('[gd_scene format=3]\n[ext_resource path="res://panel.gd" type="Script" id="1"]\n[node name="Panels" type="Node"]\nscript = ExtResource("1")\n')
p=d/'project.godot'
p.write_text(p.read_text().replace('res://src/main.tscn','res://panel.tscn'))
for command in [['--import'],['--export-release','Web']]:
    with (d/(command[0]+'.log')).open('w') as log:
        subprocess.run(['godot','--headless','--path',str(d),*command],stdout=log,stderr=subprocess.STDOUT,check=True)
